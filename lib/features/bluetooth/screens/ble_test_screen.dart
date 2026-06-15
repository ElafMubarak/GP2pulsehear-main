import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pulse_hear/features/bluetooth/services/ble_wristband_service.dart';

class BleTestScreen extends StatefulWidget {
  const BleTestScreen({super.key});

  @override
  State<BleTestScreen> createState() => _BleTestScreenState();
}

class _BleTestScreenState extends State<BleTestScreen> {
  final _ble = BleWristbandService();

  late StreamSubscription<BleConnectionState> _stateSub;
  late StreamSubscription<Map<String, dynamic>> _notifySub;

  BleConnectionState _status = BleConnectionState.idle;

  @override
  void initState() {
    super.initState();
    _status = _ble.isConnected
        ? BleConnectionState.connected
        : BleConnectionState.idle;

    _stateSub = _ble.stateStream.listen((s) {
      if (mounted) setState(() => _status = s);
    });

    _notifySub = _ble.notifyStream.listen((_) {
      if (mounted) setState(() {}); // refresh counts
    });
  }

  @override
  void dispose() {
    _stateSub.cancel();
    _notifySub.cancel();
    super.dispose();
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final connected = _status == BleConnectionState.connected;
    final searching = _status == BleConnectionState.searching ||
        _status == BleConnectionState.connecting;

    return Scaffold(
      backgroundColor: const Color(0xFF0F1120),
      appBar: AppBar(
        backgroundColor: const Color(0xFF191834),
        elevation: 0,
        title: Text(
          'BLE Audio Test',
          style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon:
              const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),

            // ── Status card ───────────────────────────────────────────────
            _StatusCard(
              connected: connected,
              receiving: _ble.isReceivingAudio,
              chunks: _ble.chunks.length,
              totalBytes: _ble.totalBytes,
              statusLabel: _statusLabel,
            ),

            const SizedBox(height: 40),

            // ── Connect ───────────────────────────────────────────────────
            _BigButton(
              label: searching ? 'Searching…' : 'Connect',
              icon: Icons.bluetooth_searching_rounded,
              color: const Color(0xFF4F4D78),
              enabled: !connected && !searching,
              loading: searching,
              onTap: _ble.scanAndConnect,
            ),

            const SizedBox(height: 14),

            // ── Request 2s Audio ──────────────────────────────────────────
            _BigButton(
              label: 'Request 2s Audio',
              icon: Icons.mic_rounded,
              color: const Color(0xFF191834),
              enabled: connected && !_ble.isReceivingAudio,
              onTap: _ble.sendStartRecord,
              border: true,
            ),

            const SizedBox(height: 14),

            // ── Disconnect ────────────────────────────────────────────────
            _BigButton(
              label: 'Disconnect',
              icon: Icons.bluetooth_disabled_rounded,
              color: Colors.red.shade900,
              enabled: connected,
              onTap: _ble.disconnect,
            ),
          ],
        ),
      ),
    );
  }

  String get _statusLabel {
    switch (_status) {
      case BleConnectionState.searching:
        return 'Searching for PulseHear…';
      case BleConnectionState.connecting:
        return 'Connecting…';
      case BleConnectionState.connected:
        return 'Connected to PulseHear';
      case BleConnectionState.disconnected:
        return 'Device not found';
      case BleConnectionState.idle:
        return 'Press Connect to start';
    }
  }
}

// ── Widgets ───────────────────────────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  final bool connected;
  final bool receiving;
  final int chunks;
  final int totalBytes;
  final String statusLabel;

  const _StatusCard({
    required this.connected,
    required this.receiving,
    required this.chunks,
    required this.totalBytes,
    required this.statusLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF191834),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: connected
              ? Colors.greenAccent.withValues(alpha: 0.4)
              : Colors.white12,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _statusRow('Connected', connected ? 'true' : 'false',
              connected ? Colors.greenAccent : Colors.redAccent),
          const SizedBox(height: 10),
          _statusRow('Receiving', receiving ? 'true' : 'false',
              receiving ? Colors.orangeAccent : Colors.white38),
          const SizedBox(height: 10),
          _statusRow('Chunks received', '$chunks', Colors.white70),
          const SizedBox(height: 10),
          _statusRow('Total bytes', '$totalBytes', Colors.white70),
          const Divider(color: Colors.white12, height: 24),
          Text(
            statusLabel,
            style: GoogleFonts.poppins(
                color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _statusRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: GoogleFonts.poppins(color: Colors.white54, fontSize: 13)),
        Text(value,
            style: GoogleFonts.poppins(
                color: valueColor,
                fontSize: 13,
                fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _BigButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;
  final bool loading;
  final bool border;

  const _BigButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onTap,
    this.loading = false,
    this.border = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: enabled ? color : Colors.grey.shade800,
          borderRadius: BorderRadius.circular(16),
          border: border ? Border.all(color: Colors.white24) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            else
              Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Text(
              label,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
