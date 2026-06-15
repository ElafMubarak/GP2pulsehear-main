import 'package:cloud_firestore/cloud_firestore.dart';

class SoundModel {
  final String id;
  final String title;
  final String subtitle;
  final String image;
  final String category;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  SoundModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.image,
    required this.category,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'subtitle': subtitle,
      'image': image,
      'category': category,
      'isActive': isActive,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  factory SoundModel.fromMap(Map<String, dynamic> map, String id) {
    return SoundModel(
      id: id,
      title: map['title'] ?? '',
      subtitle: map['subtitle'] ?? '',
      image: map['image'] ?? '',
      category: map['category'] ?? 'Alerts',
      isActive: map['isActive'] ?? true,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }

  factory SoundModel.fromSnapshot(DocumentSnapshot snapshot) {
    return SoundModel.fromMap(snapshot.data() as Map<String, dynamic>, snapshot.id);
  }

  SoundModel copyWith({bool? isActive}) {
    return SoundModel(
      id: id,
      title: title,
      subtitle: subtitle,
      image: image,
      category: category,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}