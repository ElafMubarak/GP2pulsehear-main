import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pulse_hear/features/sound_library/models/sound_model.dart';
import 'package:pulse_hear/features/sound_library/services/sound_service.dart';

class SoundController extends GetxController {
  final SoundService _soundService;
  final TextEditingController searchController = TextEditingController();

  RxList<SoundModel> sounds = <SoundModel>[].obs;
  RxList<SoundModel> filteredSounds = <SoundModel>[].obs;
  RxString selectedCategory = 'All'.obs;
  RxBool isLoading = false.obs;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  SoundController(this._soundService);

  @override
  void onInit() {
    super.onInit();
    loadSounds();
  }

  Future<void> loadSounds({bool forceRefresh = false}) async {
    // Return immediately if already cached — avoids Firestore round-trips
    // on every screen open. Toggle/update methods keep local state in sync.
    if (sounds.isNotEmpty && !forceRefresh) return;

    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      isLoading.value = true;
      await _soundService.initializeDefaultSounds(userId);
      final soundList = await _soundService.getSounds(userId);
      sounds.assignAll(soundList);
      filteredSounds.assignAll(soundList);
    } catch (e) {
      Get.snackbar('Error', 'Failed to load sounds: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void filterSounds(String query) {
    final category = selectedCategory.value;
    filteredSounds.assignAll(sounds.where((sound) {
      final categoryOk = category == 'All' || sound.category == category;
      final searchOk = query.isEmpty ||
          sound.title.toLowerCase().contains(query.toLowerCase()) ||
          sound.subtitle.toLowerCase().contains(query.toLowerCase());
      return categoryOk && searchOk;
    }).toList());
  }

  void filterByCategory(String category) {
    selectedCategory.value = category;
    filterSounds(searchController.text);
  }

  Future<void> updateSound(SoundModel sound) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      isLoading.value = true;
      await _soundService.updateSound(userId, sound);
      await loadSounds(forceRefresh: true);
    } catch (e) {
      Get.snackbar('Error', 'Failed to update sound: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> toggleSound(String soundId, bool isActive) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    // Optimistically update local state so the UI responds instantly
    final soundIndex = sounds.indexWhere((sound) => sound.id == soundId);
    SoundModel? previous;
    if (soundIndex != -1) {
      previous = sounds[soundIndex];
      sounds[soundIndex] = sounds[soundIndex].copyWith(isActive: isActive);
      final filteredIndex =
          filteredSounds.indexWhere((sound) => sound.id == soundId);
      if (filteredIndex != -1) {
        filteredSounds[filteredIndex] =
            filteredSounds[filteredIndex].copyWith(isActive: isActive);
      }
    }

    try {
      await _soundService.toggleSound(userId, soundId, isActive);
    } catch (e) {
      // Revert on failure
      if (soundIndex != -1 && previous != null) {
        sounds[soundIndex] = previous;
        final filteredIndex =
            filteredSounds.indexWhere((sound) => sound.id == soundId);
        if (filteredIndex != -1) {
          filteredSounds[filteredIndex] = previous;
        }
      }
      Get.snackbar('Error', 'Failed to toggle sound: $e');
    }
  }
}
