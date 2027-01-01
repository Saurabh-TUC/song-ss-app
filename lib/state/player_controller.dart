import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed_catalog.dart';
import '../models/music_models.dart';
import '../services/app_update_service.dart';
import '../services/archive_music_service.dart';
import '../services/audio_playback_service.dart';
import '../services/audius_music_service.dart';
import '../services/deezer_music_service.dart';
import '../services/itunes_music_service.dart';
import '../services/jamendo_music_service.dart';
import '../services/songss_audio_handler.dart';
import '../services/spotify_service.dart';
import '../services/youtube_link_importer.dart';
import '../services/youtube_music_service.dart';

/// Central reactive controller for Song.ss (Android-first):
/// - **Audius** (global full-length MP3, lock-screen, free, no login)
/// - **Deezer** (global mainstream catalog + charts + 30s preview, free, no login)
/// - **Jamendo** (full-length royalty-free MP3, lock-screen, free Client ID)
/// - **Spotify SDK / Web API** (commercial catalog, Premium for full playback)
/// - **YouTube & YT Music** (official embeds + Paste YT Link + optional API key)
/// - **Internet Archive** (open/public-domain full MP3, lock-screen, free)
/// - Direct in-app **GitHub repo Update checker** (`version.json` → APK)
class PlayerController extends ChangeNotifier {
  PlayerController({
    YouTubeMusicService? youtubeService,
    AudiusMusicService? audiusService,
    DeezerMusicService? deezerService,
    JamendoMusicService? jamendoService,
    SpotifyService? spotifyService,
    ArchiveMusicService? archiveService,
    ItunesMusicService? itunesService,
    AudioPlaybackService? audioService,
    YouTubeLinkImporter? linkImporter,
    AppUpdateService? updateService,
    this.audioHandler,
    this.resolveStreamsOnline = true,
  })  : youtubeService = youtubeService ?? YouTubeMusicService(),
        audiusService = audiusService ?? AudiusMusicService(),
        deezerService = deezerService ?? DeezerMusicService(),
        jamendoService = jamendoService ?? JamendoMusicService(),
        spotifyService = spotifyService ?? SpotifyService(),
        archiveService = archiveService ?? ArchiveMusicService(),
        itunesService = itunesService ?? ItunesMusicService(),
        audioService = audioService ?? AudioPlaybackService(),
        linkImporter = linkImporter ?? YouTubeLinkImporter(),
        updateService = updateService ?? AppUpdateService(),
        _playlists = createSeedPlaylists(),
        _queue = kSeedTracks.map((t) => t.id).toList() {
    this.audioService.onPositionChanged = (pos) {
      if (isPlayingFullSong || !isPlayingDirectFullAudio) return;
      currentPositionSeconds = pos.inMilliseconds / 1000.0;
      _pushLockScreenState();
      notifyListeners();
    };
    this.audioService.onDurationChanged = (dur) {
      if (isPlayingFullSong || !isPlayingDirectFullAudio) return;
      if (dur.inSeconds > 0) {
        externalDurationSeconds = dur.inMilliseconds / 1000.0;
        _pushLockScreenState();
        notifyListeners();
      }
    };
    this.audioService.onComplete = () {
      if (isPlayingFullSong) return;
      handleExternalTrackEnded();
    };

    final handler = audioHandler;
    if (handler != null) {
      handler.onPlayRequested = () {
        if (!isPlaying) togglePlayPause();
      };
      handler.onPauseRequested = () {
        if (isPlaying) togglePlayPause();
      };
      handler.onNextRequested = nextTrack;
      handler.onPreviousRequested = previousTrack;
      handler.onSeekRequested = (pos) => seekTo(pos.inMilliseconds / 1000.0);
    }
  }

  static const String _prefYtApiKey = 'songss_youtube_api_key';
  static const String _prefJamendoId = 'songss_jamendo_client_id';
  static const String _prefSpotifyId = 'songss_spotify_client_id';
  static const String _prefSpotifyToken = 'songss_spotify_access_token';
  static const String _prefRecentSearches = 'songss_recent_searches';

  final YouTubeMusicService youtubeService;
  final AudiusMusicService audiusService;
  final DeezerMusicService deezerService;
  final JamendoMusicService jamendoService;
  final SpotifyService spotifyService;
  final ArchiveMusicService archiveService;
  final ItunesMusicService itunesService;
  final AudioPlaybackService audioService;
  final YouTubeLinkImporter linkImporter;
  final AppUpdateService updateService;
  final SongSsAudioHandler? audioHandler;
  final bool resolveStreamsOnline;
  final Random _random = Random();
  Timer? _playbackTimer;
  double volume = 0.85;
  int _playbackRequestId = 0;

  final Set<String> enabledSources = {
    'audius',
    'deezer',
    'jamendo',
    'spotify',
    'youtube',
    'archive',
  };

  // In-app GitHub repo update state
  bool isCheckingUpdate = false;
  AppUpdateInfo? latestUpdateInfo;
  String? lastUpdateError;

  // Per-track dynamic preview & artwork cache
  final Map<String, String> _previewUrlCache = {};
  final Map<String, String> _artworkUrlCache = {};
  bool isLoadingAudio = false;
  bool isPlayingRealStream = true;
  bool isPlayingFullSong = true;
  bool isPlayingDirectFullAudio = false;
  bool isLoadingLiveCatalog = false;
  bool isSearchingOnline = false;
  bool isImportingLink = false;
  String? onlineSearchError;
  List<Track> onlineSearchResults = [];
  double externalDurationSeconds = 0;
  double pendingSeekSeconds = 0;
  int seekNonce = 0;

  /// Active track duration, preferring the real YouTube / MP3 player duration.
  double get effectiveDurationSeconds =>
      ((isPlayingFullSong || isPlayingDirectFullAudio) &&
              externalDurationSeconds > 0)
          ? externalDurationSeconds
          : currentTrack.durationSeconds.toDouble();

  bool get lockScreenPlaybackAvailable => audioHandler != null;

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
  /// `'all'`, `'lock'`, `'youtube'`, `'catalog'`, `'jamendo'`, `'spotify'`, `'archive'`
  String searchSourceFilter = 'all';
  /// `'relevance'`, `'newest'`, `'longest'`, `'title'`
  String searchSortMode = 'relevance';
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

  /// Full combined catalog: 44 curated official tracks + live Audius / YouTube tracks.
  List<Track> get allTracks => [...kSeedTracks, ..._syncedTracks];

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
    final tokens = q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

    final scored = <({Track track, int score})>[];
    for (final t in allTracks) {
      if (explicitFilter && t.explicit) continue;
      if (!_matchesSearchSource(t)) continue;

      final titleLow = t.title.toLowerCase();
      final artistLow = t.artist.toLowerCase();
      final albumLow = t.album.toLowerCase();
      final langLow = t.language.toLowerCase();
      final genreLow = t.genre.toLowerCase();
      final decadeLow = t.decade.toLowerCase();
      final yearStr = '${t.year}';
      final sourceLow = t.source.toLowerCase();

      final metaHaystack =
          '$titleLow $artistLow $albumLow $langLow $genreLow $decadeLow $yearStr $sourceLow';
      final lyricsHaystack = t.lyrics
          .map((l) => '${l.text} ${l.translation}'.toLowerCase())
          .join(' ');

      var allMatch = true;
      var score = 0;
      for (final tok in tokens) {
        if (titleLow == tok) {
          score += 120;
        } else if (titleLow.startsWith(tok)) {
          score += 65;
        } else if (titleLow.contains(tok)) {
          score += 40;
        } else if (artistLow.contains(tok)) {
          score += 32;
        } else if (albumLow.contains(tok) ||
            langLow.contains(tok) ||
            genreLow.contains(tok) ||
            decadeLow.contains(tok) ||
            yearStr.contains(tok) ||
            sourceLow.contains(tok)) {
          score += 18;
        } else if (lyricsHaystack.contains(tok)) {
          score += 8;
        } else if (!metaHaystack.contains(tok)) {
          allMatch = false;
          break;
        }
      }
      if (!allMatch) continue;

      // Boost full-length & lock-screen playable tracks slightly on ties
      if (t.supportsLockScreen) score += 6;
      if (t.youtubeVideoId != null && t.youtubeVideoId!.isNotEmpty) score += 4;
      scored.add((track: t, score: score));
    }

    scored.sort((a, b) {
      switch (searchSortMode) {
        case 'newest':
          final y = b.track.year.compareTo(a.track.year);
          return y != 0 ? y : b.score.compareTo(a.score);
        case 'longest':
          final d = b.track.durationSeconds.compareTo(a.track.durationSeconds);
          return d != 0 ? d : b.score.compareTo(a.score);
        case 'title':
          return a.track.title
              .toLowerCase()
              .compareTo(b.track.title.toLowerCase());
        default:
          final s = b.score.compareTo(a.score);
          return s != 0 ? s : a.track.trendRank.compareTo(b.track.trendRank);
      }
    });

    return scored.map((e) => e.track).toList();
  }

  bool _matchesSearchSource(Track t) {
    switch (searchSourceFilter) {
      case 'lock':
        return t.supportsLockScreen;
      case 'youtube':
        return t.isFromYouTube ||
            (t.youtubeVideoId != null && t.youtubeVideoId!.isNotEmpty);
      case 'catalog':
        return t.isFromDeezer || t.isFromItunes;
      case 'jamendo':
        return t.isFromJamendo;
      case 'spotify':
        return t.isFromSpotify;
      case 'archive':
        return t.isFromArchive;
      default:
        return true;
    }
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

  void toggleSource(String sourceId) {
    if (!enabledSources.remove(sourceId)) {
      enabledSources.add(sourceId);
    }
    notifyListeners();
  }

  void setJamendoClientId(String id) {
    final trimmed = id.trim();
    jamendoService.clientId = trimmed;
    unawaited(_persistPref(_prefJamendoId, trimmed));
    notifyListeners();
  }

  void setSpotifyCredentials({
    required String clientId,
    required String accessToken,
  }) {
    final cid = clientId.trim();
    final tok = accessToken.trim();
    spotifyService.clientId = cid;
    spotifyService.accessToken = tok;
    unawaited(_persistPref(_prefSpotifyId, cid));
    unawaited(_persistPref(_prefSpotifyToken, tok));
    notifyListeners();
  }

  void setYouTubeApiKey(String key) {
    final trimmed = key.trim();
    youtubeService.apiKey = trimmed;
    lastSyncError = null;
    unawaited(_persistPref(_prefYtApiKey, trimmed));
    notifyListeners();
  }

  Future<void> _persistPref(String key, String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value.isEmpty) {
        await prefs.remove(key);
      } else {
        await prefs.setString(key, value);
      }
    } catch (_) {}
  }

  Future<void> _loadSavedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final yt = prefs.getString(_prefYtApiKey);
      if (yt != null && yt.isNotEmpty) youtubeService.apiKey = yt;
      final jm = prefs.getString(_prefJamendoId);
      if (jm != null && jm.isNotEmpty) jamendoService.clientId = jm;
      final spId = prefs.getString(_prefSpotifyId);
      if (spId != null && spId.isNotEmpty) spotifyService.clientId = spId;
      final spTok = prefs.getString(_prefSpotifyToken);
      if (spTok != null && spTok.isNotEmpty) spotifyService.accessToken = spTok;
      final savedRecents = prefs.getStringList(_prefRecentSearches);
      if (savedRecents != null) {
        recentSearches
          ..clear()
          ..addAll(savedRecents);
      }
    } catch (_) {}
  }

  Future<void> _persistRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefRecentSearches, recentSearches);
    } catch (_) {}
  }

  /// Checks GitHub Pages (`version.json`) for a newer Song.ss Android APK release.
  Future<AppUpdateInfo?> checkForAppUpdate() async {
    isCheckingUpdate = true;
    lastUpdateError = null;
    notifyListeners();
    try {
      final info = await updateService.checkForUpdates();
      latestUpdateInfo = info;
      return info;
    } catch (e) {
      lastUpdateError = e
          .toString()
          .replaceFirst('Bad state: ', '')
          .replaceFirst('Exception: ', '');
      return null;
    } finally {
      isCheckingUpdate = false;
      notifyListeners();
    }
  }

  /// Imports and plays ANY song from a pasted YouTube / YouTube Music link (zero API key!).
  Future<Track> importYouTubeLink(String rawUrl) async {
    isImportingLink = true;
    notifyListeners();
    try {
      final track = await linkImporter.importFromUrl(rawUrl);
      _mergeSyncedTracks([track]);
      playTrack(track.id);
      return track;
    } finally {
      isImportingLink = false;
      notifyListeners();
    }
  }

  /// Loads saved keys/history + pulls **global full-length MP3 tracks** from
  /// **Audius** (and **Deezer global charts** + **Jamendo** when configured)
  /// so Song.ss opens rich & ready with 150–250+ songs!
  Future<void> bootstrapLiveCatalog() async {
    if (!resolveStreamsOnline || isLoadingLiveCatalog) return;
    isLoadingLiveCatalog = true;
    notifyListeners();
    try {
      await _loadSavedPreferences();
      final songs = <Track>[];
      final tasks = <Future<void>>[
        if (enabledSources.contains('audius'))
          audiusService
              .fetchGlobalCatalog()
              .then(songs.addAll)
              .catchError((_) {}),
        if (enabledSources.contains('deezer'))
          deezerService
              .fetchGlobalCharts(limit: 25)
              .then(songs.addAll)
              .catchError((_) {}),
        if (enabledSources.contains('jamendo') && jamendoService.hasClientId)
          jamendoService
              .searchTracks(query: '', limit: 20)
              .then(songs.addAll)
              .catchError((_) {}),
      ];
      await Future.wait(tasks);
      if (songs.isNotEmpty) {
        _mergeSyncedTracks(songs);
        lastSyncedAt = DateTime.now();
        lastSyncSource = 'Global Live Catalog';
        lastSyncQuery = 'Trending Worldwide';
      }
    } catch (_) {
      // Silently keep curated official YouTube catalog if offline.
    } finally {
      isLoadingLiveCatalog = false;
      notifyListeners();
    }
  }

  /// Syncs **ALL enabled & connected sources globally** in parallel:
  /// Audius (150+ MP3) · Deezer (Global Charts) · Jamendo · Spotify Web API ·
  /// YouTube Data API v3 · Internet Archive.
  Future<({int added, List<String> sources})> syncAllSources({
    String keyword = '',
  }) async {
    isSyncingYouTube = true;
    lastSyncError = null;
    notifyListeners();
    final q = keyword.trim();
    final collected = <Track>[];
    final sourcesUsed = <String>[];

    try {
      final futures = <Future<void>>[];

      if (enabledSources.contains('audius')) {
        futures.add(
          (q.isEmpty
                  ? audiusService.fetchGlobalCatalog()
                  : audiusService.searchTracks(
                      query: q,
                      fallbackLanguage:
                          selectedLanguage == 'All' ? 'Hindi' : selectedLanguage,
                      limit: 25,
                    ))
              .then((list) {
            if (list.isNotEmpty) {
              collected.addAll(list);
              sourcesUsed.add('Audius');
            }
          }).catchError((_) {}),
        );
      }

      if (enabledSources.contains('deezer')) {
        futures.add(
          (q.isEmpty
                  ? deezerService.fetchGlobalCharts(limit: 40)
                  : deezerService.searchTracks(
                      query: q,
                      fallbackLanguage:
                          selectedLanguage == 'All' ? 'Hindi' : selectedLanguage,
                      limit: 25,
                    ))
              .then((list) {
            if (list.isNotEmpty) {
              collected.addAll(list);
              sourcesUsed.add('Deezer');
            }
          }).catchError((_) {}),
        );
      }

      if (enabledSources.contains('jamendo') && jamendoService.hasClientId) {
        futures.add(
          jamendoService
              .searchTracks(
                query: q,
                fallbackLanguage:
                    selectedLanguage == 'All' ? 'English' : selectedLanguage,
                limit: 20,
              )
              .then((list) {
            if (list.isNotEmpty) {
              collected.addAll(list);
              sourcesUsed.add('Jamendo');
            }
          }).catchError((_) {}),
        );
      }

      if (enabledSources.contains('spotify') &&
          spotifyService.isConnected &&
          q.isNotEmpty) {
        futures.add(
          spotifyService.searchTracks(query: q, limit: 15).then((list) {
            if (list.isNotEmpty) {
              collected.addAll(list);
              sourcesUsed.add('Spotify');
            }
          }).catchError((_) {}),
        );
      }

      if (enabledSources.contains('youtube') && youtubeService.hasApiKey) {
        futures.add(
          youtubeService
              .searchMusic(
                language: selectedLanguage,
                decade: selectedDecade,
                keyword: q,
                order: q.isEmpty ? 'date' : 'relevance',
              )
              .then((res) {
            if (res.tracks.isNotEmpty) {
              collected.addAll(res.tracks);
              sourcesUsed.add('YouTube');
            }
          }).catchError((_) {}),
        );
      }

      if (enabledSources.contains('archive')) {
        futures.add(
          archiveService
              .searchMusic(
                query: q.isEmpty ? 'classical instrumental music' : q,
                limit: 5,
              )
              .then((list) {
            if (list.isNotEmpty) {
              collected.addAll(list);
              sourcesUsed.add('Archive');
            }
          }).catchError((_) {}),
        );
      }

      await Future.wait(futures);
      final added = _mergeSyncedTracks(collected);
      lastSyncedAt = DateTime.now();
      lastSyncSource =
          sourcesUsed.isEmpty ? 'No new tracks' : sourcesUsed.join(' + ');
      lastSyncQuery = q.isEmpty ? 'Global All Sources' : q;
      return (added: added, sources: sourcesUsed);
    } finally {
      isSyncingYouTube = false;
      notifyListeners();
    }
  }

  /// Searches **all enabled & connected live global sources** in parallel and
  /// merges results right into the app!
  Future<List<Track>> searchOnline(String rawQuery) async {
    final q = rawQuery.trim();
    if (q.isEmpty) {
      onlineSearchResults = [];
      onlineSearchError = null;
      notifyListeners();
      return [];
    }
    addRecentSearch(q);
    isSearchingOnline = true;
    onlineSearchError = null;
    notifyListeners();

    try {
      final combined = <Track>[];
      final fallbackLang =
          selectedLanguage == 'All' ? 'Hindi' : selectedLanguage;
      var deezerHit = false;

      final futures = <Future<void>>[
        if (enabledSources.contains('audius'))
          audiusService
              .searchTracks(
                query: q,
                fallbackLanguage: fallbackLang,
                limit: 25,
              )
              .then(combined.addAll)
              .catchError((_) {}),
        if (enabledSources.contains('deezer'))
          deezerService
              .searchTracks(
                query: q,
                fallbackLanguage: fallbackLang,
                limit: 20,
              )
              .then((list) {
                if (list.isNotEmpty) {
                  deezerHit = true;
                  combined.addAll(list);
                }
              })
              .catchError((_) {}),
        if (enabledSources.contains('jamendo') && jamendoService.hasClientId)
          jamendoService
              .searchTracks(query: q, limit: 15)
              .then(combined.addAll)
              .catchError((_) {}),
        if (enabledSources.contains('spotify') && spotifyService.isConnected)
          spotifyService
              .searchTracks(query: q, limit: 15)
              .then(combined.addAll)
              .catchError((_) {}),
        if (enabledSources.contains('youtube') && youtubeService.hasApiKey)
          youtubeService
              .searchMusic(
                language: selectedLanguage,
                decade: selectedDecade,
                keyword: q,
                order: 'relevance',
              )
              .then((res) => combined.addAll(res.tracks))
              .catchError((_) {}),
        if (enabledSources.contains('archive'))
          archiveService
              .searchMusic(query: q, limit: 4)
              .then(combined.addAll)
              .catchError((_) {}),
      ];
      await Future.wait(futures);

      // Fallback to global CORS-friendly iTunes catalog (e.g., web or Deezer unavailable)
      if (!deezerHit) {
        try {
          final itunesList = await itunesService.searchSongs(
            language: 'All',
            decade: 'All Eras',
            keyword: q,
            limit: 15,
          );
          combined.addAll(itunesList);
        } catch (_) {}
      }

      _mergeSyncedTracks(combined);
      onlineSearchResults = combined;
      return combined;
    } catch (e) {
      onlineSearchError = e
          .toString()
          .replaceFirst('Bad state: ', '')
          .replaceFirst('Exception: ', '');
      return [];
    } finally {
      isSearchingOnline = false;
      notifyListeners();
    }
  }

  /// Smart multi-source live sync:
  /// 1. Uses official **YouTube Data API v3** when an API key is provided.
  /// 2. Otherwise syncs **full-length open MP3 tracks** from **Audius** (zero key,
  ///    complete songs, **screen-lock playback ready!**) — zero 30s cutoff!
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
        lastSyncSource = 'YouTube Data API v3 (Full)';
        nextYouTubePageToken = result.nextPageToken;
        return (added: added, source: 'YouTube Data API v3 (Full)');
      }

      // Zero-key FULL-LENGTH streaming sync via Audius Open API (supports screen lock!)
      final q = [
        if (keyword.trim().isNotEmpty) keyword.trim(),
        if (lang != 'All') lang,
        if (era != 'All Eras') era,
      ].join(' ');
      final audiusSongs = q.isEmpty
          ? await audiusService.fetchRegionalShowcase()
          : await audiusService.searchTracks(
              query: q,
              fallbackLanguage: lang == 'All' ? 'Hindi' : lang,
              limit: 25,
            );
      final added = _mergeSyncedTracks(audiusSongs);
      lastSyncedAt = DateTime.now();
      lastSyncQuery = q.isEmpty ? 'Trending & Regional' : q;
      lastSyncSource = 'Audius Full-Length (Lock-Screen)';
      nextYouTubePageToken = null;
      return (added: added, source: 'Audius Full-Length (Lock-Screen)');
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

  void setSearchSourceFilter(String filter) {
    if (searchSourceFilter == filter) return;
    searchSourceFilter = filter;
    notifyListeners();
  }

  void setSearchSortMode(String sortMode) {
    if (searchSortMode == sortMode) return;
    searchSortMode = sortMode;
    notifyListeners();
  }

  void addRecentSearch(String raw) {
    final q = raw.trim();
    if (q.length < 2) return;
    recentSearches.removeWhere((e) => e.toLowerCase() == q.toLowerCase());
    recentSearches.insert(0, q);
    if (recentSearches.length > 12) {
      recentSearches.removeRange(12, recentSearches.length);
    }
    unawaited(_persistRecentSearches());
    notifyListeners();
  }

  void removeRecentSearch(String value) {
    recentSearches.remove(value);
    unawaited(_persistRecentSearches());
    notifyListeners();
  }

  void clearRecentSearches() {
    recentSearches.clear();
    unawaited(_persistRecentSearches());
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

  /// Plays [trackId], immediately canceling any previous audio stream:
  /// 1. If the track is a **direct full-length stream** (e.g. Audius open MP3),
  ///    plays through `AudioPlaybackService` + `SongSsAudioHandler` with **TRUE
  ///    Android screen-lock & notification controls**.
  /// 2. If the track has a verified `youtubeVideoId`, plays the complete official
  ///    song inside the persistent in-app YouTube player.
  /// 3. Otherwise resolves a 30s iTunes preview / offline WAV fallback.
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

    // 1. Direct FULL-LENGTH MP3 stream (Audius) — supports SCREEN-LOCK playback!
    if (track.isDirectFullStream) {
      _stopTimer();
      isPlayingFullSong = false;
      isPlayingDirectFullAudio = true;
      isPlayingRealStream = true;
      isLoadingAudio = false;
      unawaited(
        audioService.playTrackSource(
          url: track.streamUrl,
          fallbackAsset: track.audioAssetPath,
          volume: volume,
          speed: playbackSpeed,
        ),
      );
      _pushLockScreenState();
      notifyListeners();
      return;
    }

    // 2. Complete FULL-LENGTH official song inside persistent YouTube player!
    if (track.youtubeVideoId != null && track.youtubeVideoId!.isNotEmpty) {
      _stopTimer();
      unawaited(audioService.stop());
      isPlayingDirectFullAudio = false;
      isPlayingFullSong = true;
      isPlayingRealStream = true;
      isLoadingAudio = false;
      _pushLockScreenState();
      notifyListeners();
      return;
    }

    // 3. Discovery preview (30s) or offline WAV fallback
    isPlayingFullSong = false;
    isPlayingDirectFullAudio = false;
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
      _pushLockScreenState();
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
      _pushLockScreenState();
      notifyListeners();
      return;
    }

    isLoadingAudio = true;
    isPlayingRealStream = false;
    unawaited(audioService.stop());
    notifyListeners();

    unawaited(_resolveAndPlayTrack(reqId, track));
  }

  void _pushLockScreenState() {
    final handler = audioHandler;
    if (handler == null) return;
    final track = currentTrack;
    final durMs = (effectiveDurationSeconds * 1000).round();
    final posMs = (currentPositionSeconds * 1000).round();
    handler.updateNowPlaying(
      id: track.id,
      title: isRadioMode && activeStation != null
          ? activeStation!.name
          : track.title,
      artist: isRadioMode && activeStation != null
          ? 'LIVE · ${activeStation!.tagline}'
          : track.artist,
      album: track.album,
      duration: Duration(milliseconds: max(0, durMs)),
      position: Duration(milliseconds: max(0, posMs)),
      playing: isPlaying,
      speed: playbackSpeed,
      artUrl: artworkForTrack(track),
    );
  }

  /// Called by the embedded YouTube IFrame Player to keep progress & lyrics synced.
  void syncExternalProgress(double seconds, double duration) {
    currentPositionSeconds = seconds;
    if (duration > 0) externalDurationSeconds = duration;
    _pushLockScreenState();
    notifyListeners();
  }

  void setExternalPlaying(bool playing) {
    if (isPlaying == playing) return;
    isPlaying = playing;
    _pushLockScreenState();
    notifyListeners();
  }

  void handleExternalTrackEnded() {
    if (sleepEndOfTrack) {
      sleepEndOfTrack = false;
      isPlaying = false;
      currentPositionSeconds = 0;
      _pushLockScreenState();
      notifyListeners();
      return;
    }
    if (repeatMode == PlaybackRepeatMode.one) {
      currentPositionSeconds = 0;
      if (isPlayingDirectFullAudio) {
        unawaited(audioService.seek(Duration.zero));
        unawaited(audioService.resume());
      } else {
        pendingSeekSeconds = 0;
        seekNonce++;
      }
      isPlaying = true;
      _pushLockScreenState();
      notifyListeners();
      return;
    }
    if (repeatMode == PlaybackRepeatMode.all || autoplaySimilar) {
      nextTrack();
    } else {
      isPlaying = false;
      currentPositionSeconds = 0;
      _pushLockScreenState();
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
      _pushLockScreenState();
      notifyListeners();
      return;
    }
    if (isPlayingDirectFullAudio) {
      if (isPlaying) {
        if (currentPositionSeconds > 0 &&
            audioService.activeSourceKey == currentTrack.streamUrl) {
          unawaited(audioService.resume());
        } else {
          unawaited(
            audioService.playTrackSource(
              url: currentTrack.streamUrl,
              fallbackAsset: currentTrack.audioAssetPath,
              volume: volume,
              speed: playbackSpeed,
            ),
          );
        }
      } else {
        unawaited(audioService.pause());
      }
      _pushLockScreenState();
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
    _pushLockScreenState();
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
      } else if (isPlayingDirectFullAudio) {
        unawaited(audioService.seek(Duration.zero));
      }
      _pushLockScreenState();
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
    } else if (isPlayingDirectFullAudio) {
      unawaited(
        audioService.seek(
          Duration(milliseconds: (currentPositionSeconds * 1000).round()),
        ),
      );
    }
    _pushLockScreenState();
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
    audiusService.dispose();
    deezerService.dispose();
    jamendoService.dispose();
    spotifyService.dispose();
    archiveService.dispose();
    linkImporter.dispose();
    updateService.dispose();
    itunesService.dispose();
    youtubeService.dispose();
    super.dispose();
  }
}
