import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pulse_hear/features/auth/controllers/auth_controller.dart';
import 'package:pulse_hear/features/auth/domain/models/user_model.dart';
import 'package:pulse_hear/features/auth/screens/sign_in_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  final _formKey = GlobalKey<FormState>();
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  String _countryDialCode = '+966';

  static final RegExp _emailRegex =
      RegExp(r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$');

  String? _nameLocalError;
  String? _phoneLocalError;
  String? _emailLocalError;
  String? _passwordLocalError;
  String? _confirmPasswordLocalError;
  bool _nameTouched = false;
  bool _phoneTouched = false;
  bool _emailTouched = false;
  bool _passwordTouched = false;
  bool _confirmPasswordTouched = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateNameValue(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'enter_full_name'.tr;
    if (v.length < 2) return 'Name must be at least 2 characters';
    if (v.length > 20) return 'Name must be at most 20 characters';
    return null;
  }

  String? _validatePhoneValue(String value) {
    final number = value.trim();
    if (number.isEmpty) return 'enter_phone'.tr;
    if (_countryDialCode == '+966') {
      if (number.length != 9 || !number.startsWith('5')) {
        return 'Saudi numbers must be 9 digits starting with 5';
      }
    } else if (number.length < 7) {
      return 'enter_valid_phone'.tr;
    }
    return null;
  }

  String? _validateEmailValue(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'enter_email'.tr;
    if (!_emailRegex.hasMatch(v)) return 'enter_valid_email'.tr;
    return null;
  }

  String? _validatePasswordValue(String value) {
    if (value.isEmpty) return 'enter_a_password'.tr;
    return null;
  }

  String? _validateConfirmPasswordValue(String value) {
    if (value.isEmpty) return 'confirm_password_empty'.tr;
    if (value != _passwordController.text) return 'passwords_no_match'.tr;
    return null;
  }

  void _onNameChanged(String value) {
    final err = _validateNameValue(value);
    if (err != _nameLocalError || !_nameTouched) {
      setState(() {
        _nameTouched = true;
        _nameLocalError = err;
      });
    }
  }

  void _onPhoneChanged(String value) {
    final err = _validatePhoneValue(value);
    if (err != _phoneLocalError || !_phoneTouched) {
      setState(() {
        _phoneTouched = true;
        _phoneLocalError = err;
      });
    }
  }

  void _onEmailChanged(String value) {
    final err = _validateEmailValue(value);
    if (err != _emailLocalError || !_emailTouched) {
      setState(() {
        _emailTouched = true;
        _emailLocalError = err;
      });
    }
  }

  void _onPasswordChanged(String value) {
    final err = _validatePasswordValue(value);
    if (err != _passwordLocalError || !_passwordTouched) {
      setState(() {
        _passwordTouched = true;
        _passwordLocalError = err;
      });
    }
    // Re-validate confirm password since match check depends on this field.
    if (_confirmPasswordTouched) {
      final cErr =
          _validateConfirmPasswordValue(_confirmPasswordController.text);
      if (cErr != _confirmPasswordLocalError) {
        setState(() => _confirmPasswordLocalError = cErr);
      }
    }
  }

  void _onConfirmPasswordChanged(String value) {
    final err = _validateConfirmPasswordValue(value);
    if (err != _confirmPasswordLocalError || !_confirmPasswordTouched) {
      setState(() {
        _confirmPasswordTouched = true;
        _confirmPasswordLocalError = err;
      });
    }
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

  void _handleSignUp() {
    final nameErr = _validateNameValue(_fullNameController.text);
    final phoneErr = _validatePhoneValue(_phoneController.text);
    final emailErr = _validateEmailValue(_emailController.text);
    var passwordErr = _validatePasswordValue(_passwordController.text);
    final confirmErr =
        _validateConfirmPasswordValue(_confirmPasswordController.text);

    // Strong-password rules only run on submit (typing a single char shouldn't
    // immediately complain). If the password is non-empty but fails the rules,
    // tint the password field red and show the detailed requirements snackbar.
    List<String> pwIssues = const [];
    if (passwordErr == null) {
      pwIssues = _passwordIssues(_passwordController.text);
      if (pwIssues.isNotEmpty) {
        passwordErr = 'Password does not meet requirements';
      }
    }

    setState(() {
      _nameTouched = true;
      _phoneTouched = true;
      _emailTouched = true;
      _passwordTouched = true;
      _confirmPasswordTouched = true;
      _nameLocalError = nameErr;
      _phoneLocalError = phoneErr;
      _emailLocalError = emailErr;
      _passwordLocalError = passwordErr;
      _confirmPasswordLocalError = confirmErr;
    });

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

    if (nameErr != null ||
        phoneErr != null ||
        emailErr != null ||
        passwordErr != null ||
        confirmErr != null) {
      return;
    }

    final fullPhone = '$_countryDialCode${_phoneController.text.trim()}';
    final authController = Get.find<AuthController>();
    authController.register(UserModel(
      name: _fullNameController.text.trim(),
      phone: fullPhone,
      email: _emailController.text.trim().toLowerCase(),
      password: _passwordController.text,
    ));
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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: Colors.red.shade400, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: Colors.red.shade600, width: 1.8),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 18,
      ),
      suffixIcon: suffixIcon,
    );
  }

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
                  Image.asset(
                    'assets/images/logo.png',
                    width: 100,
                    height: 100,
                  ),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      Text(
                        'get_started'.tr,
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 30),

                      // ── Full Name ──────────────────────────────────────────
                      TextFormField(
                        controller: _fullNameController,
                        keyboardType: TextInputType.name,
                        maxLength: 20,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        onChanged: _onNameChanged,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r"[\p{L}\p{M}\s'\-\.]", unicode: true),
                          ),
                        ],
                        decoration: _fieldDecoration(
                          'full_name'.tr,
                          hasError: _nameTouched && _nameLocalError != null,
                        ).copyWith(counterText: ''),
                        validator: (value) =>
                            _validateNameValue(value ?? ''),
                      ),
                      if (_nameTouched && _nameLocalError != null)
                        _errorText(_nameLocalError!),
                      const SizedBox(height: 20),

                      // ── Phone Number with country code ─────────────────────
                      Builder(builder: (_) {
                        final phoneHasError =
                            _phoneTouched && _phoneLocalError != null;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: phoneHasError
                                    ? const Color(0xFFFFEBEE)
                                    : const Color(0xFFF0F0F0),
                                borderRadius: BorderRadius.circular(20),
                                border: phoneHasError
                                    ? Border.all(
                                        color: Colors.red.shade400,
                                        width: 1.5)
                                    : null,
                              ),
                              child: Row(
                                children: [
                                  // Country code picker
                                  CountryCodePicker(
                                    onChanged: (code) {
                                      setState(() {
                                        _countryDialCode =
                                            code.dialCode ?? '+966';
                                      });
                                      // Country code affects phone-format
                                      // rules — re-validate if user already
                                      // interacted with the phone field.
                                      if (_phoneTouched) {
                                        _onPhoneChanged(
                                            _phoneController.text);
                                      }
                                    },
                                    initialSelection: 'SA',
                                    favorite: const ['+966', '+1', '+44'],
                                    showCountryOnly: false,
                                    showOnlyCountryWhenClosed: false,
                                    alignLeft: false,
                                    textStyle: GoogleFonts.poppins(
                                      fontSize: 14,
                                      color: Colors.black87,
                                    ),
                                    padding: EdgeInsets.zero,
                                  ),
                                  // Divider
                                  Container(
                                    width: 1,
                                    height: 28,
                                    color: Colors.grey.shade300,
                                  ),
                                  // Number input
                                  Expanded(
                                    child: TextFormField(
                                      controller: _phoneController,
                                      keyboardType: TextInputType.phone,
                                      inputFormatters: [
                                        FilteringTextInputFormatter
                                            .digitsOnly,
                                      ],
                                      onChanged: _onPhoneChanged,
                                      decoration: InputDecoration(
                                        hintText: '5xxxxxxxx',
                                        hintStyle: GoogleFonts.poppins(
                                          fontSize: 14,
                                          color: Colors.grey,
                                        ),
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        errorBorder: InputBorder.none,
                                        focusedErrorBorder: InputBorder.none,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 18,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (phoneHasError)
                              _errorText(_phoneLocalError!),
                          ],
                        );
                      }),
                      const SizedBox(height: 20),

                      // ── Email ──────────────────────────────────────────────
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        onChanged: _onEmailChanged,
                        decoration: _fieldDecoration(
                          'email'.tr,
                          hasError:
                              _emailTouched && _emailLocalError != null,
                        ),
                        validator: (value) =>
                            _validateEmailValue(value ?? ''),
                      ),
                      if (_emailTouched && _emailLocalError != null)
                        _errorText(_emailLocalError!),
                      const SizedBox(height: 20),

                      // ── Password ───────────────────────────────────────────
                      TextFormField(
                        controller: _passwordController,
                        obscureText: !_isPasswordVisible,
                        autofillHints: const <String>[],
                        enableSuggestions: false,
                        autocorrect: false,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        onChanged: _onPasswordChanged,
                        decoration: _fieldDecoration(
                          'password'.tr,
                          hasError:
                              _passwordTouched && _passwordLocalError != null,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isPasswordVisible
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                              color: Colors.grey,
                            ),
                            onPressed: () => setState(
                                () => _isPasswordVisible = !_isPasswordVisible),
                          ),
                        ),
                        validator: (value) =>
                            _validatePasswordValue(value ?? ''),
                      ),
                      if (_passwordTouched && _passwordLocalError != null)
                        _errorText(_passwordLocalError!),
                      const SizedBox(height: 20),

                      // ── Confirm Password ───────────────────────────────────
                      TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: !_isConfirmPasswordVisible,
                        autofillHints: const <String>[],
                        enableSuggestions: false,
                        autocorrect: false,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        onChanged: _onConfirmPasswordChanged,
                        decoration: _fieldDecoration(
                          'confirm_password'.tr,
                          hasError: _confirmPasswordTouched &&
                              _confirmPasswordLocalError != null,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isConfirmPasswordVisible
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                              color: Colors.grey,
                            ),
                            onPressed: () => setState(() =>
                                _isConfirmPasswordVisible =
                                    !_isConfirmPasswordVisible),
                          ),
                        ),
                        validator: (value) =>
                            _validateConfirmPasswordValue(value ?? ''),
                      ),
                      if (_confirmPasswordTouched &&
                          _confirmPasswordLocalError != null)
                        _errorText(_confirmPasswordLocalError!),
                      const SizedBox(height: 30),

                      // ── Sign Up button ─────────────────────────────────────
                      GetBuilder<AuthController>(builder: (authController) {
                        return SizedBox(
                          width: double.infinity,
                          height: 60,
                          child: ElevatedButton(
                            onPressed: authController.isLoading
                                ? null
                                : _handleSignUp,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF4F4D78),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: authController.isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                          Colors.white),
                                    ),
                                  )
                                : Text(
                                    'sign_up_btn'.tr,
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

                      // ── Sign In link ───────────────────────────────────────
                      Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'have_account_prompt'.tr,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: Colors.black54,
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  Get.to(() => const SignInScreen()),
                              child: Text(
                                'sign_in'.tr,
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
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
