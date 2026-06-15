import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pulse_hear/features/bluetooth/services/ble_wristband_service.dart';

class PairWristbandScreen extends StatefulWidget {
  const PairWristbandScreen({super.key});

  @override
  State<PairWristbandScreen> createState() => _PairWristbandScreenState();
}

class _PairWristbandScreenState extends State<PairWristbandScreen>
    with SingleTickerProviderStateMixin {
  final _ble = BleWristbandService();

  late AnimationController _controller;
  late StreamSubscription<BleConnectionState> _stateSub;

  BleConnectionState _status = BleConnectionState.idle;

  static const _statusLabels = {
    BleConnectionState.idle: 'Turn on Bluetooth and press Pair Wristband',
    BleConnectionState.searching: 'Searching for PulseHear device...',
    BleConnectionState.connecting: 'Connecting...',
    BleConnectionState.connected: 'Connected to PulseHear',
    BleConnectionState.disconnected:
        'Device not found. Make sure it is powered on and nearby.',
  };

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _status = _ble.state;

    _stateSub = _ble.stateStream.listen((s) {
      if (mounted) setState(() => _status = s);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _stateSub.cancel();
    super.dispose();
  }

  // ── UI helpers ────────────────────────────────────────────────────────────
  Color get _indicatorColor {
    switch (_status) {
      case BleConnectionState.connected:
        return Colors.greenAccent;
      case BleConnectionState.searching:
      case BleConnectionState.connecting:
        return Colors.orangeAccent;
      case BleConnectionState.disconnected:
        return Colors.redAccent;
      case BleConnectionState.idle:
        return Colors.white54;
    }
  }

  String get _buttonLabel {
    switch (_status) {
      case BleConnectionState.searching:
        return 'Searching...';
      case BleConnectionState.connecting:
        return 'Connecting...';
      case BleConnectionState.connected:
        return 'Connected ✓';
      default:
        return 'Pair Wristband';
    }
  }

  bool get _buttonEnabled =>
      _status == BleConnectionState.idle ||
      _status == BleConnectionState.disconnected;

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF191834),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          // Decorative background circles
          Positioned(
            bottom: -150,
            right: -100,
            child: Container(
              width: 500,
              height: 500,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF5A597D).withAlpha((0.4 * 255).round()),
              ),
            ),
          ),
          Positioned(
            bottom: -130,
            left: -150,
            child: Container(
              width: 550,
              height: 550,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF5A597D).withAlpha((0.6 * 255).round()),
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
              child: Column(
                children: [
                  const SizedBox(height: 80),

                  // Bluetooth icon with animated glow
                  Center(
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final isConnected =
                            _status == BleConnectionState.connected;
                        final glowColor = isConnected
                            ? Colors.greenAccent
                                .withAlpha((0.5 * 255).round())
                            : const Color(0xFF5A6CFF).withAlpha(
                                (0.4 * (1 - _controller.value) * 255)
                                    .round());

                        return Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: glowColor,
                                blurRadius: 60,
                                spreadRadius: isConnected
                                    ? 15
                                    : 20 * _controller.value,
                              ),
                            ],
                            border: Border.all(
                              color: _indicatorColor.withAlpha(
                                  ((1 - _controller.value) * 255).round()),
                              width: 3,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              isConnected
                                  ? Icons.bluetooth_connected
                                  : Icons.bluetooth_searching,
                              size: 120,
                              color: isConnected
                                  ? Colors.greenAccent
                                  : Colors.white,
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Status chip
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: _indicatorColor.withAlpha((0.15 * 255).round()),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color:
                              _indicatorColor.withAlpha((0.6 * 255).round())),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _indicatorColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _status.name.toUpperCase(),
                          style: TextStyle(
                            color: _indicatorColor,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // Status message
                  Text(
                    _statusLabels[_status] ?? '',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withAlpha((0.85 * 255).round()),
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Action button
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _status == BleConnectionState.connected
                              ? const Color(0xFF1A3A2A)
                              : const Color(0xFF22223C),
                      minimumSize: const Size(200, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: _indicatorColor
                              .withAlpha((0.5 * 255).round()),
                          width: 1,
                        ),
                      ),
                      elevation: 15,
                    ),
                    onPressed: _buttonEnabled ? _ble.scanAndConnect : null,
                    child: _status == BleConnectionState.searching ||
                            _status == BleConnectionState.connecting
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _buttonLabel,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            _buttonLabel,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}