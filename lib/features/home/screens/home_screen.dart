import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pulse_hear/features/bluetooth/services/ble_wristband_service.dart';
import 'package:pulse_hear/features/fire_alert/fire_alert_service.dart';
import 'package:pulse_hear/features/keywords/add_keywords_screen.dart';
import 'package:pulse_hear/features/keywords/controllers/keyword_controller.dart';
import 'package:pulse_hear/features/select-mode/mode_manager.dart';
import 'package:pulse_hear/features/select-mode/select_mode_screen.dart';
import 'package:pulse_hear/features/sound_library/screens/sound_library_screen.dart';
import 'package:pulse_hear/features/speechtotext/screens/speech_to_text_screen.dart';
import 'package:pulse_hear/features/texttospeech/screens/tts_home_screen.dart';
import 'package:pulse_hear/main.dart' show yamnetService, notificationService;
import 'package:pulse_hear/util/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<HomeScreen> {
  // Status display
  String _statusText = 'ready_tap_mic'.tr;
  Color _statusColor = const Color(0xFF5C5A88);
  IconData _statusIcon = Icons.info_outline;

  // BLE connection state for status card
  final _ble = BleWristbandService();
  late StreamSubscription<BleConnectionState> _bleStateSub;
  late StreamSubscription<Map<String, dynamic>> _bleNotifySub;
  late StreamSubscription<Uint8List> _bleAudioSub;
  late StreamSubscription<void> _bleButtonPressSub;
  late StreamSubscription<int> _bleChunkProgressSub;
  BleConnectionState _bleState = BleConnectionState.idle;
  bool _isRequestingXiao = false;
  bool _isAnalyzing = false;

  bool get _isConnected => _bleState == BleConnectionState.connected;

  String get _connectionLabel {
    switch (_bleState) {
      case BleConnectionState.connected: return 'connected'.tr;
      case BleConnectionState.searching: return 'searching'.tr;
      case BleConnectionState.connecting: return 'connecting_ble'.tr;
      case BleConnectionState.disconnected: return 'disconnected'.tr;
      case BleConnectionState.idle: return 'not_connected'.tr;
    }
  }

  String get _connectionSubtitle => _isConnected
      ? 'wristband_ready'.tr
      : 'tap_to_connect'.tr;

  Color get _statusDotColor {
    if (_isConnected) return Colors.greenAccent;
    if (_bleState == BleConnectionState.searching ||
        _bleState == BleConnectionState.connecting) return Colors.orangeAccent;
    return Colors.redAccent;
  }

  @override
  void initState() {
    super.initState();
    _bleState = _ble.state;
    _bleStateSub = _ble.stateStream.listen((s) {
      if (!mounted) return;
      setState(() => _bleState = s);
      // On disconnect, always unblock any in-progress XIAO request so the
      // button is ready the moment the user reconnects.
      if (s == BleConnectionState.disconnected &&
          (_isRequestingXiao || _isAnalyzing)) {
        setState(() {
          _isRequestingXiao = false;
          _isAnalyzing = false;
        });
        _setStatus('ready_tap_mic'.tr, const Color(0xFF5C5A88), Icons.info_outline);
      }
    });
    _bleAudioSub = _ble.audioReadyStream.listen((wavBytes) {
      // Update UI only if still mounted, but ALWAYS call classifyWav so XIAO
      // receives sendDetected/sendKnow even if the user navigated away.
      if (mounted) {
        setState(() { _isRequestingXiao = false; _isAnalyzing = true; });
        _setStatus('analyzing'.tr, Colors.blueAccent, Icons.cloud_upload_outlined);
      }
      classifyWav(wavBytes).catchError((e) {
        debugPrint('classifyWav error: $e');
        _ble.sendDetected('know');
      }).whenComplete(() {
        if (!mounted) return;
        setState(() => _isAnalyzing = false);
        // If status is still "analyzing" after completion, reset it — this
        // catches every path where classifyWav forgot or failed to update.
        if (_statusText == 'analyzing'.tr) {
          _setStatus('ready_tap_mic'.tr, const Color(0xFF5C5A88), Icons.info_outline);
        }
      });
    });

    _bleButtonPressSub = _ble.buttonPressStream.listen((_) async {
      // Physical button on XIAO was pressed — it will record 5 s then send chunks.
      // Do NOT send start_record back — XIAO skips the handshake on button press.
      if (!mounted) return;
      setState(() => _isRequestingXiao = true);
      _setStatus('xiao_recording'.tr, Colors.orange, Icons.sensors);

      // 30-second safety timeout — if record_start never arrives (XIAO firmware
      // error), unblock the button so the user is not stuck.
      await Future.delayed(const Duration(seconds: 30));
      if (mounted && _isRequestingXiao && !_ble.isReceivingAudio) {
        setState(() => _isRequestingXiao = false);
        _setStatus('ready_tap_mic'.tr, const Color(0xFF5C5A88), Icons.info_outline);
      }
    });

    _bleNotifySub = _ble.notifyStream.listen((msg) {
      if (msg['type'] == 'audio_failed' && mounted) {
        // Too many BLE chunks were dropped — audio was discarded.
        // Make this visible so the user knows to retry instead of waiting.
        setState(() {
          _isRequestingXiao = false;
          _isAnalyzing = false;
        });
        _setStatus('ضعف الإشارة — حاول مرة ثانية', Colors.redAccent, Icons.signal_wifi_bad);
        Future.delayed(const Duration(seconds: 4), () {
          if (mounted) {
            _setStatus('ready_tap_mic'.tr, const Color(0xFF5C5A88), Icons.info_outline);
          }
        });
        return;
      }
      if (msg['type'] == 'done' && mounted) {
        // Always unblock the XIAO button so the user can press it again.
        setState(() => _isRequestingXiao = false);
        // Only reset the status text when classifyWav is NOT running.
        // In the normal path, 'done' arrives while Whisper/YAMNet is still
        // processing — resetting to ready here would hide the "Analyzing..."
        // status for the entire classification duration.
        // In the error path (audio_end never arrived), _isAnalyzing is false
        // so we do reset, which is the correct recovery behaviour.
        if (!_isAnalyzing) {
          _setStatus('ready_tap_mic'.tr, const Color(0xFF5C5A88), Icons.info_outline);
        }
      }
    });

    _bleChunkProgressSub = _ble.chunkProgressStream.listen((count) {
      // Only show chunk progress when we are actually waiting for XIAO audio.
      // Ignore stray BLE events that arrive during phone-mic recording or
      // while classifyWav is already running.
      if (!mounted || !_isRequestingXiao) return;
      _setStatus(
        'receiving_audio'.trParams({'count': count.toString()}),
        Colors.orange,
        Icons.download_outlined,
      );
    });
  }

  @override
  void dispose() {
    _bleStateSub.cancel();
    _bleNotifySub.cancel();
    _bleAudioSub.cancel();
    _bleButtonPressSub.cancel();
    _bleChunkProgressSub.cancel();
    super.dispose();
  }

  void _setStatus(String text, Color color, IconData icon) {
    if (mounted) {
      setState(() {
        _statusText = text;
        _statusColor = color;
        _statusIcon = icon;
      });
    }
  }

  Future<String> _bleLabel(Map<String, dynamic> result) async {
    final type = result['type'] as String? ?? '';
    if (type == 'human_speech') {
      // ── 1. Use the label the server already resolved ──────────────────────
      final rawLabels = result['matched_keyword_labels'];
      if (rawLabels is List && rawLabels.isNotEmpty) {
        final label = rawLabels.first.toString().trim();
        if (label.isNotEmpty) return label;
      }

      // ── 2. Fall back to local KeywordController lookup ────────────────────
      final keywords = result['matched_keywords'];
      if (keywords is List && keywords.isNotEmpty) {
        final word = keywords.first.toString().trim();
        try {
          final controller = Get.find<KeywordController>();
          if (controller.isLoading.value) {
            await Future.doWhile(() async {
              await Future.delayed(const Duration(milliseconds: 50));
              return controller.isLoading.value;
            });
          } else if (controller.keywords.isEmpty) {
            await controller.loadKeywords();
          }
          final match = controller.keywords.firstWhereOrNull(
            (k) => k.word.trim().toLowerCase() == word.toLowerCase(),
          );
          if (match != null && match.label.isNotEmpty) return match.label;
        } catch (_) {}
        return word;
      }
    } else {
      final sound = result['matched_sound'];
      if (sound is Map) {
        final title = sound['title'];
        if (title != null) return title.toString();
      }
    }
    return result['detected_sound'] as String? ?? 'detected';
  }

  void _triggerAlert(Map<String, dynamic> result) {
    final message = result['alert_message'] ?? "تم اكتشاف شيء";
    Get.dialog(
      AlertDialog(
        title: Text('alert_title'.tr),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: Get.back,
            child: Text('close'.tr),
          ),
        ],
      ),
    );
  }


  Future<void> classifyWav(Uint8List wavBytes) async {
    try {
      final result = await yamnetService.classifyWavBytes(wavBytes);

      if (result == null) {
        await _ble.sendDetected('know');
        if (!mounted) return;
        _setStatus('no_server_response'.tr, Colors.red, Icons.cloud_off);
        Future.delayed(const Duration(seconds: 4), () {
          if (mounted) _setStatus('ready_tap_mic'.tr, const Color(0xFF5C5A88), Icons.info_outline);
        });
        return;
      }

      final bool isAlertNeeded = ModeManager.shouldAlert(result);
      final String type     = result['type']           as String? ?? '';
      final String detected = result['detected_sound'] as String? ?? '';
      final String alertMessage = type == 'human_speech'
          ? (result['alert_message'] as String? ?? 'Keyword detected')
          : (detected.isNotEmpty ? detected : 'Sound detected');

      if (type == 'ignored') {
        await _ble.sendDetected('know');
        if (!mounted) return;
        _setStatus('sound_not_in_categories'.tr, const Color(0xFF5C5A88), Icons.hearing_disabled_outlined);
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) _setStatus('ready_tap_mic'.tr, const Color(0xFF5C5A88), Icons.info_outline);
        });
        return;
      }

      if (!isAlertNeeded) {
        await _ble.sendDetected('know');
        if (!mounted) return;
        final reason = (type == 'human_speech')
            ? 'speech_no_keywords'.tr
            : 'detected_not_active'.trParams({'detected': detected});
        _setStatus(reason, const Color(0xFF5C5A88), Icons.search);
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) _setStatus('ready_tap_mic'.tr, const Color(0xFF5C5A88), Icons.info_outline);
        });
        return;
      }

      final label = await _bleLabel(result);
      await _ble.sendDetected(label);
      debugPrint('📤 Sent to XIAO: $label');

      if (!mounted) return;

      final String title = type == 'human_speech' ? 'keyword_detected'.tr : 'sound_detected'.tr;
      _setStatus('$title: $alertMessage', Colors.green, Icons.notifications_active);

      if (type == 'human_speech') {
        final keywords = result['matched_keywords'];
        if (keywords is List) {
          for (final kw in keywords) {
            if (kw.toString().toLowerCase().contains('alarm')) {
              FireAlertService().triggerAlert(kw.toString());
              break;
            }
          }
        }
      }

      final prefs = await SharedPreferences.getInstance();
      final pushEnabled =
          prefs.getBool(AppConstants.soundDetectionNotificationsKey) ?? true;
      if (pushEnabled) {
        await notificationService.showNotification(
          title: title,
          body: alertMessage,
          payload: result['target_page'] as String?,
        );
      }

      _triggerAlert(result);

      Future.delayed(const Duration(seconds: 5), () {
        if (mounted) _setStatus('ready_tap_mic'.tr, const Color(0xFF5C5A88), Icons.info_outline);
      });
    } catch (e) {
      debugPrint('classifyWav exception: $e');
      _ble.sendDetected('know');
      if (mounted) {
        _setStatus('ready_tap_mic'.tr, const Color(0xFF5C5A88), Icons.info_outline);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8ECF4),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            height: 200,
            decoration: const BoxDecoration(
              color: Color(0xFF1D1B3F),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(50),
                bottomRight: Radius.circular(50),
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(50),
                bottomRight: Radius.circular(50),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/smallwaves.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                  Center(
                    child: Image.asset(
                      'assets/images/logo.png',
                      height: 120,
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Debug status bar — remove later
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _statusColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _statusColor.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Icon(_statusIcon, color: _statusColor, size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _statusText,
                      style: TextStyle(
                        color: _statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 19),
            child: InkWell(
              onTap: () {
                Navigator.pushNamed(context, '/bluetooth');
              },
              borderRadius: BorderRadius.circular(40),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color.fromARGB(255, 63, 61, 91),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(
                    color: const Color.fromARGB(255, 16, 16, 40),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Column(
                      children: [
                        Image.asset(
                          'assets/images/watch.png',
                          width: 110,
                          height: 110,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.white70, width: 1.5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _isConnected
                                ? Icons.power_settings_new
                                : Icons.power_off_outlined,
                            color: _isConnected ? Colors.greenAccent : Colors.white54,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _statusDotColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _connectionLabel,
                                style: GoogleFonts.poppins(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            _connectionSubtitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25),
              child: GridView.count(
                padding: const EdgeInsets.only(top: 0),
                crossAxisCount: 2,
                crossAxisSpacing: 20,
                mainAxisSpacing: 20,
                children: [
                  _buildIconCard(
                    'sound_library'.tr,
                    'assets/images/sound_library.png',
                    () => Get.to(() => SoundLibraryScreen()),
                  ),
                  _buildIconCard(
                    'keywords'.tr,
                    'assets/images/keyword-2 1.png',
                    () => Get.to(() => KeywordsScreen()),
                  ),
                  _buildIconCard(
                    'speech_to_text_card'.tr,
                    'assets/images/speech_to_text.png',
                    () => Get.to(() => const SpeechToTextScreen()),
                  ),
                  _buildIconCard(
                    'text_to_speech_card'.tr,
                    'assets/images/text_to_speech.png',
                    () => Get.to(() => const TtsHomeScreen()),
                  ),
                  _buildIconCard(
                    'modes'.tr,
                    'assets/images/modes.png',
                    () => Get.to(() => const SelectModeScreen()),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconCard(String title, String imagePath, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: const Color.fromARGB(255, 175, 175, 215),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 30,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(imagePath, width: 60, height: 60),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
