import 'package:pulse_hear/features/texttospeech/models/phrase_model.dart';

abstract class PhraseRepository {
  Future<void> initializeDefaultPhrases(String userId);
  Future<List<PhraseModel>> getPhrases(String userId);
  Future<void> addPhrase(String userId, String text);
  Future<void> deletePhrase(String userId, String phraseId);
  Future<void> saveOrder(String userId, List<PhraseModel> phrases);
}
