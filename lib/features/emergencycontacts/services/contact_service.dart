import 'package:pulse_hear/features/emergencycontacts/models/contact_model.dart';
import 'package:pulse_hear/features/emergencycontacts/repositories/contact_repository.dart';

class ContactService {
  final ContactRepository _repository;

  ContactService(this._repository);

  Future<List<ContactModel>> getContacts(String userId) async {
    return await _repository.getContacts(userId);
  }

  Future<void> addContact(
    String userId, {
    required String name,
    required String phone,
    String email = '',
    required String relation,
    required String timer,
    int priority = 1,
  }) async {
    final now = DateTime.now();
    final contact = ContactModel(
      id: '',
      name: name,
      phone: phone,
      email: email,
      relation: relation,
      timer: timer,
      priority: priority,
      createdAt: now,
      updatedAt: now,
    );
    await _repository.addContact(userId, contact);
  }

  Future<void> updateContact(String userId, ContactModel contact) async {
    await _repository.updateContact(userId, contact);
  }

  Future<void> deleteContact(String userId, String contactId) async {
    await _repository.deleteContact(userId, contactId);
  }
}
