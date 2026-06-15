// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';

import 'package:pulse_hear/features/bluetooth/services/ble_wristband_service.dart';
import 'package:pulse_hear/util/app_constants.dart';

const String _testEmail = 'elaf55f@gmail.com';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Real OTP email is sent to $_testEmail via Resend API', (tester) async {
    try {
      final otp = (100000 + Random.secure().nextInt(900000)).toString();

      final html = '''
<!DOCTYPE html>
<html><body style="font-family:Arial;background:#f4f4f4;padding:20px;">
  <table width="600" align="center" style="background:#fff;border-radius:8px;">
    <tr><td style="background:#191834;padding:24px 30px;">
      <h2 style="color:#fff;margin:0;">PulseHear — Verification Code</h2>
    </td></tr>
    <tr><td style="padding:32px 30px;color:#333;">
      <p>Your PulseHear verification code is:</p>
      <div style="text-align:center;margin:32px 0;">
        <span style="display:inline-block;letter-spacing:12px;font-size:40px;
                     font-weight:bold;color:#4F4D78;background:#F0F0F8;
                     padding:18px 32px;border-radius:12px;">$otp</span>
      </div>
      <p style="color:#777;font-size:13px;">This code expires in 15 minutes.</p>
    </td></tr>
  </table>
</body></html>''';

      final response = await http.post(
        Uri.parse('https://api.resend.com/emails'),
        headers: {
          'Authorization': 'Bearer ${AppConstants.resendApiKey}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'from': AppConstants.resendFromEmail,
          'to': [_testEmail],
          'subject': 'Your PulseHear verification code',
          'text': 'Your PulseHear verification code is: $otp\nExpires in 15 minutes.',
          'html': html,
        }),
      ).timeout(const Duration(seconds: 20));

      expect(response.statusCode, anyOf(200, 201),
          reason: 'Resend API responded: ${response.body}');
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      expect(body['id'], isNotNull);

      print('INT01 [OTP $otp sent to $_testEmail | id=${body['id']}] — test passed');
    } catch (e) {
      print('INT01 [OTP email] — test failed: $e');
      rethrow;
    }
  });

  testWidgets('Real BLE wristband scan and connect', (tester) async {
    try {
      final ble = BleWristbandService();

      expect(ble.isConnected, isFalse,
          reason: 'Wristband should be disconnected before the test starts');

      await ble.scanAndConnect();
      await tester.pump(const Duration(seconds: 20));

      expect(ble.isConnected, isTrue,
          reason: 'Wristband must be powered on, advertising as "PulseHear", '
                  'and within 1m of the phone');
      expect(ble.state, BleConnectionState.connected);
      expect(ble.device, isNotNull);

      await ble.disconnect();
      print('INT01 [real BLE wristband connected] — test passed');
    } catch (e) {
      print('INT01 [real BLE wristband connected] — test failed: $e');
      rethrow;
    }
  });
}
