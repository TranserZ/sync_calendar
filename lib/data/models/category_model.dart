import 'package:cloud_firestore/cloud_firestore.dart';

class CategoryModel {
  final String id;
  final String name;
  final int colorValue;
  final String uid;

  CategoryModel({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.uid,
  });

  CategoryModel copyWith({String? id, String? name, int? colorValue, String? uid}) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      uid: uid ?? this.uid,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'colorValue': colorValue,
        'uid': uid,
      };

  factory CategoryModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return CategoryModel(
      id: doc.id,
      name: d['name'] as String? ?? '',
      colorValue: d['colorValue'] as int? ?? 0xFF4A90D9,
      uid: d['uid'] as String? ?? '',
    );
  }

  Map<String, dynamic> toHive() => {
        'id': id,
        'name': name,
        'colorValue': colorValue,
        'uid': uid,
      };

  factory CategoryModel.fromHive(Map<dynamic, dynamic> map) => CategoryModel(
        id: map['id'] as String,
        name: map['name'] as String? ?? '',
        colorValue: map['colorValue'] as int? ?? 0xFF4A90D9,
        uid: map['uid'] as String? ?? '',
      );

  static List<CategoryModel> defaults(String uid) => [
        CategoryModel(id: 'personal', name: '개인', colorValue: 0xFF4A90D9, uid: uid),
        CategoryModel(id: 'work', name: '업무', colorValue: 0xFF5CB85C, uid: uid),
        CategoryModel(id: 'social', name: '약속', colorValue: 0xFFE74C3C, uid: uid),
      ];
}
