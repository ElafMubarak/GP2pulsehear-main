import 'package:flutter/foundation.dart';
import 'package:pulse_hear/features/sound_library/models/sound_model.dart';
import 'package:pulse_hear/features/sound_library/repositories/sound_repository.dart';

class SoundService {
  final SoundRepository _repository;

  SoundService(this._repository);

  Future<List<SoundModel>> getSounds(String userId) async {
    return await _repository.getSounds(userId);
  }

  Future<void> updateSound(String userId, SoundModel sound) async {
    await _repository.updateSound(userId, sound);
  }

  Future<void> toggleSound(String userId, String soundId, bool isActive) async {
    debugPrint('Service: Toggling sound $soundId to $isActive for user $userId');
    await _repository.toggleSound(userId, soundId, isActive);
    debugPrint('Service: Toggle completed for sound $soundId');
  }

  Future<void> initializeDefaultSounds(String userId) async {
    await _repository.initializeDefaultSounds(userId);
  }
}