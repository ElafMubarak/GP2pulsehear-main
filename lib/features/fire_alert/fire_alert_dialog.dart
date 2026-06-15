import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:pulse_hear/features/emergencycontacts/models/contact_model.dart';
import 'fire_alert_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Two phases the dialog moves through
// ─────────────────────────────────────────────────────────────────────────────
enum _Phase { countdown, alertSent }

// ─────────────────────────────────────────────────────────────────────────────
// FireAlertDialog
// ─────────────────────────────────────────────────────────────────────────────
class FireAlertDialog extends StatefulWidget {
  /// Contacts already sorted by priority (priority 1 first).
  final List<ContactModel> contacts;
  /// GPS fetch runs in parallel with the countdown so the dialog shows instantly.
  final Future<String> locationFuture;
  final String alertLabel;

  const FireAlertDialog({
    super.key,
    required this.contacts,
    required this.locationFuture,
    this.alertLabel = 'Alert',
  });

  @override
  State<FireAlertDialog> createState() => _FireAlertDialogState();
}

class _FireAlertDialogState extends State<FireAlertDialog> {
  _Phase _phase = _Phase.countdown;

  // ── Countdown state ───────────────────────────────────────────────────────
  late int _totalSeconds;
  late int _secondsLeft;
  Timer? _countdownTimer;

  // ── Post-alert state ──────────────────────────────────────────────────────
  bool _locationSent = false;
  bool _locationFailed = false;
  String _locationError = '';
  bool _sendingSafe = false;
  bool _safeMessageSent = false;
  bool _safeMessageFailed = false;
  String _safeError = '';

  ContactModel get _priority1 => widget.contacts.first;

  @override
  void initState() {
    super.initState();
    _totalSeconds = _toSeconds(_priority1.timer);
    _secondsLeft = _totalSeconds;
    _startCountdown();
  }
  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
  static int _toSeconds(String timerStr) {
    final n = int.tryParse(timerStr.replaceAll(RegExp(r'[^0-9]'), '')) ?? 5;
    return n * 60;
  }
  void _startCountdown() {
    _countdownTimer =
        Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        if (_secondsLeft > 0) {
          _secondsLeft--;
        }
        if (_secondsLeft == 0) {
          t.cancel();
          _onCountdownComplete();
        }
      });
    });
  }

  // ── Countdown expired → send SMS, switch phase ───────────────────────────
  void _onCountdownComplete() {
    setState(() => _phase = _Phase.alertSent);
    _sendLocationEmail();
  }

  // ── Cancel (user taps during countdown) ──────────────────────────────────
  void _cancel() {
    _countdownTimer?.cancel();
    Navigator.of(context, rootNavigator: true).pop();
  }

  // ── Send location email to priority-1 contact ────────────────────────────
  Future<void> _sendLocationEmail() async {
    debugPrint('📍 [Dialog] Sending alert to ${_priority1.name} | email: ${_priority1.email}');

    if (_priority1.email.isEmpty) {
      debugPrint('⚠️ [Dialog] No email set for this contact');
      if (mounted) setState(() { _locationSent = false; _locationFailed = true; });
      return;
    }

    // Await the location and user name in parallel
    final results = await Future.wait([
      widget.locationFuture,
      FireAlertService().fetchUserName(),
    ]);
    final locationUrl = results[0];
    final userName    = results[1];
    debugPrint('📍 [Dialog] Location resolved: $locationUrl');

    final htmlBody = '''
<p><strong>$userName</strong> requires urgent assistance in an emergency situation.</p>
<p>A fire alarm has been detected in the nearby area.</p>
<p>Location: <a href="$locationUrl">$locationUrl</a></p>
<p>Please take the necessary action and ensure the user's safety as soon as possible.</p>
<hr>
<p dir="rtl"><strong>$userName</strong> يحتاج مساعدة عاجلة في حالة طوارئ.</p>
<p dir="rtl">تم رصد إنذار حريق في المنطقة القريبة منه.</p>
<p dir="rtl">الموقع: <a href="$locationUrl">$locationUrl</a></p>
<p dir="rtl">يرجى اتخاذ الإجراء المناسب والتأكد من سلامة المستخدم في أقرب وقت ممكن.</p>
''';

    if (!mounted) return;
    final error = await FireAlertService().sendEmail(
      _priority1.email,
      '🚨 Emergency Alert from PulseHear',
      '',
      htmlBody: htmlBody,
    );
    if (!mounted) return;
    setState(() {
      _locationSent   = error == null;
      _locationFailed = error != null;
      _locationError  = error ?? '';
    });
  }

  // ── Send "I am safe" email ────────────────────────────────────────────────
  Future<void> _sendSafeMessage() async {
    if (_priority1.email.isEmpty) return;
    setState(() => _sendingSafe = true);

    final results = await Future.wait([
      widget.locationFuture,
      FireAlertService().fetchUserName(),
    ]);
    final locationUrl = results[0];
    final userName    = results[1];

    final htmlBody = '''
<p>This is an update regarding the previous emergency alert.</p>
<p>The user <strong>$userName</strong> is now safe and no longer requires assistance.</p>
<p>Location: <a href="$locationUrl">$locationUrl</a></p>
<p>No further action is needed.</p>
<hr>
<p dir="rtl">هذا تحديث بخصوص تنبيه الطوارئ السابق.</p>
<p dir="rtl"><strong>$userName</strong> أصبح الآن في أمان ولا يحتاج إلى أي مساعدة.</p>
<p dir="rtl">الموقع: <a href="$locationUrl">$locationUrl</a></p>
<p dir="rtl">لا يوجد أي إجراء مطلوب حاليًا.</p>
''';

    if (!mounted) return;
    final error = await FireAlertService().sendEmail(
      _priority1.email,
      'Safety Update – User is Safe',
      '',
      htmlBody: htmlBody,
    );
    if (!mounted) return;
    setState(() {
      _sendingSafe       = false;
      _safeMessageSent   = error == null;
      _safeMessageFailed = error != null;
      _safeError         = error ?? '';
    });
  }

  // ── Format seconds → "m:ss" ──────────────────────────────────────────────
  String _fmt(int s) =>
      '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  // ── Priority badge colour ─────────────────────────────────────────────────
  // ─────────────────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: _phase == _Phase.countdown
          ? _buildCountdownPhase()
          : _buildAlertSentPhase(),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PHASE 1 — Countdown
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildCountdownPhase() {
    final progress = _totalSeconds > 0 ? _secondsLeft / _totalSeconds : 0.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Red header
        _header(
          icon: Icons.warning_amber_rounded,
          title: 'Emergency Situation',
          subtitle: 'An alarm has been detected nearby',
          color: const Color(0xFFB71C1C),
        ),

        const SizedBox(height: 24),

        // Message
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'An alert will be sent to your emergency contact when the timer reaches zero.\nTap "I am safe" to cancel.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Colors.grey.shade700,
              height: 1.5,
            ),
          ),
        ),

        const SizedBox(height: 24),

        // Large circular countdown
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 120,
              height: 120,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 9,
                backgroundColor: Colors.grey.shade200,
                color: const Color(0xFFB71C1C),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _fmt(_secondsLeft),
                  style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFB71C1C),
                  ),
                ),
                Text(
                  'remaining',
                  style: GoogleFonts.poppins(
                      fontSize: 10, color: Colors.grey.shade500),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 28),

        // "I am safe — Cancel" button
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _cancel,
              icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
              label: Text(
                'I am safe — Cancel',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PHASE 2 — Alert sent
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildAlertSentPhase() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Green header
        _header(
          icon: Icons.check_circle_rounded,
          title: 'Alert Sent',
          subtitle: 'Location sent to ${_priority1.name}',
          color: const Color(0xFF1B5E20),
        ),

        const SizedBox(height: 16),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Location sent status card
              _statusCard(
                icon: Icons.location_on_rounded,
                iconColor: _locationFailed ? Colors.red.shade600 : Colors.green.shade700,
                title: _priority1.name,
                subtitle: _locationFailed
                    ? _locationError
                    : _priority1.email,
                tag: _locationFailed
                    ? 'Send failed'
                    : _locationSent
                        ? 'Sent ✓'
                        : 'Sending…',
                tagColor: _locationFailed
                    ? Colors.red.shade600
                    : _locationSent
                        ? Colors.green.shade700
                        : Colors.orange.shade700,
              ),

              const SizedBox(height: 10),

              // Safe message status card (shown after tapping I am safe)
              if (_safeMessageSent)
                _statusCard(
                  icon: Icons.health_and_safety_rounded,
                  iconColor: Colors.green.shade700,
                  title: 'Safety update sent',
                  subtitle: '"I am safe" message delivered',
                  tag: '✓ Confirmed',
                  tagColor: Colors.green.shade700,
                )
              else if (_safeMessageFailed)
                _statusCard(
                  icon: Icons.health_and_safety_rounded,
                  iconColor: Colors.red.shade600,
                  title: 'Safety update failed',
                  subtitle: _safeError,
                  tag: 'Failed',
                  tagColor: Colors.red.shade600,
                ),

              const SizedBox(height: 14),

              // "I am safe" button — always visible until tapped
              if (!_safeMessageSent && !_safeMessageFailed)
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _sendingSafe ? null : _sendSafeMessage,
                    icon: _sendingSafe
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.health_and_safety_rounded, size: 20),
                    label: Text(
                      _sendingSafe ? 'Sending…' : 'I am safe',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),

              const SizedBox(height: 8),

              // Done button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () =>
                      Navigator.of(context, rootNavigator: true).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF191834),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    'Done',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Shared widgets
  // ─────────────────────────────────────────────────────────────────────────

  Widget _header({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
      decoration: BoxDecoration(
        color: color,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                Text(subtitle,
                    style: GoogleFonts.poppins(
                        fontSize: 11, color: Colors.white70)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String tag,
    required Color tagColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tagColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF191834))),
                Text(subtitle,
                    style: GoogleFonts.poppins(
                        fontSize: 11, color: Colors.grey.shade500)),
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: tagColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(tag,
                style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: tagColor)),
          ),
        ],
      ),
    );
  }
}
