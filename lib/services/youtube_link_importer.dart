import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';

/// Zero-API-key importer for ANY song on YouTube or YouTube Music.
/// Paste a `youtube.com/watch?v=...`, `music.youtube.com/watch?v=...`,
/// `youtu.be/...`, `youtube.com/shorts/...`, or raw 11-char video ID to add
/// and play the complete official track right inside Song.ss!
class YouTubeLinkImporter {
  YouTubeLinkImporter({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static final RegExp _rawIdRe = RegExp(r'^[A-Za-z0-9_-]{11}$');
  static final RegExp _urlIdRe = RegExp(
    r'(?:youtu\.be\/|youtube\.com\/(?:watch\?v=|embed\/|shorts\/|live\/)|music\.youtube\.com\/watch\?v=)([A-Za-z0-9_-]{11})',
  );

  /// Extracts a valid 11-character YouTube video ID from any URL format or raw ID.
  static String? extractVideoId(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (_rawIdRe.hasMatch(trimmed)) return trimmed;
    final match = _urlIdRe.firstMatch(trimmed);
    if (match != null) return match.group(1);
    final uri = Uri.tryParse(trimmed);
    final vParam = uri?.queryParameters['v'];
    if (vParam != null && _rawIdRe.hasMatch(vParam)) return vParam;
    return null;
  }

  /// Fetches real title, artist/channel, and HQ cover via YouTube's official
  /// public `oEmbed` endpoint (zero API key needed).
  Future<Track> importFromUrl(String input) async {
    final videoId = extractVideoId(input);
    if (videoId == null) {
      throw Exception(
        'Paste a valid YouTube or YouTube Music link (or 11-char video ID).',
      );
    }

    String title = 'YouTube Track ($videoId)';
    String author = 'YouTube Music';
    String? thumb = 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg';

    try {
      final oembed = Uri.parse('https://www.youtube.com/oembed').replace(
        queryParameters: {
          'url': 'https://www.youtube.com/watch?v=$videoId',
          'format': 'json',
        },
      );
      final res = await _client.get(oembed).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final t = data['title']?.toString().trim();
        final a = data['author_name']?.toString().trim();
        final img = data['thumbnail_url']?.toString().trim();
        if (t != null && t.isNotEmpty) title = t;
        if (a != null && a.isNotEmpty) author = a;
        if (img != null && img.isNotEmpty) thumb = img;
      }
    } catch (_) {
      // Keep clean default metadata if oEmbed times out.
    }

    return buildTrack(
      videoId: videoId,
      title: title,
      artist: author,
      thumbnailUrl: thumb,
    );
  }

  static Track buildTrack({
    required String videoId,
    required String title,
    required String artist,
    String? thumbnailUrl,
  }) {
    return Track(
      id: 'yt_$videoId',
      title: title,
      artist: artist,
      album: 'YouTube Music Import',
      language: 'All',
      genre: 'YouTube',
      mood: 'Full Song',
      durationSeconds: 240,
      year: DateTime.now().year,
      coverAsset: 'assets/images/electronic.jpg',
      accentColor: const Color(0xFF1ED760),
      bpm: 100,
      playsLabel: 'YT Import',
      trendRank: 1,
      qualityLabel: 'Full Official',
      sizeMb: 0,
      explicit: false,
      youtubeVideoId: videoId,
      thumbnailUrl:
          thumbnailUrl ?? 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg',
      source: 'youtube',
      channelTitle: artist,
      lyrics: [
        LyricLine(
          timestampSeconds: 0,
          text: 'Imported directly from YouTube / YT Music',
          translation: '$artist · Video ID: $videoId',
        ),
        const LyricLine(
          timestampSeconds: 20,
          text: 'Playing full official track inside Song.ss',
          translation: 'Saved to your session library',
        ),
      ],
    );
  }

  void dispose() {
    _client.close();
  }
}
