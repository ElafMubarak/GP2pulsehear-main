import 'package:cloud_firestore/cloud_firestore.dart';

class PhraseModel {
  final String id;
  final String text;
  final int order;
  final DateTime createdAt;

  PhraseModel({
    required this.id,
    required this.text,
    required this.order,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'text': text,
        'order': order,
        'createdAt': createdAt,
      };

  factory PhraseModel.fromMap(Map<String, dynamic> map, String id) {
    return PhraseModel(
      id: id,
      text: map['text'] ?? '',
      order: map['order'] as int? ?? 0,
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  factory PhraseModel.fromSnapshot(DocumentSnapshot snapshot) {
    return PhraseModel.fromMap(
        snapshot.data() as Map<String, dynamic>, snapshot.id);
  }
}
