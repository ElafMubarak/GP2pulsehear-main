import 'package:cloud_firestore/cloud_firestore.dart';

class ContactModel {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String relation;
  final String timer;
  final int priority;
  final DateTime createdAt;
  final DateTime updatedAt;

  ContactModel({
    required this.id,
    required this.name,
    required this.phone,
    this.email = '',
    required this.relation,
    required this.timer,
    this.priority = 1,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'email': email,
      'relation': relation,
      'timer': timer,
      'priority': priority,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  ContactModel copyWith({
    String? name,
    String? phone,
    String? email,
    String? relation,
    String? timer,
    int? priority,
  }) {
    return ContactModel(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      relation: relation ?? this.relation,
      timer: timer ?? this.timer,
      priority: priority ?? this.priority,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  factory ContactModel.fromMap(Map<String, dynamic> map, String id) {
    final now = DateTime.now();
    return ContactModel(
      id: id,
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'] ?? '',
      relation: map['relation'] ?? '',
      timer: map['timer'] ?? '5 min',
      priority: (map['priority'] as int?) ?? 1,
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : now,
      updatedAt: map['updatedAt'] != null
          ? (map['updatedAt'] as Timestamp).toDate()
          : now,
    );
  }

  factory ContactModel.fromSnapshot(DocumentSnapshot snapshot) {
    return ContactModel.fromMap(
        snapshot.data() as Map<String, dynamic>, snapshot.id);
  }
}
