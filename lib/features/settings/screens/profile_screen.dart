import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pulse_hear/data/api_checker.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _name = '';
  String _phone = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data() ?? {};
      if (mounted) {
        setState(() {
          _name = data['name'] as String? ??
              data['displayName'] as String? ??
              user.displayName ??
              'User';
          _phone = data['phone'] as String? ?? '';
        });
      }
    } catch (_) {}
  }

  // ── Shared input decoration (matches sign_up_screen) ─────────────────────
  InputDecoration _fieldDecoration(String hint, {Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(color: Colors.grey.shade400, fontSize: 13),
      filled: true,
      fillColor: const Color(0xFFF0F0F0),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFF4F4D78), width: 1.5),
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      suffixIcon: suffixIcon,
    );
  }

  // ── Drag handle ───────────────────────────────────────────────────────────
  Widget _handle() => Center(
        child: Container(
          width: 40,
          height: 5,
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );

  // ── Primary button (matches sign_up_screen) ───────────────────────────────
  Widget _primaryButton({
    required String label,
    required bool loading,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF4F4D78),
          disabledBackgroundColor: const Color(0xFF4F4D78).withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Text(
                label,
                style: GoogleFonts.sarala(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  // ── Edit Personal Info ────────────────────────────────────────────────────
  void _showEditInfoSheet() {
    final nameCtrl = TextEditingController(text: _name);

    // Split stored phone into dial-code + digits
    String dialCode = '+966';
    String digits = _phone;
    if (_phone.startsWith('+')) {
      for (final c in ['+966', '+971', '+1', '+44', '+20', '+91']) {
        if (_phone.startsWith(c)) {
          dialCode = c;
          digits = _phone.substring(c.length);
          break;
        }
      }
    }
    final phoneCtrl = TextEditingController(text: digits);
    String countryDial = dialCode;
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(30)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _handle(),
                const SizedBox(height: 20),
                Text(
                  'edit_personal_info'.tr,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF191834),
                  ),
                ),
                const SizedBox(height: 24),

                // Full Name
                TextField(
                  controller: nameCtrl,
                  keyboardType: TextInputType.name,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r"[\p{L}\p{M}\s'\-\.]", unicode: true),
                    ),
                  ],
                  decoration: _fieldDecoration('full_name'.tr),
                  style: GoogleFonts.poppins(fontSize: 14),
                ),
                const SizedBox(height: 16),

                // Phone with country-code picker
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F0F0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      CountryCodePicker(
                        onChanged: (code) => setSheet(
                            () => countryDial = code.dialCode ?? '+966'),
                        initialSelection: 'SA',
                        favorite: const ['+966', '+1', '+44'],
                        showCountryOnly: false,
                        showOnlyCountryWhenClosed: false,
                        alignLeft: false,
                        textStyle: GoogleFonts.poppins(
                            fontSize: 14, color: Colors.black87),
                        padding: EdgeInsets.zero,
                      ),
                      Container(
                          width: 1, height: 28, color: Colors.grey.shade300),
                      Expanded(
                        child: TextField(
                          controller: phoneCtrl,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          decoration: InputDecoration(
                            hintText: '5xxxxxxxx',
                            hintStyle: GoogleFonts.poppins(
                                fontSize: 14, color: Colors.grey),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                _primaryButton(
                  label: 'save'.tr,
                  loading: saving,
                  onPressed: () async {
                    final newName = nameCtrl.text.trim();
                    final phoneDigits = phoneCtrl.text.trim();
                    final newPhone = '$countryDial$phoneDigits';
                    if (newName.length < 2) return;

                    String? phoneError;
                    if (phoneDigits.isEmpty) {
                      phoneError = 'Please enter your phone number';
                    } else if (countryDial == '+966') {
                      if (phoneDigits.length != 9 ||
                          !phoneDigits.startsWith('5')) {
                        phoneError =
                            'Saudi numbers must be 9 digits starting with 5';
                      }
                    } else if (phoneDigits.length < 7) {
                      phoneError = 'Please enter a valid phone number';
                    }
                    if (phoneError != null) {
                      Get.snackbar(
                        'Invalid phone number',
                        phoneError,
                        backgroundColor: Colors.red.shade600,
                        colorText: Colors.white,
                        snackPosition: SnackPosition.BOTTOM,
                        margin: const EdgeInsets.all(16),
                        borderRadius: 14,
                      );
                      return;
                    }

                    setSheet(() => saving = true);
                    try {
                      final uid =
                          FirebaseAuth.instance.currentUser?.uid;
                      if (uid != null) {
                        await FirebaseFirestore.instance
                            .collection('users')
                            .doc(uid)
                            .update({'name': newName, 'phone': newPhone});
                        await FirebaseAuth.instance.currentUser
                            ?.updateDisplayName(newName);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                      setState(() {
                        _name = newName;
                        _phone = newPhone;
                      });
                      Get.snackbar(
                        'Success',
                        'Profile updated successfully',
                        backgroundColor: const Color(0xFF191834),
                        colorText: Colors.white,
                        snackPosition: SnackPosition.BOTTOM,
                        margin: const EdgeInsets.all(16),
                        borderRadius: 14,
                        icon: const Icon(Icons.check_circle_outline,
                            color: Colors.white),
                      );
                    } catch (_) {
                      setSheet(() => saving = false);
                      Get.snackbar(
                        'Error',
                        'Failed to update profile. Please try again.',
                        backgroundColor: Colors.red.shade600,
                        colorText: Colors.white,
                        snackPosition: SnackPosition.BOTTOM,
                        margin: const EdgeInsets.all(16),
                        borderRadius: 14,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Change Password ───────────────────────────────────────────────────────
  void _showChangePasswordSheet() {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool showCurrent = false;
    bool showNew = false;
    bool showConfirm = false;
    bool saving = false;
    String? errorMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(30)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _handle(),
                const SizedBox(height: 20),
                Text(
                  'change_password'.tr,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF191834),
                  ),
                ),
                const SizedBox(height: 24),

                // Current password
                TextField(
                  controller: currentCtrl,
                  obscureText: !showCurrent,
                  decoration: _fieldDecoration(
                    'Current Password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        showCurrent
                            ? Icons.visibility
                            : Icons.visibility_off,
                        color: Colors.grey,
                      ),
                      onPressed: () =>
                          setSheet(() => showCurrent = !showCurrent),
                    ),
                  ),
                  style: GoogleFonts.poppins(fontSize: 14),
                ),
                const SizedBox(height: 14),

                // New password
                TextField(
                  controller: newCtrl,
                  obscureText: !showNew,
                  decoration: _fieldDecoration(
                    'password'.tr,
                    suffixIcon: IconButton(
                      icon: Icon(
                        showNew ? Icons.visibility : Icons.visibility_off,
                        color: Colors.grey,
                      ),
                      onPressed: () => setSheet(() => showNew = !showNew),
                    ),
                  ),
                  style: GoogleFonts.poppins(fontSize: 14),
                ),
                const SizedBox(height: 14),

                // Confirm new password
                TextField(
                  controller: confirmCtrl,
                  obscureText: !showConfirm,
                  decoration: _fieldDecoration(
                    'confirm_password'.tr,
                    suffixIcon: IconButton(
                      icon: Icon(
                        showConfirm
                            ? Icons.visibility
                            : Icons.visibility_off,
                        color: Colors.grey,
                      ),
                      onPressed: () =>
                          setSheet(() => showConfirm = !showConfirm),
                    ),
                  ),
                  style: GoogleFonts.poppins(fontSize: 14),
                ),

                // Error message
                if (errorMsg != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.error_outline,
                          size: 14, color: Colors.red.shade600),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          errorMsg!,
                          style: GoogleFonts.poppins(
                              fontSize: 12, color: Colors.red.shade600),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 28),

                _primaryButton(
                  label: 'save'.tr,
                  loading: saving,
                  onPressed: () async {
                    final current = currentCtrl.text;
                    final newPass = newCtrl.text;
                    final confirm = confirmCtrl.text;

                    // Validate
                    if (current.isEmpty ||
                        newPass.isEmpty ||
                        confirm.isEmpty) {
                      setSheet(
                          () => errorMsg = 'Please fill in all fields');
                      return;
                    }
                    if (newPass != confirm) {
                      setSheet(() =>
                          errorMsg = 'passwords_no_match'.tr);
                      return;
                    }
                    if (newPass.length < 8) {
                      setSheet(() => errorMsg =
                          'Password must be at least 8 characters');
                      return;
                    }
                    if (!RegExp(r'[A-Z]').hasMatch(newPass)) {
                      setSheet(() => errorMsg =
                          'Must contain at least 1 uppercase letter');
                      return;
                    }
                    if (!RegExp(r'[a-z]').hasMatch(newPass)) {
                      setSheet(() => errorMsg =
                          'Must contain at least 1 lowercase letter');
                      return;
                    }
                    if (!RegExp(r'[0-9]').hasMatch(newPass)) {
                      setSheet(() => errorMsg =
                          'Must contain at least 1 number');
                      return;
                    }
                    if (!RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-+=\[\]\\;/`~]')
                        .hasMatch(newPass)) {
                      setSheet(() => errorMsg =
                          'Must contain at least 1 special character');
                      return;
                    }

                    setSheet(() {
                      saving = true;
                      errorMsg = null;
                    });

                    try {
                      final user = FirebaseAuth.instance.currentUser;
                      if (user == null || user.email == null) {
                        setSheet(() {
                          saving = false;
                          errorMsg = 'Not logged in';
                        });
                        return;
                      }

                      // Re-authenticate with current password
                      final cred = EmailAuthProvider.credential(
                          email: user.email!, password: current);
                      await user.reauthenticateWithCredential(cred);

                      // Update to new password
                      await user.updatePassword(newPass);

                      if (ctx.mounted) Navigator.pop(ctx);
                      Get.snackbar(
                        'Success',
                        'password_change_successfully'.tr,
                        backgroundColor: const Color(0xFF191834),
                        colorText: Colors.white,
                        snackPosition: SnackPosition.BOTTOM,
                        margin: const EdgeInsets.all(16),
                        borderRadius: 14,
                        icon: const Icon(Icons.lock_open_outlined,
                            color: Colors.white),
                      );
                    } on FirebaseAuthException catch (e) {
                      final msg = (e.code == 'wrong-password' ||
                              e.code == 'invalid-credential')
                          ? 'fb_current_password_incorrect'.tr
                          : mapFirebaseAuthError(e.code, e.message);
                      setSheet(() {
                        saving = false;
                        errorMsg = msg;
                      });
                    } catch (e) {
                      setSheet(() {
                        saving = false;
                        errorMsg = 'An error occurred. Please try again.';
                      });
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? '';
    final initial = _name.isNotEmpty ? _name[0].toUpperCase() : 'U';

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
          'profile'.tr,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: user == null
          ? Center(child: Text('not_logged_in'.tr))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const SizedBox(height: 20),

                  // Avatar
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: const Color(0xFFF0F0F5),
                    child: Text(
                      initial,
                      style: GoogleFonts.poppins(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF4F4D78),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Name
                  Text(
                    _name.isEmpty ? 'User' : _name,
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF191834),
                    ),
                  ),
                  if (email.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      email,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],

                  const SizedBox(height: 40),

                  // Options card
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
                        _buildProfileOption(
                          icon: Icons.edit,
                          title: 'edit_personal_info'.tr,
                          onTap: _showEditInfoSheet,
                        ),
                        _buildDivider(),
                        _buildProfileOption(
                          icon: Icons.lock_outline,
                          title: 'change_password'.tr,
                          onTap: _showChangePasswordSheet,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildProfileOption({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F5),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: const Color(0xFF4F4D78), size: 22),
      ),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF191834),
        ),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        color: Color(0xFF4F4D78),
        size: 16,
      ),
    );
  }

  Widget _buildDivider() => const Divider(
        height: 1,
        thickness: 0.5,
        indent: 70,
        endIndent: 20,
      );
}
