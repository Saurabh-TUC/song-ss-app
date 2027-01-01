import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:song_ss/main.dart';
import 'package:song_ss/models/music_models.dart';
import 'package:song_ss/services/app_update_service.dart';
import 'package:song_ss/services/audio_playback_service.dart';
import 'package:song_ss/services/audius_music_service.dart';
import 'package:song_ss/services/deezer_music_service.dart';
import 'package:song_ss/services/itunes_music_service.dart';
import 'package:song_ss/services/jamendo_music_service.dart';
import 'package:song_ss/services/spotify_service.dart';
import 'package:song_ss/services/youtube_link_importer.dart';
import 'package:song_ss/services/youtube_music_service.dart';
import 'package:song_ss/state/player_controller.dart';
import 'package:song_ss/widgets/mini_player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PlayerController & 1950-2026 full-length catalog tests', () {
    late PlayerController controller;

    setUp(() {
      controller = PlayerController(
        audioService: AudioPlaybackService(enableAudio: false),
        resolveStreamsOnline: false,
      );
    });

    tearDown(() {
      controller.dispose();
    });

    test('every seed track in entire catalog has a verified full-length YouTube ID', () {
      expect(controller.allTracks.length, greaterThanOrEqualTo(40));
      for (final track in controller.allTracks) {
        expect(
          track.isFullLength,
          isTrue,
          reason: '${track.id} (${track.title}) missing youtubeVideoId',
        );
        expect(track.youtubeThumbnailUrl, startsWith('https://i.ytimg.com/vi/'));
      }

      // Playing tracks routes to persistent full-length YouTube player
      controller.playTrack('hi_1951');
      expect(controller.isPlayingFullSong, isTrue);
      expect(controller.currentTrack.youtubeVideoId, 'Q3Sy8rdD_3Y');

      controller.syncExternalProgress(12, 245);
      expect(controller.effectiveDurationSeconds, 245);
      final nonceBefore = controller.seekNonce;
      controller.seekTo(230);
      expect(controller.currentPositionSeconds, 230);
      expect(controller.pendingSeekSeconds, 230);
      expect(controller.seekNonce, nonceBefore + 1);

      controller.playTrack('hr_2026');
      expect(controller.isPlayingFullSong, isTrue);
      expect(controller.currentTrack.youtubeVideoId, isNot('Q3Sy8rdD_3Y'));

      // Punjabi & English now also play full-length official YouTube tracks
      controller.playTrack('pb_2026');
      expect(controller.isPlayingFullSong, isTrue);
      expect(controller.currentTrack.youtubeVideoId, 'cWMxCE2HTag');

      controller.playTrack('en_2026');
      expect(controller.isPlayingFullSong, isTrue);
      expect(controller.currentTrack.youtubeVideoId, '4NRXx6U8ABQ');

      final parsed = ItunesMusicService.parseSearchResponse(
        {
          'results': [
            {
              'trackId': 998877,
              'trackName': 'Tum Hi Ho',
              'artistName': 'Mithoon & Arijit Singh',
              'collectionName': 'Aashiqui 2',
              'primaryGenreName': 'Bollywood',
              'releaseDate': '2013-03-16T07:00:00Z',
              'trackTimeMillis': 262000,
              'artworkUrl100': 'https://example.com/100x100bb.jpg',
              'previewUrl': 'https://example.com/preview.m4a',
            }
          ]
        },
        fallbackLanguage: 'Hindi',
      );
      expect(parsed.length, 1);
      expect(parsed.first.hasRealStream, isTrue);
      expect(parsed.first.thumbnailUrl, 'https://example.com/600x600bb.jpg');
      expect(parsed.first.year, 2013);
    });

    test('supports persistent Now Playing expand/minimize without stopping playback', () {
      controller.playTrack('hi_2024');
      expect(controller.isPlaying, isTrue);
      expect(controller.isNowPlayingExpanded, isFalse);

      controller.openNowPlaying();
      expect(controller.isNowPlayingExpanded, isTrue);
      expect(controller.isPlaying, isTrue);

      controller.minimizeNowPlaying();
      expect(controller.isNowPlayingExpanded, isFalse);
      // Audio keeps playing when minimized!
      expect(controller.isPlaying, isTrue);
    });

    test('every track maps to a valid bundled fallback audio asset and supports volume', () {
      for (final track in controller.allTracks) {
        expect(track.audioAssetPath, startsWith('audio/'));
        expect(track.audioAssetPath, endsWith('.wav'));
      }
      controller.setVolume(0.5);
      expect(controller.volume, 0.5);
      controller.setVolume(2.0);
      expect(controller.volume, 1.0);
    });

    test('supports Hindi, Haryanvi, Bhojpuri, Punjabi, English across 1950s to 2020s', () {
      controller.setLanguage('Hindi');
      expect(controller.filteredCatalog.any((t) => t.decade == '1950s'), isTrue);
      expect(controller.filteredCatalog.any((t) => t.decade == '1990s'), isTrue);
      expect(controller.filteredCatalog.any((t) => t.decade == '2020s'), isTrue);

      controller.setLanguage('Haryanvi');
      expect(controller.filteredCatalog.any((t) => t.year == 1954), isTrue);
      expect(controller.filteredCatalog.any((t) => t.year == 2026), isTrue);

      controller.setLanguage('Bhojpuri');
      expect(controller.filteredCatalog.any((t) => t.year == 1963), isTrue);
      expect(controller.filteredCatalog.any((t) => t.year == 1986), isTrue);
      expect(controller.filteredCatalog.any((t) => t.year == 2026), isTrue);

      controller.setLanguage('Punjabi');
      expect(controller.filteredCatalog.length, greaterThanOrEqualTo(5));

      controller.setLanguage('English');
      expect(controller.filteredCatalog.length, greaterThanOrEqualTo(4));

      controller.setLanguage('Hindi');
      controller.setDecade('1950s');
      expect(controller.filteredCatalog.every((t) => t.decade == '1950s'), isTrue);
      expect(controller.filteredCatalog, isNotEmpty);
    });

    test('supports playback, seeking, next, previous, shuffle, repeat', () {
      controller.playTrack('hi_2026');
      expect(controller.isPlaying, isTrue);
      expect(controller.currentTrackId, 'hi_2026');

      controller.seekTo(40);
      expect(controller.currentPositionSeconds, 40);
      expect(controller.activeLyricIndex, greaterThan(0));

      controller.previousTrack();
      expect(controller.currentPositionSeconds, 0);

      controller.nextTrack();
      expect(controller.currentTrackId, isNot('hi_2026'));

      controller.toggleShuffle();
      expect(controller.shuffle, isTrue);

      controller.cyclePlaybackRepeatMode();
      expect(controller.repeatMode, PlaybackRepeatMode.all);
      controller.cyclePlaybackRepeatMode();
      expect(controller.repeatMode, PlaybackRepeatMode.one);
    });

    test('supports caller tune, downloads, playlists, EQ, and queue reorder', () {
      final matches = controller.searchTracks('Sharda Sinha');
      expect(matches, isNotEmpty);

      controller.setCallerTune('hr_2026');
      expect(controller.callerTuneTrackId, 'hr_2026');

      final initialDl = controller.downloadedIds.length;
      controller.toggleDownload('hi_1995');
      expect(controller.downloadedIds.length, initialDl + 1);

      final pl = controller.createPlaylist('Roadtrip Mix', 'Party');
      expect(controller.playlists.first.id, pl.id);
      controller.toggleTrackInPlaylist(pl.id, 'bh_2015');
      expect(controller.playlists.first.trackIds, contains('bh_2015'));

      controller.applyEqPreset('Bass Boost');
      expect(controller.eqPreset, 'Bass Boost');
      controller.setEqBand(0, 4);
      expect(controller.eqPreset, 'Custom');

      final firstBefore = controller.queue[0];
      final secondBefore = controller.queue[1];
      controller.moveQueueItem(0, 1);
      expect(controller.queue[0], secondBefore);
      expect(controller.queue[1], firstBefore);
    });

    test('AudiusMusicService parses full-length MP3 tracks with lock-screen support', () {
      final tracks = AudiusMusicService.parseTracksResponse(
        {
          'data': [
            {
              'id': 'SHORT1',
              'title': 'Too Short Clip',
              'duration': 20,
              'is_streamable': true,
              'user': {'name': 'Tester'},
            },
            {
              'id': 'FULL99',
              'title': 'Midnight Hindi Lo-Fi Mix',
              'duration': 245,
              'genre': 'Bollywood',
              'mood': 'Chill',
              'play_count': 42500,
              'release_date': '2026-12-01T00:00:00Z',
              'is_streamable': true,
              'artwork': {'480x480': 'https://example.com/art480.jpg'},
              'user': {'name': 'DJ Aarav'},
            },
          ],
        },
        fallbackLanguage: 'English',
      );
      expect(tracks.length, 1);
      final t = tracks.first;
      expect(t.id, 'au_FULL99');
      expect(t.language, 'Hindi');
      expect(t.isDirectFullStream, isTrue);
      expect(t.supportsLockScreen, isTrue);
      expect(t.isFullLength, isTrue);
      expect(t.streamUrl, 'https://api.audius.co/v1/tracks/FULL99/stream?app_name=SongSS');
      expect(t.spotifySearchUrl, contains('open.spotify.com/search/'));
      expect(t.jioSaavnSearchUrl, contains('jiosaavn.com/search/song/'));
      expect(t.gaanaSearchUrl, contains('gaana.com/search/'));
    });

    test('AppUpdateService detects newer build and version from GitHub manifest', () {
      final newer = AppUpdateService.parseVersionPayload(
        {'version': '2.3.0', 'build_number': '8'},
        currentVersion: '2.2.0',
        currentBuild: 7,
      );
      expect(newer.isUpdateAvailable, isTrue);
      expect(newer.downloadUrl, contains('Song.ss.apk'));

      final same = AppUpdateService.parseVersionPayload(
        {'version': '2.2.0', 'build_number': '7'},
        currentVersion: '2.2.0',
        currentBuild: 7,
      );
      expect(same.isUpdateAvailable, isFalse);
    });

    test('YouTubeLinkImporter extracts video IDs from all YouTube URL formats', () {
      expect(
        YouTubeLinkImporter.extractVideoId('https://youtu.be/Q3Sy8rdD_3Y?si=abc'),
        'Q3Sy8rdD_3Y',
      );
      expect(
        YouTubeLinkImporter.extractVideoId(
            'https://music.youtube.com/watch?v=BddP6PYo2gs&list=RDAMVM'),
        'BddP6PYo2gs',
      );
      expect(
        YouTubeLinkImporter.extractVideoId('https://youtube.com/shorts/4NRXx6U8ABQ'),
        '4NRXx6U8ABQ',
      );
      expect(YouTubeLinkImporter.extractVideoId('LK7-_dgAVQE'), 'LK7-_dgAVQE');
      expect(YouTubeLinkImporter.extractVideoId('not-a-valid-link'), isNull);
    });

    test('YouTubeMusicService parses API v3 payload and builds URLs', () {
      final result = YouTubeMusicService.parseSearchResponse(
        {
          'nextPageToken': 'PAGE_2',
          'items': [
            {
              'id': {'videoId': 'abc123XYZ'},
              'snippet': {
                'title': 'New Haryanvi Song 2026 &amp; DJ Hit',
                'channelTitle': 'Sonotek Music',
                'publishedAt': '2026-11-12T10:00:00Z',
                'thumbnails': {
                  'high': {'url': 'https://i.ytimg.com/vi/abc123XYZ/hqdefault.jpg'}
                }
              }
            },
            {
              'id': {'videoId': 'bh999'},
              'snippet': {
                'title': 'Classic Bhojpuri Geet 1978',
                'channelTitle': 'T-Series Hamaar Bhojpuri',
                'publishedAt': '2018-05-01T00:00:00Z',
              }
            }
          ]
        },
        fallbackLanguage: 'Hindi',
        fallbackDecade: 'All Eras',
        queryUsed: 'Haryanvi Bhojpuri',
      );

      expect(result.nextPageToken, 'PAGE_2');
      expect(result.tracks.length, 2);
      expect(result.tracks[0].language, 'Haryanvi');
      expect(result.tracks[0].title, 'New Haryanvi Song 2026 & DJ Hit');
      expect(result.tracks[0].youtubeWatchUrl,
          'https://www.youtube.com/watch?v=abc123XYZ');
      expect(result.tracks[0].youtubeMusicUrl,
          'https://music.youtube.com/watch?v=abc123XYZ');
      expect(result.tracks[0].youtubeEmbedUrl,
          'https://www.youtube-nocookie.com/embed/abc123XYZ?autoplay=1&rel=0');

      expect(result.tracks[1].language, 'Bhojpuri');
      expect(result.tracks[1].year, 1978);
      expect(result.tracks[1].decade, '1970s');
    });

    test('JamendoMusicService parses full-length royalty-free MP3 tracks', () {
      final tracks = JamendoMusicService.parseTracksResponse(
        {
          'headers': {'status': 'success'},
          'results': [
            {
              'id': '12345',
              'name': 'Sunset Acoustic',
              'artist_name': 'Indie Band',
              'album_name': 'Open Skies',
              'duration': 212,
              'releasedate': '2025-07-10',
              'audio': 'https://mp3d.jamendo.com/?trackid=12345',
              'album_image': 'https://usercontent.jamendo.com/12345.jpg',
              'musicinfo': {
                'tags': {
                  'genres': ['acoustic']
                }
              },
            },
            {
              'id': '99',
              'name': 'Short Bumper',
              'duration': 15,
              'audio': 'https://mp3d.jamendo.com/?trackid=99',
            },
          ],
        },
        fallbackLanguage: 'English',
      );
      expect(tracks.length, 1);
      final t = tracks.first;
      expect(t.id, 'jm_12345');
      expect(t.isFromJamendo, isTrue);
      expect(t.supportsLockScreen, isTrue);
      expect(t.isFullLength, isTrue);
      expect(t.sourceBadgeLabel, 'JAMENDO');
      expect(t.year, 2025);
    });

    test('SpotifyService parses commercial catalog search & builds OAuth URL', () {
      final sp = SpotifyService(clientId: 'abc_client_id');
      final authUrl = sp.buildAuthorizeUrl();
      expect(authUrl, contains('accounts.spotify.com/authorize'));
      expect(authUrl, contains('client_id=abc_client_id'));
      expect(authUrl, contains('songss%3A%2F%2Fcallback'));
      sp.dispose();

      final tracks = SpotifyService.parseSearchResponse({
        'tracks': {
          'items': [
            {
              'id': 'spTrack1',
              'name': 'Kesariya',
              'duration_ms': 268000,
              'artists': [
                {'name': 'Arijit Singh'},
                {'name': 'Pritam'},
              ],
              'album': {
                'name': 'Brahmastra',
                'release_date': '2022-07-17',
                'images': [
                  {'url': 'https://i.scdn.co/image/cover.jpg'}
                ],
              },
              'external_urls': {
                'spotify': 'https://open.spotify.com/track/spTrack1'
              },
            }
          ]
        }
      });
      expect(tracks.length, 1);
      final t = tracks.first;
      expect(t.id, 'sp_spTrack1');
      expect(t.isFromSpotify, isTrue);
      expect(t.sourceBadgeLabel, 'SPOTIFY');
      expect(t.spotifySearchUrl, 'https://open.spotify.com/track/spTrack1');
      expect(t.artist, 'Arijit Singh, Pritam');
      expect(t.year, 2022);
    });

    test('Archive source flags and PlayerController.toggleSource work cleanly', () {
      final ia = Track(
        id: 'ia_demo',
        title: 'Public Domain Raga',
        artist: 'Open Archive',
        album: 'Internet Archive Audio',
        language: 'Classical',
        genre: 'Open Archive',
        mood: 'Full MP3',
        durationSeconds: 300,
        year: 2026,
        coverAsset: 'assets/images/retro.jpg',
        accentColor: const Color(0xFF0EA5E9),
        bpm: 90,
        playsLabel: 'Archive',
        trendRank: 60,
        qualityLabel: 'Full MP3 · Archive',
        sizeMb: 0,
        explicit: false,
        streamUrl: 'https://archive.org/download/demo/raga.mp3',
        externalUrl: 'https://archive.org/details/demo',
        source: 'archive',
        lyrics: const [],
      );
      expect(ia.isFromArchive, isTrue);
      expect(ia.supportsLockScreen, isTrue);
      expect(ia.sourceBadgeLabel, 'ARCHIVE');

      expect(controller.enabledSources.contains('jamendo'), isTrue);
      controller.toggleSource('jamendo');
      expect(controller.enabledSources.contains('jamendo'), isFalse);
      controller.toggleSource('jamendo');
      expect(controller.enabledSources.contains('jamendo'), isTrue);
    });

    test('DeezerMusicService parses global commercial tracks & honest 30s badge', () {
      final tracks = DeezerMusicService.parseTracksResponse(
        {
          'data': [
            {
              'id': 3191972361,
              'title': 'Tum Hi Ho',
              'duration': 261,
              'explicit_lyrics': false,
              'preview': 'https://cdnt-preview.dzcdn.net/api/1/1/t/sample.mp3',
              'link': 'https://www.deezer.com/track/3191972361',
              'artist': {'name': 'Arijit Singh'},
              'album': {
                'title': 'Aashiqui 2',
                'cover_big': 'https://cdn-images.dzcdn.net/images/cover/500x500.jpg',
              },
            },
          ],
        },
        fallbackLanguage: 'English',
      );
      expect(tracks.length, 1);
      final t = tracks.first;
      expect(t.id, 'dz_3191972361');
      expect(t.isFromDeezer, isTrue);
      expect(t.language, 'Hindi');
      expect(t.sourceBadgeLabel, 'DEEZER · 30S');
      expect(t.hasRealStream, isTrue);
      expect(t.supportsLockScreen, isFalse);
      expect(t.externalUrl, 'https://www.deezer.com/track/3191972361');
    });

    test('Enhanced search supports multi-word matching, source filters, sorting & history', () {
      // Multi-word query matches artist + era across metadata
      final results = controller.searchTracks('Hindi 1951');
      expect(results, isNotEmpty);
      expect(results.every((t) => t.language == 'Hindi' && t.year == 1951), isTrue);

      // Source filter excludes non-matching tracks
      controller.setSearchSourceFilter('jamendo');
      expect(controller.searchTracks('Hindi'), isEmpty);
      controller.setSearchSourceFilter('youtube');
      expect(controller.searchTracks('Hindi'), isNotEmpty);
      controller.setSearchSourceFilter('all');

      // Sort mode changes order deterministically
      controller.setSearchSortMode('newest');
      final newest = controller.searchTracks('Hindi');
      expect(newest.first.year, greaterThanOrEqualTo(newest.last.year));
      controller.setSearchSortMode('title');
      final alpha = controller.searchTracks('Hindi');
      expect(
        alpha.first.title.toLowerCase().compareTo(alpha.last.title.toLowerCase()),
        lessThanOrEqualTo(0),
      );
      controller.setSearchSortMode('relevance');

      // Recent search history deduplicates and removes cleanly
      controller.addRecentSearch('Diljit Dosanjh');
      expect(controller.recentSearches.first, 'Diljit Dosanjh');
      controller.removeRecentSearch('Diljit Dosanjh');
      expect(controller.recentSearches, isNot(contains('Diljit Dosanjh')));
    });
  });

  testWidgets('Song.ss v2.4 renders clean Home, Sources Hub with Deezer, enhanced Search, Update button, and all 5 tabs',
      (tester) async {
    await tester.pumpWidget(const SongSsApp(autoLoadLiveCatalog: false));
    await tester.pump();

    expect(find.text('Sync'), findsOneWidget);
    expect(find.text('Filter'), findsOneWidget);
    expect(find.text('Paste YT Link'), findsOneWidget);

    await tester.tap(find.text('Sync'));
    await tester.pumpAndSettle();
    expect(find.text('All Music Streaming Sources'), findsOneWidget);
    expect(find.text('Audius'), findsOneWidget);
    expect(find.text('Deezer (Global Charts)'), findsOneWidget);
    expect(find.text('Jamendo'), findsOneWidget);
    expect(find.text('Sync All'), findsOneWidget);
    await tester.drag(find.text('Jamendo'), const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('Spotify SDK / Web API'), findsOneWidget);
    Navigator.of(tester.element(find.text('Spotify SDK / Web API'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Haryanvi'), findsOneWidget);
    expect(find.text('Bhojpuri'), findsOneWidget);
    expect(find.text('1950s'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Song.ss Hot Charts'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Song.ss Hot Charts'), findsOneWidget);

    await tester.tap(find.text('Search'));
    await tester.pump();
    expect(find.text('Explore & Search'), findsOneWidget);
    expect(find.text('TRENDING GLOBAL SEARCHES'), findsOneWidget);
    expect(find.text('Sync Global'), findsOneWidget);

    // Pasting a YouTube link directly into Search shows zero-key instant play card
    await tester.enterText(
      find.byType(TextField).first,
      'https://music.youtube.com/watch?v=BddP6PYo2gs',
    );
    await tester.pump();
    expect(find.text('YouTube / YT Music Link Detected'), findsOneWidget);
    expect(find.text('Play Full Song in Song.ss'), findsOneWidget);

    await tester.tap(find.text('Radio'));
    await tester.pump();
    expect(find.text('Radio & Podcasts'), findsOneWidget);

    await tester.tap(find.text('Library'));
    await tester.pump();
    expect(find.text('Your Library'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pump();
    expect(find.text('App Updates (GitHub)'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
  });

  testWidgets('Song.ss v2.2 fits 360px phone width including persistent NowPlayingOverlay',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const SongSsApp(autoLoadLiveCatalog: false));
    await tester.pump();

    // Expand NowPlayingOverlay by tapping the MiniPlayer title directly
    await tester.tap(find.descendant(
      of: find.byType(MiniPlayer),
      matching: find.text('Tauba Tauba'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Player').hitTestable(), findsOneWidget);
    expect(find.text('Lyrics').hitTestable(), findsOneWidget);
    expect(find.text('Spectrum').hitTestable(), findsOneWidget);
    expect(find.text('YT').hitTestable(), findsOneWidget);
    expect(find.text('Full Official Song · Uninterrupted in-app'),
        findsOneWidget);
  });
}
