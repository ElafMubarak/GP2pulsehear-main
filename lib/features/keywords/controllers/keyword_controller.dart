import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pulse_hear/features/keywords/models/keyword_model.dart';
import 'package:pulse_hear/features/keywords/services/keyword_service.dart';

class KeywordController extends GetxController {
  final KeywordService _keywordService;
  final TextEditingController searchController = TextEditingController();
  
  RxList<KeywordModel> keywords = <KeywordModel>[].obs;
  RxList<KeywordModel> filteredKeywords = <KeywordModel>[].obs;
  RxBool isLoading = false.obs;
 final FirebaseAuth _auth = FirebaseAuth.instance;
  KeywordController(this._keywordService);

  @override
  void onInit() {
    super.onInit();
    loadKeywords();
  }

  Future<void> loadKeywords() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      isLoading.value = true;
      final keywordList = await _keywordService.getKeywords(userId);
      keywords.assignAll(keywordList);
      filteredKeywords.assignAll(keywordList);
    } catch (e) {
      Get.snackbar('Error', 'Failed to load keywords: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void filterKeywords(String query) {
    if (query.isEmpty) {
      filteredKeywords.assignAll(keywords);
    } else {
      filteredKeywords.assignAll(keywords.where((keyword) {
        return keyword.word.toLowerCase().contains(query.toLowerCase());
      }).toList());
    }
  }

  Future<void> addKeyword(String word, String language, {String label = ''}) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      isLoading.value = true;
      await _keywordService.addKeyword(userId, word, language, label: label);
      await loadKeywords();
      searchController.clear();
    } catch (e) {
      Get.snackbar('Error', 'Failed to add keyword: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateKeyword(KeywordModel keyword) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      isLoading.value = true;
      await _keywordService.updateKeyword(userId, keyword);
      await loadKeywords();
    } catch (e) {
      Get.snackbar('Error', 'Failed to update keyword: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> deleteKeyword(String keywordId) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      isLoading.value = true;
      await _keywordService.deleteKeyword(userId, keywordId);
      await loadKeywords();
    } catch (e) {
      Get.snackbar('Error', 'Failed to delete keyword: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> toggleKeyword(String keywordId, bool isActive) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      isLoading.value = true;
      await _keywordService.toggleKeyword(userId, keywordId, isActive);
      await loadKeywords();
    } catch (e) {
      Get.snackbar('Error', 'Failed to toggle keyword: $e');
    } finally {
      isLoading.value = false;
    }
  }
}