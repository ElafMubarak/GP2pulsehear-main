import 'package:pulse_hear/features/keywords/models/keyword_model.dart';

abstract class KeywordRepository {
  Future<List<KeywordModel>> getKeywords(String userId);
  Future<void> addKeyword(String userId, KeywordModel keyword);
  Future<void> updateKeyword(String userId, KeywordModel keyword);
  Future<void> deleteKeyword(String userId, String keywordId);
  Future<void> toggleKeyword(String userId, String keywordId, bool isActive);
}