// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';

import 'package:pulse_hear/features/select-mode/mode_manager.dart';

void main() {
  setUp(() {
    ModeManager.clear();
  });

  test('Activating sounds turns them on', () {
    try {
      ModeManager.setActive('driving_mode', ['Car Horn', 'Siren']);

      expect(ModeManager.isActive, isTrue);
      expect(ModeManager.getSavedSounds('driving_mode'), ['Car Horn', 'Siren']);

      print('TC04 [activate] — test passed');
    } catch (e) {
      print('TC04 [activate] — test failed');
      rethrow;
    }
  });

  test('Deactivating turns the sounds off', () {
    try {
      ModeManager.setActive('driving_mode', ['Car Horn', 'Siren']);

      ModeManager.clear();

      expect(ModeManager.isActive, isFalse);
      expect(ModeManager.activeModeId, isNull);

      print('TC04 [deactivate] — test passed');
    } catch (e) {
      print('TC04 [deactivate] — test failed');
      rethrow;
    }
  });
}
