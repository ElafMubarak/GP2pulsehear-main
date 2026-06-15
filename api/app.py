import sys
import io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
sys.stderr = io.TextIOWrapper(sys.stderr.buffer, encoding='utf-8')

from flask import Flask, request, jsonify
from flask_cors import CORS
import tensorflow as tf
import numpy as np
import csv
import os
import re
import time
import tempfile
import logging
import threading
import librosa
from scipy.io import wavfile
import firebase_admin
from firebase_admin import credentials, firestore, auth as fb_auth
from faster_whisper import WhisperModel
import requests as http_requests
from dotenv import load_dotenv

load_dotenv(os.path.join(os.path.dirname(__file__), "..", ".env"))

# ==============================
# Firebase Init بداية الفايربيس
# ==============================
def init_firebase():
    if not firebase_admin._apps:
        service_account_path = os.path.join(os.path.dirname(__file__), "serviceAccountKey.json")
        if not os.path.exists(service_account_path):
            raise FileNotFoundError("❌ serviceAccountKey.json not found")
        cred = credentials.Certificate(service_account_path)
        firebase_admin.initialize_app(cred)
        print("✅ Firebase initialized")

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = Flask(__name__)
CORS(app)

init_firebase()
db = firestore.client()

# ==============================
# Firestore Cache (30-second TTL)
# ==============================
_cache: dict = {}
_CACHE_TTL = 30  # seconds

def _cache_get(key):
    entry = _cache.get(key)
    if entry and (time.time() - entry['ts']) < _CACHE_TTL:
        return entry['data']
    return None

def _cache_set(key, data):
    _cache[key] = {'data': data, 'ts': time.time()}

# ==============================
# Paths & Model يجيب الموديل والملف اللي فيه اسماء الأصوات
# ==============================
BASE_DIR  = os.path.dirname(os.path.abspath(__file__))
MODEL_PATH = os.path.join(BASE_DIR, "models", "yamnet.tflite")
CSV_PATH   = os.path.join(BASE_DIR, "models", "yamnet_class_map.csv")

try:
    if not os.path.exists(MODEL_PATH):
        raise FileNotFoundError(f"Model not found at {MODEL_PATH}")
    if not os.path.exists(CSV_PATH):
        raise FileNotFoundError(f"CSV not found at {CSV_PATH}")

    logger.info("Loading YAMNet model...")
    interpreter = tf.lite.Interpreter(model_path=MODEL_PATH)
    interpreter.allocate_tensors()
    input_details  = interpreter.get_input_details()
    output_details = interpreter.get_output_details()

    class_map = {}
    with open(CSV_PATH, encoding="utf-8") as f:
        for row in csv.DictReader(f):
            class_map[int(row['index'])] = row['display_name']

    logger.info(f"YAMNet loaded — {len(class_map)} classes, input shape {input_details[0]['shape']}")
except Exception as e:
    logger.error(f"Error loading YAMNet: {e}")
    raise

# Lock so concurrent Flask threads never call interpreter.invoke() simultaneously.
# TFLite Micro is NOT thread-safe — concurrent invoke() calls corrupt tensor memory.
_tflite_lock = threading.Lock()

# ==============================
# Whisper (offline STT)
# ==============================
logger.info("Loading Whisper model...")
_whisper = WhisperModel("small", device="cpu", compute_type="int8")
logger.info("Whisper ready")

# Lock so concurrent Flask threads never call _whisper.transcribe() simultaneously.
# faster-whisper is NOT thread-safe — concurrent calls share internal beam-search
# state and can deadlock or produce garbled output.
_whisper_lock = threading.Lock()

# ==============================
# Groq (Text Simplification)
# ==============================
_GROQ_API_KEY = os.getenv("GROQ_API_KEY", "")
if not _GROQ_API_KEY:
    logger.warning("GROQ_API_KEY is not set in .env — text simplification will fail")

def simplify_with_groq(text: str) -> str:
    prompt = (
        "Simplify the following text to make it shorter and easier to understand. "
        "Keep the same language — if the input is Arabic, reply in Arabic; "
        "if English, reply in English. "
        "Return ONLY the simplified text, no explanation, no extra words.\n\n"
        f"Text: {text}"
    )
    resp = http_requests.post(
        "https://api.groq.com/openai/v1/chat/completions",
        headers={
            "Authorization": f"Bearer {_GROQ_API_KEY}",
            "Content-Type": "application/json",
        },
        json={
            "model": "llama-3.3-70b-versatile",
            "messages": [{"role": "user", "content": prompt}],
            "temperature": 0.3,
        },
        timeout=30,
    )
    if resp.status_code != 200:
        raise RuntimeError(f"Groq API error {resp.status_code}: {resp.text}")
    data = resp.json()
    simplified = data["choices"][0]["message"]["content"].strip()
    if not simplified:
        raise ValueError("Groq returned empty output")
    return simplified

# ==============================
# Classes to always ignore — fire/emergency handled by BLE wristband directly
# ==============================
BLOCKED_CLASSES = {
    "crying, sobbing",
    "baby cry, infant cry",
    "alarm",
    "alarm clock",
    "siren",
    "civil defense siren",
    "smoke detector, smoke alarm",
    "fire alarm",
    "police car (siren)",
    "ambulance (siren)",
    "fire engine, fire truck (siren)",
    "car alarm",
    "explosion",
    "burst, pop",
    "firecracker",
}

# ==============================
# YAMNet class → Firebase sound title
# ==============================
YAMNET_TO_SOUND: dict[str, str] = {
    # ── 🗣️ Human ─────────────────────────────────────────────────────────
    "Cough":                         "Cough",
    "Applause":                      "Applause",
    "Laughter":                      "Laughter",
    "Giggle":                        "Laughter",
    "Chuckling, kookaburra":         "Laughter",

    # ── 🚗 Vehicles ──────────────────────────────────────────────────────
    "Vehicle horn, car horn, honking": "Car horn",
    "Toot":                          "Car horn",
    "Helicopter":                    "Helicopter",
    "Bicycle bell":                  "Bicycle bell",

    # ── 🌿 Nature ─────────────────────────────────────────────────────────
    "Waves, surf":                   "Ocean/waves",
    "Ocean":                         "Ocean/waves",
    "Waterfall":                     "Stream",
    "Stream":                        "Stream",
    "Gurgling":                      "Stream",
    "Faucet":                        "Water tap",
    "Sink (filling or washing)":     "Water tap",
    "Bathtub (filling or washing)":  "Water tap",

    # ── 🐾 Animals ────────────────────────────────────────────────────────
    "Dog":                           "Dog",
    "Bark":                          "Dog",
    "Yip":                           "Dog",
    "Bow-wow":                       "Dog",
    "Howl":                          "Dog",
    "Growling":                      "Dog",
    "Whimper (dog)":                 "Dog",
    "Canidae, dogs, wolves":         "Dog",
    "Cat":                           "Cat",
    "Meow":                          "Cat",
    "Purr":                          "Cat",
    "Hiss":                          "Cat",
    "Caterwaul":                     "Cat",
    "Horse":                         "Horse",
    "Neigh, whinny":                 "Horse",
    "Clip-clop":                     "Horse",
    "Duck":                          "Duck",
    "Quack":                         "Duck",

    # ── 🏠 Home / Indoor ──────────────────────────────────────────────────
    "Doorbell":                      "Doorbell",
    "Ding-dong":                     "Doorbell",
    "Bell":                          "Doorbell",
    "Chime":                         "Doorbell",
    "Knock":                         "Knock",
    "Tap":                           "Knock",
    "Pound":                         "Knock",
    "Telephone bell ringing":        "Phone ringing",
    "Telephone":                     "Phone ringing",
    "Ringtone":                      "Phone ringing",
    "Jingle bell":                   "Phone ringing",
    "Breaking":                      "Glass breaking",
    "Glass":                         "Glass breaking",
    "Shatter":                       "Glass breaking",
    "Crack":                         "Glass breaking",

    # ── ⚙️ Machines ───────────────────────────────────────────────────────
    "Microwave oven":                "Bleep",
    "Reversing beeps":               "Bleep",
    "Train whistle":                 "Bleep",
    "Beep, bleep":                   "Bleep",

    # ── 🔧 Machines (continued) ───────────────────────────────────────────
    "Drill":                         "Drill",

    # ── ⚠️ Dangerous ──────────────────────────────────────────────────────
    "Fire":                          "Fire",
    "Burning":                       "Fire",
}

# Build lowercase lookup once at startup
_YAMNET_LOWER: dict[str, str] = {k.lower(): v for k, v in YAMNET_TO_SOUND.items()}

def _yamnet_to_canonical(detected: str) -> str | None:
    det = detected.lower().strip()
    if det in BLOCKED_CLASSES:
        return None
    return _YAMNET_LOWER.get(det)

def _yamnet_matches_sound_title(detected: str, title: str) -> bool:
    canonical = _yamnet_to_canonical(detected)
    if canonical is None:
        return False
    return canonical.lower() == title.lower().strip()

# ==============================
# Audio Preprocessing تجهيز عينة الصوت
# ==============================
def preprocess_audio(wav_data: np.ndarray, sample_rate: int) -> np.ndarray:
    """Normalize, mono-ify, resample to 16 kHz."""
    if wav_data.dtype.kind == 'i':
        audio = wav_data / np.iinfo(wav_data.dtype).max
    else:
        audio = wav_data.copy()
    audio = audio.astype(np.float32)

    if audio.ndim > 1:
        audio = audio.mean(axis=1)

    if sample_rate != 16000:
        audio = librosa.resample(y=audio, orig_sr=sample_rate, target_sr=16000)

    return audio

# ==============================
# YAMNet — Sliding Window Classification
# ==============================
def classify_audio(audio: np.ndarray) -> dict:
    try:
        window_size = input_details[0]['shape'][0]

        if len(audio) < window_size:
            repeats = (window_size // len(audio)) + 1
            audio = np.tile(audio, repeats)[:window_size]
            windows = [audio]
        else:
            hop = window_size // 2
            windows = [audio[s:s + window_size]
                       for s in range(0, len(audio) - window_size + 1, hop)]
            if not windows:
                windows = [audio[:window_size]]

        all_preds = []
        for w in windows:
            with _tflite_lock:
                interpreter.set_tensor(input_details[0]['index'], w.astype(np.float32))
                interpreter.invoke()
                all_preds.append(interpreter.get_tensor(output_details[0]['index'])[0].copy())

        # Use max across windows instead of mean.
        # YAMNet windows are 0.975 s each. For 5-second audio there are ~9 windows.
        # A dog barking for 1 second only fires in 1-2 windows → mean confidence
        # drops to ~0.1 (below threshold) even though the sound is clearly present.
        # np.max picks the strongest window, so a genuine sound anywhere in the
        # clip registers at full confidence regardless of clip length.
        scores = np.max(np.array(all_preds), axis=0)

        top_idx  = int(np.argmax(scores))
        top5_idx = np.argsort(scores)[-5:][::-1]
        top5 = [{"class": class_map[i], "confidence": float(scores[i])} for i in top5_idx]

        return {
            "success": True,
            "top_prediction": {"class": class_map[top_idx], "confidence": float(scores[top_idx])},
            "top_5_predictions": top5,
        }
    except Exception as e:
        logger.error(f"YAMNet error: {e}")
        return {"error": str(e)}

# ==============================
# Arabic Text Normalization
# ==============================
def normalize_arabic(text: str) -> str:
    text = re.sub(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]', '', text)
    text = re.sub(r'[أإآ]', 'ا', text)
    text = re.sub(r'ة', 'ه', text)
    text = re.sub(r'ى', 'ا', text)
    text = re.sub(r'ـ', '', text)
    return text.strip()

def _collapse_spaces(text: str) -> str:
    return re.sub(r'\s+', '', text)

def keyword_in_text(keyword: str, text: str, language: str) -> bool:
    if language == 'Arabic':
        kw  = _collapse_spaces(normalize_arabic(keyword))
        txt = _collapse_spaces(normalize_arabic(text))
        return kw in txt
    else:
        kw  = _collapse_spaces(keyword.lower().strip())
        txt = _collapse_spaces(text.lower())
        return kw in txt

# ==============================
# Firebase helpers (with cache)
# ==============================
LANGUAGE_CODE = {'Arabic': 'ar-AR', 'English': 'en-US'}

_FIRESTORE_TIMEOUT = 10  # seconds — fail fast rather than block forever

def get_active_keywords(user_id: str) -> list[dict]:
    key = f"kw:{user_id}"
    cached = _cache_get(key)
    if cached is not None:
        return cached

    result = []
    try:
        docs = list(db.collection('users').document(user_id)
                      .collection('keywords').stream(timeout=_FIRESTORE_TIMEOUT))
        for doc in docs:
            d = doc.to_dict()
            if d.get('isActive') and d.get('word'):
                result.append({
                    'word':     d['word'],
                    'language': d.get('language', 'Arabic'),
                    'label':    d.get('label', ''),
                })
        _cache_set(key, result)
    except Exception as e:
        logger.error(f"Keywords fetch error: {e}")
    return result

def get_active_sounds(user_id: str) -> list[dict]:
    key = f"snd:{user_id}"
    cached = _cache_get(key)
    if cached is not None:
        return cached

    result = []
    try:
        docs = list((db.collection('users').document(user_id)
                       .collection('sounds')
                       .where('isActive', '==', True)
                       .stream(timeout=_FIRESTORE_TIMEOUT)))
        result = [doc.to_dict() for doc in docs]
        _cache_set(key, result)
    except Exception as e:
        logger.error(f"Sounds fetch error: {e}")
    return result

# ==============================
# Speech Recognition
# ==============================
def transcribe_for_language(audio_file_path: str, lang_code: str, keywords: list[str] = []) -> str | None:
    whisper_lang = lang_code.split('-')[0]
    initial_prompt = " ".join(keywords) if keywords else None
    try:
        with _whisper_lock:
            segments, _ = _whisper.transcribe(
                audio_file_path,
                language=whisper_lang,
                beam_size=3,
                temperature=0,
                initial_prompt=initial_prompt,
                condition_on_previous_text=False,
                vad_filter=True,
                vad_parameters=dict(min_silence_duration_ms=500, speech_pad_ms=100),
                without_timestamps=True,
            )
            # Consume the generator inside the lock — segments is lazy and
            # iterating it after releasing the lock re-enters Whisper internals.
            text = " ".join(seg.text for seg in segments).strip()
        if text:
            logger.info(f"Whisper [{whisper_lang}]: {text}")
            return text
        return None
    except Exception as e:
        logger.warning(f"Whisper [{whisper_lang}] error: {e}")
        return None

# ==============================
# Speech keywords: detect language → transcribe → match
# ==============================
SPEECH_CLASSES = {
    'speech', 'human voice', 'conversation', 'talking',
    'whispering', 'speech noise',
    'narration', 'monologue', 'babbling',
    'shout', 'bellow', 'whoop', 'yell', 'scream',
}
SPEECH_CONFIDENCE_THRESHOLD = 0.45
def is_speech_in_top5(top5: list[dict]) -> tuple[bool, float]:
    """Check top-5 YAMNet predictions for speech — catches speech+noise clips."""
    for pred in top5:
        cls  = pred['class'].lower()
        conf = pred['confidence']
        if any(s in cls for s in SPEECH_CLASSES) and conf >= SPEECH_CONFIDENCE_THRESHOLD:
            return True, conf
    return False, 0.0
SOUND_CONFIDENCE_THRESHOLD = 0.35 

def is_speech(detected_class: str, confidence: float) -> bool:
    return (any(s in detected_class.lower() for s in SPEECH_CLASSES)
            and confidence >= SPEECH_CONFIDENCE_THRESHOLD)


def handle_speech(user_id: str, audio_path: str, detected: str, conf: float) -> dict:
    """Keyword detection pipeline for human-speech audio."""
    keywords = get_active_keywords(user_id)
    if not keywords:
        return {
            "type": "human_speech",
            "detected_sound": detected,
            "confidence": conf,
            "is_alert_needed": False,
            "alert_message": "Human speech detected but no keywords are active",
            "target_page": "keywords",
            "matched_keywords": [],
        }
    by_lang: dict[str, list[str]] = {}
    for kw in keywords:
        lang = kw['language']
        by_lang.setdefault(lang, []).append(kw['word'])

    matched_keywords: list[str] = []
    matched_keyword_labels: list[str] = []
    transcriptions: dict[str, str] = {}
    word_to_label: dict[str, str] = {kw['word']: kw.get('label', '') for kw in keywords}
    logger.info(f"Keywords to check: {by_lang}")
    for lang, words in by_lang.items():
        if matched_keywords:break
        lang_code = LANGUAGE_CODE.get(lang, 'ar-AR')
        text = transcribe_for_language(audio_path, lang_code, keywords=words)
        logger.info(f"Transcribed [{lang}]: '{text}'")
        if text is None:
            logger.warning(f"No transcription for lang={lang}")
            continue
        transcriptions[lang] = text
        for word in words:
            match = keyword_in_text(word, text, lang)
            logger.info(f"  Checking keyword '{word}' in '{text}' → {match}")
            if match and word not in matched_keywords:
                matched_keywords.append(word)
                lbl = word_to_label.get(word, '').strip()
                matched_keyword_labels.append(lbl if lbl else word) 
                return {
        "type": "human_speech",
        "detected_sound": detected,
        "confidence": conf,
        "is_alert_needed": bool(matched_keywords),
        "alert_message": (f"Keyword detected: {', '.join(matched_keywords)}"
                          if matched_keywords
                          else "Human speech detected but no keywords matched"),
        "target_page": "keywords",
        "matched_keywords": matched_keywords,
        "matched_keyword_labels": matched_keyword_labels,
        "transcriptions": transcriptions,
    }

# Dangerous categories demand higher confidence to avoid false alarms.
DANGEROUS_SOUNDS = {'Fire'}
DANGEROUS_CONFIDENCE_THRESHOLD = 0.60

def handle_sound(user_id: str, top3: list[dict]) -> dict:
    """Sound-library matching using top-3 YAMNet predictions."""
    active_sounds = get_active_sounds(user_id)
    active_titles = [s.get('title', '') for s in active_sounds]
    logger.info(f"Active sounds for user: {active_titles}")

    for pred in top3:
        detected = pred['class']
        conf     = pred['confidence']

        if conf < SOUND_CONFIDENCE_THRESHOLD:
            logger.info(f"  '{detected}' conf={conf:.2f} < threshold {SOUND_CONFIDENCE_THRESHOLD} — skipping remaining")
            break

        canonical = _yamnet_to_canonical(detected)
        if canonical is None:
            logger.info(f"  '{detected}' conf={conf:.2f} — not in YAMNET_TO_SOUND map, skipping")
            continue

        # Extra safety for dangerous alerts: require very high confidence
        if canonical in DANGEROUS_SOUNDS and conf < DANGEROUS_CONFIDENCE_THRESHOLD:
            logger.info(f"  '{detected}' → '{canonical}' conf={conf:.2f} < dangerous-threshold {DANGEROUS_CONFIDENCE_THRESHOLD} — skipping")
            continue

        logger.info(f"  '{detected}' → canonical='{canonical}' conf={conf:.2f} — checking active sounds")
        for sound in active_sounds:
            if sound.get('title', '').lower() == canonical.lower():
                logger.info(f"  ✅ Sound match: '{detected}' → '{canonical}' (conf={conf:.2f})")
                return {
                    "type": "natural_sound",
                    "detected_sound": detected,
                    "confidence": conf,
                    "is_alert_needed": True,
                    "alert_message": f"Sound detected: {sound['title']}",
                    "target_page": "sound_library",
                    "matched_sound": sound,
                }
        logger.info(f"  '{canonical}' not found in active sounds list")

    top1 = top3[0]
    logger.info(f"No active sound matched. Top prediction: '{top1['class']}' conf={top1['confidence']:.2f}")
    return {
        "type": "natural_sound",
        "detected_sound": top1['class'],
        "confidence": top1['confidence'],
        "is_alert_needed": False,
        "alert_message": "Sound detected but not in active sounds list",
        "target_page": "sound_library",
        "matched_sound": None,
    }

# ==============================
# Main Endpoint
# ==============================
@app.route('/integrated-classify', methods=['POST'])
def integrated_classify():
    if 'audio' not in request.files:
        return jsonify({"error": "No audio file provided"}), 400

    audio_file = request.files['audio']
    if not audio_file.filename:
        return jsonify({"error": "No file selected"}), 400

    user_id = request.form.get('user_id', '').strip()
    if not user_id:
        return jsonify({"error": "User ID required"}), 400

    tmp_path = None
    try:
        with tempfile.NamedTemporaryFile(delete=False, suffix='.wav') as tf_:
            audio_file.save(tf_.name)
            tmp_path = tf_.name

        # ── 1. YAMNet classification ───────────────────────────────────────
        sample_rate, wav_data = wavfile.read(tmp_path)
        audio = preprocess_audio(wav_data, sample_rate)
        result = classify_audio(audio)

        if not result.get("success"):
            return jsonify({"error": result.get("error", "Classification failed")}), 500

        top5     = result['top_5_predictions']
        top3     = top5[:3]
        detected = result['top_prediction']['class']
        conf     = result['top_prediction']['confidence']

        logger.info(f"YAMNet top-3: {[(p['class'], round(p['confidence'],2)) for p in top3]}")

        # ── 2. Route to speech or sound handler ───────────────────────────
        # Rule: if the TOP prediction maps to a known sound in YAMNET_TO_SOUND,
        # always treat it as a sound — even if weaker speech predictions appear
        # lower in the top-5.  This prevents laughter/cough/applause from
        # accidentally triggering the keyword pipeline.
        top1_is_known_sound = _yamnet_to_canonical(detected) is not None

        if top1_is_known_sound:
            logger.info(f"Top-1 '{detected}' is a known sound — routing to sound handler")
            response = handle_sound(user_id, top3)
        else:
            speech_detected, _ = is_speech_in_top5(top5)
            if speech_detected:
                speech_class = detected
                speech_conf  = conf
                for pred in top5:
                    if is_speech(pred['class'], pred['confidence']):
                        speech_class = pred['class']
                        speech_conf  = pred['confidence']
                        break
                response = handle_speech(user_id, tmp_path, speech_class, speech_conf)
            else:
                response = handle_sound(user_id, top3)

        return jsonify(response)

    except Exception as e:
        logger.error(f"classify error: {e}", exc_info=True)
        return jsonify({"error": str(e)}), 500
    finally:
        if tmp_path and os.path.exists(tmp_path):
            os.unlink(tmp_path)

# ==============================
# Pure Speech-to-Text Endpoint
# ==============================
@app.route('/transcribe', methods=['POST'])
def transcribe_only():
    if 'audio' not in request.files:
        return jsonify({"error": "No audio file provided", "success": False}), 400

    audio_file = request.files['audio']
    language_field = request.form.get('language', '').strip() or None
    if language_field:
        language_field = language_field.split('-')[0].lower()

    tmp_path = None
    try:
        with tempfile.NamedTemporaryFile(delete=False, suffix='.wav') as tf_:
            audio_file.save(tf_.name)
            tmp_path = tf_.name

        with _whisper_lock:
            segments, info = _whisper.transcribe(
                tmp_path,
                language=language_field,
                beam_size=5,
                temperature=0,
                condition_on_previous_text=False,
                vad_filter=True,
                vad_parameters=dict(min_silence_duration_ms=300, speech_pad_ms=100),
                without_timestamps=True,
            )
            text = " ".join(seg.text for seg in segments).strip()
            detected_lang = getattr(info, 'language', language_field or 'unknown')

        logger.info(f"[/transcribe] lang={detected_lang} text='{text}'")
        return jsonify({"text": text, "language": detected_lang, "success": True})

    except Exception as e:
        logger.error(f"[/transcribe] error: {e}", exc_info=True)
        return jsonify({"error": str(e), "success": False}), 500
    finally:
        if tmp_path and os.path.exists(tmp_path):
            os.unlink(tmp_path)


# ==============================
# Text Simplification Endpoint
# ==============================
@app.route('/simplify', methods=['POST'])
def simplify_text():
    data = request.get_json(silent=True) or {}
    text = (data.get('text') or '').strip()
    if not text:
        return jsonify({"error": "No text provided", "success": False}), 400

    try:
        simplified = simplify_with_groq(text)
        return jsonify({"simplified": simplified, "original": text, "success": True})
    except Exception as e:
        logger.error(f"[/simplify] error: {e}", exc_info=True)
        return jsonify({"error": str(e), "success": False}), 500


# ==============================
# Summarize for Deaf Users Endpoint
# ==============================
def summarize_for_deaf(text: str) -> str:
    prompt = (
        "You are helping a deaf person understand spoken text.\n"
        "Rewrite the following text so it is very easy to understand:\n"
        "- Use very short, simple sentences\n"
        "- Use basic everyday words only\n"
        "- Keep only the most important information\n"
        "- Add a relevant emoji at the start of each sentence to help with visual understanding\n"
        "- Keep the same language as the input (Arabic → Arabic, English → English)\n"
        "- Return ONLY the rewritten text, nothing else\n\n"
        f"Text: {text}"
    )
    resp = http_requests.post(
        "https://api.groq.com/openai/v1/chat/completions",
        headers={
            "Authorization": f"Bearer {_GROQ_API_KEY}",
            "Content-Type": "application/json",
        },
        json={
            "model": "llama-3.3-70b-versatile",
            "messages": [{"role": "user", "content": prompt}],
            "temperature": 0.3,
        },
        timeout=30,
    )
    if resp.status_code != 200:
        raise RuntimeError(f"Groq API error {resp.status_code}: {resp.text}")
    data = resp.json()
    result = data["choices"][0]["message"]["content"].strip()
    if not result:
        raise ValueError("Groq returned empty output")
    return result


@app.route('/summarize', methods=['POST'])
def summarize_text():
    data = request.get_json(silent=True) or {}
    text = (data.get('text') or '').strip()
    if not text:
        return jsonify({"error": "No text provided", "success": False}), 400

    try:
        summarized = summarize_for_deaf(text)
        return jsonify({"summarized": summarized, "original": text, "success": True})
    except Exception as e:
        logger.error(f"[/summarize] error: {e}", exc_info=True)
        return jsonify({"error": str(e), "success": False}), 500


# ==============================
# Admin Password Reset (called after OTP verification on the client) مناسبة للتيست
# ==============================
@app.route('/admin-reset-password', methods=['POST'])
def admin_reset_password():
    data = request.get_json(silent=True) or {}
    email = (data.get('email') or '').strip().lower()
    new_password = data.get('new_password') or ''

    if not email or '@' not in email:
        return jsonify({"error": "Valid email required", "success": False}), 400
    if len(new_password) < 6:
        return jsonify({"error": "Password must be at least 6 characters", "success": False}), 400

    try:
        user = fb_auth.get_user_by_email(email)
        fb_auth.update_user(user.uid, password=new_password)
        logger.info(f"[/admin-reset-password] password updated for {email}")
        return jsonify({"success": True})
    except fb_auth.UserNotFoundError:
        return jsonify({"error": "No account found with this email", "success": False}), 404
    except Exception as e:
        logger.error(f"[/admin-reset-password] error: {e}", exc_info=True)
        return jsonify({"error": str(e), "success": False}), 500


# ==============================
# Ping / Health Check
# ==============================
@app.route('/ping', methods=['GET'])
def ping():
    return jsonify({"status": "ok"}), 200


# ==============================
# Run
# ==============================
if __name__ == '__main__':
    # debug=False: the Werkzeug reloader in debug mode can restart the process
    # mid-request, killing a Whisper/YAMNet call and leaving XIAO waiting for
    # a label that never arrives (XIAO times out after 30 s).
    app.run(debug=False, host='172.20.10.3', port=5050, threaded=True)
