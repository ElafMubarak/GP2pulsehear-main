import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pulse_hear/features/texttospeech/services/azure_tts_service.dart';

class TextToSpeechScreen extends StatefulWidget {
  const TextToSpeechScreen({Key? key}) : super(key: key);

  @override
  State<TextToSpeechScreen> createState() => _TextToSpeechScreenState();
}

class _TextToSpeechScreenState extends State<TextToSpeechScreen> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final AzureTtsService _azure = AzureTtsService();
  final AudioPlayer _player = AudioPlayer();

  bool _isSpeaking = false;
  bool _isLoading = false;   // while fetching audio from Azure
  bool _hasText = false;
  bool _readyToSpeak = false;

  @override
  void initState() {
    super.initState();

    _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() => _isSpeaking = state == PlayerState.playing);
    });

    _textController.addListener(() {
      final hasText = _textController.text.trim().isNotEmpty;
      setState(() {
        _hasText = hasText;
        if (_readyToSpeak) _readyToSpeak = false;
        if (!hasText) _readyToSpeak = false;
      });
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusScope.of(context).requestFocus(_focusNode);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _confirmText() {
    FocusScope.of(context).unfocus();
    setState(() => _readyToSpeak = true);
  }

  Future<void> _speak() async {
    if (_isSpeaking) {
      await _player.stop();
      return;
    }

    final text = _textController.text.trim();
    if (text.isEmpty) return;

    if (!_azure.isConfigured) {
      _showNotConfigured();
      return;
    }

    setState(() => _isLoading = true);
    final path = await _azure.synthesizeToFile(text);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('azure_reach_error'.tr,
              style: GoogleFonts.poppins(fontSize: 13)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red.shade400,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    await _player.play(DeviceFileSource(path));
  }

  void _showNotConfigured() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('azure_not_configured'.tr,
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: Text(
          'azure_not_configured_msg'.tr,
          style: GoogleFonts.poppins(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('ok'.tr),
          ),
        ],
      ),
    );
  }

  void _copyText() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('copied_clipboard'.tr,
            style: GoogleFonts.poppins(fontSize: 13)),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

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
          'write_speak'.tr,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          // ── Text input area ──────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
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
                    constraints: const BoxConstraints(minHeight: 220),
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
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: _textController,
                          focusNode: _focusNode,
                          maxLines: null,
                          textAlignVertical: TextAlignVertical.top,
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            height: 1.6,
                            color: const Color(0xFF191834),
                          ),
                          decoration: InputDecoration(
                            hintText: 'type_to_speak'.tr,
                            hintStyle: GoogleFonts.poppins(
                              fontSize: 15,
                              color: Colors.grey.shade400,
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),

                        if (_hasText) ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              if (!_readyToSpeak)
                                Expanded(
                                  child: GestureDetector(
                                    onTap: _confirmText,
                                    child: Container(
                                      height: 45,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF4F4D78),
                                        borderRadius:
                                            BorderRadius.circular(25),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.check_rounded,
                                              color: Colors.white, size: 20),
                                          const SizedBox(width: 6),
                                          Text('done'.tr,
                                              style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.white,
                                              )),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              if (_readyToSpeak) ...[
                                Expanded(
                                  child: _ActionButton(
                                    label: 'copy'.tr,
                                    icon: Icons.copy_rounded,
                                    color: const Color(0xFF191834),
                                    onTap: _copyText,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                _CircleIconButton(
                                  icon: Icons.delete_outline_rounded,
                                  color: Colors.red,
                                  onTap: () => setState(
                                      () => _textController.clear()),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Speaker + Quick Phrases — after tapping ✓ ───────────────────
          if (_readyToSpeak)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
              child: Column(
                children: [
                  Text(
                    _isLoading
                        ? 'generating_speech'.tr
                        : _isSpeaking
                            ? 'speaking_tap_stop'.tr
                            : 'tap_to_listen'.tr,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: (_isLoading || _isSpeaking)
                          ? const Color(0xFF4F4D78)
                          : Colors.grey.shade600,
                      fontWeight: (_isLoading || _isSpeaking)
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Speaker button
                  GestureDetector(
                    onTap: _isLoading ? null : _speak,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isSpeaking
                            ? Colors.red
                            : _isLoading
                                ? Colors.grey.shade400
                                : const Color(0xFF4F4D78),
                        boxShadow: [
                          BoxShadow(
                            color: (_isSpeaking
                                    ? Colors.red
                                    : const Color(0xFF4F4D78))
                                .withValues(alpha: 0.35),
                            blurRadius: 24,
                            spreadRadius: 4,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: _isLoading
                          ? const Padding(
                              padding: EdgeInsets.all(22),
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 3),
                            )
                          : Icon(
                              _isSpeaking
                                  ? Icons.stop_rounded
                                  : Icons.volume_up_rounded,
                              color: Colors.white,
                              size: 36,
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
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton(
      {required this.label,
      required this.icon,
      required this.color,
      required this.onTap});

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
            Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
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

  const _CircleIconButton(
      {required this.icon, required this.color, required this.onTap});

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
