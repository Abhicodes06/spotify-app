import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/collections.dart';
import '../models/app_settings_model.dart';
import '../models/category_model.dart';
import '../models/playlist_model.dart';
import '../models/report_model.dart';
import '../models/song_model.dart';
import '../models/user_model.dart';
import '../models/admin_stats_model.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  // ─── Songs ───────────────────────────────────────────────────────────────

  Stream<List<SongModel>> streamActiveSongs() =>
      _db.collection(FbCollections.songs).snapshots().map((snapshot) => snapshot.docs
          .map(SongModel.fromDoc)
          .where((s) => s.isActive && s.audioUrl.isNotEmpty)
          .toList());

  Future<List<SongModel>> fetchSongsByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    final out = <SongModel>[];
    // Firestore 'in' queries limited to 10 per query.
    for (var i = 0; i < ids.length; i += 10) {
      final end = i + 10 > ids.length ? ids.length : i + 10;
      final chunk = ids.sublist(i, end);
      final q = await _db
          .collection(FbCollections.songs)
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      out.addAll(q.docs.map(SongModel.fromDoc));
    }
    // Preserve playlist order.
    final map = {for (final s in out) s.id: s};
    return ids.map((id) => map[id]).whereType<SongModel>().toList();
  }

  Future<void> incrementPlayCount(String songId) async {
    final doc = _db.collection(FbCollections.songs).doc(songId);
    try {
      await doc.update({'playCount': FieldValue.increment(1)});
    } catch (_) {
      await doc.set(
        {'playCount': FieldValue.increment(1)},
        SetOptions(merge: true),
      );
    }
  }

  Future<SongModel?> fetchSong(String id) async {
    final d = await _db.collection(FbCollections.songs).doc(id).get();
    return d.exists ? SongModel.fromDoc(d) : null;
  }

  Stream<List<SongModel>> adminStreamAllSongs() => _db
      .collection(FbCollections.songs)
      .snapshots()
      .map((s) {
        final list = s.docs.map(SongModel.fromDoc).toList();
        list.sort((a, b) =>
            (b.createdAt ?? DateTime(1970)).compareTo(a.createdAt ?? DateTime(1970)));
        return list;
      });

  Future<void> upsertSong(SongModel song) async {
    final data = {...song.toFirestore()};
    await _db.collection(FbCollections.songs).doc(song.id).set({
      ...data,
      if (song.createdAt == null) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String> createSong(Map<String, dynamic> data) async {
    final ref = await _db.collection(FbCollections.songs).add({
      ...data,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> updateSong(String id, Map<String, dynamic> data) async {
    await _db.collection(FbCollections.songs).doc(id).update(data);
  }

  Future<void> deactivateSong(String id) async =>
      updateSong(id, {'isActive': false});

  // ─── Categories ────────────────────────────────────────────────────────────

  Stream<List<CategoryModel>> streamActiveCategories() =>
      _db.collection(FbCollections.categories).snapshots().map((s) {
        final list =
            s.docs.map(CategoryModel.fromDoc).where((c) => c.isActive).toList();
        list.sort((a, b) => a.name.compareTo(b.name));
        return list;
      });

  Stream<List<CategoryModel>> adminStreamCategories() =>
      _db.collection(FbCollections.categories).snapshots().map((s) {
        final list = s.docs.map(CategoryModel.fromDoc).toList();
        list.sort((a, b) =>
            (b.createdAt ?? DateTime(1970)).compareTo(a.createdAt ?? DateTime(1970)));
        return list;
      });

  Future<String> createCategory(Map<String, dynamic> data) async {
    final ref = await _db.collection(FbCollections.categories).add({
      ...data,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> updateCategory(String id, Map<String, dynamic> patch) =>
      _db.collection(FbCollections.categories).doc(id).update(patch);

  // ─── Liked ─────────────────────────────────────────────────────────────────

  String likedCompositeId(String userId, String songId) => '${userId}_$songId';

  Future<bool> isSongLiked(String userId, String songId) async {
    final d = await _db
        .collection(FbCollections.likedSongs)
        .doc(likedCompositeId(userId, songId))
        .get();
    return d.exists;
  }

  Stream<Set<String>> likedSongIdsStream(String userId) => _db
      .collection(FbCollections.likedSongs)
      .where('userId', isEqualTo: userId)
      .snapshots()
      .map((s) =>
          s.docs.map((d) => parseStringSafe(d.data()['songId'])).where((id) => id.isNotEmpty).toSet());

  Future<void> likeSong({
    required String userId,
    required String songId,
  }) async {
    await _db
        .collection(FbCollections.likedSongs)
        .doc(likedCompositeId(userId, songId))
        .set({
      'userId': userId,
      'songId': songId,
      'likedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> unlikeSong({
    required String userId,
    required String songId,
  }) async {
    await _db
        .collection(FbCollections.likedSongs)
        .doc(likedCompositeId(userId, songId))
        .delete();
  }

  Future<List<SongModel>> likedSongs(String userId) async {
    final snap = await _db
        .collection(FbCollections.likedSongs)
        .where('userId', isEqualTo: userId)
        .limit(300)
        .get();
    final ids = snap.docs
        .map((d) => parseStringSafe(d.data()['songId']))
        .where((id) => id.isNotEmpty)
        .toList();
    return fetchSongsByIds(ids);
  }

  // ─── Recently played ─────────────────────────────────────────────────────

  Future<void> upsertRecentlyPlayed({
    required String userId,
    required String songId,
  }) async {
    final id = '${userId}_$songId';
    await _db.collection(FbCollections.recentlyPlayed).doc(id).set({
      'userId': userId,
      'songId': songId,
      'playedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<List<SongModel>> recentlyPlayedSongStream(String userId) =>
      _db
          .collection(FbCollections.recentlyPlayed)
          .where('userId', isEqualTo: userId)
          .limit(80)
          .snapshots()
          .asyncMap((snap) async {
        final docs = [...snap.docs];
        docs.sort((a, b) {
          final ta = _ts(a.data()['playedAt']);
          final tb = _ts(b.data()['playedAt']);
          return tb.compareTo(ta);
        });
        final ids = docs.map((d) => parseStringSafe(d.data()['songId'])).toList();
        final songs = await fetchSongsByIds(ids);
        return songs.where((s) => s.isActive && s.audioUrl.isNotEmpty).toList();
      });

  DateTime _ts(dynamic v) {
    if (v is Timestamp) return v.toDate();
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  // ─── Playlists ─────────────────────────────────────────────────────────────

  Stream<List<PlaylistModel>> playlistsForUser(String uid) =>
      _db
          .collection(FbCollections.playlists)
          .where('userId', isEqualTo: uid)
          .snapshots()
          .map((s) =>
              s.docs.map(PlaylistModel.fromDoc).toList());

  Future<String> createPlaylist({
    required String userId,
    required String name,
    String coverImageUrl = '',
    bool isPublic = false,
    List<String> songIds = const [],
  }) async {
    final ref = await _db.collection(FbCollections.playlists).add({
      'name': name,
      'coverImageUrl': coverImageUrl,
      'isPublic': isPublic,
      'userId': userId,
      'songIds': songIds,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> updatePlaylistCover(String playlistId, String url) =>
      _db.collection(FbCollections.playlists).doc(playlistId).update({
        'coverImageUrl': url,
      });

  Future<void> renamePlaylist(String playlistId, String name) =>
      _db.collection(FbCollections.playlists).doc(playlistId).update({'name': name});

  Future<void> addSongToPlaylist({
    required String playlistId,
    required String songId,
  }) async {
    await _db.collection(FbCollections.playlists).doc(playlistId).update({
      'songIds': FieldValue.arrayUnion([songId]),
    });
  }

  Future<void> removeSongFromPlaylist({
    required String playlistId,
    required String songId,
  }) async {
    await _db.collection(FbCollections.playlists).doc(playlistId).update({
      'songIds': FieldValue.arrayRemove([songId]),
    });
  }

  Future<void> deletePlaylist(String id) =>
      _db.collection(FbCollections.playlists).doc(id).delete();

  Stream<PlaylistModel?> playlistStream(String id) =>
      _db.collection(FbCollections.playlists).doc(id).snapshots().map(
            (s) => s.exists ? PlaylistModel.fromDoc(s) : null,
          );

  // ─── Search ──────────────────────────────────────────────────────────────

  List<SongModel> searchLocal(List<SongModel> pool, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    return pool.where((s) {
      final t = '${s.title} ${s.artistName} ${s.language}'.toLowerCase();
      return t.contains(q);
    }).toList();
  }

  // ─── Categories → songs ────────────────────────────────────────────────────

  List<SongModel> songsMatchingCategory(List<SongModel> songs, CategoryModel cat) {
    final n = cat.name.trim().toLowerCase();
    return songs.where((s) => s.language.trim().toLowerCase() == n).toList();
  }

  // ─── Reports ───────────────────────────────────────────────────────────────

  Future<void> submitReport({
    required String userId,
    required String songId,
    required String reason,
  }) async {
    await _db.collection(FbCollections.reports).add({
      'userId': userId,
      'songId': songId,
      'reason': reason,
      'status': ReportStatus.pending,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<ReportModel>> pendingReportsStream() => _db
      .collection(FbCollections.reports)
      .where('status', isEqualTo: ReportStatus.pending)
      .snapshots()
      .map((s) {
        final list = s.docs.map(ReportModel.fromDoc).toList();
        list.sort((a, b) =>
            (b.createdAt ?? DateTime(1970)).compareTo(a.createdAt ?? DateTime(1970)));
        return list;
      });

  Stream<List<ReportModel>> allReportsStreamDescending() =>
      _db.collection(FbCollections.reports).snapshots().map((s) {
        final list = s.docs.map(ReportModel.fromDoc).toList();
        list.sort((a, b) =>
            (b.createdAt ?? DateTime(1970)).compareTo(a.createdAt ?? DateTime(1970)));
        return list;
      });

  Future<void> updateReportStatus(String id, String status) =>
      _db.collection(FbCollections.reports).doc(id).update({'status': status});

  // ─── Users ─────────────────────────────────────────────────────────────────

  Stream<List<UserModel>> adminUsersStream() => _db
      .collection(FbCollections.users)
      .snapshots()
      .map((s) {
        final list = s.docs.map(UserModel.fromDoc).toList();
        list.sort((a, b) =>
            (b.createdAt ?? DateTime(1970)).compareTo(a.createdAt ?? DateTime(1970)));
        return list;
      });

  Future<void> setUserBlocked(String uid, bool blocked) =>
      _db.collection(FbCollections.users).doc(uid).update({'isBlocked': blocked});

  Future<void> setUserRole(String uid, String role) =>
      _db.collection(FbCollections.users).doc(uid).update({'role': role});

  int countUsersApprox(List<UserModel> u) => u.length;

  // ─── Stats & settings ─────────────────────────────────────────────────────

  Stream<AdminStatsModel?> adminStatsStream() => _db
      .collection(FbCollections.adminStats)
      .doc(FbCollections.adminStatsDocId)
      .snapshots()
      .map((d) =>
          d.exists ? AdminStatsModel.fromDoc(d) : null);

  Stream<AppSettingsModel?> appSettingsStream() =>
      _db.collection(FbCollections.appSettings).doc(FbCollections.appSettingsDocId).snapshots().map(
            (s) =>
                s.exists ? AppSettingsModel.fromDoc(s) : null,
          );

  Future<void> saveAppSettings(AppSettingsModel m) =>
      _db.collection(FbCollections.appSettings).doc(FbCollections.appSettingsDocId).set(
            m.toFirestore(),
            SetOptions(merge: true),
          );

  Future<void> recomputeStatsFromDb() async {
    final counts = await Future.wait([
      _db.collection(FbCollections.users).count().get(),
      _db.collection(FbCollections.songs).count().get(),
      _db.collection(FbCollections.playlists).count().get(),
      _db.collection(FbCollections.reports).count().get(),
    ]);
    await _db
        .collection(FbCollections.adminStats)
        .doc(FbCollections.adminStatsDocId)
        .set({
      'totalUsers': counts[0].count,
      'totalSongs': counts[1].count,
      'totalPlaylists': counts[2].count,
      'totalReports': counts[3].count,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

}

String parseStringSafe(dynamic v) => v == null ? '' : v.toString();
