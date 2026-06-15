import 'package:pulse_hear/features/texttospeech/models/phrase_model.dart';
import 'package:pulse_hear/features/texttospeech/repositories/phrase_repository.dart';

class PhraseService {
  final PhraseRepository _repository;

  PhraseService(this._repository);

  Future<void> initializeDefaultPhrases(String userId) =>
      _repository.initializeDefaultPhrases(userId);

  Future<List<PhraseModel>> getPhrases(String userId) =>
      _repository.getPhrases(userId);

  Future<void> addPhrase(String userId, String text) =>
      _repository.addPhrase(userId, text);

  Future<void> deletePhrase(String userId, String phraseId) =>
      _repository.deletePhrase(userId, phraseId);

  Future<void> saveOrder(String userId, List<PhraseModel> phrases) =>
      _repository.saveOrder(userId, phrases);
}
