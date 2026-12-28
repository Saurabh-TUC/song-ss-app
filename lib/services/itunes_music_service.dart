import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';

/// Public, zero-API-key music catalog & studio audio preview resolver backed by
/// Apple's official iTunes Search API (`https://itunes.apple.com/search`).
///
/// Gives Song.ss real, unique studio AAC/M4A previews and high-resolution
/// album artwork for Hindi, Haryanvi, and Bhojpuri songs from 1950 to 2026+
/// without requiring any API key.
class ItunesMusicService {
  ItunesMusicService({http.Client? client})
      : _client = client ?? http.Client();

  static const String _baseUrl = 'https://itunes.apple.com/search';
  final http.Client _client;

  /// Searches official songs in the India storefront with no API key required.
  Future<List<Track>> searchSongs({
    required String language,
    required String decade,
    String keyword = '',
    int limit = 25,
  }) async {
    final parts = <String>[];
    if (keyword.trim().isNotEmpty) parts.add(keyword.trim());
    if (language != 'All') {
      parts.add(language);
    } else {
      parts.add('Hindi');
    }
    if (decade != 'All Eras') {
      parts.add(decade);
    }
    parts.add('songs');
    final term = parts.join(' ');

    final uri = Uri.parse(_baseUrl).replace(queryParameters: {
      'term': term,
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

  /// Resolves the best matching real studio preview URL + 600px artwork for a curated [track].
  Future<({String? previewUrl, String? artworkUrl})?> findPreviewForTrack(
    Track track,
  ) async {
    try {
      final cleanArtist = track.artist
          .replaceAll(RegExp(r'\(.*?\)|/.*|Tradition|Revival|Archives'), '')
          .trim();
      final term = '${track.title} $cleanArtist'.trim();
      final uri = Uri.parse(_baseUrl).replace(queryParameters: {
        'term': term,
        'country': 'IN',
        'media': 'music',
        'entity': 'song',
        'limit': '3',
      });
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final results = (json['results'] as List<dynamic>?) ?? const [];
      if (results.isEmpty) return null;

      for (final raw in results) {
        final item = raw as Map<String, dynamic>;
        final preview = item['previewUrl'] as String?;
        final art = (item['artworkUrl100'] as String?)
            ?.replaceAll('100x100bb', '600x600bb');
        if (preview != null && preview.isNotEmpty) {
          return (previewUrl: preview, artworkUrl: art);
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Parses an official iTunes Search API JSON response into playable [Track] items.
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
      final millis = (item['trackTimeMillis'] as num?)?.toInt() ?? 210000;
      final durSec = (millis / 1000).round().clamp(30, 900);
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
          mood: 'Live Sync',
          durationSeconds: durSec,
          year: year,
          coverAsset: _fallbackCover(lang),
          accentColor: _accentForLanguage(lang),
          bpm: 100,
          playsLabel: 'Studio Preview',
          trendRank: 40 + i,
          qualityLabel: 'AAC Studio',
          sizeMb: 0,
          explicit: explicit,
          thumbnailUrl: artwork,
          previewUrl: previewUrl,
          source: 'itunes',
          lyrics: [
            LyricLine(
              timestampSeconds: 0,
              text: 'Streaming official studio preview of "$title"',
              translation: '$artist · $album ($year)',
            ),
            const LyricLine(
              timestampSeconds: 15,
              text: 'Tap YT below to play the full official song',
              translation: 'Synced live via Song.ss',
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
