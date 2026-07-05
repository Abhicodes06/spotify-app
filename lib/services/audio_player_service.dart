import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/song_model.dart';
import 'firestore_service.dart';

class AudioPlayerController extends ChangeNotifier {
  AudioPlayerController({required FirestoreService firestore})
      : _firestore = firestore {
    _initSession();
    _subs.add(_player.positionStream.listen((_) => notifyListeners()));
    _subs.add(_player.durationStream.listen((_) => notifyListeners()));
    _subs.add(_player.playingStream.listen((_) => notifyListeners()));
    _subs.add(_player.processingStateStream.listen((_) => notifyListeners()));
    _subs.add(_player.sequenceStateStream.listen((state) async {
      final i = state.currentIndex;
      if (i == null || i < 0 || _queue.isEmpty) return;
      if (_lastSeqIndex != i) {
        _lastSeqIndex = i;
        await _maybeRecordPlayback();
      }
      notifyListeners();
    }));
  }

  int? _lastSeqIndex;

  final FirestoreService _firestore;
  final AudioPlayer _player = AudioPlayer();

  List<SongModel> _queue = [];
  List<SongModel> get queue => List.unmodifiable(_queue);
  int _index = 0;
  int get currentIndex {
    if (_queue.isEmpty) return 0;
    final si = _player.sequenceState.currentIndex ?? _index;
    return si.clamp(0, _queue.length - 1);
  }

  SongModel? get currentSong {
    if (_queue.isEmpty) return null;
    final idx = currentIndex;
    if (idx < 0 || idx >= _queue.length) return null;
    return _queue[idx];
  }

  bool get playing => _player.playing;
  ProcessingState get processingState => _player.processingState;
  Duration get position => _player.position;
  Duration? get duration => _player.duration;

  bool get hasPreviousTrack => _player.hasPrevious;
  bool get hasNextTrack => _player.hasNext;

  Future<void> _initSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    await session.setActive(true);
  }

  final List<StreamSubscription<dynamic>> _subs = [];

  bool _recordingPlayEvent = false;

  Future<void> playQueue({
    required List<SongModel> songs,
    required int initialIndex,
  }) async {
    if (songs.isEmpty) return;
    _queue =
        songs.where((s) => s.audioUrl.trim().isNotEmpty).map((s) => s).toList();
    if (_queue.isEmpty) return;
    _index = initialIndex.clamp(0, _queue.length - 1);

    await _player.stop();
    final sources = _queue.map((s) => AudioSource.uri(Uri.parse(s.audioUrl))).toList();

    try {
      await _player.setAudioSources(sources, initialIndex: _index);
      _lastSeqIndex = _index;
      await _player.play();
      await _maybeRecordPlayback();
    } catch (e) {
      debugPrint('Audio load error: $e');
      rethrow;
    }
    notifyListeners();
  }

  Future<void> playSingle(SongModel song, {List<SongModel>? contextQueue}) {
    final list = contextQueue ?? [song];
    var idx = list.indexWhere((s) => s.id == song.id);
    if (idx < 0) idx = 0;
    return playQueue(songs: list, initialIndex: idx);
  }

  Future<void> pause() => _player.pause();

  Future<void> resume() => _player.play();

  Future<void> togglePlay() async => playing ? await pause() : await resume();

  Future<void> seek(Duration d) => _player.seek(d);

  Future<void> next() async {
    if (!_player.hasNext) return;
    await _player.seekToNext();
    await _maybeRecordPlayback();
    notifyListeners();
  }

  Future<void> previous() async {
    if (!_player.hasPrevious) return;
    await _player.seekToPrevious();
    await _maybeRecordPlayback();
    notifyListeners();
  }

  Future<void> _maybeRecordPlayback() async {
    final song = currentSong;
    if (song == null || _recordingPlayEvent) return;
    final uid = _uid;
    if (uid == null) return;
    _recordingPlayEvent = true;
    try {
      unawaited(_firestore.incrementPlayCount(song.id));
      unawaited(
        _firestore.upsertRecentlyPlayed(userId: uid, songId: song.id),
      );
    } catch (_) {
      // tolerate offline / denied permission
    } finally {
      _recordingPlayEvent = false;
    }
  }

  String? _uid;

  void setAuthenticatedUser(String? uid) {
    _uid = uid;
  }

  Future<void> stopFully() async {
    await _player.stop();
    _queue = [];
    notifyListeners();
  }

  void clearQueueLocally() {
    _queue = [];
    notifyListeners();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    unawaited(_player.dispose());
    super.dispose();
  }
}
