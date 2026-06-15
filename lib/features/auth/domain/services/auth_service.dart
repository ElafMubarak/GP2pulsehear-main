import 'package:pulse_hear/features/auth/domain/models/user_model.dart';
import 'package:pulse_hear/features/auth/domain/repositories/auth_repository_interface.dart';
import 'package:pulse_hear/features/auth/domain/services/auth_service_interface.dart';

class AuthService implements AuthServiceInterface {

  final AuthRepositoryInterface authRepositoryInterface;

  AuthService({required this.authRepositoryInterface});

  // ===================== LOGIN =====================
  @override
  Future login({required String email, required String password}) async {
    return await authRepositoryInterface.login(
      email: email,
      password: password,
    );
  }


  @override
  Future logOut() async {
    return await authRepositoryInterface.logOut();
  }

  @override
  Future registration({required UserModel signUpBody}) async {
    return await authRepositoryInterface.registration(signUpBody: signUpBody);
  }


  // ===================== EMAIL =====================
  @override
  Future resetPassword(String email, String password) async {
    return await authRepositoryInterface.resetPassword(email, password);
  }

  @override
  Future changePassword(String oldPassword, String password) async {
    return await authRepositoryInterface.changePassword(oldPassword, password);
  }

  @override
  Future resendVerificationOtp(String uid, String email, String name) async {
    return await authRepositoryInterface.resendVerificationOtp(uid, email, name);
  }

  @override
  Future verifyEmailOtp(String uid, String code) async {
    return await authRepositoryInterface.verifyEmailOtp(uid, code);
  }

  @override
  Future verifyPasswordResetOtp(
      String email, String code, String newPassword) async {
    return await authRepositoryInterface.verifyPasswordResetOtp(
        email, code, newPassword);
  }

  @override
  Future sendFirebasePasswordReset(String email) async {
    return await authRepositoryInterface.sendFirebasePasswordReset(email);
  }

  @override
  Future adminResetPassword(String email, String newPassword) async {
    return await authRepositoryInterface.adminResetPassword(email, newPassword);
  }
}
