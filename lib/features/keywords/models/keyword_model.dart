import 'package:cloud_firestore/cloud_firestore.dart';

class KeywordModel {
  final String id;
  final String word;
  final String language;
  final bool isActive;
  final String label;
  final DateTime createdAt;
  final DateTime updatedAt;

  KeywordModel({
    required this.id,
    required this.word,
    required this.language,
    required this.isActive,
    this.label = '',
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'word': word,
      'language': language,
      'isActive': isActive,
      'label': label,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  factory KeywordModel.fromMap(Map<String, dynamic> map, String id) {
    return KeywordModel(
      id: id,
      word: map['word'] ?? '',
      language: map['language'] ?? 'Arabic',
      isActive: map['isActive'] ?? true,
      label: map['label'] ?? '',
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }

  factory KeywordModel.fromSnapshot(DocumentSnapshot snapshot) {
    return KeywordModel.fromMap(snapshot.data() as Map<String, dynamic>, snapshot.id);
  }
}