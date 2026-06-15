import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

enum BleConnectionState { idle, searching, connecting, connected, disconnected }

class BleWristbandService {
  // ── Singleton ─────────────────────────────────────────────────────────────
  static final BleWristbandService _instance = BleWristbandService._internal();
  factory BleWristbandService() => _instance;
  BleWristbandService._internal();

  // ── UUIDs ─────────────────────────────────────────────────────────────────
  static const String deviceName = 'PulseHear';
  static final Guid serviceUuid =
      Guid('6E400001-B5A3-F393-E0A9-E50E24DCCA9E');
  static final Guid rxUuid = Guid('6E400002-B5A3-F393-E0A9-E50E24DCCA9E');
  static final Guid txUuid = Guid('6E400003-B5A3-F393-E0A9-E50E24DCCA9E');

  // ── State ─────────────────────────────────────────────────────────────────
  BluetoothDevice? device;
  BluetoothCharacteristic? txChar; // notify  (ESP → Flutter)
  BluetoothCharacteristic? rxChar; // write   (Flutter → ESP)

  bool isConnected = false;
  bool isReceivingAudio = false;

  // Label buffering: XIAO ignores RX writes while streaming audio.
  // We buffer the label from classifyWav and flush it only after 'done' arrives.
  bool _waitingForDone = false;
  String? _pendingLabel;

  BleConnectionState _currentState = BleConnectionState.idle;
  BleConnectionState get state => _currentState;

  final Map<int, Uint8List> chunks = {};
  int expectedChunks = 0;
  int totalBytes = 0;

  // ── State stream (للشاشة) ─────────────────────────────────────────────────
  final _stateController =
      StreamController<BleConnectionState>.broadcast();
  Stream<BleConnectionState> get stateStream => _stateController.stream;

  // ── Notify stream (للشاشة) ────────────────────────────────────────────────
  final _notifyController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get notifyStream => _notifyController.stream;

  // ── Fire alarm stream ─────────────────────────────────────────────────────
  final _fireAlarmController = StreamController<void>.broadcast();
  Stream<void> get fireAlarmStream => _fireAlarmController.stream;

  // ── Alert stream — {"type":"alert","label":"...","confidence":...} ─────────
  final _alertController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get alertStream => _alertController.stream;

  // ── Button press stream — physical button on XIAO was pressed ────────────
  final _buttonPressController = StreamController<void>.broadcast();
  Stream<void> get buttonPressStream => _buttonPressController.stream;

  // ── Audio ready stream (WAV bytes assembled from BLE chunks) ─────────────
  final _audioReadyController = StreamController<Uint8List>.broadcast();
  Stream<Uint8List> get audioReadyStream => _audioReadyController.stream;

  // ── Chunk progress stream (emits received chunk count during transfer) ────
  final _chunkProgressController = StreamController<int>.broadcast();
  Stream<int> get chunkProgressStream => _chunkProgressController.stream;

  // ── Background service channel ────────────────────────────────────────────
  // Starts/stops BleBackgroundService (Android foreground service) so the
  // Dart isolate stays alive when the app is backgrounded. Without this,
  // Android pauses the isolate and all BLE notify callbacks are dropped.
  static const _bgChannel =
      MethodChannel('com.example.pulse_hear/ble_background');

  static void _startBgService() =>
      _bgChannel.invokeMethod<void>('start').catchError((_) {});
  static void _stopBgService() =>
      _bgChannel.invokeMethod<void>('stop').catchError((_) {});

  // ── Private ───────────────────────────────────────────────────────────────
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothConnectionState>? _connSub;
  StreamSubscription<List<int>>? _notifySub;
  final List<int> _jsonBuffer = [];

  // ── scanAndConnect ────────────────────────────────────────────────────────
  Future<void> scanAndConnect() async {
    if (isConnected) return;

    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();
    final ok = statuses.values.every((s) => s.isGranted || s.isLimited);
    if (!ok) return;

    _emit(BleConnectionState.searching);
    await FlutterBluePlus.stopScan();
    await _scanSub?.cancel();

    _scanSub = FlutterBluePlus.scanResults.listen((results) async {
      for (final r in results) {
        final name = r.device.platformName;
        if (name == deviceName || name.startsWith(deviceName)) {
          await FlutterBluePlus.stopScan();
          await _connect(r.device);
          return;
        }
      }
    });

    FlutterBluePlus.cancelWhenScanComplete(_scanSub!);
    await FlutterBluePlus.startScan(
      withServices: [serviceUuid],
      timeout: const Duration(seconds: 10),
    );
    await FlutterBluePlus.isScanning.where((s) => s == false).first;

    if (!isConnected) _emit(BleConnectionState.disconnected);
  }

  Future<void> _connect(BluetoothDevice d) async {
    // Guard against being called a second time while a connection attempt is
    // already in progress (the scanResults stream fires again for every new
    // scan result, re-emitting previously found devices on each update).
    if (isConnected || _currentState == BleConnectionState.connecting) return;
    _emit(BleConnectionState.connecting);
    try {
      await d.connect(timeout: const Duration(seconds: 15));
      await d.requestMtu(256); // spec requires 256 — chunks can be ~234 bytes

      rxChar = null;
      txChar = null;
      final services = await d.discoverServices();
      for (final s in services) {
        if (s.uuid == serviceUuid) {
          for (final c in s.characteristics) {
            if (c.uuid == rxUuid) rxChar = c;
            if (c.uuid == txUuid) txChar = c;
          }
        }
      }

      if (rxChar == null || txChar == null) {
        await d.disconnect();
        _emit(BleConnectionState.disconnected);
        return;
      }

      await _connSub?.cancel();
      _connSub = d.connectionState.listen((cs) {
        if (cs == BluetoothConnectionState.disconnected) {
          _notifySub?.cancel();
          _notifySub = null;
          device = null;
          rxChar = null;
          txChar = null;
          isConnected = false;
          _stopBgService(); // release foreground service on unexpected disconnect
          _emit(BleConnectionState.disconnected);
        }
      });

      device = d;
      isConnected = true;
      _emit(BleConnectionState.connected);

      // Keep the Dart isolate alive while connected so BLE notify callbacks
      // continue to fire when the app is in the background.
      _startBgService();

      // تفعيل الـ notifications
      await _notifySub?.cancel();
      _notifySub = null;
      await txChar!.setNotifyValue(true);
      _notifySub = txChar!.onValueReceived.listen(_onRawPacket);
    } catch (_) {
      device = null;
      rxChar = null;
      txChar = null;
      isConnected = false;
      _emit(BleConnectionState.disconnected);
    }
  }

  // ── sendStartRecord ───────────────────────────────────────────────────────
  Future<void> sendStartRecord() async {
    if (rxChar == null) return;
    // Clear any stale/corrupted data from a previous failed session
    _jsonBuffer.clear();
    chunks.clear();
    expectedChunks = 0;
    totalBytes = 0;
    isReceivingAudio = false;
    _waitingForDone = false;
    _pendingLabel = null;
    // The spec says Flutter writes plain UTF-8 strings, not JSON.
    await rxChar!.write(utf8.encode('start_record'), withoutResponse: false);
  }

  // ── sendKnow — إشعار XIAO بأن النتيجة وصلت ───────────────────────────────
  Future<void> sendKnow() async {
    if (rxChar == null) return;
    await rxChar!.write(utf8.encode('know'), withoutResponse: false);
  }

  // ── sendDetected — يرسل الكلمة أو الصوت المكتشف إلى XIAO ────────────────
  Future<void> sendDetected(String label) async {
    if (rxChar == null) {
      debugPrint('⚠️ sendDetected("$label"): rxChar is null — skipped');
      return;
    }
    if (_waitingForDone) {
      // XIAO ignores RX writes while streaming — buffer and flush on 'done'.
      _pendingLabel = label;
      debugPrint('⏳ sendDetected("$label"): buffered (waiting for done)');
      return;
    }
    try {
      await rxChar!.write(utf8.encode(label), withoutResponse: false);
      debugPrint('✅ sendDetected("$label"): written to XIAO');
    } catch (e) {
      debugPrint('❌ sendDetected("$label") BLE write failed: $e');
    }
  }

  // ── onNotifyData — يُجمع الـ JSON المجزأ ويعالجه ─────────────────────────
  void _onRawPacket(List<int> data) {
    if (data.isEmpty) return;
    debugPrint('📡 BLE packet: ${data.length} bytes | buffer: ${_jsonBuffer.length + data.length}');
    _jsonBuffer.addAll(data);

    final raw = utf8.decode(_jsonBuffer, allowMalformed: true);
    int depth = 0;
    int start = -1;

    for (int i = 0; i < raw.length; i++) {
      if (raw[i] == '{') {
        if (depth == 0) start = i;
        depth++;
      } else if (raw[i] == '}') {
        depth--;
        if (depth == 0 && start >= 0) {
          final jsonStr = raw.substring(start, i + 1);
          try {
            final msg = jsonDecode(jsonStr) as Map<String, dynamic>;
            _handleJson(msg);
            if (!_notifyController.isClosed) _notifyController.add(msg);
          } catch (e) {
            debugPrint('❌ JSON parse error: $e');
          }
          _jsonBuffer.clear();
          final rest = raw.substring(i + 1).trim();
          if (rest.isNotEmpty) _jsonBuffer.addAll(utf8.encode(rest));
          start = -1;
        }
      }
    }
  }

  void _handleJson(Map<String, dynamic> msg) {
    final type = msg['type'] as String?;
    debugPrint('📨 handleJson: type=$type');

    if (type == 'fire_alarm') {
      if (!_fireAlarmController.isClosed) _fireAlarmController.add(null);
    }

    // baby_crying is detected on-device by the XIAO's local TFLite model and
    // sent as {"type":"alert","label":"baby_crying","confidence":X}.
    // We normalise it to the same alertStream used by other sound alerts.
    if (type == 'baby_crying') {
      final alert = {'type': 'alert', 'label': 'Baby crying', 'confidence': msg['confidence'] ?? 1.0};
      if (!_alertController.isClosed) _alertController.add(alert);
    }

    if (type == 'alert') {
      if (!_alertController.isClosed) _alertController.add(msg);
    }

    // 'done' signals that the XIAO finished transmitting audio chunks.
    // In the normal path audio_end already triggered assembly.
    // In the error path (I2S/BLE failure), XIAO sends 'done' WITHOUT audio_end —
    // reset receiving state so the next session starts clean.
    if (type == 'done') {
      debugPrint('📦 XIAO transfer complete (isReceivingAudio=$isReceivingAudio)');
      if (isReceivingAudio) {
        // Error path: audio_end never arrived — clean up stale state.
        isReceivingAudio = false;
        chunks.clear();
        expectedChunks = 0;
        totalBytes = 0;
        debugPrint('⚠️ done without audio_end — state reset');
      }
      // Flush any label that arrived before 'done' (classifyWav returned very fast).
      _waitingForDone = false;
      if (_pendingLabel != null) {
        final label = _pendingLabel!;
        _pendingLabel = null;
        rxChar?.write(utf8.encode(label), withoutResponse: false)
            .catchError((_) {});
      }
    }

    if (type == 'button_press') {
      if (!_buttonPressController.isClosed) _buttonPressController.add(null);
    }

    if (type == 'record_start') {
      // Reset everything — this is the true start of a new recording session
      // regardless of whether it was triggered by start_record or the physical
      // button. Clearing _jsonBuffer here matches what sendStartRecord() does
      // so stale/partial JSON from the previous session can never corrupt the
      // new one.
      _jsonBuffer.clear();
      chunks.clear();
      totalBytes = 0;
      expectedChunks = 0;
      isReceivingAudio = true;
      _waitingForDone = false;
      _pendingLabel = null;
      if (!_chunkProgressController.isClosed) _chunkProgressController.add(0);
    }

    if (type == 'audio_chunk') {
      final seq = msg['seq'] as int;
      final data = base64Decode(msg['data'] as String);
      chunks[seq] = data;
      if (seq % 50 == 0) {
        debugPrint('🔢 chunk seq=$seq | received=${chunks.length}');
        if (!_chunkProgressController.isClosed) _chunkProgressController.add(chunks.length);
      }}
    if (type == 'audio_end') {
      expectedChunks = msg['chunks'] as int;
      final received = chunks.length;
      if (!_chunkProgressController.isClosed) _chunkProgressController.add(received);
      final missing = expectedChunks - received;
      debugPrint(
          'audio_end: expected=$expectedChunks received=$received missing=$missing');
      isReceivingAudio = false;
      _waitingForDone = true;
      _pendingLabel = null;
      if (expectedChunks > 0 && missing > expectedChunks ~/ 5) {
        debugPrint('⚠️ audio_end: too many missing chunks ($missing/$expectedChunks) — discarding');
        chunks.clear();
        _waitingForDone = false;
        if (!_notifyController.isClosed) {
          _notifyController.add({
            'type': 'audio_failed',
            'reason': 'chunks_missing',
            'missing': missing,
            'expected': expectedChunks,
          });
        } return; }
      final chunkSizes = chunks.values.map((c) => c.length).toList();
      final typicalSize = chunkSizes.isNotEmpty
          ? (chunkSizes.reduce((a, b) => a + b) ~/ chunkSizes.length)
          : 144; 
      final builder = BytesBuilder();
      for (int seq = 0; seq < expectedChunks; seq++) {
        if (chunks.containsKey(seq)) {
          builder.add(chunks[seq]!);
        } else {
          debugPrint('   filling missing chunk seq=$seq with silence');
          builder.add(Uint8List(typicalSize));
        }
      }
      final pcm = builder.toBytes();
      totalBytes = pcm.length;
      if (!_audioReadyController.isClosed) {
        _audioReadyController.add(_buildWav(Uint8List.fromList(pcm)));
      } }
    if (type == 'analysis') {
      if (!_notifyController.isClosed) _notifyController.add(msg);}}
  Uint8List _buildWav(Uint8List pcm, {int sampleRate = 16000}) {
    const int channels     = 1;
    const int bitsPerSample = 16;
    final int byteRate     = sampleRate * channels * bitsPerSample ~/ 8;
    const int blockAlign   = channels * bitsPerSample ~/ 8;
    final bytes = ByteData(44 + pcm.length);

    void ascii(int offset, String v) {
      for (int i = 0; i < v.length; i++) { bytes.setUint8(offset + i, v.codeUnitAt(i)); }}
    ascii(0,  'RIFF');
    bytes.setUint32(4,  36 + pcm.length, Endian.little);
    ascii(8,  'WAVE');
    ascii(12, 'fmt ');
    bytes.setUint32(16, 16,           Endian.little);
    bytes.setUint16(20, 1,            Endian.little); 
    bytes.setUint16(22, channels,     Endian.little);
    bytes.setUint32(24, sampleRate,   Endian.little);
    bytes.setUint32(28, byteRate,     Endian.little);
    bytes.setUint16(32, blockAlign,   Endian.little);
    bytes.setUint16(34, bitsPerSample,Endian.little);
    ascii(36, 'data');
    bytes.setUint32(40, pcm.length,   Endian.little);
    for (int i = 0; i < pcm.length; i++) { bytes.setUint8(44 + i, pcm[i]); }
    return bytes.buffer.asUint8List();
  }

  // ── disconnect ────────────────────────────────────────────────────────────
  Future<void> disconnect() async {
    await _notifySub?.cancel();
    _notifySub = null;
    await _connSub?.cancel();
    _connSub = null;
    await _scanSub?.cancel();
    _scanSub = null;
    await FlutterBluePlus.stopScan();
    await device?.disconnect();
    device = null;
    rxChar = null;
    txChar = null;
    isConnected = false;
    isReceivingAudio = false;
    _waitingForDone = false;
    _pendingLabel = null;
    _stopBgService();
    chunks.clear();
    totalBytes = 0;
    expectedChunks = 0;
    _jsonBuffer.clear();
    _emit(BleConnectionState.idle);
  }

  void closeStreams() {
    if (!_stateController.isClosed) _stateController.close();
    if (!_notifyController.isClosed) _notifyController.close();
    if (!_fireAlarmController.isClosed) _fireAlarmController.close();
    if (!_alertController.isClosed) _alertController.close();
    if (!_audioReadyController.isClosed) _audioReadyController.close();
    if (!_buttonPressController.isClosed) _buttonPressController.close();
    if (!_chunkProgressController.isClosed) _chunkProgressController.close();
  }

  void _emit(BleConnectionState s) {
    _currentState = s;
    if (!_stateController.isClosed) _stateController.add(s);
  }
}
