import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String? id;
  final String name;
  final String email;
  final String? phone;
  final String? role;
  final Timestamp? createdAt;
  final Timestamp? lastActiveAt;
  final String? password;

  const UserModel({
    this.id,
    required this.name,
    required this.email,
    this.phone,
    this.role,
    this.createdAt,
    this.lastActiveAt,
    this.password,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
        'createdAt': createdAt,
        'lastActiveAt': lastActiveAt,
      };

  factory UserModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return UserModel(
      id: doc.id,
      name: (data['name'] ?? data['displayName'] ?? '') as String,
      email: (data['email'] ?? '') as String,
      phone: data['phone'] as String?,
      role: data['role'] as String?,
      createdAt: data['createdAt'] as Timestamp?,
      lastActiveAt: data['lastActiveAt'] as Timestamp?,
    );
  }

  UserModel copyWith({
    String? name,
    String? email,
    String? phone,
    String? role,
    Timestamp? createdAt,
    Timestamp? lastActiveAt,
    String? password,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      password: password ?? this.password,
    );
  }
}
