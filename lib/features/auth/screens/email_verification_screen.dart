import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:pulse_hear/features/auth/controllers/auth_controller.dart';
import 'package:pulse_hear/features/auth/screens/sign_in_screen.dart';
import 'package:pulse_hear/features/dashboard/controllers/bottom_menu_controller.dart';

class EmailVerificationScreen extends StatefulWidget {
  final String email;
  const EmailVerificationScreen({super.key, required this.email});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  static const int _resendCooldown = 60;
  static const int _otpLength = 6;

  final PinInputController _pinController = PinInputController();

  bool _verifying = false;
  bool _checkingLink = false;
  bool _resending = false;
  int _secondsLeft = 0;
  String? _otpError;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  String get _otpValue => _pinController.text.trim();

  void _startCooldown() {
    setState(() => _secondsLeft = _resendCooldown);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) {
        t.cancel();
        if (mounted) setState(() => _secondsLeft = 0);
      } else {
        if (mounted) setState(() => _secondsLeft--);
      }
    });
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    final ok = await Get.find<AuthController>().resendVerificationOtp();
    if (!mounted) return;
    setState(() => _resending = false);
    if (ok) {
      _startCooldown();
      _clearOtp();
      Get.snackbar(
        'Email Sent',
        'A new verification code has been sent to ${widget.email}',
        backgroundColor: const Color(0xFF191834),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        borderRadius: 14,
        icon: const Icon(Icons.mark_email_read_outlined, color: Colors.white),
      );
    } else {
      Get.snackbar(
        'Error',
        'Failed to resend. Please try again.',
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        borderRadius: 14,
      );
    }
  }

  void _clearOtp() {
    _pinController.clear();
    if (mounted) setState(() => _otpError = null);
  }

  Future<void> _submitOtp() async {
    final code = _otpValue;
    if (code.length < _otpLength) {
      setState(() => _otpError = 'Please enter all 6 digits');
      _pinController.triggerError();
      return;
    }
    setState(() {
      _verifying = true;
      _otpError = null;
    });
    final ok = await Get.find<AuthController>().verifyEmailOtp(code);
    if (!mounted) return;
    if (ok) {
      _navigateToDashboard();
    } else {
      setState(() {
        _verifying = false;
        _otpError = 'Incorrect or expired code. Please try again.';
      });
      _pinController.triggerError();
      _clearOtp();
    }
  }

  Future<void> _checkLink() async {
    setState(() => _checkingLink = true);
    try {
      await FirebaseAuth.instance.currentUser?.reload();
      final verified =
          FirebaseAuth.instance.currentUser?.emailVerified ?? false;
      if (verified) {
        _navigateToDashboard();
      } else {
        Get.snackbar(
          'Not verified yet',
          'We could not confirm your email. Please click the link in your inbox or enter the code.',
          backgroundColor: Colors.orange.shade700,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          borderRadius: 14,
          icon: const Icon(Icons.hourglass_top_rounded, color: Colors.white),
        );
      }
    } catch (e) {
      Get.snackbar('Error', e.toString());
    } finally {
      if (mounted) setState(() => _checkingLink = false);
    }
  }

  void _navigateToDashboard() {
    Get.find<AuthController>().loginErrorType.value = '';
    Get.find<BottomMenuController>().resetNavBar();
    Get.find<BottomMenuController>().navigateToDashboard();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF191834),
      body: Column(
        children: [
          // ── Top ─────────────────────────────────────────────────────────────
          Expanded(
            flex: 3,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.mark_email_unread_outlined,
                      color: Colors.white,
                      size: 44,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Verify Your Email',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom card ──────────────────────────────────────────────────────
          Expanded(
            flex: 7,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Check your inbox',
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF191834),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'We sent a 6-digit code and a verification link to:',
                      style: GoogleFonts.poppins(
                          fontSize: 13, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F2F8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        widget.email,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF191834),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── OTP input ──────────────────────────────────────────────
                    Text(
                      'Enter 6-digit code',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF191834),
                      ),
                    ),
                    const SizedBox(height: 12),
                    MaterialPinField(
                      length: _otpLength,
                      pinController: _pinController,
                      keyboardType: TextInputType.number,
                      autoFocus: true,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      theme: MaterialPinTheme(
                        shape: MaterialPinShape.outlined,
                        cellSize: const Size(48, 58),
                        borderRadius:
                            const BorderRadius.all(Radius.circular(12)),
                        borderWidth: 1.5,
                        focusedBorderWidth: 2.5,
                        textStyle: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF191834),
                        ),
                        cursorColor: const Color(0xFF4F4D78),
                        borderColor: const Color(0xFFCBD5E1),
                        focusedBorderColor: const Color(0xFF4F4D78),
                        filledBorderColor: const Color(0xFF4F4D78),
                        fillColor: Colors.white,
                        focusedFillColor: const Color(0xFFECEBF8),
                        filledFillColor: const Color(0xFFECEBF8),
                        errorColor: Colors.red,
                        errorBorderColor: Colors.red,
                        errorFillColor: Colors.red.shade50,
                      ),
                      onChanged: (val) {
                        if (_otpError != null) {
                          setState(() => _otpError = null);
                        }
                      },
                      onCompleted: (val) => _submitOtp(),
                    ),
                    if (_otpError != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.error_outline,
                              size: 14, color: Colors.red.shade600),
                          const SizedBox(width: 6),
                          Text(
                            _otpError!,
                            style: GoogleFonts.poppins(
                                fontSize: 12, color: Colors.red.shade600),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),

                    // ── Verify Code button ─────────────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _verifying ? null : _submitOtp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4F4D78),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        child: _verifying
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : Text(
                                'Verify Code',
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── Divider with OR ────────────────────────────────────────
                    Row(
                      children: [
                        Expanded(child: Divider(color: Colors.grey.shade300)),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'OR',
                            style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: Colors.grey.shade500),
                          ),
                        ),
                        Expanded(child: Divider(color: Colors.grey.shade300)),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // ── "I clicked the link" button ────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: OutlinedButton.icon(
                        onPressed: _checkingLink ? null : _checkLink,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: Color(0xFF4F4D78), width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        icon: _checkingLink
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.grey.shade400),
                                ),
                              )
                            : const Icon(Icons.link_rounded,
                                color: Color(0xFF4F4D78), size: 18),
                        label: Text(
                          'I clicked the link in my email',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF4F4D78),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Resend ────────────────────────────────────────────────
                    Center(
                      child: TextButton(
                        onPressed:
                            (_resending || _secondsLeft > 0) ? null : _resend,
                        child: _resending
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.grey.shade400,
                                ),
                              )
                            : Text(
                                _secondsLeft > 0
                                    ? 'Resend in $_secondsLeft s'
                                    : 'Resend email',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: _secondsLeft > 0
                                      ? Colors.grey.shade400
                                      : const Color(0xFF604F8E),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                      ),
                    ),

                    const Divider(height: 28),

                    // ── Back to sign in ────────────────────────────────────────
                    Center(
                      child: TextButton.icon(
                        onPressed: () {
                          FirebaseAuth.instance.signOut();
                          Get.offAll(() => const SignInScreen());
                        },
                        icon: const Icon(Icons.arrow_back_ios_rounded,
                            size: 14, color: Color(0xFF604F8E)),
                        label: Text(
                          'Back to Sign In',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF604F8E),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
