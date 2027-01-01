import 'package:material_ui/material_ui.dart';

class LyricLine {
  const LyricLine({
    required this.timestampSeconds,
    required this.text,
    required this.translation,
  });

  final int timestampSeconds;
  final String text;
  final String translation;
}

class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.language,
    required this.genre,
    required this.mood,
    required this.durationSeconds,
    required this.year,
    required this.coverAsset,
    required this.accentColor,
    required this.bpm,
    required this.playsLabel,
    required this.trendRank,
    required this.qualityLabel,
    required this.sizeMb,
    required this.explicit,
    required this.lyrics,
    this.youtubeVideoId,
    this.thumbnailUrl,
    this.previewUrl,
    this.streamUrl,
    this.externalUrl,
    this.source = 'curated',
    this.channelTitle,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final String language;
  final String genre;
  final String mood;
  final int durationSeconds;
  final int year;
  final String coverAsset;
  final Color accentColor;
  final int bpm;
  final String playsLabel;
  final int trendRank;
  final String qualityLabel;
  final double sizeMb;
  final bool explicit;
  final List<LyricLine> lyrics;

  /// Optional official YouTube video ID for embed/watch playback.
  final String? youtubeVideoId;

  /// Optional remote thumbnail URL returned by Audius, Jamendo, Spotify, YouTube, or iTunes.
  final String? thumbnailUrl;

  /// Optional official studio preview audio URL (.m4a/.aac, 30s excerpt).
  final String? previewUrl;

  /// Optional direct full-length HTTPS audio stream URL (Audius, Jamendo, Internet Archive).
  /// Supports true Android screen-lock & notification background playback!
  final String? streamUrl;

  /// Optional direct external track URL (e.g. `https://open.spotify.com/track/...`).
  final String? externalUrl;

  /// `'curated'`, `'audius'`, `'jamendo'`, `'archive'`, `'spotify'`, `'youtube'`, `'deezer'`, or `'itunes'`.
  final String source;

  /// Optional channel/label name for live-synced songs.
  final String? channelTitle;

  bool get isFromYouTube => source == 'youtube';
  bool get isFromAudius => source == 'audius';
  bool get isFromJamendo => source == 'jamendo';
  bool get isFromSpotify => source == 'spotify';
  bool get isFromArchive => source == 'archive';
  bool get isFromDeezer => source == 'deezer';
  bool get isFromItunes => source == 'itunes';
  bool get hasRealStream =>
      isDirectFullStream || (previewUrl != null && previewUrl!.isNotEmpty);
  bool get isDirectFullStream => streamUrl != null && streamUrl!.isNotEmpty;
  bool get isFullLength =>
      isDirectFullStream ||
      (youtubeVideoId != null && youtubeVideoId!.isNotEmpty);

  /// True when track plays via native foreground audio service with screen locked.
  bool get supportsLockScreen => isDirectFullStream;

  /// Short uppercase source badge label for UI rows.
  String get sourceBadgeLabel {
    if (isFromAudius) return 'AUDIUS';
    if (isFromJamendo) return 'JAMENDO';
    if (isFromArchive) return 'ARCHIVE';
    if (isFromSpotify) return 'SPOTIFY';
    if (isFromDeezer) return 'DEEZER · 30S';
    if (isFromItunes) return 'ITUNES · 30S';
    if (isFromYouTube || youtubeVideoId != null) return 'YT';
    return '30S';
  }

  /// Best available YouTube thumbnail URL when video ID is verified.
  String? get youtubeThumbnailUrl {
    if (youtubeVideoId == null || youtubeVideoId!.isEmpty) return null;
    return 'https://i.ytimg.com/vi/$youtubeVideoId/hqdefault.jpg';
  }

  /// Groups any release year from 1950 to 2026+ into its decade bucket (`1950s`..`2020s`).
  String get decade {
    if (year < 1960) return '1950s';
    if (year < 1970) return '1960s';
    if (year < 1980) return '1970s';
    if (year < 1990) return '1980s';
    if (year < 2000) return '1990s';
    if (year < 2010) return '2000s';
    if (year < 2020) return '2010s';
    return '2020s';
  }

  /// Cross-platform official URLs (Spotify, JioSaavn, Gaana, YouTube, YT Music).
  String get spotifySearchUrl {
    if (isFromSpotify && externalUrl != null && externalUrl!.isNotEmpty) {
      return externalUrl!;
    }
    return 'https://open.spotify.com/search/${Uri.encodeComponent('$title $artist')}';
  }

  String get jioSaavnSearchUrl =>
      'https://www.jiosaavn.com/search/song/${Uri.encodeComponent('$title $artist')}';

  String get gaanaSearchUrl =>
      'https://gaana.com/search/${Uri.encodeComponent('$title $artist')}';

  /// Official YouTube URL (direct watch URL when video ID is known, else targeted search).
  String get youtubeWatchUrl {
    if (youtubeVideoId != null && youtubeVideoId!.isNotEmpty) {
      return 'https://www.youtube.com/watch?v=$youtubeVideoId';
    }
    final q = Uri.encodeQueryComponent('$title $artist $language song');
    return 'https://www.youtube.com/results?search_query=$q';
  }

  /// Official YouTube Music URL (direct watch URL when video ID is known, else targeted search).
  String get youtubeMusicUrl {
    if (youtubeVideoId != null && youtubeVideoId!.isNotEmpty) {
      return 'https://music.youtube.com/watch?v=$youtubeVideoId';
    }
    final q = Uri.encodeQueryComponent('$title $artist $language');
    return 'https://music.youtube.com/search?q=$q';
  }

  /// Official privacy-enhanced YouTube embed URL for in-app playback when video ID exists.
  String? get youtubeEmbedUrl {
    if (youtubeVideoId == null || youtubeVideoId!.isEmpty) return null;
    return 'https://www.youtube-nocookie.com/embed/$youtubeVideoId?autoplay=1&rel=0';
  }

  /// Bundled real audio preview path (relative to `assets/`) matched to language, era, and genre.
  String get audioAssetPath {
    final g = genre.toLowerCase();
    if (g.contains('lo-fi') || g.contains('lofi') || id == 'hi_2013') {
      return 'audio/hindi_lofi.wav';
    }
    if (g.contains('electronic') || g.contains('workout')) {
      return 'audio/electronic_club.wav';
    }
    if (language == 'Haryanvi') {
      return year < 2005 ? 'audio/haryanvi_folk.wav' : 'audio/haryanvi_dj.wav';
    }
    if (language == 'Bhojpuri') {
      return (year < 2002 || g.contains('chhath') || g.contains('folk'))
          ? 'audio/bhojpuri_folk.wav'
          : 'audio/bhojpuri_pop.wav';
    }
    if (language == 'Punjabi') {
      return 'audio/punjabi_highway.wav';
    }
    if (language == 'Hindi') {
      if (year < 1970) return 'audio/hindi_golden.wav';
      if (year < 1990) return 'audio/hindi_retro.wav';
      return 'audio/hindi_romantic.wav';
    }
    return 'audio/electronic_club.wav';
  }
}

class Artist {
  const Artist({
    required this.id,
    required this.name,
    required this.coverAsset,
    required this.followers,
    required this.language,
    required this.genre,
  });

  final String id;
  final String name;
  final String coverAsset;
  final String followers;
  final String language;
  final String genre;
}

class UserPlaylist {
  UserPlaylist({
    required this.id,
    required this.name,
    required this.description,
    required this.mood,
    required this.trackIds,
  });

  final String id;
  final String name;
  final String description;
  final String mood;
  final List<String> trackIds;
}

class RadioStation {
  const RadioStation({
    required this.id,
    required this.name,
    required this.tagline,
    required this.coverAsset,
    required this.listeners,
    required this.featuredTrackId,
  });

  final String id;
  final String name;
  final String tagline;
  final String coverAsset;
  final String listeners;
  final String featuredTrackId;
}

class PodcastEpisode {
  const PodcastEpisode({
    required this.id,
    required this.title,
    required this.durationLabel,
    required this.progressPercent,
    required this.linkedTrackId,
    required this.description,
  });

  final String id;
  final String title;
  final String durationLabel;
  final double progressPercent;
  final String linkedTrackId;
  final String description;
}

class PodcastShow {
  const PodcastShow({
    required this.id,
    required this.title,
    required this.host,
    required this.coverAsset,
    required this.category,
    required this.followers,
    required this.episodes,
  });

  final String id;
  final String title;
  final String host;
  final String coverAsset;
  final String category;
  final String followers;
  final List<PodcastEpisode> episodes;
}

class MoodCategory {
  const MoodCategory({
    required this.label,
    required this.color,
    required this.coverAsset,
  });

  final String label;
  final Color color;
  final String coverAsset;
}

class AppNotification {
  const AppNotification({
    required this.title,
    required this.body,
    required this.timeAgo,
    required this.trackId,
  });

  final String title;
  final String body;
  final String timeAgo;
  final String trackId;
}

class YouTubeSyncResult {
  const YouTubeSyncResult({
    required this.tracks,
    this.nextPageToken,
    required this.queryUsed,
    required this.syncedAt,
  });

  final List<Track> tracks;
  final String? nextPageToken;
  final String queryUsed;
  final DateTime syncedAt;
}

enum PlaybackRepeatMode { off, all, one }

enum NowPlayingTab { cover, visualizer, lyrics }

enum LibraryFilter { playlists, liked, downloads, artists }

enum LikedSortMode { recent, title, duration }
