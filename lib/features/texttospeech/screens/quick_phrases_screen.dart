import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pulse_hear/features/texttospeech/controllers/phrase_controller.dart';
import 'package:pulse_hear/features/texttospeech/models/phrase_model.dart';
import 'package:pulse_hear/features/texttospeech/services/azure_tts_service.dart';

class QuickPhrasesScreen extends StatefulWidget {
  const QuickPhrasesScreen({Key? key}) : super(key: key);

  @override
  State<QuickPhrasesScreen> createState() => _QuickPhrasesScreenState();
}

class _QuickPhrasesScreenState extends State<QuickPhrasesScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _phraseController = TextEditingController();
  final AzureTtsService _azure = AzureTtsService();
  final AudioPlayer _player = AudioPlayer();
  late final TabController _tabController;
  late final PhraseController _ctrl;

  String? _speakingPhrase;
  bool _isLoadingAudio = false;

  static final _arabicRegex = RegExp(r'[\u0600-\u06FF]');

  bool _isArabic(String text) => _arabicRegex.hasMatch(text);

  List<PhraseModel> get _englishPhrases =>
      _ctrl.phrases.where((p) => !_isArabic(p.text)).toList();

  List<PhraseModel> get _arabicPhrases =>
      _ctrl.phrases.where((p) => _isArabic(p.text)).toList();

  @override
  void initState() {
    super.initState();
    _ctrl = Get.find<PhraseController>();
    _tabController = TabController(length: 2, vsync: this);
    _player.onPlayerStateChanged.listen((state) {
      if (mounted && state != PlayerState.playing) {
        setState(() => _speakingPhrase = null);
      }
    });
    // Always reload when screen opens — handles the case where the controller
    // was initialized before login (onInit ran with no user → empty list).
    _ctrl.loadPhrases();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _player.dispose();
    _phraseController.dispose();
    super.dispose();
  }

  Future<void> _addPhrase() async {
    final text = _phraseController.text.trim();
    if (text.isEmpty) return;
    _phraseController.clear();
    await _ctrl.addPhrase(text);
    if (mounted) {
      _tabController.animateTo(_isArabic(text) ? 1 : 0);
    }
  }

  Future<void> _confirmDelete(PhraseModel phrase) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'delete_phrase'.tr,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        content: Text(
          'delete_phrase_confirm'.trParams({'phrase': phrase.text}),
          style: GoogleFonts.poppins(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('cancel'.tr,
                style: GoogleFonts.poppins(color: Colors.grey.shade600)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('delete'.tr,
                style: GoogleFonts.poppins(
                    color: Colors.red, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _ctrl.deletePhrase(phrase.id);
    }
  }

  Future<void> _speak(String phrase) async {
    if (_speakingPhrase == phrase) {
      await _player.stop();
      setState(() => _speakingPhrase = null);
      return;
    }
    await _player.stop();
    setState(() {
      _speakingPhrase = phrase;
      _isLoadingAudio = true;
    });
    final path = await _azure.synthesizeToFile(phrase);
    if (!mounted) return;
    setState(() => _isLoadingAudio = false);
    if (path == null) {
      setState(() => _speakingPhrase = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('azure_tts_error'.tr,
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
          'quick_phrases'.tr,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelStyle:
              GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
          unselectedLabelStyle:
              GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w400),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.language, size: 16),
                  SizedBox(width: 6),
                  Text('English'),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.translate, size: 16),
                  SizedBox(width: 6),
                  Text('العربية'),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Obx(() {
        if (_ctrl.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return Column(
          children: [
            // Tab content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildPhraseList(_englishPhrases),
                  _buildPhraseList(_arabicPhrases),
                ],
              ),
            ),

            // Bottom Input Section
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 50,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F6F9),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Center(
                          child: TextField(
                            controller: _phraseController,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: const Color(0xFF191834),
                            ),
                            decoration: InputDecoration(
                              hintText: 'write_phrase'.tr,
                              hintStyle: GoogleFonts.poppins(
                                fontSize: 14,
                                color: Colors.grey.shade400,
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onSubmitted: (_) => _addPhrase(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Obx(() => Container(
                          height: 50,
                          decoration: BoxDecoration(
                            color: const Color(0xFF191834),
                            borderRadius: BorderRadius.circular(25),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _ctrl.isAdding.value ? null : _addPhrase,
                              borderRadius: BorderRadius.circular(25),
                              splashColor: Colors.white.withValues(alpha: 0.1),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                child: _ctrl.isAdding.value
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                            color: Colors.white, strokeWidth: 2),
                                      )
                                    : Row(
                                        children: [
                                          const Icon(Icons.add,
                                              color: Colors.white, size: 20),
                                          const SizedBox(width: 6),
                                          Text(
                                            'add'.tr,
                                            style: GoogleFonts.poppins(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                        )),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildPhraseList(List<PhraseModel> list) {
    if (list.isEmpty) {
      return Center(
        child: Text(
          'no_phrases'.tr,
          style:
              GoogleFonts.poppins(color: Colors.grey.shade500, fontSize: 14),
        ),
      );
    }
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      itemCount: list.length,
      itemBuilder: (context, index) => _buildPhraseCard(list[index]),
    );
  }

  Widget _buildPhraseCard(PhraseModel phrase) {
    final isSpeaking = _speakingPhrase == phrase.text;
    final isThisLoading = _isLoadingAudio && _speakingPhrase == phrase.text;

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    phrase.text,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF191834),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (isSpeaking
                                ? Colors.red
                                : const Color(0xFF4F4D78))
                            .withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Material(
                    color: isSpeaking
                        ? Colors.red
                        : isThisLoading
                            ? Colors.grey.shade400
                            : const Color(0xFF4F4D78),
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap:
                          isThisLoading ? null : () => _speak(phrase.text),
                      customBorder: const CircleBorder(),
                      splashColor: Colors.white.withValues(alpha: 0.2),
                      child: Center(
                        child: isThisLoading
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2),
                              )
                            : Icon(
                                isSpeaking
                                    ? Icons.stop_rounded
                                    : Icons.volume_up,
                                color: Colors.white,
                                size: 20,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: -6,
            right: 8,
            child: GestureDetector(
              onTap: () => _confirmDelete(phrase),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.delete_outline,
                    color: Colors.white, size: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
