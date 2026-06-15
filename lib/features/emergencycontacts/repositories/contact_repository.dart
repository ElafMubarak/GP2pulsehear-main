import 'package:pulse_hear/features/emergencycontacts/models/contact_model.dart';

abstract class ContactRepository {
  Future<List<ContactModel>> getContacts(String userId);
  Future<void> addContact(String userId, ContactModel contact);
  Future<void> updateContact(String userId, ContactModel contact);
  Future<void> deleteContact(String userId, String contactId);
}
