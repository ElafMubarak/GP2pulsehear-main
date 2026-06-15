import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pulse_hear/features/texttospeech/models/phrase_model.dart';
import 'package:pulse_hear/features/texttospeech/repositories/phrase_repository.dart';

// Bump this whenever the default phrase list changes.
const int _kPhrasesVersion = 3;

const List<String> _kDefaultPhrases = [
  // English
  'I need help',
  'Thank you',
  "Let's go",
  'I cannot hear, please write',
  'I need a sign language interpreter',
  'Can you use my phone to type?',
  "I don't understand, please write it again",
  'Where is the restroom?',
  'I need directions, please write them',
  // Arabic
  'شكرًا لك',
  'أحتاج مساعدة',
  'لنذهب',
  'لا أستطيع السماع، هل يمكنك الكتابة؟',
  'أحتاج مترجم لغة إشارة',
  'هل يمكنك استخدام هاتفي للكتابة؟',
  'لا أفهم، من فضلك أعد الشرح كتابةً',
  'أين دورة المياه؟',
  'أحتاج الاتجاهات، هل يمكنك كتابتها؟',
];

class PhraseRepositoryImpl implements PhraseRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Skip re-init for the same user within one app session.
  static final Set<String> _initializedUsers = {};

  CollectionReference _col(String userId) => _firestore
      .collection('users')
      .doc(userId)
      .collection('quick_phrases');

  @override
  Future<void> initializeDefaultPhrases(String userId) async {
    // Add early to block any concurrent call from also running the init.
    if (_initializedUsers.contains(userId)) return;
    _initializedUsers.add(userId);

    final userDoc = _firestore.collection('users').doc(userId);
    final userSnap = await userDoc.get();
    final storedVersion =
        (userSnap.data()?['phrasesVersion'] as int?) ?? 0;

    if (storedVersion >= _kPhrasesVersion) {
      return;
    }

    // Fetch all existing phrases.
    final existing = await _col(userId).get();

    // ── Step 1: delete duplicates ────────────────────────────────────────────
    // Keep the first occurrence of each text; delete the rest.
    final seenTexts = <String>{};
    final dedupBatch = _firestore.batch();
    bool hasDups = false;
    for (final doc in existing.docs) {
      final text =
          (doc.data() as Map<String, dynamic>)['text'] as String? ?? '';
      if (!seenTexts.add(text)) {
        dedupBatch.delete(doc.reference);
        hasDups = true;
      }
    }
    if (hasDups) await dedupBatch.commit();

    // ── Step 2: add any missing default phrases ──────────────────────────────
    final toAdd = _kDefaultPhrases
        .where((t) => !seenTexts.contains(t))
        .toList();

    if (toAdd.isNotEmpty) {
      final now = DateTime.now();
      int order = seenTexts.length; // place after the unique survivors
      final addBatch = _firestore.batch();
      for (final text in toAdd) {
        final ref = _col(userId).doc();
        addBatch.set(
          ref,
          PhraseModel(
            id: ref.id,
            text: text,
            order: order++,
            createdAt: now,
          ).toMap(),
        );
      }
      await addBatch.commit();
    }

    await userDoc.set({'phrasesVersion': _kPhrasesVersion},
        SetOptions(merge: true));
  }

  @override
  Future<List<PhraseModel>> getPhrases(String userId) async {
    try {
      final snapshot = await _col(userId).get();
      // Sort first, then deduplicate by text — keeps the lowest-order copy.
      final sorted = snapshot.docs
          .map((doc) => PhraseModel.fromSnapshot(doc))
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));

      final seen = <String>{};
      final unique = sorted.where((p) => seen.add(p.text)).toList();
      return unique;
    } catch (e) {
      throw Exception('Failed to load phrases: $e');
    }
  }

  @override
  Future<void> addPhrase(String userId, String text) async {
    try {
      // Place new phrase at the end
      final snapshot = await _col(userId).get();
      final nextOrder = snapshot.docs.length;
      final docRef = _col(userId).doc();
      await docRef.set(PhraseModel(
        id: docRef.id,
        text: text,
        order: nextOrder,
        createdAt: DateTime.now(),
      ).toMap());
    } catch (e) {
      throw Exception('Failed to add phrase: $e');
    }
  }

  @override
  Future<void> deletePhrase(String userId, String phraseId) async {
    try {
      await _col(userId).doc(phraseId).delete();
    } catch (e) {
      throw Exception('Failed to delete phrase: $e');
    }
  }

  @override
  Future<void> saveOrder(String userId, List<PhraseModel> phrases) async {
    try {
      final batch = _firestore.batch();
      for (int i = 0; i < phrases.length; i++) {
        batch.update(_col(userId).doc(phrases[i].id), {'order': i});
      }
      await batch.commit();
    } catch (e) {
      throw Exception('Failed to save order: $e');
    }
  }
}
