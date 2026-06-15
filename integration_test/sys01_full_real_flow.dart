// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:integration_test/integration_test.dart';

import 'package:pulse_hear/features/bluetooth/services/ble_wristband_service.dart';
import 'package:pulse_hear/features/keywords/models/keyword_model.dart';
import 'package:pulse_hear/features/keywords/repositories/keyword_repository_impl.dart';
import 'package:pulse_hear/features/keywords/services/keyword_service.dart';
import 'package:pulse_hear/features/select-mode/mode_manager.dart';
import 'package:pulse_hear/firebase_options.dart';
import 'package:pulse_hear/helper/audio_server_service.dart';

const String _testEmail    = 'binaskar.lama@gmail.com';
const String _testPassword = 'lama1234';
const String _serverIp     = '192.168.1.20:5050';
const String _carWavAsset  = 'assets/audio/car.wav';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  });

  testWidgets('Full PulseHear real-world user journey — car horn alert', (tester) async {
    String? createdKeywordId;
    BleWristbandService? ble;
    String? userId;

    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _testEmail,
        password: _testPassword,
      );
      userId = cred.user!.uid;
      expect(userId, isNotEmpty);
      print('SYS01 [step 1: logged in as $_testEmail] — ok');

      ble = BleWristbandService();
      await ble.scanAndConnect();
  
      final connectDeadline =
          DateTime.now().add(const Duration(seconds: 40));
      while (!ble.isConnected && DateTime.now().isBefore(connectDeadline)) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(ble.isConnected, isTrue,
          reason: 'Wristband must be powered on and nearby');
      print('SYS01 [step 2: wristband paired] — ok');

      final keywordService = KeywordService(KeywordRepositoryImpl());
      await keywordService.addKeyword(
        userId,
        'help_test',
        'English',
        label: 'help',
      );
      final keywords = await keywordService.getKeywords(userId);
      final added = keywords.firstWhere((k) => k.word == 'help_test');
      createdKeywordId = added.id;
      expect(added.label, 'help',
          reason: 'Old label must be persisted in Firestore on create');
      print('SYS01 [step 3a: keyword "help_test" saved with old label "help"] — ok');

      final relabelled = KeywordModel(
        id:        added.id,
        word:      added.word,
        language:  added.language,
        isActive:  added.isActive,
        label:     'Help me',
        createdAt: added.createdAt,
        updatedAt: DateTime.now(),
      );
      await keywordService.updateKeyword(userId, relabelled);

      final reloaded = await keywordService.getKeywords(userId);
      final afterUpdate = reloaded.firstWhere((k) => k.id == createdKeywordId);
      expect(afterUpdate.label, 'Help me',
          reason: 'New label must be persisted in Firestore after update');
      expect(afterUpdate.label, isNot(equals(added.label)),
          reason: 'Label must actually change from old to new');
      print('SYS01 [step 3b: keyword label changed "help" -> "Help me"] — ok');

      ModeManager.setActive('driving_mode', ['Car Horn', 'Siren']);
      expect(ModeManager.isActive, isTrue);
      print('SYS01 [step 4: driving_mode activated with [Car Horn, Siren]] — ok');
      final byteData = await rootBundle.load(_carWavAsset);
      final wavBytes = byteData.buffer.asUint8List();

      final audio = AudioServerService(serverIp: _serverIp);
      final reachable = await audio.ping();
      expect(reachable, isTrue,
          reason: 'Python YAMNet server must be reachable at $_serverIp');

      final uri = Uri.parse('http://$_serverIp/integrated-classify');
      final request = http.MultipartRequest('POST', uri)
        ..files.add(http.MultipartFile.fromBytes(
          'audio',
          wavBytes,
          filename: 'audio.wav',
          contentType: MediaType('audio', 'wav'),
        ))
        ..fields['user_id'] = userId;

      final streamed = await request.send().timeout(
        const Duration(seconds: 90),
      );
      final response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 30));
      expect(response.statusCode, 200,
          reason: 'YAMNet server returned ${response.statusCode}: ${response.body}');
      final classification = jsonDecode(response.body) as Map<String, dynamic>;
      expect(classification, isNotNull);
      print('SYS01 [step 5: server classified as "${classification['detected_sound']}"] — ok');

      final shouldAlert = ModeManager.shouldAlert(classification);
      expect(shouldAlert, isTrue,
          reason: 'Car Horn is in driving_mode active sounds — alert must fire');
      print('SYS01 [step 6: alert decision = true (car horn recognised)] — ok');

      final label = classification['detected_sound'] as String? ?? 'Car Horn';
      await ble.sendDetected(label);
      print('SYS01 [step 7: "$label" sent to wristband — wristband will buzz/display] — ok');

      print('SYS01 [full PulseHear car horn flow] — test passed');
    } catch (e) {
      print('SYS01 [full PulseHear car horn flow] — test failed: $e');
      rethrow;
    } finally {
      if (createdKeywordId != null && userId != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('keywords')
            .doc(createdKeywordId)
            .delete();
      }
      await ble?.disconnect();
      await FirebaseAuth.instance.signOut();
    }
  });
}
