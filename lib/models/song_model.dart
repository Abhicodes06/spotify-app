import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/duration_formatter.dart';
import '../core/utils/safety.dart';

class SongModel {
  const SongModel({
    required this.id,
    required this.title,
    required this.artistName,
    required this.audioUrl,
    required this.coverImageUrl,
    required this.durationSeconds,
    required this.language,
    required this.isActive,
    required this.isPremium,
    required this.playCount,
    required this.uploadedBy,
    this.createdAt,
  });

  final String id;
  final String title;
  final String artistName;
  final String audioUrl;
  final String coverImageUrl;
  /// Stored in Firestore as seconds (`duration`).
  final int durationSeconds;
  final String language;
  final bool isActive;
  final bool isPremium;
  final int playCount;
  final String uploadedBy;
  final DateTime? createdAt;

  int get durationMs =>
      durationSeconds > 0 ? durationSeconds * 1000 : 0;

  String get durationLabel => formatDurationMs(durationMs);

  factory SongModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final durationRaw = data['duration'];
    var seconds = parseIntFlexible(durationRaw);
    // Allow legacy docs that mistakenly stored milliseconds.
    if (seconds > 36000) {
      seconds = (seconds / 1000).round();
    }
    return SongModel(
      id: doc.id,
      title: parseString(data['title'], 'Untitled'),
      artistName: parseString(data['artistName'], 'Unknown Artist'),
      audioUrl: parseString(data['audioUrl']),
      coverImageUrl: parseString(data['coverImageUrl']),
      durationSeconds: seconds,
      language: parseString(data['language'], 'Unknown'),
      isActive: parseBool(data['isActive'], true),
      isPremium: parseBool(data['isPremium']),
      playCount: parseInt(data['playCount']),
      uploadedBy: parseString(data['uploadedBy']),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'artistName': artistName,
        'audioUrl': audioUrl,
        'coverImageUrl': coverImageUrl,
        'duration': durationSeconds,
        'language': language,
        'isActive': isActive,
        'isPremium': isPremium,
        'playCount': playCount,
        'uploadedBy': uploadedBy,
        if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
      };
}
