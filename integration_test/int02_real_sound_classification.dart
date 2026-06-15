// ignore_for_file: avoid_print

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:pulse_hear/features/select-mode/mode_manager.dart';
import 'package:pulse_hear/firebase_options.dart';
import 'package:pulse_hear/helper/audio_server_service.dart';

const String _testEmail    = 'binaskar.lama@gmail.com';
const String _testPassword = 'lama1234';
const String _serverIp     = '192.168.1.20:5050';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: _testEmail,
      password: _testPassword,
    );
  });

  tearDownAll(() async {
    await FirebaseAuth.instance.signOut();
  });

  setUp(() {
    ModeManager.clear();
  });

  testWidgets('Real YAMNet server classifies a WAV file', (tester) async {
    try {
      final audio = AudioServerService(serverIp: _serverIp);

      final reachable = await audio.ping();
      expect(reachable, isTrue,
          reason: 'Python server must be running at $_serverIp '
                  '(start with: cd api && python app.py)');
      final byteData = await rootBundle.load('assets/audio/car.wav');
      final wavBytes = byteData.buffer.asUint8List();
      final result = await audio.classifyWavBytes(wavBytes);

      expect(result, isNotNull,
          reason: 'Server must return a classification result');
      expect(result!['detected_sound'], isNotNull);

      print('INT02 [server classified: ${result['detected_sound']}] — test passed');
    } catch (e) {
      print('INT02 [real sound classification] — test failed: $e');
      rethrow;
    }
  });

  testWidgets('Activated sound triggers an alert when the server detects it', (tester) async {
    try {
      ModeManager.setActive('driving_mode', ['Car Horn', 'Siren']);
      expect(ModeManager.isActive, isTrue);

      final audio = AudioServerService(serverIp: _serverIp);
      final byteData = await rootBundle.load('assets/audio/car.wav');
      final apiResult = await audio.classifyWavBytes(byteData.buffer.asUint8List());

      expect(apiResult, isNotNull,
          reason: 'Server must return a classification result');

      final shouldAlert = ModeManager.shouldAlert(apiResult!);
      expect(shouldAlert, isTrue,
          reason: 'A sound the user activated must trigger an alert');

      print('INT02 [activated car horn → alert fired] — test passed');
    } catch (e) {
      print('INT02 [alert decision] — test failed: $e');
      rethrow;
    }
  });
}
