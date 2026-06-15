import 'package:pulse_hear/features/keywords/models/keyword_model.dart';
import 'package:pulse_hear/features/keywords/repositories/keyword_repository.dart';

class KeywordService {
  final KeywordRepository _repository;

  KeywordService(this._repository);

  Future<List<KeywordModel>> getKeywords(String userId) async {
    return await _repository.getKeywords(userId);
  }

  Future<void> addKeyword(String userId, String word, String language, {String label = ''}) async {
    final keyword = KeywordModel(
      id: '',
      word: word,
      language: language,
      isActive: true,
      label: label,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    await _repository.addKeyword(userId, keyword);
  }

  Future<void> updateKeyword(String userId, KeywordModel keyword) async {
    await _repository.updateKeyword(userId, keyword);
  }

  Future<void> deleteKeyword(String userId, String keywordId) async {
    await _repository.deleteKeyword(userId, keywordId);
  }

  Future<void> toggleKeyword(String userId, String keywordId, bool isActive) async {
    await _repository.toggleKeyword(userId, keywordId, isActive);
  }
}