// ignore_for_file: avoid_print

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:pulse_hear/features/keywords/models/keyword_model.dart';
import 'package:pulse_hear/features/keywords/repositories/keyword_repository_impl.dart';
import 'package:pulse_hear/features/keywords/services/keyword_service.dart';
import 'package:pulse_hear/firebase_options.dart';

const String _testEmail    = 'binaskar.lama@gmail.com';
const String _testPassword = 'lama1234';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late KeywordService service;
  late String userId;

  setUpAll(() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: _testEmail,
      password: _testPassword,
    );
    userId = cred.user!.uid;
    service = KeywordService(KeywordRepositoryImpl());
  });

  tearDownAll(() async {
    final docs = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('keywords')
        .where('word', isEqualTo: 'help_test')
        .get();
    for (final d in docs.docs) {
      await d.reference.delete();
    }
    await FirebaseAuth.instance.signOut();
  });

  testWidgets('Add a keyword to Firestore + read it back', (tester) async {
    String? createdKeywordId;
    try {
      await service.addKeyword(
        userId,
        'help_test',
        'English',
        label: 'Emergency',
      );

      final keywords = await service.getKeywords(userId);
      final added = keywords.firstWhere((k) => k.word == 'help_test');
      createdKeywordId = added.id;

      expect(added.word,     'help_test');
      expect(added.language, 'English');
      expect(added.label,    'Emergency',
          reason: 'Old label must be persisted in Firestore on create');
      expect(added.isActive, isTrue);

      print('INT03 [keyword added to Firestore with old label "Emergency" | id=${added.id}] — test passed');
    } catch (e) {
      print('INT03 [add keyword to Firestore] — test failed: $e');
      rethrow;
    }

    try {
      final keywords = await service.getKeywords(userId);
      final original = keywords.firstWhere((k) => k.id == createdKeywordId);
      expect(original.label, 'Emergency',
          reason: 'Old label must still be present right before the update');

      final updated = KeywordModel(
        id:        original.id,
        word:      original.word,
        language:  original.language,
        isActive:  original.isActive,
        label:     'Help me',
        createdAt: original.createdAt,
        updatedAt: DateTime.now(),
      );

      await service.updateKeyword(userId, updated);

      final reloaded = await service.getKeywords(userId);
      final after = reloaded.firstWhere((k) => k.id == createdKeywordId);
      expect(after.label, 'Help me',
          reason: 'New label must be persisted in Firestore');
      expect(after.label, isNot(equals(original.label)),
          reason: 'Label must actually change from old to new');

      print('INT03 [keyword label changed "Emergency" -> "Help me"] — test passed');
    } catch (e) {
      print('INT03 [change keyword label in Firestore] — test failed: $e');
      rethrow;
    }
  });
}
