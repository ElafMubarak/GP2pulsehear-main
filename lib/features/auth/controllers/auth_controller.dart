import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:pulse_hear/data/api_checker.dart';
import 'package:pulse_hear/features/auth/domain/models/user_model.dart';
import 'package:pulse_hear/features/auth/domain/services/auth_service_interface.dart';
import 'package:pulse_hear/features/auth/screens/email_verification_screen.dart';
import 'package:pulse_hear/features/auth/screens/sign_in_screen.dart';
import 'package:pulse_hear/features/dashboard/controllers/bottom_menu_controller.dart';

import 'package:pulse_hear/helper/display_helper.dart';

class AuthController extends GetxController implements GetxService {
  final AuthServiceInterface authServiceInterface;
  AuthController({required this.authServiceInterface});
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  bool showNavigationBar = true;

  var hasServerError = false.obs;

  /// One of: 'no_account' | 'wrong_email' | 'wrong_password' | 'unknown' | ''
  RxString loginErrorType = ''.obs;

  void toggleNavigationBar() {
    showNavigationBar = false;
    update();
  }

  Future<void> login(String email, String password) async {
    loginErrorType.value = '';
    _isLoading = true;
    update();

    Response? response = await authServiceInterface.login(
      email: email,
      password: password,
    );

    _isLoading = false;
    update();

    if (response?.statusCode == 200) {
      final emailVerified = response?.body['emailVerified'] as bool? ?? true;
      if (!emailVerified) {
        // Account exists but email not verified — go to verification screen
        Get.to(() => EmailVerificationScreen(email: email));
        return;
      }
      _navigateLogin();
    } else if (response?.statusCode == 401) {
      loginErrorType.value =
          (response?.body['errorType'] as String?) ?? 'unknown';
    } else if (response?.statusCode != 202) {
      ApiChecker.checkApi(response!);
    }

    update();
  }

  Future<void> logOut() async {
    _isLoading = true;
    update();
    Response? response = await authServiceInterface.logOut();
    if (response?.statusCode == 200) {
      Get.back();
      Get.offAll(const SignInScreen());
      showCustomSnackBar('successfully_logout'.tr, isError: false);
    } else if (response != null) {
      ApiChecker.checkApi(response);
    }
    _isLoading = false;
    update();
  }

  Future<void> register(UserModel signUpBody) async {
    _isLoading = true;
    update();
    Response? response =
        await authServiceInterface.registration(signUpBody: signUpBody);
    _isLoading = false;
    update();
    if (response?.statusCode == 200) {
      // Account created and verification email sent — go to verification screen
      Get.to(() => EmailVerificationScreen(email: signUpBody.email));
    } else if (response != null) {
      ApiChecker.checkApi(response);
    }
  }

  Future<bool> sendPasswordResetOtp(String email) async {
    _isLoading = true;
    update();
    final response = await authServiceInterface.resetPassword(email, '');
    _isLoading = false;
    update();
    if (response?.statusCode == 200) return true;
    final msg = response?.body['message'] as String?;
    showCustomSnackBar(
      msg == 'no_account'
          ? 'no_account_found_email'.tr
          : (msg ?? 'failed_send_code'.tr),
    );
    return false;
  }

  Future<bool> verifyPasswordResetOtp(
      String email, String code, String newPassword) async {
    _isLoading = true;
    update();
    final response = await authServiceInterface.verifyPasswordResetOtp(
        email, code, newPassword);
    _isLoading = false;
    update();
    if (response?.statusCode == 200) return true;
    final msg = response?.body['message'] as String? ?? 'invalid_code'.tr;
    showCustomSnackBar(msg);
    return false;
  }

  Future<bool> sendFirebasePasswordReset(String email) async {
    _isLoading = true;
    update();
    final response =
        await authServiceInterface.sendFirebasePasswordReset(email);
    _isLoading = false;
    update();
    return response?.statusCode == 200;
  }

  Future<bool> adminResetPassword(String email, String newPassword) async {
    _isLoading = true;
    update();
    final response =
        await authServiceInterface.adminResetPassword(email, newPassword);
    _isLoading = false;
    update();
    if (response?.statusCode == 200) return true;
    final msg =
        response?.body['message'] as String? ?? 'failed_reset_password'.tr;
    showCustomSnackBar(msg);
    return false;
  }

  Future<bool> resendVerificationOtp() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    _isLoading = true;
    update();
    final response = await authServiceInterface.resendVerificationOtp(
      user.uid,
      user.email ?? '',
      user.displayName ?? 'User',
    );
    _isLoading = false;
    update();
    return response?.statusCode == 200;
  }

  Future<bool> verifyEmailOtp(String code) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    _isLoading = true;
    update();
    final response = await authServiceInterface.verifyEmailOtp(uid, code);
    _isLoading = false;
    update();
    if (response?.statusCode == 200) return true;
    final msg = response?.body['message'] as String? ?? 'invalid_code'.tr;
    showCustomSnackBar(msg);
    return false;
  }

  void _navigateLogin() {
    Get.find<BottomMenuController>().resetNavBar();
    Get.find<BottomMenuController>().navigateToDashboard();
  }

  Future<void> resetPassword(String email, String password) async {
    _isLoading = true;
    update();
    Response? response =
        await authServiceInterface.resetPassword(email, password);
    if (response?.statusCode == 200) {
      showCustomSnackBar('password_change_successfully'.tr, isError: false);
      Get.offAll(() => const SignInScreen());
    } else if (response != null) {
      showCustomSnackBar(response.body['message']);
    }
    _isLoading = false;
    update();
  }

  Future<void> changePassword(String password, String newPassword) async {
    _isLoading = true;
    update();
    Response? response =
        await authServiceInterface.changePassword(password, newPassword);
    if (response?.statusCode == 200) {
      Get.back();
      showCustomSnackBar('password_change_successfully'.tr, isError: false);
    } else if (response != null) {
      ApiChecker.checkApi(response);
    }
    _isLoading = false;
    update();
  }
}
