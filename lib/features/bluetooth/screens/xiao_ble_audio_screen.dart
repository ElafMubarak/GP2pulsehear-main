import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pulse_hear/features/bluetooth/services/ble_wristband_service.dart';
import 'package:pulse_hear/features/fire_alert/fire_alert_service.dart';
import 'package:pulse_hear/features/select-mode/mode_manager.dart';
import 'package:pulse_hear/main.dart' show yamnetService;

// ── Arabic → English translation ──────────────────────────────────────────────
bool _isArabic(String t) => t.runes.any((r) => r >= 0x0600 && r <= 0x06FF);
const Map<String, String> _kAr2En = {
  'كحة': 'Cough', 'تصفيق جماعي': 'Applause', 'ضحك': 'Laughter',
  'بوق السيارة': 'Car horn', 'مروحية': 'Helicopter', 'جرس الدراجة': 'Bicycle bell',
  'أمواج البحر': 'Ocean waves', 'شلال': 'Stream', 'جريان الماء': 'Stream',
  'صنبور الماء': 'Water tap', 'صنبور': 'Water tap',
  'كلب': 'Dog', 'نباح': 'Dog barking', 'عواء': 'Dog howling', 'هرير': 'Dog growling',
  'قطة': 'Cat', 'مواء': 'Cat meowing', 'خرخرة': 'Cat purring', 'فحيح': 'Cat hissing',
  'حصان': 'Horse', 'صهيل': 'Horse', 'بطة': 'Duck', 'قطقطة': 'Duck',
  'جرس الباب': 'Doorbell', 'طرق الباب': 'Knock', 'رنين الهاتف': 'Phone ringing',
  'كسر الزجاج': 'Glass breaking',
  'ميكروويف': 'Bleep', 'صوت التراجع': 'Bleep', 'صوت تراجع السيارة': 'Bleep',
  'مثقاب': 'Drill',
  'نيران': 'Fire', 'حريق': 'Fire', 'نار': 'Fire',
  'مساعدة': 'Help', 'ساعدني': 'Help me',
  'طوارئ': 'Emergency', 'إسعاف': 'Ambulance', 'شرطة': 'Police',
  'خطر': 'Danger', 'ألم': 'Pain', 'بكاء طفل': 'Baby crying', 'صراخ': 'Screaming',
};
String _toEn(String label) {
  if (!_isArabic(label)) return label;
  final exact = _kAr2En[label.trim()];
  if (exact != null) return exact;
  for (final e in _kAr2En.entries) {
    if (label.contains(e.key)) return e.value;
  }
  return label;
}

class XiaoBleAudioScreen extends StatefulWidget {
  const XiaoBleAudioScreen({super.key});

  @override
  State<XiaoBleAudioScreen> createState() => _XiaoBleAudioScreenState();
}

class _XiaoBleAudioScreenState extends State<XiaoBleAudioScreen> {
  final _ble = BleWristbandService();

  late StreamSubscription<Uint8List> _audioReadySub;
  late StreamSubscription<BleConnectionState> _bleStateSub;
  late StreamSubscription<Map<String, dynamic>> _bleNotifySub;
  Timer? _receiveTimeout;

  bool isReceiving = false;
  bool _isClassifying = false;
  String statusText = '';
  String resultText = 'لا توجد نتيجة بعد';

  @override
  void initState() {
    super.initState();
    _updateStatus();

    // ❶ استقبال WAV bytes من XIAO والتصنيف مباشرةً هنا
    _audioReadySub = _ble.audioReadyStream.listen((wavBytes) async {
      debugPrint('✅ audioReadyStream: ${wavBytes.length} bytes received');
      _receiveTimeout?.cancel();
      if (mounted) setState(() { statusText = 'جاري التحليل...'; _isClassifying = true; });

      try {
        debugPrint('🌐 Sending to server...');
        final result = await yamnetService.classifyWavBytes(wavBytes);
        debugPrint('📥 Server result: $result');

        if (result == null) {
          await _ble.sendDetected('know');
          if (!mounted) return;
          setState(() {
            isReceiving = false;
            _isClassifying = false;
            resultText = 'فشل الاتصال بالسيرفر';
            statusText = _connectedLabel;
          });
          return;
        }

        final String type     = result['type']           as String? ?? '';
        final String detected = result['detected_sound'] as String? ?? '';
        final double confidence = (result['confidence'] as num?)?.toDouble() ?? 0.0;
        final bool isAlertNeeded = ModeManager.shouldAlert(result);

        if (confidence < 0.30 && type != 'human_speech') {
          await _ble.sendDetected('know');
          if (!mounted) return;
          setState(() {
            isReceiving = false;
            _isClassifying = false;
            resultText = 'ثقة منخفضة (${(confidence * 100).toStringAsFixed(0)}%) — تم التجاهل';
            statusText = _connectedLabel;
          });
          return;
        }

        String label;
        bool shouldSendAlert;

        if (type == 'human_speech') {
          final rawWords = result['matched_keywords'];
          final List<String> keywords = rawWords is List
              ? rawWords.map((e) => e.toString()).toList()
              : [];

          final rawLabels = result['matched_keyword_labels'];
          final List<String> keywordLabels = rawLabels is List
              ? rawLabels.map((e) => e.toString()).toList()
              : List<String>.from(keywords);

          final hasKeyword = keywords.isNotEmpty;

          label = hasKeyword
              ? keywordLabels.join(' | ')
              : (detected.isEmpty ? 'unknown' : detected);

          shouldSendAlert = hasKeyword;

          for (final lbl in keywordLabels) {
            final lblLower = lbl.toLowerCase();
            if (lblLower.contains('alarm') ||
                lblLower.contains('fire')  ||
                lblLower.contains('help')  ||
                lblLower.contains('حريق')  ||
                lblLower.contains('مساعدة')) {
              FireAlertService().triggerAlert(lbl);
              break;
            }
          }
        } else if (type == 'ignored' || !isAlertNeeded) {
          label = detected.isEmpty ? 'unknown' : detected;
          shouldSendAlert = false;
        } else {
          final matched = result['matched_sound'] as Map?;
          final canonicalTitle = matched != null
              ? (matched['title'] as String? ?? '').trim()
              : '';
          label = canonicalTitle.isNotEmpty
              ? canonicalTitle
              : (detected.isNotEmpty ? detected : 'detected');
          shouldSendAlert = true;
        }

        await _ble.sendDetected(shouldSendAlert ? _toEn(label) : 'know');

        if (!mounted) return;
        setState(() {
          isReceiving = false;
          _isClassifying = false;
          resultText = shouldSendAlert
              ? 'تنبيه: $label (${(confidence * 100).toStringAsFixed(0)}%)'
              : 'لا يوجد تنبيه ($label)';
          statusText = _connectedLabel;
        });
      } catch (e) {
        debugPrint('❌ audioReady processing error: $e');
        await _ble.sendDetected('know');
        if (!mounted) return;
        setState(() {
          isReceiving = false;
          _isClassifying = false;
          resultText = 'خطأ في المعالجة';
          statusText = _connectedLabel;
        });
      }
    });

    // ❷ Reset spinner when XIAO sends 'done' without audio_end (error path).
    // Do NOT reset while classifyWavBytes is running — that would remove the
    // spinner before the result arrives, making the screen look idle.
    _bleNotifySub = _ble.notifyStream.listen((msg) {
      if (msg['type'] == 'audio_failed' && mounted) {
        _receiveTimeout?.cancel();
        setState(() {
          isReceiving = false;
          _isClassifying = false;
          resultText = 'ضعف الإشارة — حاول مرة ثانية';
          statusText = _connectedLabel;
        });
        return;
      }
      if (msg['type'] == 'done' && mounted && !_isClassifying) {
        setState(() {
          isReceiving = false;
          statusText = _connectedLabel;
        });
      }
    });

    // ❸ متابعة حالة الاتصال
    _bleStateSub = _ble.stateStream.listen((s) {
      if (!mounted) return;
      if (s == BleConnectionState.disconnected) {
        setState(() {
          isReceiving = false;
          _isClassifying = false;
          resultText = 'لا توجد نتيجة بعد';
        });
      }
      _updateStatus();
    });
  }

  @override
  void dispose() {
    _receiveTimeout?.cancel();
    _audioReadySub.cancel();
    _bleStateSub.cancel();
    _bleNotifySub.cancel();
    super.dispose();
  }

  String get _connectedLabel =>
      'متصل بـ ${_ble.device?.platformName ?? "PulseHear"}';

  void _updateStatus() {
    final connected = _ble.state == BleConnectionState.connected;
    setState(() {
      statusText = connected
          ? _connectedLabel
          : 'غير متصل — ارجعي لشاشة الاتصال أولاً';
    });
  }

  Future<void> requestOneSecondClip() async {
    if (_ble.rxChar == null) {
      setState(() => statusText = 'غير متصل — ارجعي لشاشة الاتصال أولاً');
      return;
    }

    setState(() {
      resultText = 'بانتظار الصوت من XIAO...';
      statusText = 'تم إرسال start_record إلى XIAO';
      isReceiving = true;
    });

    // شبكة أمان: لو ما جاء صوت ولا نتيجة خلال 90 ثانية، أعد الضبط
    _receiveTimeout?.cancel();
    _receiveTimeout = Timer(const Duration(seconds: 90), () {
      if (!mounted) return;
      if (isReceiving || _isClassifying) {
        setState(() {
          isReceiving = false;
          _isClassifying = false;
          resultText = 'انتهت المهلة — حاول مرة ثانية';
          statusText = _connectedLabel;
        });
      }
    });

    await _ble.sendStartRecord();
  }

  @override
  Widget build(BuildContext context) {
    final connected = _ble.state == BleConnectionState.connected;

    return Scaffold(
      appBar: AppBar(title: const Text('XIAO BLE Audio')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(statusText, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 16),
            Text(resultText, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed:
                  (connected && !isReceiving) ? requestOneSecondClip : null,
              child: isReceiving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('اطلب مقطع 5 ثانية'),
            ),
            const SizedBox(height: 12),
            if (!connected)
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/bluetooth'),
                child: const Text('اذهب لشاشة الاتصال'),
              ),
          ],
        ),
      ),
    );
  }
}
