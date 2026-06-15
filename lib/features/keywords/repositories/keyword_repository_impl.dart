import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pulse_hear/features/keywords/models/keyword_model.dart';
import 'package:pulse_hear/features/keywords/repositories/keyword_repository.dart';

class KeywordRepositoryImpl implements KeywordRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  KeywordRepositoryImpl();

  @override
  Future<List<KeywordModel>> getKeywords(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('keywords')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => KeywordModel.fromSnapshot(doc)).toList();
    } catch (e) {
      throw Exception('Failed to load keywords: $e');
    }
  }

  @override
  Future<void> addKeyword(String userId, KeywordModel keyword) async {
    try {
      final docRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('keywords')
          .doc();

      final keywordWithId = KeywordModel(
        id: docRef.id,
        word: keyword.word,
        language: keyword.language,
        isActive: keyword.isActive,
        label: keyword.label,
        createdAt: keyword.createdAt,
        updatedAt: keyword.updatedAt,
      );

      await docRef.set(keywordWithId.toMap());
    } catch (e) {
      throw Exception('Failed to add keyword: $e');
    }
  }

  @override
  Future<void> updateKeyword(String userId, KeywordModel keyword) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('keywords')
          .doc(keyword.id)
          .update(keyword.toMap());
    } catch (e) {
      throw Exception('Failed to update keyword: $e');
    }
  }

  @override
  Future<void> deleteKeyword(String userId, String keywordId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('keywords')
          .doc(keywordId)
          .delete();
    } catch (e) {
      throw Exception('Failed to delete keyword: $e');
    }
  }

  @override
  Future<void> toggleKeyword(String userId, String keywordId, bool isActive) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('keywords')
          .doc(keywordId)
          .update({
        'isActive': isActive,
        'updatedAt': DateTime.now(),
      });
    } catch (e) {
      throw Exception('Failed to toggle keyword: $e');
    }
  }
}