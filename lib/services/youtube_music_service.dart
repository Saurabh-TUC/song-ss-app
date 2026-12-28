import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';

/// Official YouTube Data API v3 integration for Song.ss.
///
/// Uses only documented public YouTube Data API v3 endpoints
/// (`https://www.googleapis.com/youtube/v3/search`) filtered to
/// Music (`videoCategoryId=10`). Never scrapes private endpoints or
/// downloads copyrighted audio streams.
///
/// Provide an API key at build time with:
///   `flutter run --dart-define=YOUTUBE_API_KEY=YOUR_KEY`
/// or enter it inside Song.ss → Profile → YouTube & YouTube Music Sync.
class YouTubeMusicService {
  YouTubeMusicService({
    http.Client? client,
    String? apiKey,
  })  : _client = client ?? http.Client(),
        apiKey = apiKey ?? const String.fromEnvironment('YOUTUBE_API_KEY');

  static const String _baseUrl = 'https://www.googleapis.com/youtube/v3/search';

  final http.Client _client;
  String apiKey;

  bool get hasApiKey => apiKey.trim().isNotEmpty;

  /// Builds a targeted query covering Hindi, Haryanvi, or Bhojpuri music
  /// across any decade from 1950 through 2026+.
  static String buildQuery({
    required String language,
    required String decade,
    String keyword = '',
  }) {
    final parts = <String>[];
    if (keyword.trim().isNotEmpty) parts.add(keyword.trim());
    if (language != 'All') {
      parts.add(language);
    } else {
      parts.add('Hindi Haryanvi Bhojpuri');
    }
    if (decade != 'All Eras') {
      parts.add('$decade songs');
    } else {
      parts.add('official song');
    }
    return parts.join(' ');
  }

  /// Returns ISO-8601 publishedAfter/publishedBefore bounds for newer YouTube uploads
  /// when searching modern decades (note: older 1950s–2000s classics were uploaded after 2006,
  /// so we rely on query terms for classic eras instead of publishedBefore).
  static (String?, String?) dateBoundsForDecade(String decade) {
    if (decade == '2020s') {
      return ('2020-01-01T00:00:00Z', null);
    }
    return (null, null);
  }

  /// Builds the official YouTube Music search URL for any language & decade bucket.
  static String youtubeMusicBrowseUrl({
    required String language,
    required String decade,
  }) {
    final q = Uri.encodeQueryComponent(
      buildQuery(language: language, decade: decade),
    );
    return 'https://music.youtube.com/search?q=$q';
  }

  /// Calls the official YouTube Data API v3 `search.list` endpoint to fetch
  /// up-to-date music videos matching [language], [decade], and optional [keyword].
  Future<YouTubeSyncResult> searchMusic({
    required String language,
    required String decade,
    String keyword = '',
    String order = 'date',
    int maxResults = 15,
    String? pageToken,
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw StateError(
        'Missing YouTube Data API v3 key. Add your key in Profile → YouTube Sync '
        'or pass --dart-define=YOUTUBE_API_KEY=YOUR_KEY.',
      );
    }

    final query = buildQuery(
      language: language,
      decade: decade,
      keyword: keyword,
    );
    final (publishedAfter, publishedBefore) = dateBoundsForDecade(decade);

    final params = <String, String>{
      'part': 'snippet',
      'type': 'video',
      'videoCategoryId': '10', // Music
      'q': query,
      'order': order,
      'maxResults': '$maxResults',
      'regionCode': 'IN',
      'relevanceLanguage': language == 'Hindi' ? 'hi' : 'en',
      'key': trimmedKey,
      if (publishedAfter != null && order == 'date')
        'publishedAfter': publishedAfter,
      if (publishedBefore != null && order == 'date')
        'publishedBefore': publishedBefore,
      if (pageToken != null && pageToken.isNotEmpty) 'pageToken': pageToken,
    };

    final uri = Uri.parse(_baseUrl).replace(queryParameters: params);
    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw Exception(
        'YouTube API error (${response.statusCode}): ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return parseSearchResponse(
      decoded,
      fallbackLanguage: language == 'All' ? 'Hindi' : language,
      fallbackDecade: decade,
      queryUsed: query,
    );
  }

  /// Parses an official YouTube Data API v3 `search.list` JSON payload into [Track] items.
  static YouTubeSyncResult parseSearchResponse(
    Map<String, dynamic> json, {
    required String fallbackLanguage,
    required String fallbackDecade,
    required String queryUsed,
  }) {
    final items = (json['items'] as List<dynamic>?) ?? const [];
    final tracks = <Track>[];

    for (var i = 0; i < items.length; i++) {
      final raw = items[i] as Map<String, dynamic>;
      final idObj = raw['id'] as Map<String, dynamic>?;
      final videoId = idObj?['videoId'] as String?;
      final snippet = raw['snippet'] as Map<String, dynamic>?;
      if (videoId == null || snippet == null) continue;

      final title = _unescapeHtml((snippet['title'] as String?) ?? 'Untitled');
      final channel =
          _unescapeHtml((snippet['channelTitle'] as String?) ?? 'YouTube Music');
      final publishedAt = snippet['publishedAt'] as String?;
      final parsedYear = publishedAt != null
          ? (DateTime.tryParse(publishedAt)?.year ?? _yearFromDecade(fallbackDecade))
          : _yearFromDecade(fallbackDecade);
      final thumbnails = snippet['thumbnails'] as Map<String, dynamic>?;
      final highThumb = (thumbnails?['high'] as Map<String, dynamic>?)?['url'] as String?;
      final medThumb = (thumbnails?['medium'] as Map<String, dynamic>?)?['url'] as String?;

      final detectedLang = _detectLanguage(title, channel, fallbackLanguage);
      final detectedYear = _extractYearFromTitle(title) ?? parsedYear;

      tracks.add(
        Track(
          id: 'yt_$videoId',
          title: title,
          artist: channel,
          album: 'YouTube Music · $detectedLang',
          language: detectedLang,
          genre: 'YouTube Sync',
          mood: 'Trending',
          durationSeconds: 210,
          year: detectedYear,
          coverAsset: _fallbackCoverForLanguage(detectedLang),
          accentColor: _accentForLanguage(detectedLang),
          bpm: 100,
          playsLabel: 'YouTube Live',
          trendRank: 50 + i,
          qualityLabel: 'YouTube HD',
          sizeMb: 0,
          explicit: false,
          youtubeVideoId: videoId,
          thumbnailUrl: highThumb ?? medThumb,
          source: 'youtube',
          channelTitle: channel,
          lyrics: [
            LyricLine(
              timestampSeconds: 0,
              text: 'Streamed via YouTube / YouTube Music',
              translation: 'Channel: $channel',
            ),
            LyricLine(
              timestampSeconds: 20,
              text: 'Tap "YouTube" or "YT Music" to play official stream',
              translation: 'Synced from YouTube Data API v3',
            ),
          ],
        ),
      );
    }

    return YouTubeSyncResult(
      tracks: tracks,
      nextPageToken: json['nextPageToken'] as String?,
      queryUsed: queryUsed,
      syncedAt: DateTime.now(),
    );
  }

  static String _unescapeHtml(String input) {
    return input
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
  }

  static int? _extractYearFromTitle(String title) {
    final match = RegExp(r'\b(19[5-9]\d|20[0-2]\d)\b').firstMatch(title);
    if (match == null) return null;
    return int.tryParse(match.group(1)!);
  }

  static int _yearFromDecade(String decade) {
    final match = RegExp(r'(19[5-9]0|20[0-2]0)').firstMatch(decade);
    return match != null ? int.parse(match.group(1)!) : DateTime.now().year;
  }

  static String _detectLanguage(
    String title,
    String channel,
    String fallback,
  ) {
    final combined = '$title $channel'.toLowerCase();
    if (combined.contains('haryanvi') || combined.contains('haryanavi')) {
      return 'Haryanvi';
    }
    if (combined.contains('bhojpuri') || combined.contains('bhijpuri')) {
      return 'Bhojpuri';
    }
    if (combined.contains('hindi') || combined.contains('bollywood')) {
      return 'Hindi';
    }
    if (combined.contains('punjabi')) return 'Punjabi';
    return fallback;
  }

  static String _fallbackCoverForLanguage(String lang) {
    return switch (lang) {
      'Haryanvi' => 'assets/images/punjabi.jpg',
      'Bhojpuri' => 'assets/images/retro.jpg',
      'Hindi' => 'assets/images/monsoon.jpg',
      _ => 'assets/images/electronic.jpg',
    };
  }

  static Color _accentForLanguage(String lang) {
    return switch (lang) {
      'Haryanvi' => const Color(0xFFEA580C),
      'Bhojpuri' => const Color(0xFFD97706),
      'Hindi' => const Color(0xFF0EA5A4),
      _ => const Color(0xFF10B981),
    };
  }

  void dispose() {
    _client.close();
  }
}
