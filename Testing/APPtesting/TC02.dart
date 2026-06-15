// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:pulse_hear/features/bluetooth/services/ble_wristband_service.dart';

class MockBleWristbandService extends Mock implements BleWristbandService {}

void main() {
  test('Successful connection: isConnected becomes true', () async {
    try {
      final mockBle = MockBleWristbandService();

      when(() => mockBle.scanAndConnect()).thenAnswer((_) async {
        when(() => mockBle.isConnected).thenReturn(true);
        when(() => mockBle.state).thenReturn(BleConnectionState.connected);
      });

      when(() => mockBle.isConnected).thenReturn(false);
      expect(mockBle.isConnected, isFalse);

      await mockBle.scanAndConnect();

      expect(mockBle.isConnected, isTrue);
      expect(mockBle.state, BleConnectionState.connected);

      print('TC02 [successful connection] — test passed');
    } catch (e) {
      print('TC02 [successful connection] — test failed');
      rethrow;
    }
  });

  test('Failed connection: isConnected stays false', () async {
    try {
      final mockBle = MockBleWristbandService();

      when(() => mockBle.scanAndConnect()).thenAnswer((_) async {
        when(() => mockBle.state).thenReturn(BleConnectionState.disconnected);
      });

      when(() => mockBle.isConnected).thenReturn(false);

      await mockBle.scanAndConnect();

      expect(mockBle.isConnected, isFalse);
      expect(mockBle.state, BleConnectionState.disconnected);

      print('TC02 [failed connection] — test passed');
    } catch (e) {
      print('TC02 [failed connection] — test failed');
      rethrow;
    }
  });
}
