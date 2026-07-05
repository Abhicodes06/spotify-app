abstract final class FbCollections {
  static const users = 'users';
  static const songs = 'songs';
  static const categories = 'categories';
  static const playlists = 'playlists';
  static const likedSongs = 'likedSongs';
  static const recentlyPlayed = 'recentlyPlayed';
  static const reports = 'reports';
  static const adminStats = 'adminStats';
  static const appSettings = 'appSettings';

  /// Single document IDs for dashboards / globals.
  static const adminStatsDocId = 'global';
  static const appSettingsDocId = 'config';
}

abstract final class UserRoles {
  static const admin = 'admin';
  static const user = 'user';
}
