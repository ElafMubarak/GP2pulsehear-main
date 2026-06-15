import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pulse_hear/features/emergencycontacts/models/contact_model.dart';
import 'package:pulse_hear/features/emergencycontacts/repositories/contact_repository.dart';

class ContactRepositoryImpl implements ContactRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  ContactRepositoryImpl();

  @override
  Future<List<ContactModel>> getContacts(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('emergency_contacts')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => ContactModel.fromSnapshot(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to load contacts: $e');
    }
  }

  @override
  Future<void> addContact(String userId, ContactModel contact) async {
    try {
      final docRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('emergency_contacts')
          .doc();

      final contactWithId = ContactModel(
        id: docRef.id,
        name: contact.name,
        phone: contact.phone,
        relation: contact.relation,
        timer: contact.timer,
        createdAt: contact.createdAt,
        updatedAt: contact.updatedAt,
      );

      await docRef.set(contactWithId.toMap());
    } catch (e) {
      throw Exception('Failed to add contact: $e');
    }
  }

  @override
  Future<void> updateContact(String userId, ContactModel contact) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('emergency_contacts')
          .doc(contact.id)
          .update(contact.toMap());
    } catch (e) {
      throw Exception('Failed to update contact: $e');
    }
  }

  @override
  Future<void> deleteContact(String userId, String contactId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('emergency_contacts')
          .doc(contactId)
          .delete();
    } catch (e) {
      throw Exception('Failed to delete contact: $e');
    }
  }
}
