import 'package:get/get.dart';
import 'package:pulse_hear/features/auth/domain/models/error_response.dart';
import 'package:pulse_hear/features/auth/screens/sign_in_screen.dart';

import 'package:pulse_hear/helper/display_helper.dart';

String mapFirebaseAuthError(String code, [String? msg]) {
  switch (code) {
    case 'email-already-in-use':
      return 'fb_email_in_use'.tr;
    case 'invalid-email':
      return 'fb_invalid_email'.tr;
    case 'weak-password':
      return 'fb_weak_password'.tr;
    case 'operation-not-allowed':
      return 'fb_op_not_allowed'.tr;
    case 'user-disabled':
      return 'fb_user_disabled'.tr;
    case 'user-not-found':
      return 'fb_user_not_found'.tr;
    case 'wrong-password':
    case 'invalid-credential':
    case 'INVALID_LOGIN_CREDENTIALS':
      return 'fb_wrong_password'.tr;
    case 'too-many-requests':
      return 'fb_too_many_requests'.tr;
    case 'network-request-failed':
      return 'fb_network_failed'.tr;
    case 'requires-recent-login':
      return 'fb_requires_recent_login'.tr;
    case 'invalid-verification-code':
      return 'fb_invalid_verification_code'.tr;
    case 'invalid-verification-id':
    case 'session-expired':
      return 'fb_session_expired'.tr;
    case 'expired-action-code':
    case 'invalid-action-code':
      return 'fb_action_code_invalid'.tr;
    case 'account-exists-with-different-credential':
      return 'fb_account_exists_diff_credential'.tr;
    default:
      return msg ?? 'fb_unexpected_error'.tr;
  }
}

@Deprecated('Use mapFirebaseAuthError — returns localized message based on current locale.')
String mapFirebaseAuthErrorToAr(String code, [String? msg]) =>
    mapFirebaseAuthError(code, msg);

class ApiChecker {
  static void checkApi(Response response) {
    if (response.statusCode == 401) {
   
      Get.offAll(() => const SignInScreen());
    } else if (response.statusCode == 403) {
      ErrorResponse errorResponse;
      errorResponse = ErrorResponse.fromJson(response.body);
      if (errorResponse.errors != null && errorResponse.errors!.isNotEmpty) {
        showCustomSnackBar(errorResponse.errors![0].message!);
      } else {
        showCustomSnackBar(response.body['message']);
      }
    } else if (response.statusCode == 422) {
      ErrorResponse errorResponse;
      errorResponse = ErrorResponse.fromJson(response.body);
      if (errorResponse.errors != null && errorResponse.errors!.isNotEmpty) {
        showCustomSnackBar(errorResponse.errors![0].message!);
      } else {
        showCustomSnackBar(response.body['message']);
      }
    } else if (response.statusCode == 500) {
      showCustomSnackBar(response.statusText ?? 'server_error'.tr);
    } else if (response.statusCode == 400) {
      // حاول قراءة الرسالة من body ثم fallback
      final body = response.body;
      if (body is Map &&
          body['message'] != null &&
          body['message'].toString().trim().isNotEmpty) {
        showCustomSnackBar(body['message']);
      } else if (response.statusText != null &&
          response.statusText!.trim().isNotEmpty) {
        showCustomSnackBar(response.statusText!);
      } else {
        showCustomSnackBar('request_failed'.tr);
      }
    } else {
      showCustomSnackBar(response.statusText ?? 'unknown_error'.tr);
    }
  }
}
