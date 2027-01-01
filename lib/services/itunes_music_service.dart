import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';

/// Apple iTunes Search API catalog and short-preview resolver.
///
/// Important: Apple's previewUrl is an excerpt (normally about 30 seconds),
/// not a full-length song. Full-length playback must use a licensed provider
/// or an official YouTube IFrame video when a youtubeVideoId is available.
class ItunesMusicService {
  ItunesMusicService({http.Client? client})
      : _client = client ?? http.Client();

  static const String _baseUrl = 'https://itunes.apple.com/search';
  static const int _previewDurationSeconds = 30;

  final http.Client _client;

  Future<List<Track>> searchSongs({
    required String language,
    required String decade,
    String keyword = '',
    int limit = 25,
  }) async {
    final parts = <String>[];
    if (keyword.trim().isNotEmpty) parts.add(keyword.trim());
    parts.add(language == 'All' ? 'Hindi' : language);
    if (decade != 'All Eras') parts.add(decade);
    parts.add('songs');

    final uri = Uri.parse(_baseUrl).replace(queryParameters: {
      'term': parts.join(' '),
      'country': 'IN',
      'media': 'music',
      'entity': 'song',
      'limit': '$limit',
    });

    final response = await _client.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw Exception('Music catalog returned HTTP ${response.statusCode}.');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return parseSearchResponse(
      json,
      fallbackLanguage: language == 'All' ? 'Hindi' : language,
    );
  }

  /// Resolves Apple's short preview URL and artwork for a catalog track.
  Future<({String? previewUrl, String? artworkUrl})?> findPreviewForTrack(
    Track track,
  ) async {
    try {
      final cleanArtist = track.artist
          .replaceAll(RegExp(r'\(.*?\)|/.*|Tradition|Revival|Archives'), '')
          .trim();
      final uri = Uri.parse(_baseUrl).replace(queryParameters: {
        'term': '${track.title} $cleanArtist'.trim(),
        'country': 'IN',
        'media': 'music',
        'entity': 'song',
        'limit': '3',
      });

      final response = await _client.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final results = (json['results'] as List<dynamic>?) ?? const [];
      for (final raw in results) {
        final item = raw as Map<String, dynamic>;
        final preview = item['previewUrl'] as String?;
        final artwork = (item['artworkUrl100'] as String?)
            ?.replaceAll('100x100bb', '600x600bb');
        if (preview != null && preview.isNotEmpty) {
          return (previewUrl: preview, artworkUrl: artwork);
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Parses catalog results. The duration is deliberately set to the preview
  /// length so the app never displays a full-track duration for a 30s excerpt.
  static List<Track> parseSearchResponse(
    Map<String, dynamic> json, {
    required String fallbackLanguage,
  }) {
    final results = (json['results'] as List<dynamic>?) ?? const [];
    final tracks = <Track>[];

    for (var i = 0; i < results.length; i++) {
      final item = results[i] as Map<String, dynamic>;
      final trackId = item['trackId'];
      final title = (item['trackName'] as String?)?.trim();
      final artist = (item['artistName'] as String?)?.trim() ?? 'Unknown Artist';
      final previewUrl = item['previewUrl'] as String?;
      if (trackId == null || title == null || title.isEmpty) continue;
      if (previewUrl == null || previewUrl.isEmpty) continue;

      final album = (item['collectionName'] as String?)?.trim() ?? title;
      final genre = (item['primaryGenreName'] as String?)?.trim() ?? 'Music';
      final releaseDate = item['releaseDate'] as String?;
      final year = releaseDate != null
          ? (DateTime.tryParse(releaseDate)?.year ?? DateTime.now().year)
          : DateTime.now().year;
      final artwork = (item['artworkUrl100'] as String?)
          ?.replaceAll('100x100bb', '600x600bb');
      final explicit = item['trackExplicitness'] == 'explicit';
      final lang = _detectLanguage('$title $album $genre', fallbackLanguage);

      tracks.add(
        Track(
          id: 'it_$trackId',
          title: title,
          artist: artist,
          album: album,
          language: lang,
          genre: genre,
          mood: 'Preview',
          durationSeconds: _previewDurationSeconds,
          year: year,
          coverAsset: _fallbackCover(lang),
          accentColor: _accentForLanguage(lang),
          bpm: 100,
          playsLabel: '30-sec Preview',
          trendRank: 40 + i,
          qualityLabel: 'AAC Preview',
          sizeMb: 0,
          explicit: explicit,
          thumbnailUrl: artwork,
          previewUrl: previewUrl,
          source: 'itunes',
          lyrics: [
            LyricLine(
              timestampSeconds: 0,
              text: 'Playing an official 30-second studio preview',
              translation: '$artist · $album ($year)',
            ),
            const LyricLine(
              timestampSeconds: 15,
              text: 'Use an official full-song source for complete playback',
              translation: 'Apple preview clips are not full tracks',
            ),
          ],
        ),
      );
    }
    return tracks;
  }

  static String _detectLanguage(String combined, String fallback) {
    final low = combined.toLowerCase();
    if (low.contains('haryanvi') || low.contains('haryanavi')) return 'Haryanvi';
    if (low.contains('bhojpuri') || low.contains('bhijpuri')) return 'Bhojpuri';
    if (low.contains('punjabi')) return 'Punjabi';
    if (low.contains('tamil')) return 'Tamil';
    if (low.contains('telugu')) return 'Telugu';
    if (low.contains('bollywood') || low.contains('hindi')) return 'Hindi';
    return fallback;
  }

  static String _fallbackCover(String lang) {
    return switch (lang) {
      'Haryanvi' => 'assets/images/punjabi.jpg',
      'Bhojpuri' => 'assets/images/fusion.jpg',
      'Hindi' => 'assets/images/monsoon.jpg',
      _ => 'assets/images/electronic.jpg',
    };
  }

  static Color _accentForLanguage(String lang) {
    return switch (lang) {
      'Haryanvi' => const Color(0xFFEA580C),
      'Bhojpuri' => const Color(0xFFD97706),
      'Hindi' => const Color(0xFF06B6D4),
      _ => const Color(0xFFD946EF),
    };
  }

  void dispose() {
    _client.close();
  }
}
