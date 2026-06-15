import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:pulse_hear/features/auth/controllers/auth_controller.dart';
import 'package:pulse_hear/features/auth/screens/sign_up_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isPasswordVisible = false;

  static final RegExp _emailRegex =
      RegExp(r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$');

  String? _emailLocalError;
  String? _passwordLocalError;
  bool _emailTouched = false;
  bool _passwordTouched = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearError() {
    Get.find<AuthController>().loginErrorType.value = '';
  }

  String? _validateEmailValue(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'enter_email'.tr;
    if (!_emailRegex.hasMatch(v)) return 'enter_valid_email'.tr;
    return null;
  }

  String? _validatePasswordValue(String value) {
    if (value.isEmpty) return 'enter_password'.tr;
    return null;
  }

  void _onEmailChanged(String value) {
    final loginErr = Get.find<AuthController>().loginErrorType.value;
    if (loginErr == 'wrong_email' ||
        loginErr == 'wrong_password' ||
        loginErr == 'no_account') {
      _clearError();
    }
    final err = _validateEmailValue(value);
    if (err != _emailLocalError || !_emailTouched) {
      setState(() {
        _emailTouched = true;
        _emailLocalError = err;
      });
    }
  }

  void _onPasswordChanged(String value) {
    final loginErr = Get.find<AuthController>().loginErrorType.value;
    if (loginErr == 'wrong_email' ||
        loginErr == 'wrong_password' ||
        loginErr == 'no_account') {
      _clearError();
    }
    final err = _validatePasswordValue(value);
    if (err != _passwordLocalError || !_passwordTouched) {
      setState(() {
        _passwordTouched = true;
        _passwordLocalError = err;
      });
    }
  }

  void _handleSignIn() {
    _clearError();
    final emailErr = _validateEmailValue(_emailController.text);
    final pwdErr = _validatePasswordValue(_passwordController.text);
    setState(() {
      _emailTouched = true;
      _passwordTouched = true;
      _emailLocalError = emailErr;
      _passwordLocalError = pwdErr;
    });
    if (!_formKey.currentState!.validate()) return;
    Get.find<AuthController>().login(
      _emailController.text.trim(),
      _passwordController.text.trim(),
    );
  }

  void _handleForgotPassword() {
    _clearError();
    final email = _emailController.text.trim();
    final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$');
    if (email.isEmpty || !emailRegex.hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('enter_email'.tr),
          backgroundColor: const Color(0xFF4F4D78),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ),
      );
      return;
    }
    Get.to(() => ForgotPasswordScreen(prefilledEmail: email));
  }

  InputDecoration _fieldDecoration(
    String hint, {
    bool hasError = false,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: hasError ? const Color(0xFFFFEBEE) : const Color(0xFFF0F0F0),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: hasError
            ? BorderSide(color: Colors.red.shade400, width: 1.5)
            : BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: hasError
            ? BorderSide(color: Colors.red.shade600, width: 1.8)
            : const BorderSide(color: Color(0xFF4F4D78), width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      suffixIcon: suffixIcon,
    );
  }

  Widget _errorText(String message) => Padding(
        padding: const EdgeInsets.only(top: 6, left: 16),
        child: Text(
          message,
          style: TextStyle(
            color: Colors.red.shade600,
            fontSize: 12,
            fontFamily: GoogleFonts.poppins().fontFamily,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF191834),
      body: Column(
        children: [
          // Top 30% — Dark Navy with logo
          Expanded(
            flex: 3,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/images/logo.png', width: 100, height: 100),
                  const SizedBox(height: 10),
                  Text(
                    'app_name'.tr,
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom 70% — White Card
          Expanded(
            flex: 7,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(30),
                child: Form(
                  key: _formKey,
                  child: Obx(() {
                    final authController = Get.find<AuthController>();
                    final errorType = authController.loginErrorType.value;

                    final credentialError = errorType == 'wrong_email' ||
                        errorType == 'wrong_password' ||
                        errorType == 'no_account';
                    final emailHasError = credentialError ||
                        (_emailTouched && _emailLocalError != null);
                    final passwordHasError = credentialError ||
                        (_passwordTouched && _passwordLocalError != null);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        Text(
                          'welcome_back'.tr,
                          style: GoogleFonts.poppins(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 30),

                        // ── Email field ───────────────────────────────────
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          onChanged: _onEmailChanged,
                          decoration: _fieldDecoration(
                            'email'.tr,
                            hasError: emailHasError,
                          ),
                          validator: (value) =>
                              _validateEmailValue(value ?? ''),
                        ),
                        if (credentialError)
                          _errorText('email_or_password_incorrect'.tr)
                        else if (_emailTouched && _emailLocalError != null)
                          _errorText(_emailLocalError!),
                        const SizedBox(height: 20),

                        // ── Password field ────────────────────────────────
                        TextFormField(
                          controller: _passwordController,
                          obscureText: !_isPasswordVisible,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          onChanged: _onPasswordChanged,
                          decoration: _fieldDecoration(
                            'password'.tr,
                            hasError: passwordHasError,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _isPasswordVisible
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                color: Colors.grey,
                              ),
                              onPressed: () => setState(() =>
                                  _isPasswordVisible = !_isPasswordVisible),
                            ),
                          ),
                          validator: (value) =>
                              _validatePasswordValue(value ?? ''),
                        ),
                        if (credentialError)
                          _errorText('email_or_password_incorrect'.tr)
                        else if (_passwordTouched &&
                            _passwordLocalError != null)
                          _errorText(_passwordLocalError!),
                        const SizedBox(height: 10),

                        // ── Forgot password ───────────────────────────────
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _handleForgotPassword,
                            child: Text(
                              'forgot_password'.tr,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: const Color(0xFF604F8E),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // ── Sign In button ────────────────────────────────
                        GetBuilder<AuthController>(builder: (ctrl) {
                          return SizedBox(
                            width: double.infinity,
                            height: 60,
                            child: ElevatedButton(
                              onPressed: ctrl.isLoading ? null : _handleSignIn,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4F4D78),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              child: ctrl.isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                                Colors.white),
                                      ),
                                    )
                                  : Text(
                                      'sign_in_btn'.tr,
                                      style: GoogleFonts.sarala(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          );
                        }),
                        const SizedBox(height: 20),

                        // ── Sign Up link ──────────────────────────────────
                        Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'no_account_prompt'.tr,
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: Colors.black54,
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  _clearError();
                                  Get.to(() => const SignUpScreen());
                                },
                                child: Text(
                                  'sign_up'.tr,
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF604F8E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Forgot Password — Step 1: email  Step 2: OTP  Step 3: send reset link
// ─────────────────────────────────────────────────────────────────────────────
class ForgotPasswordScreen extends StatefulWidget {
  final String? prefilledEmail;
  const ForgotPasswordScreen({super.key, this.prefilledEmail});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static const int _otpLength = 6;
  static const int _resendCooldown = 60;

  // Step 1 — email
  final _emailCtrl = TextEditingController();
  final _emailFormKey = GlobalKey<FormState>();

  // Step 2 — OTP field
  final PinInputController _pinController = PinInputController();

  // Step 3 — new password fields
  final _newPasswordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  final _passwordFormKey = GlobalKey<FormState>();
  bool _passwordVisible = false;
  bool _confirmPasswordVisible = false;

  bool _step2 = false;
  bool _step3 = false;
  String _sentToEmail = '';
  String? _otpError;
  bool _submitting = false;
  int _secondsLeft = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // If email was pre-filled from the sign-in screen, auto-send OTP on open.
    if (widget.prefilledEmail != null && widget.prefilledEmail!.isNotEmpty) {
      _emailCtrl.text = widget.prefilledEmail!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _sendCode());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _emailCtrl.dispose();
    _pinController.dispose();
    _newPasswordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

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

  Future<void> _sendCode() async {
    if (!_emailFormKey.currentState!.validate()) return;
    final email = _emailCtrl.text.trim().toLowerCase();
    final ok = await Get.find<AuthController>().sendPasswordResetOtp(email);
    if (!mounted) return;
    if (ok) {
      setState(() {
        _step2 = true;
        _sentToEmail = email;
      });
      _startCooldown();
    }
  }

  Future<void> _resend() async {
    setState(() => _secondsLeft = 0);
    await _sendCode();
  }

  Future<void> _verifyOtp() async {
    final code = _pinController.text;
    if (code.length < _otpLength) {
      setState(() => _otpError = 'Please enter all 6 digits');
      _pinController.triggerError();
      return;
    }
    setState(() { _submitting = true; _otpError = null; });
    final ok = await Get.find<AuthController>()
        .verifyPasswordResetOtp(_sentToEmail, code, '');
    if (!mounted) return;
    if (ok) {
      // OTP verified — proceed to step 3 where user triggers the reset link
      setState(() { _step2 = false; _step3 = true; _submitting = false; });
    } else {
      setState(() {
        _submitting = false;
        _otpError = 'Incorrect or expired code. Please try again.';
      });
      _pinController.triggerError();
      _pinController.clear();
    }
  }

  List<String> _passwordIssues(String value) {
    final issues = <String>[];
    if (value.isEmpty) {
      issues.add('Password is required');
      return issues;
    }
    if (value.length < 8) issues.add('At least 8 characters');
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      issues.add('At least 1 uppercase letter');
    }
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      issues.add('At least 1 lowercase letter');
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) issues.add('At least 1 number');
    if (!RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-+=\[\]\\;/`~]').hasMatch(value)) {
      issues.add('At least 1 special character');
    }
    return issues;
  }

  Future<void> _submitNewPassword() async {
    final pwIssues = _passwordIssues(_newPasswordCtrl.text);
    if (pwIssues.isNotEmpty) {
      Get.snackbar(
        'Password does not meet requirements',
        pwIssues.map((e) => '• $e').join('\n'),
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red.shade100,
        colorText: Colors.black87,
        duration: const Duration(seconds: 4),
        margin: const EdgeInsets.all(12),
        borderRadius: 12,
      );
      return;
    }
    if (!_passwordFormKey.currentState!.validate()) return;
    if (_newPasswordCtrl.text != _confirmPasswordCtrl.text) {
      Get.snackbar('Error', 'Passwords do not match',
          backgroundColor: Colors.red.shade400,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          borderRadius: 14);
      return;
    }
    setState(() => _submitting = true);
    final ok = await Get.find<AuthController>()
        .adminResetPassword(_sentToEmail, _newPasswordCtrl.text);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      Get.back();
      Get.snackbar(
        'Password updated',
        'You can now sign in with your new password.',
        backgroundColor: const Color(0xFF191834),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        borderRadius: 14,
        duration: const Duration(seconds: 5),
        icon: const Icon(Icons.check_circle_outline, color: Colors.white),
      );
    }
  }

  Widget _buildPinField() {
    return MaterialPinField(
      length: _otpLength,
      pinController: _pinController,
      keyboardType: TextInputType.number,
      autoFocus: true,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      theme: MaterialPinTheme(
        shape: MaterialPinShape.outlined,
        cellSize: const Size(48, 58),
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        textStyle: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: Color(0xFF191834),
        ),
        cursorColor: const Color(0xFF4F4D78),
        borderColor: const Color(0xFFCBD5E1),
        focusedBorderColor: const Color(0xFF4F4D78),
        filledFillColor: const Color(0xFFECEBF8),
        errorBorderColor: Colors.red,
        errorFillColor: Colors.red.shade50,
      ),
      onChanged: (val) {
        if (_otpError != null) setState(() => _otpError = null);
      },
      onCompleted: (val) => _verifyOtp(),
    );
  }

  InputDecoration _fieldDeco(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFF0F0F0),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide:
                const BorderSide(color: Color(0xFF4F4D78), width: 1.5)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF191834),
      body: Column(
        children: [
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
                    child: const Icon(Icons.lock_reset_rounded,
                        color: Colors.white, size: 44),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Reset Password',
                    style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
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
                child: _step3
                    ? _buildStep3()
                    : _step2
                        ? _buildStep2()
                        : _buildStep1(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Step 1: email entry ───────────────────────────────────────────────────
  Widget _buildStep1() {
    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Forgot your password?',
              style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF191834))),
          const SizedBox(height: 8),
          Text(
            "Enter your email address and we'll send you a 6-digit verification code.",
            style: GoogleFonts.poppins(
                fontSize: 13, color: Colors.grey.shade600, height: 1.5),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: _fieldDeco('Email address'),
            style: GoogleFonts.poppins(fontSize: 14),
            validator: (v) {
              final val = v?.trim() ?? '';
              if (val.isEmpty) return 'Please enter your email';
              final re = RegExp(
                  r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$');
              if (!re.hasMatch(val)) return 'Please enter a valid email';
              return null;
            },
          ),
          const SizedBox(height: 24),
          GetBuilder<AuthController>(builder: (ctrl) {
            return SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: ctrl.isLoading ? null : _sendCode,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F4D78),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                child: ctrl.isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white)))
                    : Text('Send Code',
                        style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
              ),
            );
          }),
          const SizedBox(height: 16),
          Center(
            child: TextButton.icon(
              onPressed: () => Get.back(),
              icon: const Icon(Icons.arrow_back_ios_rounded,
                  size: 14, color: Color(0xFF604F8E)),
              label: Text('Back to Sign In',
                  style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF604F8E))),
            ),
          ),
        ],
      ),
    );
  }

  // ── Step 2: OTP entry ─────────────────────────────────────────────────────
  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Enter verification code',
            style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF191834))),
        const SizedBox(height: 8),
        Text('We sent a 6-digit code to:',
            style: GoogleFonts.poppins(
                fontSize: 13, color: Colors.grey.shade600)),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
              color: const Color(0xFFF0F2F8),
              borderRadius: BorderRadius.circular(12)),
          child: Text(_sentToEmail,
              style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF191834))),
        ),
        const SizedBox(height: 24),
        _buildPinField(),
        if (_otpError != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.error_outline,
                  size: 14, color: Colors.red.shade600),
              const SizedBox(width: 6),
              Text(_otpError!,
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: Colors.red.shade600)),
            ],
          ),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: _submitting ? null : _verifyOtp,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F4D78),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Colors.white)))
                : Text('Verify Code',
                    style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white)),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: (_submitting || _secondsLeft > 0) ? null : _resend,
            child: Text(
              _secondsLeft > 0
                  ? 'Resend in $_secondsLeft s'
                  : 'Resend code',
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
        Center(
          child: TextButton.icon(
            onPressed: () {
              _pinController.clear();
              setState(() { _step2 = false; _otpError = null; });
            },
            icon: const Icon(Icons.arrow_back_ios_rounded,
                size: 14, color: Color(0xFF604F8E)),
            label: Text('Change email',
                style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF604F8E))),
          ),
        ),
      ],
    );
  }

  InputDecoration _pwDecoration(String hint, {Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF0F0F0),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFF4F4D78), width: 1.5),
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      suffixIcon: suffix,
    );
  }

  // ── Step 3: set new password directly in the app ────────────────────────
  Widget _buildStep3() {
    return Form(
      key: _passwordFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Set a new password',
              style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF191834))),
          const SizedBox(height: 8),
          Text(
            'Enter your new password for $_sentToEmail',
            style: GoogleFonts.poppins(
                fontSize: 13, color: Colors.grey.shade600, height: 1.5),
          ),
          const SizedBox(height: 20),

          // New password
          TextFormField(
            controller: _newPasswordCtrl,
            obscureText: !_passwordVisible,
            decoration: _pwDecoration(
              'New password',
              suffix: IconButton(
                icon: Icon(
                    _passwordVisible
                        ? Icons.visibility
                        : Icons.visibility_off,
                    color: Colors.grey),
                onPressed: () => setState(
                    () => _passwordVisible = !_passwordVisible),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Please enter a password';
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Confirm password
          TextFormField(
            controller: _confirmPasswordCtrl,
            obscureText: !_confirmPasswordVisible,
            decoration: _pwDecoration(
              'Confirm password',
              suffix: IconButton(
                icon: Icon(
                    _confirmPasswordVisible
                        ? Icons.visibility
                        : Icons.visibility_off,
                    color: Colors.grey),
                onPressed: () => setState(() =>
                    _confirmPasswordVisible = !_confirmPasswordVisible),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Please confirm password';
              if (v != _newPasswordCtrl.text) return 'Passwords do not match';
              return null;
            },
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submitNewPassword,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F4D78),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white)))
                  : Text('Save New Password',
                      style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton.icon(
              onPressed: () => Get.back(),
              icon: const Icon(Icons.arrow_back_ios_rounded,
                  size: 14, color: Color(0xFF604F8E)),
              label: Text('Back to Sign In',
                  style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF604F8E))),
            ),
          ),
        ],
      ),
    );
  }
}
