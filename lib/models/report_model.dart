import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/safety.dart';

abstract final class ReportStatus {
  static const pending = 'pending';
  static const reviewed = 'reviewed';
  static const removed = 'removed';
}

class ReportModel {
  const ReportModel({
    required this.id,
    required this.userId,
    required this.songId,
    required this.reason,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String songId;
  final String reason;
  final String status;
  final DateTime? createdAt;

  factory ReportModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return ReportModel(
      id: doc.id,
      userId: parseString(data['userId']),
      songId: parseString(data['songId']),
      reason: parseString(data['reason']),
      status: parseString(data['status'], ReportStatus.pending),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'userId': userId,
        'songId': songId,
        'reason': reason,
        'status': status,
        if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
      };
}
