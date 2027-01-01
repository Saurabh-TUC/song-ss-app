import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/seed_catalog.dart';
import '../models/music_models.dart';
import '../services/audio_playback_service.dart';
import '../services/itunes_music_service.dart';
import '../services/youtube_music_service.dart';

/// Central reactive controller for Song.ss playback, 1950–2026 catalog,
/// real unique per-song studio audio (`ItunesMusicService` + `audioplayers`),
/// optional official YouTube Data API v3 sync, library, queue, EQ, caller tunes,
/// sleep timer, search, and listening stats.
class PlayerController extends ChangeNotifier {
  PlayerController({
    YouTubeMusicService? youtubeService,
    ItunesMusicService? itunesService,
    AudioPlaybackService? audioService,
    this.resolveStreamsOnline = true,
  })  : youtubeService = youtubeService ?? YouTubeMusicService(),
        itunesService = itunesService ?? ItunesMusicService(),
        audioService = audioService ?? AudioPlaybackService(),
        _playlists = createSeedPlaylists(),
        _queue = kSeedTracks.map((t) => t.id).toList();

  final YouTubeMusicService youtubeService;
  final ItunesMusicService itunesService;
  final AudioPlaybackService audioService;
  final bool resolveStreamsOnline;
  final Random _random = Random();
  Timer? _playbackTimer;
  double volume = 0.85;
  int _playbackRequestId = 0;

  // Per-track dynamic studio preview & artwork cache
  final Map<String, String> _previewUrlCache = {};
  final Map<String, String> _artworkUrlCache = {};
  bool isLoadingAudio = false;
  bool isPlayingRealStream = false;
  bool isPlayingFullSong = false;
  double externalDurationSeconds = 0;
  double pendingSeekSeconds = 0;
  int seekNonce = 0;

  /// Active track duration, preferring the real YouTube IFrame duration
  /// when playing a full-length official song.
  double get effectiveDurationSeconds =>
      (isPlayingFullSong && externalDurationSeconds > 0)
          ? externalDurationSeconds
          : currentTrack.durationSeconds.toDouble();

  /// Controls whether the full-screen Spotify-style Now Playing overlay is
  /// expanded. The embedded YouTube player remains mounted and playing in
  /// MainShell whether expanded OR minimized into the MiniPlayer thumbnail!
  bool isNowPlayingExpanded = false;

  /// Optional UI callback registered by MainShell when a caller requests opening Now Playing.
  VoidCallback? onOpenFullPlayer;

  void openNowPlaying() {
    if (isNowPlayingExpanded) return;
    isNowPlayingExpanded = true;
    notifyListeners();
  }

  void minimizeNowPlaying() {
    if (!isNowPlayingExpanded) return;
    isNowPlayingExpanded = false;
    notifyListeners();
  }

  // Navigation & filters
  int selectedTab = 0;
  String homeFilter = 'All';
  String selectedLanguage = 'All';
  String selectedDecade = 'All Eras';
  String searchQuery = '';
  final List<String> recentSearches = [
    'Arijit Singh',
    'Haryanvi 2026',
    'Bhojpuri',
    'Punjabi',
    '1950s',
  ];
  LibraryFilter libraryFilter = LibraryFilter.playlists;
  LikedSortMode likedSortMode = LikedSortMode.recent;

  // Live Music & YouTube sync state
  final List<Track> _syncedTracks = [];
  bool isSyncingYouTube = false;
  String? lastSyncError;
  DateTime? lastSyncedAt;
  String? lastSyncQuery;
  String? lastSyncSource;
  String? nextYouTubePageToken;

  // Playback state
  String currentTrackId = 'hi_2024';
  bool isPlaying = false;
  bool isRadioMode = false;
  RadioStation? activeStation;
  double currentPositionSeconds = 0;
  bool shuffle = false;
  PlaybackRepeatMode repeatMode = PlaybackRepeatMode.off;
  double playbackSpeed = 1.0;
  NowPlayingTab nowPlayingTab = NowPlayingTab.cover;
  bool showLyricsTranslation = true;
  bool carMode = false;

  // Queue & Library
  final List<String> _queue;
  final List<UserPlaylist> _playlists;
  final Set<String> likedIds = {'hi_2024', 'hi_2022b', 'hr_2026', 'bh_1986', 'pb_2026'};
  final Set<String> downloadedIds = {'hi_2024', 'hi_1951', 'hr_2026', 'bh_1986', 'pb_2026'};
  final Set<String> followedArtistIds = {'a1', 'a2', 'a4'};
  String callerTuneTrackId = 'hi_2024';

  // Audio settings & preferences
  ThemeMode themeMode = ThemeMode.dark;
  String audioQuality = 'Full Official HD';
  String eqPreset = 'Flat';
  List<double> eqGains = [0, 0, 0, 0, 0];
  int sleepTimerSeconds = 0;
  bool sleepEndOfTrack = false;
  bool gapless = true;
  bool crossfade = true;
  bool normalizeVolume = true;
  bool autoplaySimilar = true;
  bool dataSaver = false;
  bool explicitFilter = false;
  final Set<String> preferredLanguages = {'Hindi', 'Haryanvi', 'Bhojpuri', 'Punjabi'};

  // Listening stats
  int minutesListened = 428;
  int tracksPlayedCount = 64;
  int streakDays = 12;
  int _elapsedTicks = 0;

  List<String> get queue => List.unmodifiable(_queue);
  List<UserPlaylist> get playlists => List.unmodifiable(_playlists);
  List<Track> get syncedYouTubeTracks => List.unmodifiable(_syncedTracks);

  /// Full combined catalog: live-synced tracks first + curated 1950–2026 seed tracks.
  List<Track> get allTracks => [..._syncedTracks, ...kSeedTracks];

  Track get currentTrack => trackById(currentTrackId);

  Track trackById(String id) {
    return allTracks.firstWhere(
      (t) => t.id == id,
      orElse: () => kSeedTracks.first,
    );
  }

  /// Returns the best remote artwork URL (cached API art, explicit thumbnail, or YouTube HQ cover).
  String? artworkForTrack(Track track) {
    return _artworkUrlCache[track.id] ??
        track.thumbnailUrl ??
        track.youtubeThumbnailUrl;
  }

  /// Returns cached or embedded real studio preview URL for [track], if known.
  String? previewUrlForTrack(Track track) {
    return _previewUrlCache[track.id] ?? track.previewUrl;
  }

  List<Track> get filteredCatalog {
    return allTracks.where((track) {
      if (explicitFilter && track.explicit) return false;
      if (selectedLanguage != 'All' &&
          track.language != selectedLanguage &&
          track.genre != selectedLanguage) {
        return false;
      }
      if (selectedDecade != 'All Eras' && track.decade != selectedDecade) {
        return false;
      }
      return true;
    }).toList();
  }

  List<Track> searchTracks(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return [];
    return allTracks.where((t) {
      if (explicitFilter && t.explicit) return false;
      final inMeta = t.title.toLowerCase().contains(q) ||
          t.artist.toLowerCase().contains(q) ||
          t.album.toLowerCase().contains(q) ||
          t.language.toLowerCase().contains(q) ||
          t.genre.toLowerCase().contains(q) ||
          t.decade.toLowerCase().contains(q) ||
          '${t.year}'.contains(q);
      final inLyrics = t.lyrics.any(
        (l) =>
            l.text.toLowerCase().contains(q) ||
            l.translation.toLowerCase().contains(q),
      );
      return inMeta || inLyrics;
    }).toList();
  }

  List<Artist> searchArtists(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return [];
    return kSeedArtists
        .where(
          (a) =>
              a.name.toLowerCase().contains(q) ||
              a.genre.toLowerCase().contains(q) ||
              a.language.toLowerCase().contains(q),
        )
        .toList();
  }

  double get totalDownloadedMb {
    return allTracks
        .where((t) => downloadedIds.contains(t.id))
        .fold(0.0, (sum, t) => sum + t.sizeMb);
  }

  int get activeLyricIndex {
    final lyrics = currentTrack.lyrics;
    var index = 0;
    for (var i = 0; i < lyrics.length; i++) {
      if (currentPositionSeconds >= lyrics[i].timestampSeconds) {
        index = i;
      }
    }
    return index;
  }

  List<Track> get sortedLikedTracks {
    final list = allTracks.where((t) => likedIds.contains(t.id)).toList();
    if (likedSortMode == LikedSortMode.title) {
      list.sort((a, b) => a.title.compareTo(b.title));
    } else if (likedSortMode == LikedSortMode.duration) {
      list.sort((a, b) => a.durationSeconds.compareTo(b.durationSeconds));
    }
    return list;
  }

  void setYouTubeApiKey(String key) {
    youtubeService.apiKey = key.trim();
    lastSyncError = null;
    notifyListeners();
  }

  /// Smart live sync:
  /// - Uses official **YouTube Data API v3** when an API key is provided.
  /// - Automatically falls back to **Apple's public iTunes Search API** (no key required!)
  ///   so users never see a "Missing API key" error and receive real playable studio audio.
  Future<({int added, String source})> syncLiveMusic({
    String? language,
    String? decade,
    String keyword = '',
    String order = 'date',
    bool loadMore = false,
  }) async {
    isSyncingYouTube = true;
    lastSyncError = null;
    notifyListeners();

    final lang = language ?? selectedLanguage;
    final era = decade ?? selectedDecade;

    try {
      if (youtubeService.hasApiKey) {
        final result = await youtubeService.searchMusic(
          language: lang,
          decade: era,
          keyword: keyword,
          order: order,
          pageToken: loadMore ? nextYouTubePageToken : null,
        );
        final added = _mergeSyncedTracks(result.tracks);
        lastSyncedAt = result.syncedAt;
        lastSyncQuery = result.queryUsed;
        lastSyncSource = 'YouTube Data API v3';
        nextYouTubePageToken = result.nextPageToken;
        return (added: added, source: 'YouTube Data API v3');
      }

      // Zero-key live catalog sync with REAL playable studio audio & artwork!
      final songs = await itunesService.searchSongs(
        language: lang,
        decade: era,
        keyword: keyword,
        limit: 25,
      );
      final added = _mergeSyncedTracks(songs);
      lastSyncedAt = DateTime.now();
      lastSyncQuery = '$lang · $era ${keyword.trim()}'.trim();
      lastSyncSource = 'Live Studio Catalog';
      nextYouTubePageToken = null;
      return (added: added, source: 'Live Studio Catalog');
    } catch (e) {
      final clean = e
          .toString()
          .replaceFirst('Bad state: ', '')
          .replaceFirst('Exception: ', '');
      lastSyncError = clean;
      throw Exception(clean);
    } finally {
      isSyncingYouTube = false;
      notifyListeners();
    }
  }

  /// Backward-compatible alias for YouTube sync callers.
  Future<int> syncFromYouTube({
    String? language,
    String? decade,
    String keyword = '',
    String order = 'date',
    bool loadMore = false,
  }) async {
    final res = await syncLiveMusic(
      language: language,
      decade: decade,
      keyword: keyword,
      order: order,
      loadMore: loadMore,
    );
    return res.added;
  }

  int _mergeSyncedTracks(List<Track> incoming) {
    final existingIds = _syncedTracks.map((t) => t.id).toSet();
    var added = 0;
    for (final track in incoming) {
      if (track.previewUrl != null) {
        _previewUrlCache[track.id] = track.previewUrl!;
      }
      if (track.thumbnailUrl != null) {
        _artworkUrlCache[track.id] = track.thumbnailUrl!;
      }
      if (existingIds.add(track.id)) {
        _syncedTracks.insert(0, track);
        added++;
      }
    }
    return added;
  }

  void setTab(int index) {
    selectedTab = index;
    notifyListeners();
  }

  void setHomeFilter(String filter) {
    homeFilter = filter;
    notifyListeners();
  }

  void setLanguage(String language) {
    selectedLanguage = language;
    notifyListeners();
  }

  void setDecade(String decade) {
    selectedDecade = decade;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    notifyListeners();
  }

  void clearRecentSearches() {
    recentSearches.clear();
    notifyListeners();
  }

  void setLibraryFilter(LibraryFilter filter) {
    libraryFilter = filter;
    notifyListeners();
  }

  void cycleLikedSort() {
    likedSortMode = LikedSortMode
        .values[(likedSortMode.index + 1) % LikedSortMode.values.length];
    notifyListeners();
  }

  void toggleThemeMode() {
    themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  /// Plays [trackId], immediately canceling any previous audio stream.
  /// - If the track has a verified `youtubeVideoId`, plays the **complete full-length
  ///   official song** inside the embedded YouTube IFrame Player (`NowPlayingSheet`).
  /// - Otherwise resolves a studio preview via iTunes Search API (with offline WAV fallback).
  void playTrack(String trackId, {RadioStation? station}) {
    final changedTrack = currentTrackId != trackId;
    if (changedTrack) {
      currentTrackId = trackId;
      currentPositionSeconds = 0;
      externalDurationSeconds = 0;
      tracksPlayedCount++;
      if (!_queue.contains(trackId)) {
        _queue.insert(0, trackId);
      }
    }
    isRadioMode = station != null;
    activeStation = station;
    isPlaying = true;

    final reqId = ++_playbackRequestId;
    final track = currentTrack;

    // Prefer COMPLETE FULL-LENGTH official song inside the persistent in-app YouTube player!
    if (track.youtubeVideoId != null && track.youtubeVideoId!.isNotEmpty) {
      _stopTimer();
      unawaited(audioService.stop());
      isPlayingFullSong = true;
      isPlayingRealStream = true;
      isLoadingAudio = false;
      notifyListeners();
      return;
    }

    isPlayingFullSong = false;
    _startTimer();
    final knownUrl = previewUrlForTrack(track);

    if (knownUrl != null) {
      isLoadingAudio = false;
      isPlayingRealStream = true;
      unawaited(
        audioService.playTrackSource(
          url: knownUrl,
          fallbackAsset: track.audioAssetPath,
          volume: volume,
          speed: playbackSpeed,
        ),
      );
      notifyListeners();
      return;
    }

    if (!resolveStreamsOnline) {
      isLoadingAudio = false;
      isPlayingRealStream = false;
      unawaited(
        audioService.playTrackSource(
          url: null,
          fallbackAsset: track.audioAssetPath,
          volume: volume,
          speed: playbackSpeed,
        ),
      );
      notifyListeners();
      return;
    }

    isLoadingAudio = true;
    isPlayingRealStream = false;
    unawaited(audioService.stop());
    notifyListeners();

    unawaited(_resolveAndPlayTrack(reqId, track));
  }

  /// Called by the embedded YouTube IFrame Player to keep progress & lyrics synced.
  void syncExternalProgress(double seconds, double duration) {
    currentPositionSeconds = seconds;
    if (duration > 0) externalDurationSeconds = duration;
    notifyListeners();
  }

  void setExternalPlaying(bool playing) {
    if (isPlaying == playing) return;
    isPlaying = playing;
    notifyListeners();
  }

  void handleExternalTrackEnded() {
    if (sleepEndOfTrack) {
      sleepEndOfTrack = false;
      isPlaying = false;
      currentPositionSeconds = 0;
      notifyListeners();
      return;
    }
    if (repeatMode == PlaybackRepeatMode.one) {
      currentPositionSeconds = 0;
      pendingSeekSeconds = 0;
      seekNonce++;
      isPlaying = true;
      notifyListeners();
      return;
    }
    if (repeatMode == PlaybackRepeatMode.all || autoplaySimilar) {
      nextTrack();
    } else {
      isPlaying = false;
      currentPositionSeconds = 0;
      notifyListeners();
    }
  }

  Future<void> _resolveAndPlayTrack(int reqId, Track track) async {
    final match = await itunesService.findPreviewForTrack(track);
    if (reqId != _playbackRequestId || !isPlaying) return;

    if (match?.previewUrl != null) {
      _previewUrlCache[track.id] = match!.previewUrl!;
      if (match.artworkUrl != null) {
        _artworkUrlCache[track.id] = match.artworkUrl!;
      }
      isLoadingAudio = false;
      isPlayingRealStream = true;
      notifyListeners();
      await audioService.playTrackSource(
        url: match.previewUrl,
        fallbackAsset: track.audioAssetPath,
        volume: volume,
        speed: playbackSpeed,
      );
    } else {
      isLoadingAudio = false;
      isPlayingRealStream = false;
      notifyListeners();
      await audioService.playTrackSource(
        url: null,
        fallbackAsset: track.audioAssetPath,
        volume: volume,
        speed: playbackSpeed,
      );
    }
  }

  void playPlaylist(String playlistId) {
    final pl = _playlists.where((p) => p.id == playlistId).firstOrNull;
    if (pl == null || pl.trackIds.isEmpty) return;
    _queue
      ..clear()
      ..addAll(pl.trackIds);
    playTrack(pl.trackIds.first);
  }

  void togglePlayPause() {
    isPlaying = !isPlaying;
    if (isPlayingFullSong) {
      // Persistent YouTube player listens to isPlaying and plays/pauses seamlessly.
      notifyListeners();
      return;
    }
    if (isPlaying) {
      _startTimer();
      final track = currentTrack;
      final knownUrl = previewUrlForTrack(track);
      if (knownUrl != null || !resolveStreamsOnline) {
        isPlayingRealStream = knownUrl != null;
        unawaited(
          audioService.playTrackSource(
            url: knownUrl,
            fallbackAsset: track.audioAssetPath,
            volume: volume,
            speed: playbackSpeed,
          ),
        );
      } else {
        final reqId = ++_playbackRequestId;
        isLoadingAudio = true;
        unawaited(_resolveAndPlayTrack(reqId, track));
      }
    } else {
      _playbackRequestId++;
      isLoadingAudio = false;
      _stopTimer();
      unawaited(audioService.pause());
    }
    notifyListeners();
  }

  void nextTrack() {
    if (_queue.isEmpty) return;
    if (shuffle && _queue.length > 1) {
      final others = _queue.where((id) => id != currentTrackId).toList();
      playTrack(others[_random.nextInt(others.length)]);
      return;
    }
    final idx = _queue.indexOf(currentTrackId);
    final nextIdx = (idx + 1) % _queue.length;
    playTrack(_queue[nextIdx]);
  }

  void previousTrack() {
    if (currentPositionSeconds > 4) {
      currentPositionSeconds = 0;
      if (isPlayingFullSong) {
        pendingSeekSeconds = 0;
        seekNonce++;
      }
      notifyListeners();
      return;
    }
    final idx = _queue.indexOf(currentTrackId);
    final prevIdx = (idx - 1 + _queue.length) % _queue.length;
    playTrack(_queue[prevIdx]);
  }

  void seekTo(double seconds) {
    final maxDuration =
        effectiveDurationSeconds > 0 ? effectiveDurationSeconds : 1.0;
    currentPositionSeconds = seconds.clamp(0.0, maxDuration);
    if (isPlayingFullSong) {
      pendingSeekSeconds = currentPositionSeconds;
      seekNonce++;
    }
    notifyListeners();
  }

  void toggleShuffle() {
    shuffle = !shuffle;
    notifyListeners();
  }

  void cyclePlaybackRepeatMode() {
    repeatMode = PlaybackRepeatMode
        .values[(repeatMode.index + 1) % PlaybackRepeatMode.values.length];
    notifyListeners();
  }

  void setPlaybackSpeed(double speed) {
    playbackSpeed = speed;
    unawaited(audioService.setPlaybackRate(speed));
    notifyListeners();
  }

  void setVolume(double value) {
    volume = value.clamp(0.0, 1.0);
    unawaited(audioService.setVolume(volume));
    notifyListeners();
  }

  void previewCallerTune() {
    unawaited(audioService.playChime(volume: volume));
  }

  void setNowPlayingTab(NowPlayingTab tab) {
    nowPlayingTab = tab;
    notifyListeners();
  }

  void toggleLyricsTranslation() {
    showLyricsTranslation = !showLyricsTranslation;
    notifyListeners();
  }

  void setCarMode(bool enabled) {
    carMode = enabled;
    notifyListeners();
  }

  void toggleLike(String trackId) {
    if (!likedIds.remove(trackId)) {
      likedIds.add(trackId);
    }
    notifyListeners();
  }

  void toggleDownload(String trackId) {
    if (!downloadedIds.remove(trackId)) {
      downloadedIds.add(trackId);
    }
    notifyListeners();
  }

  void setCallerTune(String trackId) {
    callerTuneTrackId = trackId;
    notifyListeners();
  }

  void toggleFollowArtist(String artistId) {
    if (!followedArtistIds.remove(artistId)) {
      followedArtistIds.add(artistId);
    }
    notifyListeners();
  }

  void playNextInQueue(String trackId) {
    _queue.remove(trackId);
    final idx = _queue.indexOf(currentTrackId);
    _queue.insert(idx + 1, trackId);
    notifyListeners();
  }

  void moveQueueItem(int oldIndex, int newIndex) {
    if (newIndex < 0 || newIndex >= _queue.length) return;
    final item = _queue.removeAt(oldIndex);
    _queue.insert(newIndex, item);
    notifyListeners();
  }

  void removeQueueItem(int index) {
    if (_queue.length <= 1) return;
    if (_queue[index] == currentTrackId) return;
    _queue.removeAt(index);
    notifyListeners();
  }

  UserPlaylist createPlaylist(String name, String mood) {
    final pl = UserPlaylist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      description: 'Custom playlist',
      mood: mood,
      trackIds: [currentTrackId],
    );
    _playlists.insert(0, pl);
    notifyListeners();
    return pl;
  }

  void toggleTrackInPlaylist(String playlistId, String trackId) {
    final pl = _playlists.where((p) => p.id == playlistId).firstOrNull;
    if (pl == null) return;
    if (pl.trackIds.contains(trackId)) {
      pl.trackIds.remove(trackId);
    } else {
      pl.trackIds.add(trackId);
    }
    notifyListeners();
  }

  void setAudioQuality(String quality) {
    audioQuality = quality;
    notifyListeners();
  }

  void applyEqPreset(String presetName) {
    final values = kEqPresets[presetName];
    if (values == null) return;
    eqPreset = presetName;
    eqGains = List<double>.from(values);
    notifyListeners();
  }

  void setEqBand(int bandIndex, double gainDb) {
    eqGains[bandIndex] = gainDb.clamp(-8.0, 8.0);
    eqPreset = 'Custom';
    notifyListeners();
  }

  void setSleepTimer({int seconds = 0, bool endOfTrack = false}) {
    sleepTimerSeconds = seconds;
    sleepEndOfTrack = endOfTrack;
    notifyListeners();
  }

  void togglePreferredLanguage(String lang) {
    if (preferredLanguages.contains(lang) && preferredLanguages.length > 1) {
      preferredLanguages.remove(lang);
    } else {
      preferredLanguages.add(lang);
    }
    notifyListeners();
  }

  void toggleGapless() {
    gapless = !gapless;
    notifyListeners();
  }

  void toggleCrossfade() {
    crossfade = !crossfade;
    notifyListeners();
  }

  void toggleNormalizeVolume() {
    normalizeVolume = !normalizeVolume;
    notifyListeners();
  }

  void toggleAutoplaySimilar() {
    autoplaySimilar = !autoplaySimilar;
    notifyListeners();
  }

  void toggleDataSaver() {
    dataSaver = !dataSaver;
    notifyListeners();
  }

  void toggleExplicitFilter() {
    explicitFilter = !explicitFilter;
    notifyListeners();
  }

  static String formatDuration(num totalSeconds) {
    final sec = max(0, totalSeconds.floor());
    final m = sec ~/ 60;
    final s = sec % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void _startTimer() {
    _playbackTimer?.cancel();
    _playbackTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!isPlaying) return;
      currentPositionSeconds += 0.5 * playbackSpeed;
      _elapsedTicks++;
      if (_elapsedTicks % 24 == 0) {
        minutesListened++;
      }

      if (sleepTimerSeconds > 0 && _elapsedTicks % 2 == 0) {
        sleepTimerSeconds = max(0, sleepTimerSeconds - 1);
        if (sleepTimerSeconds == 0) {
          isPlaying = false;
          _stopTimer();
          unawaited(audioService.pause());
          notifyListeners();
          return;
        }
      }

      if (currentPositionSeconds >= currentTrack.durationSeconds) {
        if (sleepEndOfTrack) {
          sleepEndOfTrack = false;
          isPlaying = false;
          currentPositionSeconds = 0;
          _stopTimer();
          unawaited(audioService.pause());
        } else if (repeatMode == PlaybackRepeatMode.one) {
          currentPositionSeconds = 0;
        } else if (repeatMode == PlaybackRepeatMode.all || autoplaySimilar) {
          nextTrack();
          return;
        } else {
          isPlaying = false;
          currentPositionSeconds = 0;
          _stopTimer();
          unawaited(audioService.stop());
        }
      }
      notifyListeners();
    });
  }

  void _stopTimer() {
    _playbackTimer?.cancel();
    _playbackTimer = null;
  }

  @override
  void dispose() {
    _playbackRequestId++;
    _stopTimer();
    unawaited(audioService.dispose());
    itunesService.dispose();
    youtubeService.dispose();
    super.dispose();
  }
}
