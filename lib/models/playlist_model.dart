import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/safety.dart';

class PlaylistModel {
  const PlaylistModel({
    required this.id,
    required this.name,
    required this.coverImageUrl,
    required this.isPublic,
    required this.userId,
    required this.songIds,
    this.createdAt,
  });

  final String id;
  final String name;
  final String coverImageUrl;
  final bool isPublic;
  final String userId;
  final List<String> songIds;
  final DateTime? createdAt;

  factory PlaylistModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final ids = data['songIds'];
    List<String> list = [];
    if (ids is List) {
      list =
          ids.map((e) => e?.toString() ?? '').where((e) => e.isNotEmpty).toList();
    }
    return PlaylistModel(
      id: doc.id,
      name: parseString(data['name'], 'Playlist'),
      coverImageUrl: parseString(data['coverImageUrl']),
      isPublic: parseBool(data['isPublic']),
      userId: parseString(data['userId']),
      songIds: list,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'coverImageUrl': coverImageUrl,
        'isPublic': isPublic,
        'userId': userId,
        'songIds': songIds,
        if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
      };
}
