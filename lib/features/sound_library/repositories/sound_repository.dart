import 'package:pulse_hear/features/sound_library/models/sound_model.dart';

abstract class SoundRepository {
  Future<List<SoundModel>> getSounds(String userId);
  Future<void> updateSound(String userId, SoundModel sound);
  Future<void> toggleSound(String userId, String soundId, bool isActive);
  Future<void> initializeDefaultSounds(String userId);
}
