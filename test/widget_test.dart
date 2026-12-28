import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:song_ss/main.dart';
import 'package:song_ss/models/music_models.dart';
import 'package:song_ss/services/audio_playback_service.dart';
import 'package:song_ss/services/youtube_music_service.dart';
import 'package:song_ss/state/player_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PlayerController & 1950-2026 catalog tests', () {
    late PlayerController controller;

    setUp(() {
      controller = PlayerController(
        audioService: AudioPlaybackService(enableAudio: false),
      );
    });

    tearDown(() {
      controller.dispose();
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
