import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:pulse_hear/features/texttospeech/models/phrase_model.dart';
import 'package:pulse_hear/features/texttospeech/services/phrase_service.dart';

class PhraseController extends GetxController {
  final PhraseService _service;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  RxList<PhraseModel> phrases = <PhraseModel>[].obs;
  RxBool isLoading = false.obs;
  RxBool isAdding = false.obs;
  RxString loadError = ''.obs;

  PhraseController(this._service);

  @override
  void onInit() {
    super.onInit();
    loadPhrases();
  }

  Future<void> loadPhrases({bool forceRefresh = false}) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      loadError.value = 'Not logged in. Please sign in and try again.';
      return;
    }
    // Already loaded this session — skip unless forced
    if (phrases.isNotEmpty && !forceRefresh) return;
    try {
      isLoading.value = true;
      loadError.value = '';
      await _service.initializeDefaultPhrases(userId);
      final list = await _service.getPhrases(userId);
      phrases.assignAll(list);
    } catch (e) {
      loadError.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> addPhrase(String text) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      Get.snackbar('Error', 'Not logged in. Please sign in.');
      return;
    }
    try {
      isAdding.value = true;
      await _service.addPhrase(userId, text);
      await loadPhrases(forceRefresh: true);
    } catch (e) {
      Get.snackbar('Error', e.toString());
    } finally {
      isAdding.value = false;
    }
  }

  Future<void> deletePhrase(String phraseId) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      await _service.deletePhrase(userId, phraseId);
      await loadPhrases(forceRefresh: true);
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  /// Reorder locally (no Firestore yet — call saveOrder to persist)
  void reorder(int oldIndex, int newIndex) {
    final list = phrases.toList();
    if (newIndex > oldIndex) newIndex--;
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    phrases.assignAll(list);
  }

  Future<void> saveOrder() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      await _service.saveOrder(userId, phrases.toList());
    } catch (e) {
      Get.snackbar('Error', 'Failed to save order: $e');
    }
  }
}
