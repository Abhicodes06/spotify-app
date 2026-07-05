import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/safety.dart';

class AdminStatsModel {
  const AdminStatsModel({
    required this.totalUsers,
    required this.totalSongs,
    required this.totalPlaylists,
    required this.totalReports,
    this.updatedAt,
  });

  final int totalUsers;
  final int totalSongs;
  final int totalPlaylists;
  final int totalReports;
  final DateTime? updatedAt;

  factory AdminStatsModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return AdminStatsModel(
      totalUsers: parseInt(data['totalUsers']),
      totalSongs: parseInt(data['totalSongs']),
      totalPlaylists: parseInt(data['totalPlaylists']),
      totalReports: parseInt(data['totalReports']),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
