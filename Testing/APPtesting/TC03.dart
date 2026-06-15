// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';

import 'package:pulse_hear/features/select-mode/mode_manager.dart';

void main() {
  setUp(() {
    ModeManager.clear();
  });

  test('Car horn detected, no mode active → alert fires when API says so', () {
    try {
      final apiResult = {
        'type': 'natural_sound',
        'detected_sound': 'Car Horn',
        'is_alert_needed': true,
      };

      final shouldAlert = ModeManager.shouldAlert(apiResult);

      expect(shouldAlert, isTrue);
      print('TC03 [car horn + no mode + API alert] — test passed');
    } catch (e) {
      print('TC03 [car horn + no mode + API alert] — test failed');
      rethrow;
    }
  });

  test('Car horn detected, no mode active → NO alert when API says skip', () {
    try {
      final apiResult = {
        'type': 'natural_sound',
        'detected_sound': 'Car Horn',
        'is_alert_needed': false,
      };

      final shouldAlert = ModeManager.shouldAlert(apiResult);

      expect(shouldAlert, isFalse);
      print('TC03 [car horn + no mode + API silent] — test passed');
    } catch (e) {
      print('TC03 [car horn + no mode + API silent] — test failed');
      rethrow;
    }
  });

  test('Car horn detected, mode active and Car Horn IS selected → alert fires', () {
    try {
      ModeManager.setActive('driving_mode', ['Car Horn', 'Siren']);

      final apiResult = {
        'type': 'natural_sound',
        'detected_sound': 'Car Horn',
        'is_alert_needed': true,
        'matched_sound': {'title': 'Car Horn'},
      };

      final shouldAlert = ModeManager.shouldAlert(apiResult);

      expect(shouldAlert, isTrue);
      print('TC03 [car horn + mode + selected] — test passed');
    } catch (e) {
      print('TC03 [car horn + mode + selected] — test failed');
      rethrow;
    }
  });

  test('Car horn detected, mode active but Car Horn NOT selected → no alert', () {
    try {
      ModeManager.setActive('home_mode', ['Doorbell']);

      final apiResult = {
        'type': 'natural_sound',
        'detected_sound': 'Car Horn',
        'is_alert_needed': true,
        'matched_sound': {'title': 'Car Horn'},
      };

      final shouldAlert = ModeManager.shouldAlert(apiResult);

      expect(shouldAlert, isFalse);
      print('TC03 [car horn + mode + NOT selected] — test passed');
    } catch (e) {
      print('TC03 [car horn + mode + NOT selected] — test failed');
      rethrow;
    }
  });
}
