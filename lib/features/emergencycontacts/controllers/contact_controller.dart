import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pulse_hear/features/emergencycontacts/models/contact_model.dart';
import 'package:pulse_hear/features/emergencycontacts/services/contact_service.dart';

class ContactController extends GetxController {
  final ContactService _contactService;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final TextEditingController searchController = TextEditingController();

  RxList<ContactModel> contacts = <ContactModel>[].obs;
  RxList<ContactModel> filteredContacts = <ContactModel>[].obs;

  /// True only during the very first load (shows full-screen spinner)
  RxBool isLoading = false.obs;

  /// True during add / update / delete (list stays visible)
  RxBool isSubmitting = false.obs;

  /// Non-empty when the last load/refresh failed — shown inline in the screen
  RxString loadError = ''.obs;

  ContactController(this._contactService);

  @override
  void onInit() {
    super.onInit();
    loadContacts();
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  Future<void> loadContacts() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      isLoading.value = true;
      loadError.value = '';
      final list = await _contactService.getContacts(userId);
      contacts.assignAll(list);
      _applyFilter(searchController.text);
    } catch (e) {
      loadError.value = 'Could not load contacts.\nCheck your connection and try again.';
    } finally {
      isLoading.value = false;
    }
  }

  void filterContacts(String query) => _applyFilter(query);

  void _applyFilter(String query) {
    final base = query.isEmpty
        ? contacts.toList()
        : contacts
            .where((c) => c.name.toLowerCase().contains(query.toLowerCase()))
            .toList();
    base.sort((a, b) => a.priority.compareTo(b.priority));
    filteredContacts.assignAll(base);
  }

  Future<void> addContact({
    required String name,
    required String phone,
    String email = '',
    required String relation,
    required String timer,
    int priority = 1,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      isSubmitting.value = true;
      await _contactService.addContact(
        userId,
        name: name,
        phone: phone,
        email: email,
        relation: relation,
        timer: timer,
        priority: priority,
      );
      await _refresh(userId);
    } catch (e) {
      Get.snackbar('Error', 'Failed to add contact: $e');
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> updateContact(ContactModel contact) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      isSubmitting.value = true;
      await _contactService.updateContact(userId, contact);
      await _refresh(userId);
    } catch (e) {
      Get.snackbar('Error', 'Failed to update contact: $e');
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> deleteContact(String contactId) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      isSubmitting.value = true;
      await _contactService.deleteContact(userId, contactId);
      await _refresh(userId);
    } catch (e) {
      Get.snackbar('Error', 'Failed to delete contact: $e');
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> _refresh(String userId) async {
    try {
      final list = await _contactService.getContacts(userId);
      loadError.value = '';
      contacts.assignAll(list);
      _applyFilter(searchController.text);
    } catch (e) {
      loadError.value = 'Could not refresh contacts.\nCheck your connection and try again.';
    }
  }
}
