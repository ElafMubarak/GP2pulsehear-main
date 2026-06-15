import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({Key? key}) : super(key: key);

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  // Mirrors the current app locale
  String _selectedCode = 'en'; // 'en' | 'ar'

  @override
  void initState() {
    super.initState();
    // Reflect whatever locale is active right now
    _selectedCode = Get.locale?.languageCode == 'ar' ? 'ar' : 'en';
  }

  Future<void> _changeLanguage(String code) async {
    if (_selectedCode == code) return;
    setState(() => _selectedCode = code);

    final locale =
        code == 'ar' ? const Locale('ar', 'SA') : const Locale('en', 'US');
    Get.updateLocale(locale);

    // Persist so it survives app restart
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', code);

    final label = code == 'ar' ? 'العربية' : 'English';
    Get.snackbar(
      '',
      'language_changed'.trParams({'lang': label}),
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF4F4D78),
      colorText: Colors.white,
      duration: const Duration(seconds: 2),
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      titleText: const SizedBox.shrink(),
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
        ),
        title: Text(
          'app_language'.tr,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'select_language'.tr,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF191834),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'choose_language_desc'.tr,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 20),

            Container(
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
                children: [
                  _buildLanguageTile(
                    code: 'en',
                    label: 'English',
                    nativeName: 'English',
                    flag: '🇺🇸',
                  ),
                  const Divider(
                      height: 1, thickness: 0.5, indent: 70, endIndent: 20),
                  _buildLanguageTile(
                    code: 'ar',
                    label: 'Arabic',
                    nativeName: 'العربية',
                    flag: '🇸🇦',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // Info box
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF4F4D78).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: const Color(0xFF4F4D78).withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: Color(0xFF4F4D78),
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'lang_restart_note'.tr,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFF191834),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageTile({
    required String code,
    required String label,
    required String nativeName,
    required String flag,
  }) {
    final isSelected = _selectedCode == code;

    return ListTile(
      onTap: () => _changeLanguage(code),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F5),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(flag, style: const TextStyle(fontSize: 24)),
      ),
      title: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 15,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          color: const Color(0xFF191834),
        ),
      ),
      subtitle: Text(
        nativeName,
        style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade600),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_circle, color: Color(0xFF4F4D78), size: 24)
          : const Icon(Icons.circle_outlined, color: Colors.grey, size: 24),
    );
  }
}
