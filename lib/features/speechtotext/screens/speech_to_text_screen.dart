import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart' as rec;

import 'package:get/get.dart';
import 'package:pulse_hear/features/speechtotext/services/simplify_service.dart';
import 'package:pulse_hear/features/speechtotext/services/stt_service.dart';

/// Speech-to-text screen.
///
/// Records from the phone microphone, sends audio to the dedicated
/// /transcribe backend endpoint (Whisper medium), and displays the result.
///
/// Completely independent of YAMNet, keyword spotting, and sound library.
class SpeechToTextScreen extends StatefulWidget {
  const SpeechToTextScreen({Key? key}) : super(key: key);

  @override
  State<SpeechToTextScreen> createState() => _SpeechToTextScreenState();
}

class _SpeechToTextScreenState extends State<SpeechToTextScreen>
    with SingleTickerProviderStateMixin {
  // ── Audio ─────────────────────────────────────────────────────────────────
  final rec.AudioRecorder _recorder = rec.AudioRecorder();
  final SttService _sttService = SttService();
  final SimplifyService _simplifyService = SimplifyService();

  // ── State ─────────────────────────────────────────────────────────────────
  bool _isRecording = false;
  bool _isProcessing = false;
  bool _isSimplifying = false;
  bool _isSummarizing = false;
  String _transcribedText = '';
  String _simplifiedText = '';
  String _summarizedText = '';
  late String _statusText;

  /// 'ar' = Arabic, 'en' = English, '' = auto-detect
  String _selectedLanguage = '';

  // ── Animation ─────────────────────────────────────────────────────────────
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _statusText = 'tap_mic_start'.tr;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.stop();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _recorder.dispose();
    super.dispose();
  }

  // ── Recording logic ───────────────────────────────────────────────────────

  Future<void> _toggleRecording() async {
    if (_isProcessing) return;
    if (_isRecording) {
      await _stopAndTranscribe();
    } else {
      await _startRecording();
    }
  }

  Future<void> _startRecording() async {
    if (_selectedLanguage.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please select Arabic or English before recording.',
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          backgroundColor: const Color(0xFFB71C1C),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    final status = await Permission.microphone.request();
    if (!mounted) return;
    if (!status.isGranted) {
      setState(() => _statusText = 'mic_permission_denied'.tr);
      return;
    }

    final path =
        '${(await getTemporaryDirectory()).path}/stt_recording.wav';

    await _recorder.start(
      const rec.RecordConfig(
        encoder: rec.AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: path,
    );

    setState(() {
      _isRecording = true;
      _statusText = 'recording_tap_stop'.tr;
    });
    _pulseController.repeat(reverse: true);
  }

  Future<void> _stopAndTranscribe() async {
    _pulseController.stop();
    _pulseController.reset();

    final recordedPath = await _recorder.stop();
    if (!mounted) return;

    setState(() {
      _isRecording = false;
      _isProcessing = true;
      _statusText = 'transcribing'.tr;
    });

    if (recordedPath == null) {
      setState(() {
        _isProcessing = false;
        _statusText = 'recording_failed_retry'.tr;
      });
      return;
    }

    final bytes = await File(recordedPath).readAsBytes();
    if (bytes.length <= 44) {
      setState(() {
        _isProcessing = false;
        _statusText = 'audio_too_short_hold'.tr;
      });
      return;
    }

    final result = await _sttService.transcribe(
      bytes,
      language: _selectedLanguage.isEmpty ? null : _selectedLanguage,
    );

    if (!mounted) return;

    if (result == null) {
      setState(() {
        _isProcessing = false;
        _statusText = 'no_server_stt'.tr;
      });
      return;
    }

    final text = (result['text'] as String? ?? '').trim();
    final lang = result['language'] as String? ?? '';
    final langLabel = lang == 'ar'
        ? 'Arabic'
        : lang == 'en'
            ? 'English'
            : lang;

    final newText = text.isNotEmpty
        ? text
        : 'no_speech_detected'.tr;

    setState(() {
      _isProcessing = false;
      _transcribedText = _transcribedText.isEmpty
          ? newText
          : '$_transcribedText\n$newText';
      _statusText = text.isNotEmpty
          ? 'detected_lang_continue'.trParams({'lang': langLabel})
          : 'tap_mic_start'.tr;
    });
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  void _copyText() {
    if (_transcribedText.isEmpty) return;
    Clipboard.setData(ClipboardData(text: _transcribedText));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'copied_clipboard'.tr,
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _clearText() {
    setState(() {
      _transcribedText = '';
      _simplifiedText = '';
      _summarizedText = '';
      _statusText = 'tap_mic_start'.tr;
    });
  }

  Future<void> _summarize() async {
    if (_transcribedText.isEmpty || _isSummarizing) return;
    setState(() {
      _isSummarizing = true;
      _summarizedText = '';
    });
    final result = await _simplifyService.summarize(_transcribedText);
    if (!mounted) return;
    setState(() {
      _isSummarizing = false;
      _summarizedText = (result == null || result.isEmpty || result.startsWith('ERROR:'))
          ? 'Summarization failed. Please try again.'
          : result;
    });
  }

  Future<void> _simplify() async {
    if (_transcribedText.isEmpty || _isSimplifying) return;
    setState(() {
      _isSimplifying = true;
      _simplifiedText = '';
    });
    final result = await _simplifyService.simplify(_transcribedText);
    if (!mounted) return;
    setState(() {
      _isSimplifying = false;
      if (result == null || result.isEmpty) {
        _simplifiedText = 'simplify_failed'.tr;
      } else if (result.startsWith('ERROR:')) {
        final detail = result.substring(6);
        if (detail == 'timeout') {
          _simplifiedText = 'simplify_timeout'.tr;
        } else if (detail == 'empty') {
          _simplifiedText = 'simplify_failed'.tr;
        } else {
          _simplifiedText = 'simplify_failed'.tr;
        }
      } else {
        _simplifiedText = result;
      }
    });
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF191834),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
          splashRadius: 24,
        ),
        title: Text(
          'speech_to_text_title'.tr,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          // ── Language selector ──────────────────────────────────────────
          _LanguageSelector(
            selected: _selectedLanguage,
            onChanged: (lang) => setState(() => _selectedLanguage = lang),
          ),

          // ── Text display area ──────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'text_label'.tr,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF191834),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 280),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Transcribed text or spinner
                        _isProcessing
                            ? Row(
                                children: [
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color(0xFF4F4D78),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'transcribing'.tr,
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              )
                            : Directionality(
                                // RTL when result is Arabic
                                textDirection:
                                    _transcribedText.isNotEmpty &&
                                            _containsArabic(_transcribedText)
                                        ? TextDirection.rtl
                                        : TextDirection.ltr,
                                child: Text(
                                  _transcribedText.isEmpty
                                      ? 'transcribed_placeholder'.tr
                                      : _transcribedText,
                                  style: GoogleFonts.poppins(
                                    fontSize: 15,
                                    height: 1.6,
                                    color: _transcribedText.isEmpty
                                        ? Colors.grey.shade400
                                        : const Color(0xFF191834),
                                  ),
                                ),
                              ),

                        const SizedBox(height: 20),

                        // Action buttons row 1
                        Row(
                          children: [
                            Expanded(
                              child: _ActionButton(
                                label: 'copy'.tr,
                                icon: Icons.copy_rounded,
                                color: const Color(0xFF191834),
                                onTap: _copyText,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _ActionButton(
                                label: _isSimplifying ? 'Rephrasing…' : 'Rephrase',
                                icon: Icons.auto_fix_high_rounded,
                                color: _transcribedText.isEmpty
                                    ? Colors.grey.shade400
                                    : const Color(0xFF4F4D78),
                                onTap: _simplify,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _CircleIconButton(
                              icon: Icons.delete_outline_rounded,
                              color: Colors.red,
                              onTap: _clearText,
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        // Summarize button (full width)
                        _ActionButton(
                          label: _isSummarizing ? 'Summarizing…' : 'Summarize for me',
                          icon: Icons.hearing_rounded,
                          color: _transcribedText.isEmpty
                              ? Colors.grey.shade400
                              : const Color(0xFF1B7A4A),
                          onTap: _summarize,
                        ),

                        // Summarized text section
                        if (_isSummarizing || _summarizedText.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Divider(color: Colors.grey.shade200),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.hearing_rounded,
                                size: 14,
                                color: Color(0xFF1B7A4A),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Easy Read',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF1B7A4A),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _isSummarizing
                              ? Row(
                                  children: [
                                    const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFF1B7A4A),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Summarizing…',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                )
                              : Directionality(
                                  textDirection:
                                      _containsArabic(_summarizedText)
                                          ? TextDirection.rtl
                                          : TextDirection.ltr,
                                  child: Text(
                                    _summarizedText,
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      height: 1.8,
                                      color: const Color(0xFF191834),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                        ],

                        // Simplified text section
                        if (_isSimplifying || _simplifiedText.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Divider(color: Colors.grey.shade200),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.auto_fix_high_rounded,
                                size: 14,
                                color: Color(0xFF4F4D78),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Rephrased',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF4F4D78),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _isSimplifying
                              ? Row(
                                  children: [
                                    const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFF4F4D78),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Rephrasing…',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                )
                              : Directionality(
                                  textDirection:
                                      _containsArabic(_simplifiedText)
                                          ? TextDirection.rtl
                                          : TextDirection.ltr,
                                  child: Text(
                                    _simplifiedText,
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      height: 1.6,
                                      color: const Color(0xFF191834),
                                    ),
                                  ),
                                ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom mic section ─────────────────────────────────────────
          Container(
            padding: const EdgeInsets.only(bottom: 36, top: 16),
            child: Column(
              children: [
                Text(
                  _statusText,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: _isRecording
                        ? Colors.red.shade400
                        : Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 16),
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (_, child) => Transform.scale(
                    scale: _isRecording ? _pulseAnimation.value : 1.0,
                    child: child,
                  ),
                  child: GestureDetector(
                    onTap: _toggleRecording,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isRecording
                            ? Colors.red
                            : const Color(0xFF4F4D78),
                        boxShadow: [
                          BoxShadow(
                            color: (_isRecording
                                    ? Colors.red
                                    : const Color(0xFF4F4D78))
                                .withValues(alpha: 0.35),
                            blurRadius: 24,
                            spreadRadius: 4,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Icon(
                        _isRecording
                            ? Icons.stop_rounded
                            : Icons.mic_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _containsArabic(String text) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(text);
}

// ─────────────────────────────────────────────────────────────────────────────
// Language selector widget
// ─────────────────────────────────────────────────────────────────────────────

class _LanguageSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _LanguageSelector({
    required this.selected,
    required this.onChanged,
  });

  static List<_LangOption> get _options => [
    _LangOption(label: 'arabic'.tr, value: 'ar', flag: '🇸🇦'),
    _LangOption(label: 'english'.tr, value: 'en', flag: '🇺🇸'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF191834),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: _options.map((opt) {
          final isSelected = opt.value == selected;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: GestureDetector(
              onTap: () => onChanged(opt.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF4F4D78)
                      : Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: isSelected
                      ? Border.all(
                          color: Colors.white.withValues(alpha: 0.3), width: 1)
                      : null,
                ),
                child: Text(
                  '${opt.flag}  ${opt.label}',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.normal,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _LangOption {
  final String label;
  final String value;
  final String flag;
  const _LangOption(
      {required this.label, required this.value, required this.flag});
}

// ─────────────────────────────────────────────────────────────────────────────
// Small reusable widgets
// ─────────────────────────────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 45,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CircleIconButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 45,
        height: 45,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}
