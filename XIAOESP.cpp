#include <Arduino.h>
#include <WiFi.h>
#include <NimBLEDevice.h>
#include <driver/i2s.h>
#include <Wire.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <base64.h>
#include <arduinoFFT.h>
#include <cmath>

// ---------- TFLite Micro ----------
#include "tensorflow/lite/micro/micro_mutable_op_resolver.h"
#include "tensorflow/lite/micro/micro_interpreter.h"
#include "tensorflow/lite/schema/schema_generated.h"
#include "tensorflow/lite/micro/micro_error_reporter.h"

// ---------- Model ----------
#include "model_output/audio_model.h"
#include "model_output/model_params.h"

// ============================================================
// Pin / peripheral config
// ============================================================

#define BUTTON_PIN         D3
#define BUTTON_DEBOUNCE_MS 50

// Indicator LED on D7: D7 -> LED -> series diode -> GND (current limited
// by the LED + diode drop against the 3.3 V pin). HIGH = lit, LOW = off.
#define LED_PIN      D7

#define SCREEN_WIDTH 128
#define SCREEN_HEIGHT 32      // 0.91" SSD1306 = 128x32
#define OLED_RESET   -1
#define OLED_ADDR    0x3C

#define I2S_PORT    1
#define PIN_I2S_SCK D8
#define PIN_I2S_WS  D9
#define PIN_I2S_SD  D6

#define SERVICE_UUID      "6E400001-B5A3-F393-E0A9-E50E24DCCA9E"
#define CHARACTERISTIC_RX "6E400002-B5A3-F393-E0A9-E50E24DCCA9E"
#define CHARACTERISTIC_TX "6E400003-B5A3-F393-E0A9-E50E24DCCA9E"

// ============================================================
// Audio constants
// ============================================================

static const uint32_t SAMPLE_RATE    = 16000;

// Manual recording (button → phone): 5 s clips so the app has more audio to work with.
static const uint32_t RECORD_SECONDS = 5;
static const uint32_t TOTAL_SAMPLES  = SAMPLE_RATE * RECORD_SECONDS; // 80 000
static const size_t   BYTES_PER_SAMPLE = 2;
static const size_t   TOTAL_BYTES    = TOTAL_SAMPLES * BYTES_PER_SAMPLE; // 160 000

// Background detection: 2 s clips — MUST match train.py CLIP_SECONDS so the MFCC
// mean/std statistics the model was trained on line up with what we feed it here.
static const uint32_t DETECT_SECONDS = 2;
static const uint32_t DETECT_SAMPLES = SAMPLE_RATE * DETECT_SECONDS; // 32 000

// Shared buffer sized for the longest use (streaming). Detection only fills the first 32 000.
static int16_t audioBuffer[TOTAL_SAMPLES]; // 160 KB

// ============================================================
// MFCC constants
// ============================================================

static const int N_FFT      = 512;
static const int HOP_LENGTH = 256;
static const int N_MFCC     = 13;
static const int N_MEL      = 26;
static const int FFT_HALF   = N_FFT / 2 + 1; // 257

static float melFilterbank[N_MEL][FFT_HALF];

// ============================================================
// TFLite
// ============================================================

// Arena reduced from 32 KB to 16 KB to free DRAM for the 160 KB audioBuffer.
// Model is tiny (MLP 26->64->32->16->3), working set ~5 KB, so 16 KB is safe.
// If AllocateTensors fails ("ML Error" on OLED), bump this back up.
static const int TENSOR_ARENA_SIZE = 16 * 1024;
static uint8_t   tensorArena[TENSOR_ARENA_SIZE] __attribute__((aligned(16)));
static tflite::MicroInterpreter* interpreter = nullptr;
static TfLiteTensor* modelInput  = nullptr;
static TfLiteTensor* modelOutput = nullptr;

static const char* LABELS[] = {"baby_crying", "background", "fire_alarm"};
static const float DETECTION_THRESHOLD = 0.7f;

// ============================================================
// Global state
// ============================================================

static Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, OLED_RESET);

static NimBLEServer*         pServer  = nullptr;
static NimBLECharacteristic* pTxChar  = nullptr;
static NimBLECharacteristic* pRxChar  = nullptr;

static volatile bool     deviceConnected = false;
static portMUX_TYPE      rxMux           = portMUX_INITIALIZER_UNLOCKED;
static char              rxBuffer[128]   = {};
static volatile bool     rxReady         = false;

static unsigned long     lastKeepAlive   = 0;
static const unsigned long KEEPALIVE_INTERVAL = 30000;

static unsigned long     lastButtonPress = 0;
static volatile bool     manualRecording = false;

static bool i2sRunning = false;

// ============================================================
// NimBLE callbacks
// ============================================================

class ServerCallbacks : public NimBLEServerCallbacks {
  void onConnect(NimBLEServer*) override {
    deviceConnected = true;
    lastKeepAlive   = millis();
    Serial.println("BLE connected");
  }
  void onDisconnect(NimBLEServer*) override {
    deviceConnected = false;
    Serial.println("BLE disconnected");
    NimBLEDevice::startAdvertising();
  }
};

class RxCallbacks : public NimBLECharacteristicCallbacks {
  void onWrite(NimBLECharacteristic* pChar) override {
    portENTER_CRITICAL(&rxMux);
    strncpy(rxBuffer, pChar->getValue().c_str(), sizeof(rxBuffer) - 1);
    rxBuffer[sizeof(rxBuffer) - 1] = '\0';
    rxReady = true;
    portEXIT_CRITICAL(&rxMux);
  }
};

// ============================================================
// Helpers
// ============================================================

void sendJson(const String& json) {
  if (!deviceConnected) return;
  pTxChar->setValue((const uint8_t*)json.c_str(), json.length());
  pTxChar->notify();
}

// Layout for 128x32 screen:
//   - Two-word text (e.g. "ML Error") → split across 2 lines at textSize=2
//     Line 1 at y=0 (pixels 0..15), line 2 at y=16 (pixels 16..31)
//   - Single-word text → one line at y=8 (vertically centered)
//   - Falls back to textSize=1 if the text is too wide for textSize=2
//     (>10 chars won't fit at size 2 since each char is 12 px wide)
void showText(const String& text) {
  display.clearDisplay();
  display.setTextColor(SSD1306_WHITE);

  int sp = text.indexOf(' ');
  if (sp > 0 && sp < (int)text.length() - 1) {
    display.setTextSize(2);
    display.setCursor(0, 0);
    display.println(text.substring(0, sp));
    display.setCursor(0, 16);
    display.println(text.substring(sp + 1));
  } else if ((int)text.length() <= 10) {
    display.setTextSize(2);
    display.setCursor(0, 8);
    display.println(text);
  } else {
    // Too wide at size 2 — fall back to size 1 so it doesn't clip off-screen
    display.setTextSize(1);
    display.setCursor(0, 12);
    display.println(text);
  }
  display.display();
}

// ---- 12×12 pictograms for event alerts (PROGMEM = stored in flash only) ----
// Each row is 2 bytes wide; only the leftmost 12 bits of each row are used,
// the trailing 4 bits of byte1 are ignored by Adafruit_GFX::drawBitmap.
//
// Flame — narrow pointy top, rounded body:
//   ......#.....
//   .....###....
//   .....###....
//   ....#####...
//   ...#######..
//   ..#########.
//   .###########
//   .###########
//   .###########
//   .###########
//   ..#########.
//   ...#######..
static const uint8_t ICON_FIRE[] PROGMEM = {
  0x02, 0x00, 0x07, 0x00, 0x07, 0x00, 0x0F, 0x80,
  0x1F, 0xC0, 0x3F, 0xE0, 0x7F, 0xF0, 0x7F, 0xF0,
  0x7F, 0xF0, 0x7F, 0xF0, 0x3F, 0xE0, 0x1F, 0xC0
};

// Baby face — round head with two eye gaps and an open crying mouth:
//   ...######...
//   ..########..
//   .##########.
//   .##.####.##.   ← eyes
//   .##.####.##.
//   .##########.
//   .##########.
//   .###....###.   ← open mouth
//   .##########.
//   .##########.
//   ..########..
//   ...######...
static const uint8_t ICON_BABY[] PROGMEM = {
  0x1F, 0x80, 0x3F, 0xC0, 0x7F, 0xE0, 0x6F, 0x60,
  0x6F, 0x60, 0x7F, 0xE0, 0x7F, 0xE0, 0x70, 0xE0,
  0x7F, 0xE0, 0x7F, 0xE0, 0x3F, 0xC0, 0x1F, 0x80
};

// 24×24 crying baby face + falling tear drop — compact, unmistakable.
// 72 bytes in flash. Face occupies cols 0-15 (16 wide), teardrop sits
// on the right at cols 17-21 so it reads as a separate falling tear,
// not part of the face.
//
//   .....######.............  0   ← head top
//   ...##########...........  1
//   ..############..........  2
//   .##############.........  3
//   .##############.........  4
//   ################........  5
//   ################........  6
//   ###..######..###........  7   ← closed eyes (2px slits)
//   ################........  8
//   ################...#....  9   ← tear: 1-pixel tip
//   ################..###...  10  ← tear widens
//   ################..###...  11
//   ################.#####..  12  ← tear widest (5px)
//   #####......#####.#####..  13  ← frown mouth opens + tear widest
//   ####........####..###...  14  ← mouth widest + tear narrowing
//   #####......#####........  15  ← mouth closes
//   ################........  16
//   .##############.........  17
//   ..############..........  18
//   ...##########...........  19
//   .....######.............  20
//   ........................  21
//   ........................  22
//   ........................  23
static const uint8_t ICON_BABY_LARGE[] PROGMEM = {
  0x07, 0xE0, 0x00,
  0x1F, 0xF8, 0x00,
  0x3F, 0xFC, 0x00,
  0x7F, 0xFE, 0x00,
  0x7F, 0xFE, 0x00,
  0xFF, 0xFF, 0x00,
  0xFF, 0xFF, 0x00,
  0xE7, 0xE7, 0x00,   // row 7: closed-eye gaps at cols 3-4 and 11-12
  0xFF, 0xFF, 0x00,
  0xFF, 0xFF, 0x10,   // row 9: tear tip at col 19
  0xFF, 0xFF, 0x38,   // row 10: tear at cols 18-20
  0xFF, 0xFF, 0x38,
  0xFF, 0xFF, 0x7C,   // row 12: tear widest at cols 17-21
  0xF8, 0x1F, 0x7C,   // row 13: mouth gap cols 5-10 + tear widest
  0xF0, 0x0F, 0x38,   // row 14: mouth widest cols 4-11 + tear narrowing
  0xF8, 0x1F, 0x00,   // row 15: mouth gap cols 5-10
  0xFF, 0xFF, 0x00,
  0x7F, 0xFE, 0x00,
  0x3F, 0xFC, 0x00,
  0x1F, 0xF8, 0x00,
  0x07, 0xE0, 0x00,
  0x00, 0x00, 0x00,
  0x00, 0x00, 0x00,
  0x00, 0x00, 0x00
};

// 24×24 flame — asymmetric classic flame with a 1-pixel pointy tip that
// curls slightly as it widens, then a full round body. Unmistakable fire
// silhouette. 72 bytes in flash.
//
//   ..............#.........  0   ← single-pixel tip
//   .............##.........  1
//   ............###.........  2
//   ...........###..........  3   ← curl (tip shifts left 1 pixel)
//   ..........####..........  4
//   .........#####..........  5
//   ........#######.........  6
//   .......#########........  7
//   .......##########.......  8
//   ......############......  9
//   .....##############.....  10
//   ....################....  11
//   ...##################...  12
//   ..####################..  13
//   ..####################..  14
//   .######################.  15
//   .######################.  16  ← widest body
//   .######################.  17
//   ..####################..  18
//   ..####################..  19
//   ...##################...  20
//   ....################....  21
//   ......############......  22
//   ........########........  23  ← rounded base
static const uint8_t ICON_FIRE_LARGE[] PROGMEM = {
  0x00, 0x02, 0x00,
  0x00, 0x06, 0x00,
  0x00, 0x0E, 0x00,
  0x00, 0x1C, 0x00,
  0x00, 0x3C, 0x00,
  0x00, 0x7C, 0x00,
  0x00, 0xFE, 0x00,
  0x01, 0xFF, 0x00,
  0x01, 0xFF, 0x80,
  0x03, 0xFF, 0xC0,
  0x07, 0xFF, 0xE0,
  0x0F, 0xFF, 0xF0,
  0x1F, 0xFF, 0xF8,
  0x3F, 0xFF, 0xFC,
  0x3F, 0xFF, 0xFC,
  0x7F, 0xFF, 0xFE,
  0x7F, 0xFF, 0xFE,
  0x7F, 0xFF, 0xFE,
  0x3F, 0xFF, 0xFC,
  0x3F, 0xFF, 0xFC,
  0x1F, 0xFF, 0xF8,
  0x0F, 0xFF, 0xF0,
  0x03, 0xFF, 0xC0,
  0x00, 0xFF, 0x00
};

// Layout for 128x32 screen:
//   - Icon on the left, vertically centered: y = (32 - h) / 2
//   - Label on the right at textSize=2. If the label contains '-', split
//     across two lines (y=0 top, y=16 bottom) so names like "fire-alarm"
//     and "baby-crying" fit the 128-px width instead of overflowing.
//   - Text x-offset = w + 6 (24-wide icon → text at x=30, leaving 98 px
//     which fits "crying" 72 px and "alarm" 60 px at textSize=2).
void showWithIcon(const uint8_t* icon, int w, int h, const String& label) {
  display.clearDisplay();
  int iconY = (SCREEN_HEIGHT - h) / 2;
  if (iconY < 0) iconY = 0;
  display.drawBitmap(0, iconY, icon, w, h, SSD1306_WHITE);
  display.setTextColor(SSD1306_WHITE);
  display.setTextSize(2);

  int textX = w + 6;
  int dash = label.indexOf('-');
  if (dash > 0 && dash < (int)label.length() - 1) {
    display.setCursor(textX, 0);
    display.print(label.substring(0, dash));
    display.setCursor(textX, 16);
    display.print(label.substring(dash + 1));
  } else {
    display.setCursor(textX, 8);
    display.print(label);
  }
  display.display();
}

// ============================================================
// LED on D7 — non-blocking blink pattern player
// ============================================================
//
// Patterns are arrays of {duration_ms, on/off} steps terminated by {0,0}.
// ledTick() must be called regularly (loop + inside any long blocking
// section) so the LED cannot get stuck ON when a pattern's "on" step ends.
//
// Three distinct blinks:
//   BABY  — 2 slow pulses  (less urgent)
//   FIRE  — 4 fast flashes (urgent, unmistakable)
//   LABEL — 1 long on-pulse that stays lit for the full 3 s the label is on screen

struct LedStep { uint16_t ms; uint8_t on; };

// Both alert patterns fill 3000 ms so the LED stays active for the full 3 s
// that the matching icon + label are shown on the OLED.
//   BABY  — 4 slow pulses  (less urgent):   (500+250)*4 = 3000 ms
//   FIRE  — 9 fast flashes (urgent):        (200+150)*8 + 200 = 3000 ms
static const LedStep PATTERN_BABY[]  = {
  {500, 1}, {250, 0}, {500, 1}, {250, 0},
  {500, 1}, {250, 0}, {500, 1}, {250, 0},
  {0, 0}
};
static const LedStep PATTERN_FIRE[]  = {
  {200, 1}, {150, 0}, {200, 1}, {150, 0},
  {200, 1}, {150, 0}, {200, 1}, {150, 0},
  {200, 1}, {150, 0}, {200, 1}, {150, 0},
  {200, 1}, {150, 0}, {200, 1}, {150, 0},
  {200, 1}, {0, 0}
};
static const LedStep PATTERN_LABEL[] = {
  {3000, 1}, {0, 0}
};

static const LedStep* ledPattern    = nullptr;
static size_t         ledIndex      = 0;
static unsigned long  ledStepUntil  = 0;

void ledOff() {
  digitalWrite(LED_PIN, LOW);
  ledPattern = nullptr;
}

void ledTrigger(const LedStep* pattern) {
  // Restart cleanly — preempts any running pattern
  ledPattern   = pattern;
  ledIndex     = 0;
  ledStepUntil = millis() + pattern[0].ms;
  digitalWrite(LED_PIN, pattern[0].on ? HIGH : LOW);
}

void ledTick() {
  if (!ledPattern) return;
  if ((long)(millis() - ledStepUntil) < 0) return;

  ledIndex++;
  if (ledPattern[ledIndex].ms == 0) { ledOff(); return; }
  ledStepUntil = millis() + ledPattern[ledIndex].ms;
  digitalWrite(LED_PIN, ledPattern[ledIndex].on ? HIGH : LOW);
}

// Drop-in replacement for delay() that keeps the LED pattern alive.
void delayWithLed(unsigned long ms) {
  unsigned long end = millis() + ms;
  while ((long)(millis() - end) < 0) {
    ledTick();
    delay(5);
  }
}

// ============================================================
// I2S init
// ============================================================

bool initI2S() {
  if (i2sRunning) return true;

  i2s_config_t cfg = {
    .mode              = (i2s_mode_t)(I2S_MODE_MASTER | I2S_MODE_RX),
    .sample_rate       = SAMPLE_RATE,
    .bits_per_sample   = I2S_BITS_PER_SAMPLE_32BIT,
    .channel_format    = I2S_CHANNEL_FMT_ONLY_LEFT,
    .communication_format = I2S_COMM_FORMAT_STAND_I2S,
    .intr_alloc_flags  = 0,
    .dma_buf_count     = 4,
    .dma_buf_len       = 512,
    .use_apll          = false,
    .tx_desc_auto_clear = false,
    .fixed_mclk        = 0
  };

  i2s_pin_config_t pins = {
    .bck_io_num   = PIN_I2S_SCK,
    .ws_io_num    = PIN_I2S_WS,
    .data_out_num = -1,
    .data_in_num  = PIN_I2S_SD
  };

  if (i2s_driver_install((i2s_port_t)I2S_PORT, &cfg, 0, NULL) != ESP_OK) {
    Serial.println("I2S install failed");
    return false;
  }
  if (i2s_set_pin((i2s_port_t)I2S_PORT, &pins) != ESP_OK) {
    Serial.println("I2S set pin failed");
    i2s_driver_uninstall((i2s_port_t)I2S_PORT);
    return false;
  }
  i2s_zero_dma_buffer((i2s_port_t)I2S_PORT);
  i2sRunning = true;
  return true;
}

// ============================================================
// Record RECORD_SECONDS into audioBuffer — deadline = duration + 2 s
// ============================================================

bool recordAudio(size_t samples = TOTAL_SAMPLES) {
  // INMP441 outputs 24-bit audio left-justified in a 32-bit I2S slot.
  // We read 32-bit from DMA then shift right by 14 to produce int16_t.
  static int32_t tmp[512];
  size_t bytesRead = 0, totalRead = 0;
  const unsigned long deadline = millis() + (samples / SAMPLE_RATE + 2) * 1000UL;

  while (totalRead < samples) {
    ledTick();
    if (millis() > deadline) {
      Serial.println("recordAudio: timeout");
      return false;
    }
    size_t want = min<size_t>(512, samples - totalRead);
    esp_err_t ret = i2s_read((i2s_port_t)I2S_PORT,
                             tmp, want * sizeof(int32_t),
                             &bytesRead, pdMS_TO_TICKS(500));
    if (ret != ESP_OK) {
      Serial.println("I2S read error");
      return false;
    }
    // bytesRead == 0 means DMA buffer not ready yet — just retry
    size_t got = bytesRead / sizeof(int32_t);
    for (size_t i = 0; i < got; i++)
      audioBuffer[totalRead + i] = (int16_t)(tmp[i] >> 14);
    totalRead += got;
  }
  return true;
}

// ============================================================
// Mel filterbank
// ============================================================

static float hzToMel(float hz) { return 2595.0f * log10f(1.0f + hz / 700.0f); }
static float melToHz(float mel) { return 700.0f * (powf(10.0f, mel / 2595.0f) - 1.0f); }

void initMelFilterbank() {
  float melLow  = hzToMel(0.0f);
  float melHigh = hzToMel(SAMPLE_RATE / 2.0f);

  float melPts[N_MEL + 2], hzPts[N_MEL + 2];
  int   binPts[N_MEL + 2];

  for (int i = 0; i < N_MEL + 2; i++) {
    melPts[i] = melLow + (melHigh - melLow) * i / (N_MEL + 1);
    hzPts[i]  = melToHz(melPts[i]);
    binPts[i] = (int)floorf((N_FFT + 1) * hzPts[i] / SAMPLE_RATE);
  }

  memset(melFilterbank, 0, sizeof(melFilterbank));
  for (int m = 0; m < N_MEL; m++) {
    for (int k = binPts[m]; k < binPts[m+1] && k < FFT_HALF; k++)
      if (binPts[m+1] != binPts[m])
        melFilterbank[m][k] = (float)(k - binPts[m]) / (binPts[m+1] - binPts[m]);
    for (int k = binPts[m+1]; k < binPts[m+2] && k < FFT_HALF; k++)
      if (binPts[m+2] != binPts[m+1])
        melFilterbank[m][k] = (float)(binPts[m+2] - k) / (binPts[m+2] - binPts[m+1]);
  }
}

// ============================================================
// MFCC extraction
// ============================================================

void extractMFCCFeatures(const int16_t* samples, size_t numSamples, float* features) {
  int numFrames = (numSamples - N_FFT) / HOP_LENGTH + 1;
  if (numFrames <= 0) { memset(features, 0, FEATURE_DIM * sizeof(float)); return; }

  static double vReal[N_FFT], vImag[N_FFT];
  static float  hannWindow[N_FFT], powerSpec[FFT_HALF];
  static bool   hannReady = false;
  if (!hannReady) {
    for (int i = 0; i < N_FFT; i++)
      hannWindow[i] = 0.5f * (1.0f - cosf(2.0f * M_PI * i / N_FFT));
    hannReady = true;
  }

  ArduinoFFT<double> FFT(vReal, vImag, N_FFT, SAMPLE_RATE);
  float mfccSum[N_MFCC] = {}, mfccSqSum[N_MFCC] = {};
  float melEnergies[N_MEL], mfcc[N_MFCC];

  for (int frame = 0; frame < numFrames; frame++) {
    int offset = frame * HOP_LENGTH;
    for (int i = 0; i < N_FFT; i++) {
      vReal[i] = (double)(samples[offset + i] / 32768.0f) * hannWindow[i];
      vImag[i] = 0.0;
    }
    FFT.compute(FFT_FORWARD);

    for (int k = 0; k < FFT_HALF; k++)
      powerSpec[k] = (float)(vReal[k]*vReal[k] + vImag[k]*vImag[k]);

    for (int m = 0; m < N_MEL; m++) {
      float s = 0.0f;
      for (int k = 0; k < FFT_HALF; k++) s += melFilterbank[m][k] * powerSpec[k];
      melEnergies[m] = 10.0f * log10f(fmaxf(s, 1e-10f));
    }

    for (int c = 0; c < N_MFCC; c++) {
      float val = 0.0f;
      for (int m = 0; m < N_MEL; m++)
        val += melEnergies[m] * cosf(M_PI * c * (m + 0.5f) / N_MEL);
      mfcc[c] = (c == 0) ? val / sqrtf((float)N_MEL) : val * sqrtf(2.0f / (float)N_MEL);
      mfccSum[c]   += mfcc[c];
      mfccSqSum[c] += mfcc[c] * mfcc[c];
    }
  }

  for (int c = 0; c < N_MFCC; c++) {
    float mean = mfccSum[c] / numFrames;
    float var  = (mfccSqSum[c] / numFrames) - (mean * mean);
    features[c]          = mean;
    features[c + N_MFCC] = sqrtf(fmaxf(var, 0.0f));
  }
}

// ============================================================
// TFLite init
// ============================================================

bool initTFLite() {
  const tflite::Model* model = tflite::GetModel(audio_model_data);
  if (model->version() != TFLITE_SCHEMA_VERSION) {
    Serial.println("TFLite version mismatch");
    return false;
  }

  static tflite::MicroMutableOpResolver<6> resolver;
  resolver.AddFullyConnected();
  resolver.AddSoftmax();
  resolver.AddRelu();
  resolver.AddMul();
  resolver.AddAdd();
  resolver.AddReshape();

  static tflite::MicroErrorReporter errorReporter;
  static tflite::MicroInterpreter staticInterpreter(
      model, resolver, tensorArena, TENSOR_ARENA_SIZE, &errorReporter);
  interpreter = &staticInterpreter;

  if (interpreter->AllocateTensors() != kTfLiteOk) {
    Serial.println("AllocateTensors failed");
    return false;
  }
  modelInput  = interpreter->input(0);
  modelOutput = interpreter->output(0);
  Serial.printf("TFLite ready. Input=%d Output=%d\n",
                modelInput->dims->data[1], modelOutput->dims->data[1]);
  return true;
}

// ============================================================
// Run inference on audioBuffer — returns class index or -1
// ============================================================

int runInference(size_t samples, float& confidence) {
  float features[FEATURE_DIM];
  extractMFCCFeatures(audioBuffer, samples, features);

  for (int i = 0; i < FEATURE_DIM; i++)
    features[i] = (features[i] - NORM_MEAN[i]) / NORM_STD[i];

  for (int i = 0; i < FEATURE_DIM; i++) {
    if (isnan(features[i]) || isinf(features[i])) {
      Serial.printf("Bad feature at %d\n", i);
      confidence = 0; return -1;
    }
  }

  for (int i = 0; i < FEATURE_DIM; i++)
    modelInput->data.f[i] = features[i];

  if (interpreter->Invoke() != kTfLiteOk) {
    Serial.println("Invoke failed");
    confidence = 0; return -1;
  }

  int   best = 0;
  float bestScore = modelOutput->data.f[0];
  for (int i = 1; i < NUM_CLASSES; i++) {
    if (modelOutput->data.f[i] > bestScore) {
      bestScore = modelOutput->data.f[i]; best = i;
    }
  }
  confidence = bestScore;

  for (int i = 0; i < NUM_CLASSES; i++)
    Serial.printf("%s=%.3f ", LABELS[i], modelOutput->data.f[i]);
  Serial.println();

  return best;
}

// ============================================================
// Background detection cycle (runs automatically in loop)
// Requires 2 consecutive detections before alerting.
// ============================================================

static int consecutiveClass = -1;
static int consecutiveCount =  0;
static const int CONFIRM_NEEDED = 2;

void runDetectionCycle() {
  if (manualRecording) return;

  unsigned long start = millis();
  if (!recordAudio(DETECT_SAMPLES)) { consecutiveClass = -1; consecutiveCount = 0; return; }
  // Allow DETECT_SECONDS for capture + 3 s for MFCC/inference headroom
  if (millis() - start > (DETECT_SECONDS + 3) * 1000UL) {
    Serial.println("Cycle timeout");
    consecutiveClass = -1; consecutiveCount = 0; return;
  }

  float confidence;
  int detected = runInference(DETECT_SAMPLES, confidence);
  Serial.printf("Cycle %lu ms\n", millis() - start);

  if (detected < 0) { consecutiveClass = -1; consecutiveCount = 0; return; }

  if (detected != 1 && confidence >= DETECTION_THRESHOLD) {
    if (detected == consecutiveClass) consecutiveCount++;
    else { consecutiveClass = detected; consecutiveCount = 1; }

    if (consecutiveCount >= CONFIRM_NEEDED) {
      Serial.printf("ALERT: %s (%.2f)\n", LABELS[detected], confidence);
      if (detected == 2) {
        showWithIcon(ICON_FIRE_LARGE, 24, 24, "fire-alarm");
        ledTrigger(PATTERN_FIRE);
        sendJson("{\"type\":\"fire_alarm\"}");
        Serial.println("Fire alarm sent to Flutter");
      } else if (detected == 0) {
        showWithIcon(ICON_BABY_LARGE, 24, 24, "baby-crying");
        ledTrigger(PATTERN_BABY);
        String alertMsg = "{\"type\":\"baby_crying\",\"confidence\":";
        alertMsg += String(confidence, 2);
        alertMsg += "}";
        sendJson(alertMsg);
        Serial.println("Baby crying sent to Flutter");
      }
      // Hold the icon + label on the OLED for 3 s while the LED pattern
      // (also 3 s long) plays out. delayWithLed keeps ledTick running so
      // the blink pattern advances normally during the wait.
      delayWithLed(3000);
      showText("Listening...");
      consecutiveCount = 0;
    } else {
      Serial.printf("Candidate %s (%d/%d)\n", LABELS[detected], consecutiveCount, CONFIRM_NEEDED);
      showText("Listening...");
    }
  } else {
    consecutiveClass = -1; consecutiveCount = 0;
    showText("Listening...");
  }
}

// ============================================================
// Send audioBuffer to Flutter as base64 JSON chunks.
// Always sends audio_end + done so Flutter never gets stuck.
// ============================================================

void sendAudioAsJsonChunks() {
  Serial.println("Sending audio...");
  sendJson("{\"type\":\"record_start\"}");

  const size_t CHUNK_BYTES = 144;
  static String msg;
  msg.reserve(256);

  size_t seq = 0, offset = 0;
  // 5 s audio -> ~1112 chunks at ~25 ms each = ~28 s.  45 s gives headroom.
  const unsigned long deadline = millis() + 45000;

  while (offset < TOTAL_BYTES) {
    ledTick();
    if (!deviceConnected) { Serial.println("BLE lost mid-transfer"); break; }
    if (millis() > deadline) { Serial.println("Transfer timeout"); break; }

    size_t len = min(CHUNK_BYTES, TOTAL_BYTES - offset);
    String b64 = base64::encode((uint8_t*)audioBuffer + offset, len);
    if (b64.length() == 0) { Serial.println("Base64 failed"); break; }

    msg  = "{\"type\":\"audio_chunk\",\"seq\":";
    msg += seq;
    msg += ",\"data\":\"";
    msg += b64;
    msg += "\"}";
    sendJson(msg);

    seq++; offset += len;
    delay(20);
  }

  delay(100); // let BLE stack flush last chunk
  msg  = "{\"type\":\"audio_end\",\"chunks\":";
  msg += seq;
  msg += "}";
  sendJson(msg);
  Serial.printf("Chunks sent: %u\n", seq);

  delay(50);
  sendJson("{\"type\":\"done\"}");
  Serial.println("Done sent");
}

// ============================================================
// Record + send to Flutter, then wait for label response.
// "know" = no detection. Anything else = label to show on OLED.
// ============================================================

void doRecordAndSend() {
  // Reset background detection state so a partial candidate count from the
  // previous cycle does not cause a spurious alert after we return.
  consecutiveClass = -1;
  consecutiveCount =  0;

  showText("Recording");
  if (!recordAudio()) { showText("Listening..."); return; }

  showText("Sending...");
  sendAudioAsJsonChunks();

  showText("Waiting...");
  Serial.println("Waiting for label...");

  const unsigned long LABEL_TIMEOUT = 15000;
  unsigned long waitStart = millis();
  bool labelShown = false;

  while (deviceConnected) {
    if (millis() - waitStart >= LABEL_TIMEOUT) {
      Serial.println("Label timeout");
      break;
    }
    if (millis() - lastKeepAlive >= KEEPALIVE_INTERVAL) {
      sendJson("{\"type\":\"ping\"}");
      lastKeepAlive = millis();
    }
    if (rxReady) {
      portENTER_CRITICAL(&rxMux);
      String resp = rxBuffer;
      rxReady = false;
      portEXIT_CRITICAL(&rxMux);

      Serial.printf("Flutter: %s\n", resp.c_str());
      if (resp != "know") {
        showText(resp); // show label on OLED
        ledTrigger(PATTERN_LABEL);
        labelShown = true;
      }
      break;
    }
    ledTick();
    delay(10);
  }

  if (labelShown) delayWithLed(3000); // keep label visible for 3 s
  showText("Listening...");
}

// ============================================================
// SETUP
// ============================================================

void setup() {
  Serial.begin(115200);
  delay(500);

  WiFi.mode(WIFI_OFF);
  pinMode(BUTTON_PIN, INPUT_PULLUP);

  // Indicator LED: drive LOW before anything else so it can't flash on boot.
  pinMode(LED_PIN, OUTPUT);
  digitalWrite(LED_PIN, LOW);

  Wire.begin(5, 6);
  if (!display.begin(SSD1306_SWITCHCAPVCC, OLED_ADDR))
    Serial.println("OLED init failed");
  else
    showText("Starting...");

  initMelFilterbank();
  Serial.println("Mel filterbank ready");

  if (!initTFLite()) {
    showText("ML Error");
    while (1) delay(1000);
  }

  NimBLEDevice::init("PulseHear");
  NimBLEDevice::setPower(ESP_PWR_LVL_P6);

  pServer = NimBLEDevice::createServer();
  pServer->setCallbacks(new ServerCallbacks());

  NimBLEService* pService = pServer->createService(SERVICE_UUID);

  pTxChar = pService->createCharacteristic(CHARACTERISTIC_TX, NIMBLE_PROPERTY::NOTIFY);
  pRxChar = pService->createCharacteristic(CHARACTERISTIC_RX,
              NIMBLE_PROPERTY::WRITE | NIMBLE_PROPERTY::WRITE_NR);
  pRxChar->setCallbacks(new RxCallbacks());

  pService->start();
  NimBLEDevice::getAdvertising()->addServiceUUID(SERVICE_UUID);
  NimBLEDevice::getAdvertising()->start();
  Serial.println("BLE advertising as PulseHear");

  if (!initI2S()) {
    showText("Mic Error");
    while (1) delay(1000);
  }

  showText("Listening...");
  Serial.println("Ready");
}

// ============================================================
// LOOP
// ============================================================

void loop() {
  ledTick();

  // BLE keep-alive ping
  if (deviceConnected && millis() - lastKeepAlive >= KEEPALIVE_INTERVAL) {
    sendJson("{\"type\":\"ping\"}");
    lastKeepAlive = millis();
  }

  // ---- Physical button ----
  if (digitalRead(BUTTON_PIN) == LOW) {
    unsigned long now = millis();
    if (now - lastButtonPress >= BUTTON_DEBOUNCE_MS) {
      lastButtonPress = now;
      manualRecording = true;

      // Wait for physical release — max 300 ms so a held button still works,
      // but a quick click proceeds immediately after the finger lifts.
      unsigned long rel = millis() + 300;
      while (digitalRead(BUTTON_PIN) == LOW && millis() < rel) delay(5);

      if (!deviceConnected) {
        // No phone paired — the button is useless without it. Tell the user.
        Serial.println("Button pressed but BLE not connected");
        showText("No BLE");
        delayWithLed(2000); // keeps any in-flight LED pattern on schedule
        showText("Listening...");
      } else {
        // BLE connected — notify Flutter then record + send immediately.
        // Flutter does NOT auto-reply with start_record on button_press;
        // it only listens on audioReadyStream, so we skip the handshake.
        sendJson("{\"type\":\"button_press\"}");
        Serial.println("Button: recording and sending to Flutter");
        delay(200); // brief pause so Flutter can process the button_press event
        doRecordAndSend();
      }

      manualRecording = false;
      return;
    }
  }

  // ---- BLE command from Flutter ----
  if (rxReady) {
    portENTER_CRITICAL(&rxMux);
    String msg = rxBuffer;
    rxReady = false;
    portEXIT_CRITICAL(&rxMux);

    Serial.printf("RX: %s\n", msg.c_str());

    if (msg.indexOf("start_record") >= 0) {
      doRecordAndSend();
      return;
    }
    if (msg != "know") {
      showText(msg); // label pushed directly from Flutter
      ledTrigger(PATTERN_LABEL);
      delayWithLed(3000);
      showText("Listening...");
    }
  }

  // ---- Automatic background detection ----
  runDetectionCycle();
}
