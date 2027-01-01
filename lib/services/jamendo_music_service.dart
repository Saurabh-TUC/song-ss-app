import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';

/// Official **Jamendo** v3.0 API integration for independent / royalty-free
/// **full-length MP3 streaming** (free non-commercial API, zero user login,
/// supports **Android screen-lock playback**!).
///
/// Register a free Client ID at `https://devportal.jamendo.com/` and paste it
/// in Song.ss → **Sources Hub** (stored permanently on device).
class JamendoMusicService {
  JamendoMusicService({http.Client? client, this.clientId = ''})
      : _client = client ?? http.Client();

  static const String _baseUrl = 'https://api.jamendo.com/v3.0/tracks/';

  final http.Client _client;
  String clientId;

  bool get hasClientId => clientId.trim().isNotEmpty;

  Future<List<Track>> searchTracks({
    required String query,
    String fallbackLanguage = 'English',
    int limit = 20,
  }) async {
    if (!hasClientId) {
      throw StateError(
        'Add your free Jamendo Client ID (devportal.jamendo.com) in Sources.',
      );
    }

    final params = <String, String>{
      'client_id': clientId.trim(),
      'format': 'json',
      'limit': '$limit',
      'audioformat': 'mp32',
      'include': 'musicinfo',
      if (query.trim().isNotEmpty) 'search': query.trim(),
      if (query.trim().isEmpty) 'order': 'popularity_month',
    };

    final uri = Uri.parse(_baseUrl).replace(queryParameters: params);
    final res = await _client.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw Exception('Jamendo returned HTTP ${res.statusCode}.');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final headers = data['headers'] as Map<String, dynamic>?;
    if (headers != null && headers['status'] == 'failed') {
      throw Exception(
        headers['error_message']?.toString() ?? 'Jamendo request failed.',
      );
    }
    return parseTracksResponse(data, fallbackLanguage: fallbackLanguage);
  }

  static List<Track> parseTracksResponse(
    Map<String, dynamic> json, {
    required String fallbackLanguage,
  }) {
    final results = (json['results'] as List<dynamic>?) ?? const [];
    final tracks = <Track>[];

    for (var i = 0; i < results.length; i++) {
      final raw = results[i];
      if (raw is! Map<String, dynamic>) continue;
      final id = raw['id']?.toString() ?? '';
      final audioUrl = raw['audio']?.toString() ?? '';
      final title = (raw['name']?.toString() ?? '').trim();
      if (id.isEmpty || audioUrl.isEmpty || title.isEmpty) continue;

      final artist = (raw['artist_name']?.toString() ?? 'Jamendo Artist').trim();
      final album = (raw['album_name']?.toString() ?? 'Jamendo Free Music').trim();
      final duration = (raw['duration'] as num?)?.toInt() ?? 180;
      if (duration < 30) continue;

      final releaseDate = raw['releasedate']?.toString();
      final year = releaseDate != null
          ? (DateTime.tryParse(releaseDate)?.year ?? DateTime.now().year)
          : DateTime.now().year;
      final artwork = (raw['album_image'] ?? raw['image'])?.toString();

      final musicInfo = raw['musicinfo'] as Map<String, dynamic>?;
      final tags = musicInfo?['tags'] as Map<String, dynamic>?;
      final genres = (tags?['genres'] as List<dynamic>?) ?? const [];
      final genre = genres.isNotEmpty ? genres.first.toString() : 'Indie';

      tracks.add(
        Track(
          id: 'jm_$id',
          title: title,
          artist: artist,
          album: album,
          language: fallbackLanguage,
          genre: genre,
          mood: 'Full MP3',
          durationSeconds: duration,
          year: year,
          coverAsset: 'assets/images/lofi.jpg',
          accentColor: const Color(0xFF8B5CF6),
          bpm: 100,
          playsLabel: 'Jamendo',
          trendRank: 45 + i,
          qualityLabel: 'Full MP3 · Jamendo',
          sizeMb: 0,
          explicit: false,
          thumbnailUrl: artwork,
          streamUrl: audioUrl,
          source: 'jamendo',
          channelTitle: artist,
          lyrics: [
            LyricLine(
              timestampSeconds: 0,
              text: 'Full-length royalty-free MP3 via Jamendo',
              translation: '$artist · $album ($year)',
            ),
            const LyricLine(
              timestampSeconds: 20,
              text: 'Supports Android screen-lock playback',
              translation: 'Official Jamendo API v3.0',
            ),
          ],
        ),
      );
    }

    return tracks;
  }

  void dispose() {
    _client.close();
  }
}
