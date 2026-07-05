import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/safety.dart';

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.isActive,
    this.createdAt,
  });

  final String id;
  final String name;
  final String imageUrl;
  final bool isActive;
  final DateTime? createdAt;

  factory CategoryModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return CategoryModel(
      id: doc.id,
      name: parseString(data['name'], 'Category'),
      imageUrl: parseString(data['imageUrl']),
      isActive: parseBool(data['isActive'], true),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'imageUrl': imageUrl,
        'isActive': isActive,
        if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
      };
}
