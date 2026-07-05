import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/admin_stats_model.dart';
import '../models/report_model.dart';
import '../models/app_settings_model.dart';
import '../models/category_model.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';
import '../models/user_model.dart';
import '../services/audio_player_service.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

final firestoreServiceProvider =
    Provider<FirestoreService>((ref) => FirestoreService());

final authServiceProvider =
    Provider<AuthService>((ref) => AuthService());

final firebaseUserProvider = StreamProvider<User?>((ref) {
  final auth = ref.watch(authServiceProvider);
  return auth.authStateChanges();
});

final uidProvider = Provider<String?>((ref) {
  return ref.watch(firebaseUserProvider).when(
        data: (u) => u?.uid,
        loading: () => null,
        error: (_, _) => null,
      );
});

final userProfileProvider = StreamProvider<UserModel?>((ref) {
  final uid = ref.watch(uidProvider);
  final authService = ref.watch(authServiceProvider);
  if (uid == null) return const Stream.empty();
  return authService.profileStream(uid);
});

final blockedUserProvider = Provider<bool>((ref) {
  final prof = ref.watch(userProfileProvider);
  return prof.when(
        data: (u) => u?.isBlocked == true,
        loading: () => false,
        error: (_, __) => false,
      );
});

final isAdminProvider = Provider<bool>((ref) {
  final prof = ref.watch(userProfileProvider);
  return prof.when(
        data: (u) => u?.isAdmin == true,
        loading: () => false,
        error: (_, __) => false,
      );
});

final appSettingsProvider = StreamProvider<AppSettingsModel?>((ref) {
  final fs = ref.watch(firestoreServiceProvider);
  return fs.appSettingsStream();
});

final activeSongsProvider = StreamProvider<List<SongModel>>((ref) {
  final fs = ref.watch(firestoreServiceProvider);
  return fs.streamActiveSongs();
});

final likedIdsProvider = StreamProvider<Set<String>>((ref) {
  final uid = ref.watch(uidProvider);
  final fs = ref.watch(firestoreServiceProvider);
  if (uid == null) return const Stream.empty();
  return fs.likedSongIdsStream(uid);
});

final recentlyPlayedProvider = StreamProvider<List<SongModel>>((ref) {
  final uid = ref.watch(uidProvider);
  final fs = ref.watch(firestoreServiceProvider);
  if (uid == null) return const Stream.empty();
  return fs.recentlyPlayedSongStream(uid);
});

final categoriesProvider = StreamProvider<List<CategoryModel>>((ref) {
  final fs = ref.watch(firestoreServiceProvider);
  return fs.streamActiveCategories();
});

final adminStatsProvider =
    StreamProvider<AdminStatsModel?>((ref) {
  final fs = ref.watch(firestoreServiceProvider);
  return fs.adminStatsStream();
});

final pendingReportsProvider =
    StreamProvider<List<ReportModel>>((ref) {
  final fs = ref.watch(firestoreServiceProvider);
  return fs.pendingReportsStream();
});

final adminReportsTimelineProvider =
    StreamProvider<List<ReportModel>>((ref) {
  final fs = ref.watch(firestoreServiceProvider);
  return fs.allReportsStreamDescending();
});

final adminSongCatalogProvider =
    StreamProvider<List<SongModel>>((ref) {
  final fs = ref.watch(firestoreServiceProvider);
  return fs.adminStreamAllSongs();
});

final adminUsersProvider = StreamProvider<List<UserModel>>((ref) {
  final fs = ref.watch(firestoreServiceProvider);
  return fs.adminUsersStream();
});

final adminCategoriesProvider =
    StreamProvider<List<CategoryModel>>((ref) {
  final fs = ref.watch(firestoreServiceProvider);
  return fs.adminStreamCategories();
});

final playlistsProvider = StreamProvider<List<PlaylistModel>>((ref) {
  final uid = ref.watch(uidProvider);
  final fs = ref.watch(firestoreServiceProvider);
  if (uid == null) return const Stream.empty();
  return fs.playlistsForUser(uid);
});

/// Indexed bottom navigation inside [UserShell].
final shellNavIndexProvider = StateProvider<int>((ref) => 0);

/// Global audio notifier.
final audioControllerProvider =
    ChangeNotifierProvider<AudioPlayerController>((ref) {
  final fs = ref.watch(firestoreServiceProvider);
  final notifier = AudioPlayerController(firestore: fs);

  ref.listen<String?>(uidProvider, (_, uid) => notifier.setAuthenticatedUser(uid));

  ref.onDispose(notifier.dispose);
  return notifier;
});
