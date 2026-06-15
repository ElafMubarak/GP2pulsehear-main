// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pulse_hear/features/keywords/models/keyword_model.dart';

void main() {
  test('Keyword label can be changed: old label is read, then new label replaces it', () {
    try {
      final createdAt = Timestamp.fromDate(DateTime(2026, 1, 1));
      final updatedAt = Timestamp.fromDate(DateTime(2026, 1, 2));

      final originalData = <String, dynamic>{
        'word':      'help',
        'language':  'English',
        'isActive':  true,
        'label':     'Emergency',
        'createdAt': createdAt,
        'updatedAt': createdAt,
      };

      final original = KeywordModel.fromMap(originalData, 'k-1');

      expect(original.label,    'Emergency',
          reason: 'Old label must be read back from Firestore data first');
      expect(original.word,     'help');
      expect(original.language, 'English');
      expect(original.isActive, isTrue);
      expect(original.id,       'k-1');

      final updatedData = <String, dynamic>{
        ...originalData,
        'label':     'Help me',
        'updatedAt': updatedAt,
      };

      final updated = KeywordModel.fromMap(updatedData, 'k-1');

      expect(updated.label,    'Help me',
          reason: 'New label must replace the old one after update');
      expect(updated.label,    isNot(equals(original.label)),
          reason: 'Label must actually change between old and new');
      expect(updated.id,       original.id,
          reason: 'Same keyword document — only the label changes');
      expect(updated.word,     original.word);
      expect(updated.language, original.language);

      print('TC06 [change keyword label: "Emergency" -> "Help me"] — test passed');
    } catch (e) {
      print('TC06 [change keyword label] — test failed');
      rethrow;
    }
  });
}
