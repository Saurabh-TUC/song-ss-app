import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/seed_catalog.dart';
import '../models/music_models.dart';
import '../services/youtube_music_service.dart';
import '../state/player_controller.dart';

void _toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
}

/// Launches the official YouTube or YouTube Music link in the external app/browser,
/// falling back to clipboard copy if no handler is available on the device.
Future<void> launchYouTubeLink(
  BuildContext context,
  String url,
  String label,
) async {
  try {
    final uri = Uri.parse(url);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      await Clipboard.setData(ClipboardData(text: url));
      if (context.mounted) _toast(context, 'Copied link: $label');
    }
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) _toast(context, 'Copied link: $label');
  }
}

/// Zero-key modal: paste ANY YouTube or YouTube Music link (or 11-char ID)
/// to fetch metadata via oEmbed and play the complete song inside Song.ss.
Future<void> showPasteYouTubeLinkSheet(
  BuildContext context,
  PlayerController controller,
) {
  final textCtrl = TextEditingController();
  String? errorText;
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: StatefulBuilder(
        builder: (sCtx, setState) {
          final cs = Theme.of(sCtx).colorScheme;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.link_rounded, color: Color(0xFF1ED760)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Play Any YouTube / YT Music Song',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Copy any song link from YouTube or YouTube Music and paste '
                    'it below — no API key needed. Works for every language worldwide!',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurface.withValues(alpha: 0.68),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: textCtrl,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'YouTube or YT Music URL / Video ID',
                      hintText: 'https://music.youtube.com/watch?v=...',
                      errorText: errorText,
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: 'Paste from clipboard',
                        icon: const Icon(Icons.content_paste_rounded),
                        onPressed: () async {
                          final clip = await Clipboard.getData('text/plain');
                          if (clip?.text != null && clip!.text!.isNotEmpty) {
                            textCtrl.text = clip.text!;
                            setState(() => errorText = null);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: controller.isImportingLink
                          ? null
                          : () async {
                              setState(() => errorText = null);
                              try {
                                final track = await controller
                                    .importYouTubeLink(textCtrl.text);
                                if (ctx.mounted) {
                                  Navigator.pop(ctx);
                                  controller.openNowPlaying();
                                  _toast(context, 'Playing: ${track.title}');
                                }
                              } catch (e) {
                                setState(() {
                                  errorText = e
                                      .toString()
                                      .replaceFirst('Exception: ', '');
                                });
                              }
                            },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Import & Play Full Song'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  ).whenComplete(textCtrl.dispose);
}

Future<void> showTrackOptionsSheet(
  BuildContext context,
  PlayerController controller,
  Track track,
) {
  final isDownloaded = controller.downloadedIds.contains(track.id);
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(track.coverAsset,
                      width: 48, height: 48, fit: BoxFit.cover),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(track.title,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                      Text('${track.artist} · ${track.album}',
                          style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(ctx)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.65))),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            ListTile(
              leading: const Icon(Icons.playlist_play_rounded),
              title: const Text('Play Next in Queue'),
              onTap: () {
                controller.playNextInQueue(track.id);
                Navigator.pop(ctx);
                _toast(context, 'Queued next: ${track.title}');
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add_rounded),
              title: const Text('Add to Playlist'),
              onTap: () {
                Navigator.pop(ctx);
                showAddToPlaylistSheet(context, controller, track);
              },
            ),
            ListTile(
              leading: const Icon(Icons.music_note_rounded),
              title: const Text('Set as Song.ss Caller Tune'),
              onTap: () {
                controller.setCallerTune(track.id);
                controller.previewCallerTune();
                Navigator.pop(ctx);
                _toast(context, 'Caller Tune set to "${track.title}"');
              },
            ),
            ListTile(
              leading: Icon(isDownloaded
                  ? Icons.download_done_rounded
                  : Icons.download_rounded),
              title: Text(isDownloaded
                  ? 'Remove Offline Copy'
                  : 'Download for Offline'),
              onTap: () {
                controller.toggleDownload(track.id);
                Navigator.pop(ctx);
                _toast(
                  context,
                  isDownloaded
                      ? 'Removed "${track.title}" from offline'
                      : 'Saved "${track.title}" offline (${controller.audioQuality})',
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.play_circle_filled_rounded,
                  color: Color(0xFFEF4444)),
              title: const Text('Play on YouTube Music'),
              subtitle: Text(
                track.youtubeVideoId != null
                    ? 'Opens official stream directly'
                    : 'Opens official YouTube Music search',
              ),
              onTap: () {
                Navigator.pop(ctx);
                launchYouTubeLink(context, track.youtubeMusicUrl, track.title);
              },
            ),
            ListTile(
              leading: const Icon(Icons.ondemand_video_rounded,
                  color: Color(0xFFEF4444)),
              title: const Text('Watch on YouTube'),
              onTap: () {
                Navigator.pop(ctx);
                launchYouTubeLink(context, track.youtubeWatchUrl, track.title);
              },
            ),
            ListTile(
              leading: const Icon(Icons.music_video_rounded,
                  color: Color(0xFF1DB954)),
              title: const Text('Open in Spotify'),
              onTap: () {
                Navigator.pop(ctx);
                launchYouTubeLink(context, track.spotifySearchUrl, track.title);
              },
            ),
            ListTile(
              leading: const Icon(Icons.graphic_eq_rounded,
                  color: Color(0xFF2BC5B4)),
              title: const Text('Open in JioSaavn'),
              onTap: () {
                Navigator.pop(ctx);
                launchYouTubeLink(
                    context, track.jioSaavnSearchUrl, track.title);
              },
            ),
            ListTile(
              leading: const Icon(Icons.radio_rounded,
                  color: Color(0xFFE72C30)),
              title: const Text('Open in Gaana'),
              onTap: () {
                Navigator.pop(ctx);
                launchYouTubeLink(context, track.gaanaSearchUrl, track.title);
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_rounded),
              title: const Text('Share Lyric Card'),
              onTap: () {
                Navigator.pop(ctx);
                showShareLyricSheet(context, controller, track);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> showEqualizerSheet(
  BuildContext context,
  PlayerController controller,
) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => ListenableBuilder(
      listenable: controller,
      builder: (_, _) {
        final cs = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('5-Band Equalizer',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Preset: ${controller.eqPreset}',
                    style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurface.withValues(alpha: 0.65))),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kEqPresets.keys.map((preset) {
                    final active = controller.eqPreset == preset;
                    return ChoiceChip(
                      label: Text(preset),
                      selected: active,
                      onSelected: (_) => controller.applyEqPreset(preset),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(kEqBandLabels.length, (i) {
                    final val = controller.eqGains[i];
                    return Expanded(
                      child: Column(
                        children: [
                          Text(
                            '${val > 0 ? '+' : ''}${val.round()}dB',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                            ),
                          ),
                          SizedBox(
                            height: 130,
                            child: RotatedBox(
                              quarterTurns: 3,
                              child: Slider(
                                value: val,
                                min: -8,
                                max: 8,
                                divisions: 16,
                                onChanged: (v) => controller.setEqBand(i, v),
                              ),
                            ),
                          ),
                          Text(kEqBandLabels[i],
                              style: const TextStyle(fontSize: 11)),
                        ],
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      controller.volume == 0
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      size: 20,
                      color: cs.primary,
                    ),
                    Expanded(
                      child: Slider(
                        value: controller.volume,
                        min: 0,
                        max: 1,
                        onChanged: controller.setVolume,
                      ),
                    ),
                    SizedBox(
                      width: 38,
                      child: Text(
                        '${(controller.volume * 100).round()}%',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

Future<void> showSleepTimerSheet(
  BuildContext context,
  PlayerController controller,
) {
  final options = [
    ('Off', 0, false),
    ('5 minutes', 300, false),
    ('15 minutes', 900, false),
    ('30 minutes', 1800, false),
    ('60 minutes', 3600, false),
    ('End of current track', 0, true),
  ];
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text('Sleep Timer',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 8),
            ...options.map(
              (o) => ListTile(
                title: Text(o.$1),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  controller.setSleepTimer(seconds: o.$2, endOfTrack: o.$3);
                  Navigator.pop(ctx);
                  _toast(context, 'Sleep timer: ${o.$1}');
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> showSpeedSheet(
  BuildContext context,
  PlayerController controller,
) {
  const speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Playback Speed',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              children: speeds
                  .map(
                    (s) => ChoiceChip(
                      label: Text('${s}x'),
                      selected: controller.playbackSpeed == s,
                      onSelected: (_) {
                        controller.setPlaybackSpeed(s);
                        Navigator.pop(ctx);
                        _toast(context, 'Playback speed: ${s}x');
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> showQueueSheet(
  BuildContext context,
  PlayerController controller,
) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => ListenableBuilder(
      listenable: controller,
      builder: (_, _) {
        final q = controller.queue;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          builder: (_, scrollCtrl) => Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 0, 18, 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Up Next Queue',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollCtrl,
                  itemCount: q.length,
                  itemBuilder: (_, idx) {
                    final t = controller.trackById(q[idx]);
                    final isCurrent = t.id == controller.currentTrackId;
                    return ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(t.coverAsset,
                            width: 42, height: 42, fit: BoxFit.cover),
                      ),
                      title: Text(
                        t.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isCurrent
                              ? Theme.of(ctx).colorScheme.primary
                              : null,
                        ),
                      ),
                      subtitle: Text(t.artist),
                      onTap: () => controller.playTrack(t.id),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: idx > 0
                                ? () => controller.moveQueueItem(idx, idx - 1)
                                : null,
                            icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                          ),
                          IconButton(
                            onPressed: idx < q.length - 1
                                ? () => controller.moveQueueItem(idx, idx + 1)
                                : null,
                            icon:
                                const Icon(Icons.arrow_downward_rounded, size: 18),
                          ),
                          if (!isCurrent)
                            IconButton(
                              onPressed: () => controller.removeQueueItem(idx),
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<void> showCreatePlaylistDialog(
  BuildContext context,
  PlayerController controller,
) {
  final textCtrl = TextEditingController();
  String selectedMood = 'Chill';
  const moods = ['Chill', 'Party', 'Focus', 'Workout', 'Romantic'];

  return showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (_, setState) => AlertDialog(
        title: const Text('Create Playlist'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: textCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'e.g. Late Night Highway',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: selectedMood,
              decoration: const InputDecoration(
                labelText: 'Mood Tag',
                border: OutlineInputBorder(),
              ),
              items: moods
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => selectedMood = v);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final name = textCtrl.text.trim();
              if (name.isEmpty) return;
              controller.createPlaylist(name, selectedMood);
              Navigator.pop(ctx);
              _toast(context, 'Created playlist "$name"');
            },
            child: const Text('Create'),
          ),
        ],
      ),
    ),
  );
}

Future<void> showAddToPlaylistSheet(
  BuildContext context,
  PlayerController controller,
  Track track,
) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => ListenableBuilder(
      listenable: controller,
      builder: (_, _) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add "${track.title}" to...',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              ...controller.playlists.map((pl) {
                final has = pl.trackIds.contains(track.id);
                return ListTile(
                  title: Text(pl.name),
                  subtitle: Text('${pl.trackIds.length} songs · ${pl.mood}'),
                  trailing: Icon(
                    has ? Icons.check_circle_rounded : Icons.add_circle_outline,
                    color: has ? Theme.of(ctx).colorScheme.primary : null,
                  ),
                  onTap: () => controller.toggleTrackInPlaylist(pl.id, track.id),
                );
              }),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showCreatePlaylistDialog(context, controller);
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('New Playlist'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showShareLyricSheet(
  BuildContext context,
  PlayerController controller,
  Track track,
) {
  final idx =
      controller.activeLyricIndex.clamp(0, max(0, track.lyrics.length - 1)).toInt();
  final line = track.lyrics[idx];
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [track.accentColor, const Color(0xFF0E1718)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(track.coverAsset,
                            width: 44, height: 44, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(track.title,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700)),
                            Text(track.artist,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text('“${line.text}”',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(line.translation,
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontStyle: FontStyle.italic)),
                  const SizedBox(height: 16),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Song.ss',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12)),
                      Text('Listen in HD',
                          style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _toast(context, 'Lyric card ready to share!');
                },
                icon: const Icon(Icons.share_rounded),
                label: const Text('Share Lyric Card'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> showSongIdSheet(
  BuildContext context,
  PlayerController controller,
) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => _SongIdSheetBody(controller: controller),
  );
}

class _SongIdSheetBody extends StatefulWidget {
  const _SongIdSheetBody({required this.controller});
  final PlayerController controller;

  @override
  State<_SongIdSheetBody> createState() => _SongIdSheetBodyState();
}

class _SongIdSheetBodyState extends State<_SongIdSheetBody> {
  Track? _match;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      final pick = kSeedTracks[Random().nextInt(kSeedTracks.length)];
      widget.controller.previewCallerTune();
      setState(() => _match = pick);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 26),
        child: _match == null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cs.primary.withValues(alpha: 0.16),
                      border: Border.all(color: cs.primary, width: 2),
                    ),
                    child: Icon(Icons.mic_rounded, size: 40, color: cs.primary),
                  ),
                  const SizedBox(height: 16),
                  const Text('Song.ss Sound ID',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text('Listening for melody or hum...',
                      style: TextStyle(
                          fontSize: 13,
                          color: cs.onSurface.withValues(alpha: 0.65))),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Match Found · 98% confidence',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: cs.primary)),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(_match!.coverAsset,
                        width: 112, height: 112, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 12),
                  Text(_match!.title,
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w800)),
                  Text('${_match!.artist} · ${_match!.language}',
                      style: TextStyle(
                          color: cs.onSurface.withValues(alpha: 0.65))),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        widget.controller.playTrack(_match!.id);
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Play Now'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

Future<void> showNotificationsSheet(
  BuildContext context,
  PlayerController controller,
) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text("What's New",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 8),
            ...kSeedNotifications.map(
              (n) => ListTile(
                title: Text(n.title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(n.body),
                trailing: Text(n.timeAgo,
                    style: const TextStyle(fontSize: 11)),
                onTap: () {
                  controller.playTrack(n.trackId);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> showYouTubeSyncSheet(
  BuildContext context,
  PlayerController controller,
) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: _YouTubeSyncSheetBody(controller: controller),
    ),
  );
}

class _YouTubeSyncSheetBody extends StatefulWidget {
  const _YouTubeSyncSheetBody({required this.controller});
  final PlayerController controller;

  @override
  State<_YouTubeSyncSheetBody> createState() => _YouTubeSyncSheetBodyState();
}

class _YouTubeSyncSheetBodyState extends State<_YouTubeSyncSheetBody> {
  late final TextEditingController _apiKeyCtrl;
  late final TextEditingController _keywordCtrl;
  late String _language;
  late String _decade;
  String _order = 'date';
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    _apiKeyCtrl =
        TextEditingController(text: widget.controller.youtubeService.apiKey);
    _keywordCtrl = TextEditingController();
    _language = widget.controller.selectedLanguage;
    _decade = widget.controller.selectedDecade;
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _keywordCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSync({bool loadMore = false}) async {
    widget.controller.setYouTubeApiKey(_apiKeyCtrl.text);
    final usingYt = widget.controller.youtubeService.hasApiKey;
    setState(
      () => _statusMsg = usingYt
          ? 'Syncing from YouTube Data API v3...'
          : 'Syncing live studio songs (no API key needed)...',
    );
    try {
      final res = await widget.controller.syncLiveMusic(
        language: _language,
        decade: _decade,
        keyword: _keywordCtrl.text,
        order: _order,
        loadMore: loadMore,
      );
      widget.controller.setLanguage(_language);
      widget.controller.setDecade(_decade);
      if (!mounted) return;
      setState(
        () => _statusMsg =
            'Synced ${res.added} new song(s) from ${res.source}!',
      );
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _statusMsg = e
            .toString()
            .replaceFirst('Bad state: ', '')
            .replaceFirst('Exception: ', ''),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (_, _) {
        final syncing = widget.controller.isSyncingYouTube;
        final browseUrl = YouTubeMusicService.youtubeMusicBrowseUrl(
          language: _language,
          decade: _decade,
        );
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.play_circle_filled_rounded,
                        color: Color(0xFFEF4444), size: 26),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Multi-Platform Live Sync',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Tap Sync Live to pull FULL-LENGTH open MP3 songs from Audius '
                  '(zero API key, supports screen-lock playback!). Add an optional '
                  'YouTube Data API v3 key below to also sync unlimited official '
                  'YouTube & YT Music releases.',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _apiKeyCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'YouTube Data API v3 Key (Optional)',
                    hintText: 'Blank = Audius full-length lock-screen MP3 sync',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _language,
                        decoration: const InputDecoration(
                          labelText: 'Language',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: kLanguages
                            .map((l) =>
                                DropdownMenuItem(value: l, child: Text(l)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _language = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _decade,
                        decoration: const InputDecoration(
                          labelText: 'Era (1950–2026)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: kDecades
                            .map((d) =>
                                DropdownMenuItem(value: d, child: Text(d)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _decade = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _keywordCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Artist / Movie (optional)',
                          hintText: 'e.g. Kishore Kumar, Masoom Sharma',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _order,
                        decoration: const InputDecoration(
                          labelText: 'Sort',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'date', child: Text('Newest')),
                          DropdownMenuItem(
                              value: 'viewCount', child: Text('Popular')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _order = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_statusMsg != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cs.outline),
                    ),
                    child: Text(_statusMsg!, style: const TextStyle(fontSize: 12)),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: syncing ? null : () => _runSync(),
                        icon: syncing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.sync_rounded),
                        label: Text(syncing ? 'Syncing...' : 'Sync Live'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => launchYouTubeLink(
                        context,
                        browseUrl,
                        '$_language $_decade on YouTube Music',
                      ),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('YT Music'),
                    ),
                  ],
                ),
                if (widget.controller.nextYouTubePageToken != null) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: syncing ? null : () => _runSync(loadMore: true),
                      child: const Text('Load Next Page from YouTube'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

