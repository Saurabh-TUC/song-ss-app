import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:song_ss/main.dart';
import 'package:song_ss/models/music_models.dart';
import 'package:song_ss/services/audio_playback_service.dart';
import 'package:song_ss/services/itunes_music_service.dart';
import 'package:song_ss/services/youtube_music_service.dart';
import 'package:song_ss/state/player_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PlayerController & 1950-2026 catalog tests', () {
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

    test('routes H/Hr/Bh tracks to full YouTube player and switches fallback audio', () {
      // Every Hindi, Haryanvi & Bhojpuri seed track has a verified YouTube video ID
      final regional = controller.allTracks.where(
        (t) =>
            t.language == 'Hindi' ||
            t.language == 'Haryanvi' ||
            t.language == 'Bhojpuri',
      );
      expect(regional, isNotEmpty);
      for (final track in regional) {
        expect(track.youtubeVideoId, isNotNull,
            reason: '${track.id} (${track.title}) missing youtubeVideoId');
        expect(track.youtubeVideoId!.isNotEmpty, isTrue);
      }

      // Playing a Hindi/Haryanvi/Bhojpuri track opens full-length YouTube playback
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

      // Tracks without youtubeVideoId fall back to unique per-track audio assets
      controller.playTrack('pb_2026');
      final firstFallback = controller.audioService.activeSourceKey;
      expect(controller.isPlayingFullSong, isFalse);
      expect(firstFallback, isNotNull);

      controller.playTrack('en_2026');
      final secondFallback = controller.audioService.activeSourceKey;
      expect(secondFallback, isNotNull);
      expect(secondFallback, isNot(firstFallback));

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

    test('every track maps to a valid bundled audio asset and supports volume', () {
      for (final track in controller.allTracks) {
        expect(track.audioAssetPath, startsWith('audio/'));
        expect(track.audioAssetPath, endsWith('.wav'));
      }
      controller.setVolume(0.5);
      expect(controller.volume, 0.5);
      controller.setVolume(2.0);
      expect(controller.volume, 1.0);
    });

    test('supports Hindi, Haryanvi, Bhojpuri across 1950s to 2020s', () {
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
  });

  testWidgets('Song.ss renders era chips, Haryanvi/Bhojpuri, and 5 tabs',
      (tester) async {
    await tester.pumpWidget(const SongSsApp());
    await tester.pump();

    expect(find.text('Song.ss'), findsOneWidget);
    expect(find.text('Haryanvi'), findsOneWidget);
    expect(find.text('Bhojpuri'), findsOneWidget);
    expect(find.text('1950s'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Song.ss Hot Charts'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Song.ss Hot Charts'), findsOneWidget);

    await tester.tap(find.text('Search'));
    await tester.pump();
    expect(find.text('Explore & Search'), findsOneWidget);

    await tester.tap(find.text('Radio'));
    await tester.pump();
    expect(find.text('Radio & Podcasts'), findsOneWidget);

    await tester.tap(find.text('Library'));
    await tester.pump();
    expect(find.text('Your Library'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pump();
    expect(find.text('YouTube & YT Music Sync'), findsOneWidget);
  });

  testWidgets('Song.ss fits 360px phone width including NowPlayingSheet',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const SongSsApp());
    await tester.pump();

    // Open NowPlayingSheet by tapping the MiniPlayer title
    await tester.tap(find.text('Awaara Hoon').last);
    await tester.pumpAndSettle();

    expect(find.text('Cover'), findsOneWidget);
    expect(find.text('Spectrum'), findsOneWidget);
    expect(find.text('Lyrics'), findsOneWidget);
    expect(find.text('YT'), findsOneWidget);
  });
}
