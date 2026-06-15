import 'package:pulse_hear/features/auth/domain/models/user_model.dart';

abstract class AuthRepositoryInterface {

  // ============== LOGIN / REGISTER ==============
  Future<dynamic> login({required String email, required String password});
  Future<dynamic> logOut();
  Future<dynamic> registration({required UserModel signUpBody});

  // ============== EMAIL ONLY ==============
  Future<dynamic> resetPassword(String email, String password);
  Future<dynamic> changePassword(String oldPassword, String password);
  Future<dynamic> resendVerificationOtp(String uid, String email, String name);
  Future<dynamic> verifyEmailOtp(String uid, String code);
  Future<dynamic> verifyPasswordResetOtp(String email, String code, String newPassword);
  Future<dynamic> sendFirebasePasswordReset(String email);
  Future<dynamic> adminResetPassword(String email, String newPassword);
}
