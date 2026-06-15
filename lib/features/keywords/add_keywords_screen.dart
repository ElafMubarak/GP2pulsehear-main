import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:pulse_hear/features/keywords/controllers/keyword_controller.dart';
import 'package:pulse_hear/features/keywords/models/keyword_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Shared iOS-style glassmorphism popup helper
// ─────────────────────────────────────────────────────────────────────────────

/// Shows a floating Cupertino-style menu anchored to the [anchorContext] widget.
Future<void> showIosStyleMenu({
  required BuildContext anchorContext,
  required List<String> options,
  required String current,
  required ValueChanged<String> onSelected,
}) async {
  final RenderBox button =
      anchorContext.findRenderObject() as RenderBox;
  final RenderBox overlay =
      Overlay.of(anchorContext).context.findRenderObject() as RenderBox;
  final RelativeRect position = RelativeRect.fromRect(
    Rect.fromPoints(
      button.localToGlobal(Offset.zero, ancestor: overlay),
      button.localToGlobal(button.size.bottomRight(Offset.zero),
          ancestor: overlay),
    ),
    Offset.zero & overlay.size,
  );

  await showMenu<String>(
    context: anchorContext,
    position: position,
    elevation: 0,
    color: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    items: [
      PopupMenuItem<String>(
        enabled: false,
        padding: EdgeInsets.zero,
        child: _IosMenuCard(
          options: options,
          current: current,
          onSelected: (val) {
            Navigator.pop(anchorContext, val);
            onSelected(val);
          },
        ),
      ),
    ],
  );
}

/// The frosted-glass card rendered inside every popup.
class _IosMenuCard extends StatelessWidget {
  final List<String> options;
  final String current;
  final ValueChanged<String> onSelected;

  const _IosMenuCard({
    required this.options,
    required this.current,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: 200,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 24,
                spreadRadius: 2,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: options.asMap().entries.map((entry) {
              final isLast = entry.key == options.length - 1;
              final opt = entry.value;
              final isSelected = opt == current;
              return Column(
                children: [
                  InkWell(
                    onTap: () => onSelected(opt),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 13),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            opt,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: isSelected
                                  ? const Color(0xFF4F4D78)
                                  : Colors.black87,
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.check_rounded,
                                size: 16, color: Color(0xFF4F4D78)),
                        ],
                      ),
                    ),
                  ),
                  if (!isLast)
                    Divider(
                      height: 1,
                      thickness: 0.5,
                      color: Colors.grey.shade300,
                      indent: 16,
                      endIndent: 16,
                    ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Unified dropdown field widget — two visual modes
// ─────────────────────────────────────────────────────────────────────────────

/// [showLabel] = true  → compact row layout for keyword cards
/// [showLabel] = false → full-width pill layout for the dialog
class IosDropdownField extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onSelected;
  final bool showLabel;

  const IosDropdownField({
    Key? key,
    required this.icon,
    required this.label,
    required this.value,
    required this.options,
    required this.onSelected,
    this.showLabel = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (ctx) => GestureDetector(
        onTap: () => showIosStyleMenu(
          anchorContext: ctx,
          options: options,
          current: value,
          onSelected: onSelected,
        ),
        child: showLabel ? _cardRow() : _dialogPill(),
      ),
    );
  }

  // Compact row — used inside keyword cards
  Widget _cardRow() {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade500),
        const SizedBox(width: 4),
        Text(label,
            style: GoogleFonts.poppins(
                fontSize: 10, color: Colors.grey.shade600)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(value,
                  style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87)),
              const SizedBox(width: 2),
              const Icon(Icons.keyboard_arrow_down_rounded,
                  size: 13, color: Colors.black54),
            ],
          ),
        ),
      ],
    );
  }

  // Full-width pill — used inside the Add/Edit dialog
  Widget _dialogPill() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade500),
          const SizedBox(width: 8),
          Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 13, color: Colors.grey.shade500)),
          const Spacer(),
          Text(value,
              style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF38385A))),
          const SizedBox(width: 4),
          const Icon(Icons.keyboard_arrow_down_rounded,
              size: 16, color: Colors.black45),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Main Screen
// ─────────────────────────────────────────────────────────────────────────────

class KeywordsScreen extends StatelessWidget {
  KeywordsScreen({Key? key}) : super(key: key);

  final KeywordController controller = Get.find();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF191834),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'keywords'.tr,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text(
              'custom_keywords'.tr,
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF38385A),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'get_alerted_words'.tr,
              style: GoogleFonts.poppins(
                  fontSize: 14, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 20),

            // Search bar
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: TextField(
                controller: controller.searchController,
                onChanged: controller.filterKeywords,
                decoration: InputDecoration(
                  hintText: 'search'.tr,
                  hintStyle:
                      GoogleFonts.poppins(color: Colors.grey.shade400),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 15),
                  suffixIcon:
                      Icon(Icons.search, color: Colors.grey.shade600),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Add keyword button
            Container(
              width: 180,
              height: 45,
              decoration: BoxDecoration(
                color: const Color(0xFFE5E5EF),
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 5,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: () => _showAddOrEditDialog(context),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add,
                          color: Color(0xFF38385A), size: 20),
                      const SizedBox(width: 5),
                      Text(
                        'add_keyword'.tr,
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF38385A),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }
                return GridView.builder(
                  physics: const BouncingScrollPhysics(),
                  itemCount: controller.filteredKeywords.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    childAspectRatio: 0.95,
                  ),
                  itemBuilder: (context, index) {
                    final kw = controller.filteredKeywords[index];
                    return _buildKeywordCard(context, kw);
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  // ── Language helpers ──────────────────────────────────────────────────────

  /// Canonical values the server understands — never localised strings.
  static const String _langArabic  = 'Arabic';
  static const String _langEnglish = 'English';

  /// Detect language from character set: Arabic Unicode block → 'Arabic',
  /// anything else → 'English'.
  static String _detectLang(String word) {
    final hasArabic = word.runes.any((r) => r >= 0x0600 && r <= 0x06FF);
    return hasArabic ? _langArabic : _langEnglish;
  }

  /// Display label for a canonical language code.
  static String _langLabel(String canonical) =>
      canonical == _langArabic ? 'arabic'.tr : 'english'.tr;

  // ── Add / Edit dialog ─────────────────────────────────────────────────────
  void _showAddOrEditDialog(BuildContext context, {KeywordModel? keywordToEdit}) {
    final wordController = TextEditingController(
        text: keywordToEdit?.word ?? '');
    final labelController = TextEditingController(
        text: keywordToEdit?.label ?? '');

    // Always start with a canonical value ('Arabic' or 'English').
    // If the stored value is already canonical keep it; otherwise re-detect.
    String selectedLang = (keywordToEdit?.language == _langArabic ||
            keywordToEdit?.language == _langEnglish)
        ? (keywordToEdit!.language)
        : _langArabic;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: Text(
                keywordToEdit == null ? 'add_new_keyword'.tr : 'edit_keyword'.tr,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF191834),
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Word text field — auto-detects language on change
                  TextField(
                    controller: wordController,
                    onChanged: (val) {
                      if (val.isNotEmpty) {
                        final detected = _detectLang(val);
                        if (detected != selectedLang) {
                          setDialogState(() => selectedLang = detected);
                        }
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'enter_word'.tr,
                      hintStyle: GoogleFonts.poppins(
                          color: Colors.grey.shade400, fontSize: 13),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                    ),
                    style: GoogleFonts.poppins(fontSize: 13),
                  ),
                  const SizedBox(height: 12),

                  // Label field with "My Name" quick-pick chip
                  Builder(builder: (_) {
                    final myNameTaken = controller.filteredKeywords.any(
                      (k) => k.label.toLowerCase() == 'my name' &&
                             k.id != (keywordToEdit?.id ?? ''),
                    );
                    final isMyName = labelController.text == 'My Name';
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!myNameTaken || isMyName)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: GestureDetector(
                              onTap: () => setDialogState(() {
                                labelController.text =
                                    isMyName ? '' : 'My Name';
                              }),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isMyName
                                      ? const Color(0xFF4F4D78)
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isMyName
                                        ? const Color(0xFF4F4D78)
                                        : Colors.grey.shade300,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.person_outline_rounded,
                                        size: 15,
                                        color: isMyName
                                            ? Colors.white
                                            : const Color(0xFF4F4D78)),
                                    const SizedBox(width: 6),
                                    Text('My Name',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: isMyName
                                              ? Colors.white
                                              : const Color(0xFF4F4D78),
                                        )),
                                    if (isMyName) ...[
                                      const SizedBox(width: 6),
                                      const Icon(Icons.check_rounded,
                                          size: 14, color: Colors.white),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        if (!isMyName)
                          TextField(
                            controller: labelController,
                            maxLength: 10,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[a-zA-Z0-9 _\-]'),
                              ),
                            ],
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: 'Label',
                              prefixIcon: Icon(Icons.label_outline,
                                  size: 18, color: Colors.grey.shade400),
                              hintStyle: GoogleFonts.poppins(
                                  color: Colors.grey.shade400, fontSize: 13),
                              filled: true,
                              fillColor: Colors.grey.shade100,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 13),
                              suffixIcon: Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Text('*',
                                    style: GoogleFonts.poppins(
                                        color: Colors.red, fontSize: 16)),
                              ),
                              suffixIconConstraints:
                                  const BoxConstraints(minWidth: 24),
                            ),
                            style: GoogleFonts.poppins(fontSize: 13),
                            onChanged: (_) => setDialogState(() {}),
                          ),
                      ],
                    );
                  }),
                  const SizedBox(height: 12),

                  // Language — always stores canonical 'Arabic'/'English'
                  IosDropdownField(
                    icon: Icons.g_translate,
                    label: 'language'.tr,
                    value: _langLabel(selectedLang),
                    options: [_langLabel(_langArabic), _langLabel(_langEnglish)],
                    showLabel: false,
                    onSelected: (displayVal) {
                      final canonical = displayVal == _langLabel(_langArabic)
                          ? _langArabic
                          : _langEnglish;
                      setDialogState(() => selectedLang = canonical);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('cancel'.tr,
                      style: GoogleFonts.poppins(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F4D78),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () async {
                    final word = wordController.text.trim();
                    final label = labelController.text.trim();
                    String? error;
                    if (word.isEmpty) {
                      error = 'Please enter a keyword';
                    } else if (label.isEmpty) {
                      error = 'Please enter a label';
                    } else if (controller.filteredKeywords.any((k) =>
                        k.label.toLowerCase() == label.toLowerCase() &&
                        k.id != (keywordToEdit?.id ?? ''))) {
                      error = 'Label "$label" is already used';
                    }
                    if (error != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(error,
                            style: GoogleFonts.poppins(fontSize: 13),
                          ),
                          backgroundColor: const Color(0xFF4F4D78),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          margin: const EdgeInsets.all(16),
                        ),
                      );
                      return;
                    }
                    if (keywordToEdit == null) {
                      await controller.addKeyword(
                          wordController.text.trim(), selectedLang,
                          label: labelController.text.trim());
                    } else {
                      final updatedKeyword = KeywordModel(
                        id: keywordToEdit.id,
                        word: wordController.text.trim(),
                        language: selectedLang,
                        isActive: keywordToEdit.isActive,
                        label: labelController.text.trim(),
                        createdAt: keywordToEdit.createdAt,
                        updatedAt: DateTime.now(),
                      );
                      await controller.updateKeyword(updatedKeyword);
                    }
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: Text('save'.tr,
                      style: GoogleFonts.poppins(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ── Keyword card ──────────────────────────────────────────────────────────
  Widget _buildKeywordCard(BuildContext context, KeywordModel kw) {
    const Color activeGreen = Color(0xFF253418);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Word chip
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F0F5),
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                    color: Colors.white,
                    offset: Offset(-2, -2),
                    blurRadius: 4),
                BoxShadow(
                    color: Colors.black12,
                    offset: Offset(2, 2),
                    blurRadius: 4),
              ],
            ),
            child: Center(
              child: Text(
                kw.word,
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: const Color(0xFF38385A),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Label row
          if (kw.label.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFEEEEF8),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.label_outline,
                      size: 12, color: Colors.grey.shade500),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      kw.label,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: const Color(0xFF4F4D78),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 8),

          // Language dropdown — card row mode
          IosDropdownField(
            icon: Icons.g_translate,
            label: 'language'.tr,
            value: _langLabel(
              (kw.language == _langArabic || kw.language == _langEnglish)
                  ? kw.language
                  : _detectLang(kw.word),
            ),
            options: [_langLabel(_langArabic), _langLabel(_langEnglish)],
            showLabel: true,
            onSelected: (displayVal) async {
              final canonical = displayVal == _langLabel(_langArabic)
                  ? _langArabic
                  : _langEnglish;
              final updatedKeyword = KeywordModel(
                id: kw.id,
                word: kw.word,
                language: canonical,
                isActive: kw.isActive,
                label: kw.label, // Bug 2 fix: preserve the label
                createdAt: kw.createdAt,
                updatedAt: DateTime.now(),
              );
              await controller.updateKeyword(updatedKeyword);
            },
          ),

          const SizedBox(height: 10),

          // Bottom row: checkbox + edit + delete
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Rounded checkbox active toggle
              GestureDetector(
                onTap: () async {
                  await controller.toggleKeyword(kw.id, !kw.isActive);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: kw.isActive
                        ? activeGreen.withValues(alpha: 0.12)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: kw.isActive
                          ? activeGreen.withValues(alpha: 0.4)
                          : Colors.grey.shade300,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: kw.isActive
                              ? activeGreen.withValues(alpha: 0.85)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: kw.isActive
                                ? activeGreen
                                : Colors.grey.shade400,
                            width: 1.5,
                          ),
                        ),
                        child: kw.isActive
                            ? const Icon(Icons.check,
                                size: 11, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'active'.tr,
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: kw.isActive
                              ? activeGreen
                              : Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Edit + Delete
              Row(
                children: [
                  InkWell(
                    onTap: () => _showAddOrEditDialog(context, keywordToEdit: kw),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(Icons.edit,
                          size: 14, color: Colors.grey.shade600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                          backgroundColor: Colors.white,
                          title: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.delete_outline,
                                    color: Colors.red, size: 22),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text('Delete Keyword',
                                    style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                          content: Text(
                            'Are you sure you want to delete "${kw.word}"?',
                            style: const TextStyle(fontSize: 14),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: Text('Cancel',
                                  style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.w600)),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              child: const Text('Delete',
                                  style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true) {
                        await controller.deleteKeyword(kw.id);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(Icons.delete_outline,
                          size: 14, color: Colors.red.shade400),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}