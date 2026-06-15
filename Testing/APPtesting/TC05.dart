// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:pulse_hear/features/keywords/models/keyword_model.dart';
import 'package:pulse_hear/features/keywords/repositories/keyword_repository.dart';
import 'package:pulse_hear/features/keywords/services/keyword_service.dart';

class MockKeywordRepository extends Mock implements KeywordRepository {}

class _FakeKeywordModel extends Fake implements KeywordModel {}

void main() {
  late MockKeywordRepository repo;
  late KeywordService service;

  setUpAll(() {
    registerFallbackValue(_FakeKeywordModel());
  });

  setUp(() {
    repo = MockKeywordRepository();
    service = KeywordService(repo);
  });

  test('Adding a keyword builds the model with the right fields', () async {
    try {
      when(() => repo.addKeyword(any(), any())).thenAnswer((_) async {});

      await service.addKeyword(
        'user-1',
        'help',
        'English',
        label: 'Emergency',
      );

      final captured = verify(() => repo.addKeyword('user-1', captureAny()))
          .captured
          .single as KeywordModel;

      expect(captured.word,     'help');
      expect(captured.language, 'English');
      expect(captured.label,    'Emergency');
      expect(captured.isActive, isTrue);

      print('TC05 [add new keyword] — test passed');
    } catch (e) {
      print('TC05 [add new keyword] — test failed');
      rethrow;
    }
  });
}
