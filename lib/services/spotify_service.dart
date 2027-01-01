import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';

/// Official **Spotify Web API / SDK** integration for mainstream commercial music.
///
/// Important license note (as shown in the reference table):
/// - Searching Spotify's catalog uses a free Spotify Developer app (`Client ID`
///   + `Access Token` / OAuth login).
/// - Full-length commercial playback via the **Spotify SDK / App** requires the
///   user to sign in with a **Spotify Premium** account.
class SpotifyService {
  SpotifyService({
    http.Client? client,
    this.clientId = '',
    this.accessToken = '',
  }) : _client = client ?? http.Client();

  static const String _apiBase = 'https://api.spotify.com/v1';
  static const String redirectUri = 'songss://callback';

  final http.Client _client;
  String clientId;
  String accessToken;

  bool get hasClientId => clientId.trim().isNotEmpty;
  bool get hasAccessToken => accessToken.trim().isNotEmpty;
  bool get isConnected => hasAccessToken;

  /// Builds the official Spotify OAuth authorization URL for user sign-in.
  String buildAuthorizeUrl() {
    final id = clientId.trim();
    return Uri.https('accounts.spotify.com', '/authorize', {
      'client_id': id,
      'response_type': 'token',
      'redirect_uri': redirectUri,
      'scope': 'user-read-private streaming user-library-read',
    }).toString();
  }

  /// Searches Spotify's mainstream commercial catalog using the user's token.
  Future<List<Track>> searchTracks({
    required String query,
    int limit = 20,
  }) async {
    if (!hasAccessToken) {
      throw StateError(
        'Connect your Spotify Access Token in Sources Hub to search Spotify live.',
      );
    }
    final q = query.trim();
    if (q.isEmpty) return [];

    final uri = Uri.parse('$_apiBase/search').replace(
      queryParameters: {
        'q': q,
        'type': 'track',
        'limit': '$limit',
        'market': 'IN',
      },
    );
    final res = await _client.get(
      uri,
      headers: {'Authorization': 'Bearer ${accessToken.trim()}'},
    ).timeout(const Duration(seconds: 12));

    if (res.statusCode == 401) {
      throw Exception('Spotify token expired. Refresh token in Sources Hub.');
    }
    if (res.statusCode != 200) {
      throw Exception('Spotify API returned HTTP ${res.statusCode}.');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return parseSearchResponse(data);
  }

  static List<Track> parseSearchResponse(Map<String, dynamic> json) {
    final tracksBlock = json['tracks'] as Map<String, dynamic>?;
    final items = (tracksBlock?['items'] as List<dynamic>?) ?? const [];
    final out = <Track>[];

    for (var i = 0; i < items.length; i++) {
      final raw = items[i];
      if (raw is! Map<String, dynamic>) continue;
      final id = raw['id']?.toString() ?? '';
      final title = (raw['name']?.toString() ?? '').trim();
      if (id.isEmpty || title.isEmpty) continue;

      final artists = (raw['artists'] as List<dynamic>?) ?? const [];
      final artistNames = artists
          .whereType<Map<String, dynamic>>()
          .map((a) => a['name']?.toString() ?? '')
          .where((s) => s.isNotEmpty)
          .join(', ');
      final artist = artistNames.isEmpty ? 'Spotify Artist' : artistNames;

      final albumMap = raw['album'] as Map<String, dynamic>?;
      final album = (albumMap?['name']?.toString() ?? 'Spotify').trim();
      final images = (albumMap?['images'] as List<dynamic>?) ?? const [];
      String? artwork;
      if (images.isNotEmpty && images.first is Map<String, dynamic>) {
        artwork = (images.first as Map<String, dynamic>)['url']?.toString();
      }
      final releaseDate = albumMap?['release_date']?.toString();
      final year = releaseDate != null && releaseDate.length >= 4
          ? (int.tryParse(releaseDate.substring(0, 4)) ?? DateTime.now().year)
          : DateTime.now().year;

      final durationMs = (raw['duration_ms'] as num?)?.toInt() ?? 180000;
      final previewUrl = raw['preview_url']?.toString();
      final extUrls = raw['external_urls'] as Map<String, dynamic>?;
      final spotifyWebUrl =
          extUrls?['spotify']?.toString() ?? 'https://open.spotify.com/track/$id';

      out.add(
        Track(
          id: 'sp_$id',
          title: title,
          artist: artist,
          album: album,
          language: 'All',
          genre: 'Spotify',
          mood: 'Commercial',
          durationSeconds: (durationMs / 1000).round().clamp(30, 900),
          year: year,
          coverAsset: 'assets/images/electronic.jpg',
          accentColor: const Color(0xFF1DB954),
          bpm: 100,
          playsLabel: 'Spotify',
          trendRank: 20 + i,
          qualityLabel: 'Spotify Premium',
          sizeMb: 0,
          explicit: raw['explicit'] == true,
          thumbnailUrl: artwork,
          previewUrl:
              (previewUrl != null && previewUrl.isNotEmpty) ? previewUrl : null,
          externalUrl: spotifyWebUrl,
          source: 'spotify',
          channelTitle: artist,
          lyrics: [
            LyricLine(
              timestampSeconds: 0,
              text: 'Synced via Spotify Web API',
              translation: '$artist · $album ($year)',
            ),
            const LyricLine(
              timestampSeconds: 18,
              text: 'Full playback uses your Spotify Premium app/SDK',
              translation: 'Tap Open in Spotify to play the complete song',
            ),
          ],
        ),
      );
    }

    return out;
  }

  void dispose() {
    _client.close();
  }
}
