import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/safety.dart';

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.photoUrl,
    required this.role,
    required this.isBlocked,
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String photoUrl;
  final String role;
  final bool isBlocked;
  final DateTime? createdAt;

  bool get isAdmin => role.toLowerCase() == 'admin';

  factory UserModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return UserModel(
      id: doc.id,
      name: parseString(data['name'], 'Listener'),
      email: parseString(data['email']),
      photoUrl: parseString(data['photoUrl']),
      role: parseString(data['role'], 'user'),
      isBlocked: parseBool(data['isBlocked']),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'email': email,
        'photoUrl': photoUrl,
        'role': role,
        'isBlocked': isBlocked,
        if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
      };

  UserModel copyWith({
    String? name,
    String? email,
    String? photoUrl,
    String? role,
    bool? isBlocked,
  }) =>
      UserModel(
        id: id,
        name: name ?? this.name,
        email: email ?? this.email,
        photoUrl: photoUrl ?? this.photoUrl,
        role: role ?? this.role,
        isBlocked: isBlocked ?? this.isBlocked,
        createdAt: createdAt,
      );
}
