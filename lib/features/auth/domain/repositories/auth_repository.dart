import 'dart:convert';
import 'dart:math';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:pulse_hear/data/api_checker.dart';
import 'package:pulse_hear/features/auth/domain/models/user_model.dart';
import 'package:pulse_hear/features/auth/domain/repositories/auth_repository_interface.dart';
import 'package:pulse_hear/util/app_constants.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository implements AuthRepositoryInterface {
  final SharedPreferences sharedPreferences;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  AuthRepository({required this.sharedPreferences});

  // ===================== LOGIN =====================
  @override
  Future<Response?> login({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final token = await cred.user!.getIdToken();

      // Firebase link-based verification takes priority; fall back to our
      // Firestore flag which is set when the user enters the OTP code.
      bool emailVerified = cred.user!.emailVerified;
      if (!emailVerified) {
        try {
          final doc = await _db.collection('users').doc(cred.user!.uid).get();
          emailVerified = doc.data()?['emailVerified'] as bool? ?? false;
        } catch (_) {}
      }

      return Response(
        statusCode: 200,
        body: {
          'data': {'token': token, 'is_phone_verified': 1},
          'emailVerified': emailVerified,
        },
      );
    } on FirebaseAuthException catch (e) {
      final errorType = await _resolveLoginError(e, email);
      return Response(
          statusCode: 401, body: {'message': e.message, 'errorType': errorType});
    } catch (e) {
      return Response(statusCode: 500, body: {'message': e.toString()});
    }
  }



  Future<String> _resolveLoginError(FirebaseAuthException e, String email) async {
    switch (e.code) {
      case 'user-not-found':
        return 'no_account';
      case 'wrong-password':
        return 'wrong_password';
      case 'invalid-email':
        return 'wrong_email';
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        // Firebase v10+ merges wrong-email and wrong-password into invalid-credential.
        // Look up the email in Firestore to decide which one it actually was.
        // NOTE: this requires firestore.rules to allow an unauthenticated
        // email-filtered list on /users (see the `allow list` rule).
        // Normalize the email to match how it's stored at registration.
        try {
          final normalized = email.trim().toLowerCase();
          final snap = await _db
              .collection('users')
              .where('email', isEqualTo: normalized)
              .limit(1)
              .get();
          return snap.docs.isEmpty ? 'no_account' : 'wrong_password';
        } catch (_) {
          // If the lookup itself fails (e.g. rules deny the query), fall back
          // to no_account so the UI doesn't falsely claim the email exists.
          return 'no_account';
        }
      default:
        return 'unknown';
    }
  }

  // ===================== REGISTER =====================
  @override
  Future<Response?> registration({required UserModel signUpBody}) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: signUpBody.email,
        password: signUpBody.password ?? '',
      );

      // Generate 6-digit OTP
      final otp = (100000 + Random.secure().nextInt(900000)).toString();
      final expiresAt = DateTime.now().add(const Duration(minutes: 15));

      await _db.collection('users').doc(cred.user!.uid).set({
        'name': signUpBody.name,
        'email': signUpBody.email.trim().toLowerCase(),
        'phone': signUpBody.phone,
        'role': 'user',
        'emailVerified': false,
        'emailOtp': {
          'code': otp,
          'expiresAt': Timestamp.fromDate(expiresAt),
          'used': false,
        },
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Send a single branded Resend email with both the code AND a note
      // to use the code. We no longer use Firebase's built-in
      // sendEmailVerification() because those emails land in spam.
      await _sendOtpEmail(signUpBody.email, signUpBody.name, otp);

      return Response(statusCode: 200, body: {'message': 'verification_sent'});
    } on FirebaseAuthException catch (e) {
      return Response(
          statusCode: 400,
          body: {'message': mapFirebaseAuthError(e.code, e.message)});
    } catch (e) {
      return Response(statusCode: 500, body: {'message': e.toString()});
    }
  }

  // ===================== RESEND EMAIL VERIFICATION OTP =====================
  @override
  Future<Response?> resendVerificationOtp(String uid, String email, String name) async {
    try {
      final otp = (100000 + Random.secure().nextInt(900000)).toString();
      final expiresAt = DateTime.now().add(const Duration(minutes: 15));
      await _db.collection('users').doc(uid).update({
        'emailOtp': {
          'code': otp,
          'expiresAt': Timestamp.fromDate(expiresAt),
          'used': false,
        },
      });
      await _sendOtpEmail(email, name, otp);
      return const Response(statusCode: 200, body: {'message': 'sent'});
    } catch (e) {
      return Response(statusCode: 500, body: {'message': e.toString()});
    }
  }

  // ===================== VERIFY EMAIL OTP =====================
  @override
  Future<Response?> verifyEmailOtp(String uid, String code) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      final data = doc.data();
      if (data == null) {
        return Response(statusCode: 404, body: {'message': 'User not found'});
      }

      final otpData = data['emailOtp'] as Map<String, dynamic>?;
      if (otpData == null) {
        return Response(statusCode: 400, body: {'message': 'No OTP found'});
      }

      final storedCode = otpData['code'] as String? ?? '';
      final used = otpData['used'] as bool? ?? false;
      final expiresAt = (otpData['expiresAt'] as Timestamp).toDate();

      if (used) {
        return Response(statusCode: 400, body: {'message': 'Code already used'});
      }
      if (DateTime.now().isAfter(expiresAt)) {
        return Response(statusCode: 400, body: {'message': 'Code expired'});
      }
      if (storedCode != code.trim()) {
        return Response(statusCode: 400, body: {'message': 'Invalid code'});
      }

      // Mark as verified in Firestore
      await _db.collection('users').doc(uid).update({
        'emailVerified': true,
        'emailOtp.used': true,
      });

      return Response(statusCode: 200, body: {'message': 'verified'});
    } catch (e) {
      return Response(statusCode: 500, body: {'message': e.toString()});
    }
  }

  // ===================== SEND OTP EMAIL =====================
  Future<void> _sendOtpEmail(String to, String name, String otp) async {
    try {
      final html = '''
<!DOCTYPE html>
<html lang="en">
<head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1"></head>
<body style="margin:0;padding:0;font-family:Arial,sans-serif;background:#f4f4f4;">
  <table width="100%" cellpadding="0" cellspacing="0" style="background:#f4f4f4;padding:20px 0;">
    <tr><td align="center">
      <table width="600" cellpadding="0" cellspacing="0" style="background:#ffffff;border-radius:8px;overflow:hidden;">
        <tr><td style="background:#191834;padding:24px 30px;">
          <h2 style="margin:0;color:#ffffff;font-size:20px;">Confirm your PulseHear account</h2>
        </td></tr>
        <tr><td style="padding:32px 30px;color:#333333;font-size:15px;line-height:1.8;">
          <p>Hello <strong>$name</strong>,</p>
          <p>Welcome to PulseHear. Enter the code below in the app to confirm your email address. It expires in 15 minutes.</p>
          <div style="text-align:center;margin:32px 0;">
            <span style="display:inline-block;letter-spacing:12px;font-size:40px;font-weight:bold;color:#4F4D78;background:#F0F0F8;padding:18px 32px;border-radius:12px;">$otp</span>
          </div>
          <p style="color:#777;font-size:13px;">Didn't create a PulseHear account? You can ignore this email.</p>
        </td></tr>
        <tr><td style="background:#f9f9f9;padding:14px 30px;font-size:12px;color:#aaaaaa;text-align:center;">
          &copy; PulseHear &nbsp;|&nbsp; You received this because you signed up.
        </td></tr>
      </table>
    </td></tr>
  </table>
</body>
</html>''';

      await http.post(
        Uri.parse('https://api.resend.com/emails'),
        headers: {
          'Authorization': 'Bearer ${AppConstants.resendApiKey}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'from': AppConstants.resendFromEmail,
          'reply_to': 'alert@pulsehearemergency.space',
          'to': [to],
          'subject': 'Your PulseHear verification code',
          'text':
              'Hello $name,\n\n'
              'Your PulseHear email verification code is: $otp\n\n'
              'This code expires in 15 minutes.\n\n'
              'If you did not create a PulseHear account, please ignore this email.\n\n'
              '— The PulseHear Team\n'
              'pulsehearemergency.space',
          'html': html,
          'headers': {
            'X-Entity-Ref-ID': 'otp-verify-$to',
          },
        }),
      ).timeout(const Duration(seconds: 15));
    } catch (_) {
      // Non-fatal
    }
  }

  // ===================== LOGOUT =====================
  @override
  Future<Response?> logOut() async {
    try {
      await _auth.signOut();
   
      return Response(statusCode: 200, body: {'message': 'ok'});
    } catch (e) {
      return Response(statusCode: 500, body: {'message': e.toString()});
    }
  }

  // ===================== EMAIL RESET =====================
  // OTP is stored in SharedPreferences — no Firestore query needed,
  // so this works for unauthenticated users without any permission issues.
  static const String _kResetOtpKey    = '_pw_reset_otp';
  static const String _kResetEmailKey  = '_pw_reset_email';
  static const String _kResetExpiryKey = '_pw_reset_expiry';

  /// Step 1 — generate OTP, save locally, send via Resend.
  /// [password] param is unused (legacy interface signature).
  @override
  Future<Response?> resetPassword(String email, String password) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final otp = (100000 + Random.secure().nextInt(900000)).toString();
      final expiresAt = DateTime.now()
          .add(const Duration(minutes: 15))
          .millisecondsSinceEpoch;

      // Store OTP locally — no Firestore read needed
      await sharedPreferences.setString(_kResetOtpKey, otp);
      await sharedPreferences.setString(_kResetEmailKey, normalizedEmail);
      await sharedPreferences.setInt(_kResetExpiryKey, expiresAt);

      // Fire-and-forget — if Resend fails the user can resend
      await _sendPasswordResetEmail(normalizedEmail, 'User', otp);

      return const Response(statusCode: 200, body: {'message': 'email_sent'});
    } catch (e) {
      return Response(statusCode: 500, body: {'message': e.toString()});
    }
  }

  /// Step 2 — validate OTP locally, then trigger Firebase reset email.
  @override
  Future<Response?> verifyPasswordResetOtp(
      String email, String code, String newPassword) async {
    try {
      final storedCode  = sharedPreferences.getString(_kResetOtpKey) ?? '';
      final storedEmail = sharedPreferences.getString(_kResetEmailKey) ?? '';
      final expiryMs    = sharedPreferences.getInt(_kResetExpiryKey) ?? 0;

      final normalizedEmail = email.trim().toLowerCase();

      if (storedCode.isEmpty || storedEmail.isEmpty) {
        return const Response(statusCode: 400, body: {'message': 'No reset request found. Please request a new code.'});
      }
      if (storedEmail != normalizedEmail) {
        return const Response(statusCode: 400, body: {'message': 'Email does not match the one the code was sent to.'});
      }
      if (DateTime.now().millisecondsSinceEpoch > expiryMs) {
        return const Response(statusCode: 400, body: {'message': 'Code expired. Please request a new one.'});
      }
      if (storedCode != code.trim()) {
        return const Response(statusCode: 400, body: {'message': 'Invalid code'});
      }

      // Clear stored OTP so it can't be reused
      await sharedPreferences.remove(_kResetOtpKey);
      await sharedPreferences.remove(_kResetEmailKey);
      await sharedPreferences.remove(_kResetExpiryKey);

      return const Response(statusCode: 200, body: {'message': 'otp_verified'});
    } catch (e) {
      return Response(statusCode: 500, body: {'message': e.toString()});
    }
  }

  // ── Password reset OTP email ──────────────────────────────────────────────
  Future<void> _sendPasswordResetEmail(
      String to, String name, String otp) async {
    try {
      final html = '''
<!DOCTYPE html>
<html lang="en">
<head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1"></head>
<body style="margin:0;padding:0;font-family:Arial,sans-serif;background:#f4f4f4;">
  <table width="100%" cellpadding="0" cellspacing="0" style="background:#f4f4f4;padding:20px 0;">
    <tr><td align="center">
      <table width="600" cellpadding="0" cellspacing="0" style="background:#ffffff;border-radius:8px;overflow:hidden;">
        <tr><td style="background:#191834;padding:24px 30px;">
          <h2 style="margin:0;color:#ffffff;font-size:20px;">Password Reset Request</h2>
        </td></tr>
        <tr><td style="padding:32px 30px;color:#333333;font-size:15px;line-height:1.8;">
          <p>We received a request to reset your PulseHear password.</p>
          <p>Enter the code below in the app. It expires in 15 minutes.</p>
          <div style="text-align:center;margin:32px 0;">
            <span style="display:inline-block;letter-spacing:12px;font-size:40px;font-weight:bold;color:#4F4D78;background:#F0F0F8;padding:18px 32px;border-radius:12px;">$otp</span>
          </div>
          <p style="color:#777;font-size:13px;">Didn't request a password reset? You can ignore this email.</p>
        </td></tr>
        <tr><td style="background:#f9f9f9;padding:14px 30px;font-size:12px;color:#aaaaaa;text-align:center;">
          &copy; PulseHear &nbsp;|&nbsp; You received this because a password reset was requested.
        </td></tr>
      </table>
    </td></tr>
  </table>
</body>
</html>''';

      await http.post(
        Uri.parse('https://api.resend.com/emails'),
        headers: {
          'Authorization': 'Bearer ${AppConstants.resendApiKey}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'from': AppConstants.resendFromEmail,
          'reply_to': 'alert@pulsehearemergency.space',
          'to': [to],
          'subject': 'Your PulseHear password reset code',
          'text':
              'Hello,\n\n'
              'We received a request to reset your PulseHear password.\n\n'
              'Your reset code is: $otp\n\n'
              'This code expires in 15 minutes.\n\n'
              'If you did not request a password reset, you can safely ignore this email. '
              'Your password will not be changed.\n\n'
              '— The PulseHear Team\n'
              'pulsehearemergency.space',
          'html': html,
          'headers': {
            'X-Entity-Ref-ID': 'pw-reset-$to',
          },
          'tags': [
            {'name': 'category', 'value': 'password_reset'},
          ],
        }),
      ).timeout(const Duration(seconds: 15));
    } catch (_) {
      // Non-fatal
    }
  }

  // ── Send Firebase password reset link (called as the final step in UI) ────
  @override
  Future<Response?> sendFirebasePasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(
        email: email.trim().toLowerCase(),
      );
      return const Response(statusCode: 200, body: {'message': 'reset_sent'});
    } on FirebaseAuthException catch (e) {
      return Response(
          statusCode: 400,
          body: {'message': mapFirebaseAuthError(e.code, e.message)});
    } catch (e) {
      return Response(statusCode: 500, body: {'message': e.toString()});
    }
  }

  // ── Admin-reset: calls the Python server which uses Firebase Admin SDK
  // to set a new password directly for the user. Called after OTP is verified.
  @override
  Future<Response?> adminResetPassword(String email, String newPassword) async {
    try {
      final ip = sharedPreferences.getString(AppConstants.serverIpKey)
          ?? AppConstants.defaultYamnetServerIp;
      final response = await http.post(
        Uri.parse('http://$ip/admin-reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email.trim().toLowerCase(),
          'new_password': newPassword,
        }),
      ).timeout(const Duration(seconds: 15));
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && body['success'] == true) {
        return const Response(statusCode: 200, body: {'message': 'reset_success'});
      }
      return Response(
        statusCode: response.statusCode,
        body: {'message': body['error']?.toString() ?? 'Failed to reset password'},
      );
    } catch (e) {
      return Response(statusCode: 500, body: {'message': e.toString()});
    }
  }

  @override
  Future<Response?> changePassword(
      String oldPassword, String newPassword) async {
    try {
      final user = _auth.currentUser;
      await user?.updatePassword(newPassword);

      // Send confirmation email — fire-and-forget
      if (user?.email != null) {
        final name = user!.displayName?.isNotEmpty == true
            ? user.displayName!
            : user.email!.split('@').first;
        _sendPasswordChangedEmail(user.email!, name);
      }

      return Response(statusCode: 200, body: {'message': 'changed'});
    } catch (e) {
      return Response(statusCode: 400, body: {'message': e.toString()});
    }
  }

  // ── Password changed confirmation email ──────────────────────────────────
  Future<void> _sendPasswordChangedEmail(String to, String name) async {
    try {
      final now = DateTime.now();
      final timeStr =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} '
          'on ${now.day}/${now.month}/${now.year}';

      final html = '''
<!DOCTYPE html>
<html lang="en">
<head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1"></head>
<body style="margin:0;padding:0;font-family:Arial,sans-serif;background:#f4f4f4;">
  <table width="100%" cellpadding="0" cellspacing="0" style="background:#f4f4f4;padding:20px 0;">
    <tr><td align="center">
      <table width="600" cellpadding="0" cellspacing="0" style="background:#ffffff;border-radius:8px;overflow:hidden;">
        <tr><td style="background:#191834;padding:24px 30px;">
          <h2 style="margin:0;color:#ffffff;font-size:20px;">Your PulseHear password was changed</h2>
        </td></tr>
        <tr><td style="padding:32px 30px;color:#333333;font-size:15px;line-height:1.8;">
          <p>Hello <strong>$name</strong>,</p>
          <p>Your PulseHear account password was successfully changed at <strong>$timeStr</strong>.</p>
          <p>If you made this change, no further action is needed.</p>
          <p style="color:#c0392b;font-weight:bold;">If you did NOT make this change, please reset your password immediately from the app or contact us.</p>
        </td></tr>
        <tr><td style="background:#f9f9f9;padding:14px 30px;font-size:12px;color:#aaaaaa;text-align:center;">
          &copy; PulseHear &nbsp;|&nbsp; This is a security notification for your account.
        </td></tr>
      </table>
    </td></tr>
  </table>
</body>
</html>''';

      await http.post(
        Uri.parse('https://api.resend.com/emails'),
        headers: {
          'Authorization': 'Bearer ${AppConstants.resendApiKey}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'from': AppConstants.resendFromEmail,
          'to': [to],
          'subject': 'Your PulseHear password was changed',
          'text':
              'Hello $name,\n\nYour PulseHear password was successfully changed at $timeStr.\n\n'
              'If you made this change, no further action is needed.\n\n'
              'If you did NOT make this change, please reset your password immediately.\n\n'
              '— PulseHear Security',
          'html': html,
          'headers': {
            'X-Entity-Ref-ID': 'pw-changed-$to',
          },
        }),
      ).timeout(const Duration(seconds: 15));
    } catch (_) {
      // Non-fatal — do not block the user if email fails
    }
  }

  // ===================== DELETE ACCOUNT =====================
  Future permanentlyDelete() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      await _db.collection('users').doc(uid).delete();
      await _auth.currentUser!.delete();
    }
    return Response(statusCode: 200);
  }
}
