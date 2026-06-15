import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import 'package:pulse_hear/features/bluetooth/services/ble_wristband_service.dart';
import 'package:pulse_hear/features/emergencycontacts/models/contact_model.dart';
import 'package:pulse_hear/util/app_constants.dart';
import 'fire_alert_dialog.dart';

class FireAlertService {
  static final FireAlertService _instance = FireAlertService._();
  factory FireAlertService() => _instance;
  FireAlertService._();

  StreamSubscription<void>? _alarmSub;

  bool _alertInProgress = false;
  bool _keywordAlertInProgress = false;

  // ── Init ───────────────────────────────────────────────────────────────────
  void init() {
    debugPrint('🚀 FireAlertService.init()');
    _alarmSub?.cancel();
    _alarmSub = BleWristbandService().fireAlarmStream.listen((_) {
      debugPrint('🔥 fireAlarmStream event received');
      _handleFireAlarm('Fire Alarm');
    });
  }

  void dispose() {
    _alarmSub?.cancel();
    _alarmSub = null;
  }

  // ── Fire alarm handler ─────────────────────────────────────────────────────
  Future<void> _handleFireAlarm(String label) async {
    debugPrint('🔔 _handleFireAlarm: label=$label');
    if (_alertInProgress) {
      debugPrint('⚠️ _handleFireAlarm: already in progress, skipping');
      return;
    }
    _alertInProgress = true;
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        debugPrint('❌ _handleFireAlarm: user not logged in');
        return;
      }
      debugPrint('👤 _handleFireAlarm: userId=$userId');

      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('emergency_contacts')
          .get();

      debugPrint('📋 _handleFireAlarm: found ${snap.docs.length} contacts');

      final contacts = snap.docs
          .map((d) => ContactModel.fromSnapshot(d))
          .toList()
        ..sort((a, b) => a.priority.compareTo(b.priority));

      if (contacts.isEmpty) {
        debugPrint('❌ _handleFireAlarm: no emergency contacts');
        return;
      }

      debugPrint('📧 _handleFireAlarm: priority-1 = ${contacts.first.name} | email: ${contacts.first.email}');

      // Start GPS fetch in background — dialog shows immediately
      // so the full countdown is always available to the user.
      final locationFuture = _fetchLocationUrl();

      await Get.dialog(
        FireAlertDialog(
            contacts: contacts,
            locationFuture: locationFuture,
            alertLabel: label),
        barrierDismissible: false,
        barrierColor: Colors.black54,
      );
    } catch (e) {
      debugPrint('❌ _handleFireAlarm error: $e');
    } finally {
      _alertInProgress = false;
    }
  }

  // ── Fetch the user's display name from Firestore ──────────────────────────
  Future<String> fetchUserName() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return 'PulseHear User';
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final data = doc.data();
      final name = ((data?['name'] ?? data?['displayName']) as String?)?.trim() ?? '';
      return name.isNotEmpty ? name : (FirebaseAuth.instance.currentUser?.email ?? 'PulseHear User');
    } catch (_) {
      return FirebaseAuth.instance.currentUser?.email ?? 'PulseHear User';
    }
  }

  // ── Public trigger — routes through the countdown dialog ─────────────────
  Future<void> triggerAlert(String label) => _handleFireAlarm(label);

  // ── Keyword alert (no dialog — sends immediately) ──────────────────────────
  Future<void> sendKeywordAlert(String keyword) async {
    if (_keywordAlertInProgress) return;
    _keywordAlertInProgress = true;
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        debugPrint('❌ sendKeywordAlert: user not logged in');
        return;
      }

      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('emergency_contacts')
          .get();

      debugPrint('📋 sendKeywordAlert: found ${snap.docs.length} contacts');

      final contacts = snap.docs
          .map((d) => ContactModel.fromSnapshot(d))
          .toList()
        ..sort((a, b) => a.priority.compareTo(b.priority));

      if (contacts.isEmpty) {
        debugPrint('❌ sendKeywordAlert: no emergency contacts');
        return;
      }

      final priority1 = contacts.first;
      debugPrint('📧 sendKeywordAlert: contact = ${priority1.name} | email: ${priority1.email}');

      final locationUrl = await _fetchLocationUrl();
      debugPrint('📍 sendKeywordAlert: location = $locationUrl');

      final userName = await fetchUserName();

      final plainText =
          '$userName needs your attention — please check on them.\n'
          'Location: $locationUrl\n\n'
          '$userName يحتاج إلى اهتمامك — يرجى التحقق منه.\n'
          'الموقع: $locationUrl';

      final htmlBody = '''
<p>Hello,</p>
<p><strong>$userName</strong> has sent an alert through the PulseHear app and may need your attention.</p>
<p>Please check on them as soon as you can.</p>
<p>Location: <a href="$locationUrl">$locationUrl</a></p>
<hr>
<p dir="rtl">مرحباً،</p>
<p dir="rtl">قام <strong>$userName</strong> بإرسال تنبيه عبر تطبيق PulseHear وقد يحتاج إلى مساعدتك.</p>
<p dir="rtl">يرجى التحقق منه في أقرب وقت ممكن.</p>
<p dir="rtl">الموقع: <a href="$locationUrl">$locationUrl</a></p>
''';

      if (priority1.email.isNotEmpty) {
        await sendEmail(
          priority1.email,
          'PulseHear — Alert from $userName',
          plainText,
          htmlBody: htmlBody,
        );
      } else {
        debugPrint('⚠️ sendKeywordAlert: contact has no email set');
      }
    } catch (e) {
      debugPrint('❌ sendKeywordAlert error: $e');
    } finally {
      _keywordAlertInProgress = false;
    }
  }

  // ── Wrap content in a proper HTML email shell ────────────────────────────
  static String _wrapHtml(String content) => '''
<!DOCTYPE html>
<html lang="en">
<head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1"></head>
<body style="margin:0;padding:0;font-family:Arial,sans-serif;background:#f4f4f4;">
  <table width="100%" cellpadding="0" cellspacing="0" style="background:#f4f4f4;padding:20px 0;">
    <tr><td align="center">
      <table width="600" cellpadding="0" cellspacing="0" style="background:#ffffff;border-radius:8px;overflow:hidden;">
        <tr><td style="background:#B71C1C;padding:20px 30px;">
          <h2 style="margin:0;color:#ffffff;font-size:20px;">PulseHear — Important Notice</h2>
        </td></tr>
        <tr><td style="padding:30px;color:#333333;font-size:15px;line-height:1.8;">
          $content
        </td></tr>
        <tr><td style="background:#f9f9f9;padding:14px 30px;font-size:12px;color:#aaaaaa;text-align:center;">
          &copy; PulseHear &nbsp;|&nbsp; You received this as an emergency contact.
        </td></tr>
      </table>
    </td></tr>
  </table>
</body>
</html>''';

  // ── Resend email — returns null on success, error string on failure ────────
  Future<String?> sendEmail(String to, String subject, String body, {String? htmlBody}) async {
    if (to.isEmpty) {
      debugPrint('⚠️ sendEmail: empty recipient, skipping');
      return 'No email address set for this contact';
    } try {
      final uri = Uri.parse('https://api.resend.com/emails');
      debugPrint('📧 Resend: sending to $to');

      final response = await http.post(
        uri,
        headers: {
          'Authorization': 'Bearer ${AppConstants.resendApiKey}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'from': AppConstants.resendFromEmail,
          'reply_to': 'alert@pulsehearemergency.space',
          'to': [to],
          'subject': subject,
          'text': body.isNotEmpty ? body : subject,
          'html': htmlBody ?? _wrapHtml('<p>${body.replaceAll('\n', '<br>')}</p>'),
          'headers': {
            'X-Entity-Ref-ID': 'alert-${to.hashCode}-${DateTime.now().millisecondsSinceEpoch}',
          },
        }),
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint('✅ Resend: email sent successfully to $to');
        return null;
      } else {
        final msg = '${response.statusCode}: ${response.body}';
        debugPrint('❌ Resend: failed $msg');
        return msg;
      }
    } catch (e) {
      debugPrint('❌ Resend exception: $e');
      return e.toString();
    }
  }
  // ── GPS → Google Maps URL ─────────────────────────────────────────────────
  Future<String> _fetchLocationUrl() async {
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever ||
          perm == LocationPermission.denied) {
        return 'Location permission denied';
      }
      final locationSettings = Platform.isAndroid
          ? AndroidSettings(
              accuracy: LocationAccuracy.high,
              forceLocationManager: true,
            )
          : const LocationSettings(accuracy: LocationAccuracy.high);

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: locationSettings,
      ).timeout(const Duration(seconds: 15));

      
      final lat = pos.latitude.toStringAsFixed(6);
      final lon = pos.longitude.toStringAsFixed(6);
      return 'https://www.google.com/maps/search/?api=1&query=$lat,$lon';
    } catch (e) {
      debugPrint('❌ _fetchLocationUrl error: $e');
      return 'Location unavailable';
    }
  }
}
