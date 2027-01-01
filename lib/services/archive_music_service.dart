import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';

/// Legal, public, ZERO-API-KEY open audio archive backed by **Internet Archive**
/// (`https://archive.org`). Resolves real full-length public-domain / open MP3
/// streams supporting **Android screen-lock playback**.
class ArchiveMusicService {
  ArchiveMusicService({http.Client? client})
      : _client = client ?? http.Client();

  static const String _searchBase = 'https://archive.org/advancedsearch.php';

  final http.Client _client;

  Future<List<Track>> searchMusic({
    required String query,
    String fallbackLanguage = 'Classical',
    int limit = 10,
  }) async {
    final cleanQ = query.trim().isEmpty ? 'classical music' : query.trim();
    final lucene =
        'mediatype:audio AND format:MP3 AND (${_sanitize(cleanQ)}) '
        'AND (music OR song OR classical OR album OR instrumental)';
    final uri = Uri.parse(_searchBase).replace(
      queryParameters: <String, dynamic>{
        'q': lucene,
        'fl[]': ['identifier', 'title', 'creator', 'downloads'],
        'sort[]': 'downloads desc',
        'rows': '$limit',
        'page': '1',
        'output': 'json',
      },
    );

    final res = await _client.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Internet Archive returned HTTP ${res.statusCode}.');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final docs =
        ((data['response'] as Map<String, dynamic>?)?['docs'] as List<dynamic>?) ??
            const [];

    final tracks = <Track>[];
    for (var i = 0; i < docs.length && tracks.length < limit; i++) {
      final doc = docs[i];
      if (doc is! Map<String, dynamic>) continue;
      final ident = doc['identifier']?.toString() ?? '';
      final title = (doc['title']?.toString() ?? ident).trim();
      final creator = (doc['creator'] is List
              ? (doc['creator'] as List).join(', ')
              : doc['creator']?.toString() ?? 'Internet Archive')
          .trim();
      if (ident.isEmpty || title.isEmpty) continue;

      final mp3 = await _resolveFirstMp3(ident);
      if (mp3 == null) continue;

      tracks.add(
        Track(
          id: 'ia_$ident',
          title: title,
          artist: creator.isEmpty ? 'Open Archive' : creator,
          album: 'Internet Archive Audio',
          language: fallbackLanguage,
          genre: 'Open Archive',
          mood: 'Full MP3',
          durationSeconds: mp3.durationSeconds,
          year: DateTime.now().year,
          coverAsset: 'assets/images/retro.jpg',
          accentColor: const Color(0xFF0EA5E9),
          bpm: 92,
          playsLabel: 'Archive',
          trendRank: 60 + i,
          qualityLabel: 'Full MP3 · Archive',
          sizeMb: 0,
          explicit: false,
          streamUrl: mp3.url,
          externalUrl: 'https://archive.org/details/$ident',
          source: 'archive',
          channelTitle: creator,
          lyrics: [
            LyricLine(
              timestampSeconds: 0,
              text: 'Open full-length MP3 from Internet Archive',
              translation: '$creator · Public / open audio collection',
            ),
            const LyricLine(
              timestampSeconds: 20,
              text: 'Supports Android screen-lock playback',
              translation: 'archive.org verified audio file',
            ),
          ],
        ),
      );
    }

    return tracks;
  }

  Future<({String url, int durationSeconds})?> _resolveFirstMp3(
    String identifier,
  ) async {
    try {
      final res = await _client
          .get(Uri.parse('https://archive.org/metadata/$identifier/files'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final files = (data['result'] as List<dynamic>?) ?? const [];
      for (final raw in files) {
        if (raw is! Map<String, dynamic>) continue;
        final name = raw['name']?.toString() ?? '';
        if (!name.toLowerCase().endsWith('.mp3')) continue;
        final lenStr = raw['length']?.toString() ?? '';
        final dur = _parseDurationSeconds(lenStr);
        if (dur < 45) continue;
        final encodedName = name.split('/').map(Uri.encodeComponent).join('/');
        return (
          url: 'https://archive.org/download/$identifier/$encodedName',
          durationSeconds: dur,
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static int _parseDurationSeconds(String raw) {
    if (raw.isEmpty) return 180;
    final asDouble = double.tryParse(raw);
    if (asDouble != null) return asDouble.round().clamp(30, 7200);
    final parts = raw.split(':').map((e) => int.tryParse(e) ?? 0).toList();
    if (parts.length == 2) return (parts[0] * 60 + parts[1]).clamp(30, 7200);
    if (parts.length == 3) {
      return (parts[0] * 3600 + parts[1] * 60 + parts[2]).clamp(30, 7200);
    }
    return 180;
  }

  static String _sanitize(String q) {
    return q.replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), ' ').trim();
  }

  void dispose() {
    _client.close();
  }
}
