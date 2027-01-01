import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';

/// Public, ZERO-API-KEY global commercial music catalog backed by **Deezer**
/// (`https://api.deezer.com`).
///
/// Gives Song.ss instant access to **millions of global songs** (Hindi,
/// Bollywood, Haryanvi, Bhojpuri, Punjabi, English, K-Pop, Latin & more) with
/// HQ album art, exact metadata, global charts, and **30-second previews**
/// (honestly badged `DEEZER · 30S` — plus 1-tap full song playback via YT Music,
/// Spotify, JioSaavn, or Gaana).
class DeezerMusicService {
  DeezerMusicService({http.Client? client})
      : _client = client ?? http.Client();

  static const String _baseUrl = 'https://api.deezer.com';
  final http.Client _client;

  /// Fetches Deezer's live global Top Tracks chart (no API key required).
  Future<List<Track>> fetchGlobalCharts({int limit = 30}) async {
    final uri = Uri.parse('$_baseUrl/chart/0/tracks').replace(
      queryParameters: {'limit': '$limit'},
    );
    final res = await _client.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Deezer charts returned HTTP ${res.statusCode}.');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return parseTracksResponse(json, fallbackLanguage: 'English');
  }

  /// Searches Deezer's global catalog by song, artist, album, or language.
  Future<List<Track>> searchTracks({
    required String query,
    String fallbackLanguage = 'Hindi',
    int limit = 25,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return fetchGlobalCharts(limit: limit);

    final uri = Uri.parse('$_baseUrl/search').replace(
      queryParameters: {'q': q, 'limit': '$limit'},
    );
    final res = await _client.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Deezer search returned HTTP ${res.statusCode}.');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return parseTracksResponse(json, fallbackLanguage: fallbackLanguage);
  }

  /// Parses Deezer `/search` or `/chart/0/tracks` JSON into [Track] items.
  static List<Track> parseTracksResponse(
    Map<String, dynamic> json, {
    required String fallbackLanguage,
  }) {
    final data = (json['data'] as List<dynamic>?) ?? const [];
    final out = <Track>[];

    for (var i = 0; i < data.length; i++) {
      final raw = data[i];
      if (raw is! Map<String, dynamic>) continue;
      final id = raw['id']?.toString() ?? '';
      final title = (raw['title']?.toString() ?? '').trim();
      if (id.isEmpty || title.isEmpty) continue;

      final artistMap = raw['artist'] as Map<String, dynamic>?;
      final artist = (artistMap?['name']?.toString() ?? 'Unknown Artist').trim();

      final albumMap = raw['album'] as Map<String, dynamic>?;
      final album = (albumMap?['title']?.toString() ?? title).trim();
      final cover = (albumMap?['cover_big'] ??
              albumMap?['cover_xl'] ??
              albumMap?['cover_medium'] ??
              albumMap?['cover'])
          ?.toString();

      final previewUrl = raw['preview']?.toString();
      final externalUrl =
          raw['link']?.toString() ?? 'https://www.deezer.com/track/$id';
      final duration = (raw['duration'] as num?)?.toInt() ?? 30;
      final explicit = raw['explicit_lyrics'] == true;
      final lang = _detectLanguage('$title $artist $album', fallbackLanguage);

      out.add(
        Track(
          id: 'dz_$id',
          title: title,
          artist: artist,
          album: album,
          language: lang,
          genre: 'Global Chart',
          mood: '30s Preview',
          durationSeconds: duration > 0 ? duration : 30,
          year: DateTime.now().year,
          coverAsset: _fallbackCover(lang),
          accentColor: const Color(0xFFA855F7),
          bpm: 100,
          playsLabel: '30s Preview',
          trendRank: 50 + i,
          qualityLabel: 'MP3 Preview · Deezer',
          sizeMb: 0,
          explicit: explicit,
          thumbnailUrl: cover,
          previewUrl:
              (previewUrl != null && previewUrl.isNotEmpty) ? previewUrl : null,
          externalUrl: externalUrl,
          source: 'deezer',
          channelTitle: artist,
          lyrics: [
            LyricLine(
              timestampSeconds: 0,
              text: 'Playing official 30-second preview via Deezer',
              translation: '$artist · $album',
            ),
            const LyricLine(
              timestampSeconds: 15,
              text: 'Tap YT Music / Spotify to play the full track',
              translation: 'Deezer public previews are 30 seconds',
            ),
          ],
        ),
      );
    }

    return out;
  }

  static String _detectLanguage(String combined, String fallback) {
    final low = combined.toLowerCase();
    if (low.contains('haryanvi') || low.contains('ragni')) return 'Haryanvi';
    if (low.contains('bhojpuri') || low.contains('chhath')) return 'Bhojpuri';
    if (low.contains('punjabi') || low.contains('bhangra')) return 'Punjabi';
    if (low.contains('tamil')) return 'Tamil';
    if (low.contains('telugu')) return 'Telugu';
    if (low.contains('bollywood') || low.contains('hindi') || low.contains('arijit')) {
      return 'Hindi';
    }
    return fallback;
  }

  static String _fallbackCover(String lang) {
    return switch (lang) {
      'Haryanvi' || 'Punjabi' => 'assets/images/punjabi.jpg',
      'Bhojpuri' => 'assets/images/fusion.jpg',
      'Hindi' => 'assets/images/monsoon.jpg',
      _ => 'assets/images/electronic.jpg',
    };
  }

  void dispose() {
    _client.close();
  }
}
