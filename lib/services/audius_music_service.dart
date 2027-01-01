import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';

/// Legal, public, ZERO-API-KEY open full-length streaming catalog backed by
/// Audius (`https://api.audius.co/v1`).
///
/// Unlike 30-second preview APIs, Audius returns **complete full-length MP3
/// streams** (`audio/mpeg`) that support **true Android screen-lock &
/// notification-shade background playback**.
class AudiusMusicService {
  AudiusMusicService({http.Client? client})
      : _client = client ?? http.Client();

  static const String _baseUrl = 'https://api.audius.co/v1';
  static const String _appName = 'SongSS';

  final http.Client _client;

  /// Fetches current global trending full-length tracks (optional [genre] & [time]).
  Future<List<Track>> fetchTrending({
    int limit = 25,
    String? genre,
    String time = 'week',
  }) async {
    final params = <String, String>{
      'app_name': _appName,
      'limit': '$limit',
      'time': time,
      if (genre != null && genre.isNotEmpty) 'genre': genre,
    };
    final uri = Uri.parse('$_baseUrl/tracks/trending').replace(
      queryParameters: params,
    );
    final res = await _client.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw Exception('Audius trending returned HTTP ${res.statusCode}.');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return parseTracksResponse(json, fallbackLanguage: 'English');
  }

  /// Searches Audius live for full-length tracks across any language, artist, or keyword.
  Future<List<Track>> searchTracks({
    required String query,
    String fallbackLanguage = 'Hindi',
    int limit = 25,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return fetchTrending(limit: limit);

    final uri = Uri.parse('$_baseUrl/tracks/search').replace(
      queryParameters: {
        'query': trimmed,
        'app_name': _appName,
        'limit': '$limit',
      },
    );
    final res = await _client.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw Exception('Audius search returned HTTP ${res.statusCode}.');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return parseTracksResponse(json, fallbackLanguage: fallbackLanguage);
  }

  /// Pulls a diverse showcase of live full-length tracks (Trending + Hindi +
  /// Punjabi + Haryanvi + Bhojpuri) in parallel so Song.ss opens fast & rich!
  Future<List<Track>> fetchRegionalShowcase() async {
    final calls = <Future<List<Track>>>[
      fetchTrending(limit: 25, time: 'week').catchError((_) => <Track>[]),
      searchTracks(query: 'hindi', fallbackLanguage: 'Hindi', limit: 15)
          .catchError((_) => <Track>[]),
      searchTracks(query: 'punjabi', fallbackLanguage: 'Punjabi', limit: 12)
          .catchError((_) => <Track>[]),
      searchTracks(query: 'haryanvi', fallbackLanguage: 'Haryanvi', limit: 10)
          .catchError((_) => <Track>[]),
      searchTracks(query: 'bhojpuri', fallbackLanguage: 'Bhojpuri', limit: 10)
          .catchError((_) => <Track>[]),
    ];
    return _mergeBatches(await Future.wait(calls));
  }

  /// **Global Full-Length MP3 Sync**: pulls **150–220+ unique full-length MP3
  /// tracks** across worldwide trending charts, major genres, and global languages
  /// (all legal, zero API key, **Android screen-lock playback ready**).
  Future<List<Track>> fetchGlobalCatalog() async {
    final calls = <Future<List<Track>>>[
      fetchTrending(limit: 40, time: 'week').catchError((_) => <Track>[]),
      fetchTrending(limit: 35, time: 'month').catchError((_) => <Track>[]),
      fetchTrending(limit: 20, genre: 'Pop').catchError((_) => <Track>[]),
      fetchTrending(limit: 20, genre: 'Hip-Hop/Rap')
          .catchError((_) => <Track>[]),
      fetchTrending(limit: 20, genre: 'Electronic')
          .catchError((_) => <Track>[]),
      fetchTrending(limit: 15, genre: 'R&B/Soul')
          .catchError((_) => <Track>[]),
      fetchTrending(limit: 15, genre: 'Latin').catchError((_) => <Track>[]),
      searchTracks(query: 'hindi bollywood', fallbackLanguage: 'Hindi', limit: 20)
          .catchError((_) => <Track>[]),
      searchTracks(query: 'punjabi', fallbackLanguage: 'Punjabi', limit: 15)
          .catchError((_) => <Track>[]),
      searchTracks(query: 'haryanvi', fallbackLanguage: 'Haryanvi', limit: 12)
          .catchError((_) => <Track>[]),
      searchTracks(query: 'bhojpuri', fallbackLanguage: 'Bhojpuri', limit: 12)
          .catchError((_) => <Track>[]),
      searchTracks(query: 'tamil', fallbackLanguage: 'Tamil', limit: 10)
          .catchError((_) => <Track>[]),
      searchTracks(query: 'telugu', fallbackLanguage: 'Telugu', limit: 10)
          .catchError((_) => <Track>[]),
      searchTracks(query: 'lofi chill', fallbackLanguage: 'English', limit: 12)
          .catchError((_) => <Track>[]),
      searchTracks(query: 'kpop', fallbackLanguage: 'Korean', limit: 10)
          .catchError((_) => <Track>[]),
      searchTracks(query: 'bhajan devotional', fallbackLanguage: 'Hindi', limit: 10)
          .catchError((_) => <Track>[]),
    ];
    return _mergeBatches(await Future.wait(calls));
  }

  static List<Track> _mergeBatches(List<List<Track>> batches) {
    final seen = <String>{};
    final out = <Track>[];
    for (final batch in batches) {
      for (final track in batch) {
        if (seen.add(track.id)) {
          out.add(track);
        }
      }
    }
    return out;
  }

  /// Parses an official Audius v1 JSON payload into playable full-length [Track]s.
  static List<Track> parseTracksResponse(
    Map<String, dynamic> json, {
    required String fallbackLanguage,
  }) {
    final data = (json['data'] as List<dynamic>?) ?? const [];
    final tracks = <Track>[];

    for (var i = 0; i < data.length; i++) {
      final raw = data[i];
      if (raw is! Map<String, dynamic>) continue;
      final id = raw['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      if (raw['is_streamable'] == false) continue;

      final duration = (raw['duration'] as num?)?.toInt() ?? 0;
      // Skip very short snippets so the catalog stays genuinely full-length!
      if (duration < 45) continue;

      final rawTitle = (raw['title']?.toString() ?? '').trim();
      if (rawTitle.isEmpty) continue;
      final title = _cleanTitle(rawTitle);
      if (title.isEmpty) continue;

      final user = raw['user'] as Map<String, dynamic>?;
      final artist = (user?['name']?.toString() ?? 'Independent Artist').trim();
      final genre = (raw['genre']?.toString() ?? 'Open Audio').trim();
      final mood = (raw['mood']?.toString() ?? 'Live').trim();
      final releaseDate = raw['release_date']?.toString();
      final year = releaseDate != null
          ? (DateTime.tryParse(releaseDate)?.year ?? DateTime.now().year)
          : DateTime.now().year;
      final playCount = (raw['play_count'] as num?)?.toInt() ?? 0;

      final artworkMap = raw['artwork'] as Map<String, dynamic>?;
      final artworkUrl = (artworkMap?['480x480'] ??
              artworkMap?['1000x1000'] ??
              artworkMap?['150x150'])
          ?.toString();

      final lang = _detectLanguage('$title $artist $genre', fallbackLanguage);
      final streamUrl = '$_baseUrl/tracks/$id/stream?app_name=$_appName';

      tracks.add(
        Track(
          id: 'au_$id',
          title: title,
          artist: artist,
          album: 'Audius Open Stream',
          language: lang,
          genre: genre.isEmpty ? 'Open Audio' : genre,
          mood: mood.isEmpty ? 'Full Audio' : mood,
          durationSeconds: duration,
          year: year,
          coverAsset: _fallbackCover(lang),
          accentColor: _accentForLanguage(lang),
          bpm: 100,
          playsLabel: _formatPlays(playCount),
          trendRank: 30 + i,
          qualityLabel: 'Full MP3 · Lock-Screen',
          sizeMb: 0,
          explicit: false,
          thumbnailUrl: artworkUrl,
          streamUrl: streamUrl,
          source: 'audius',
          channelTitle: artist,
          lyrics: [
            LyricLine(
              timestampSeconds: 0,
              text: 'Full-length open MP3 stream via Audius',
              translation: '$artist · $genre ($year)',
            ),
            const LyricLine(
              timestampSeconds: 20,
              text: 'Supports screen-off background playback',
              translation: 'Lock-screen & notification controls enabled',
            ),
          ],
        ),
      );
    }

    return tracks;
  }

  static String _detectLanguage(String text, String fallback) {
    final lower = text.toLowerCase();
    if (lower.contains('haryanvi') || lower.contains('ragni')) return 'Haryanvi';
    if (lower.contains('bhojpuri') || lower.contains('chhath')) return 'Bhojpuri';
    if (lower.contains('punjabi') || lower.contains('bhangra')) return 'Punjabi';
    if (lower.contains('bollywood') || lower.contains('hindi') || lower.contains('desi')) {
      return 'Hindi';
    }
    return fallback;
  }

  static String _fallbackCover(String lang) {
    switch (lang) {
      case 'Haryanvi':
      case 'Punjabi':
        return 'assets/images/punjabi.jpg';
      case 'Bhojpuri':
        return 'assets/images/fusion.jpg';
      case 'Hindi':
        return 'assets/images/monsoon.jpg';
      default:
        return 'assets/images/electronic.jpg';
    }
  }

  static Color _accentForLanguage(String lang) {
    switch (lang) {
      case 'Haryanvi':
        return const Color(0xFFEA580C);
      case 'Bhojpuri':
        return const Color(0xFFD97706);
      case 'Punjabi':
        return const Color(0xFF0F766E);
      case 'Hindi':
        return const Color(0xFF1DB954);
      default:
        return const Color(0xFF2563EB);
    }
  }

  static String _formatPlays(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return count > 0 ? '$count' : 'Full Song';
  }

  static String _cleanTitle(String raw) {
    var s = raw;
    try {
      if (s.contains('%')) s = Uri.decodeComponent(s);
    } catch (_) {}
    s = s.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  void dispose() {
    _client.close();
  }
}
