import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';
import '../state/player_controller.dart';
import '../widgets/shared_modals.dart';
import '../widgets/youtube_full_player.dart';

class NowPlayingSheet extends StatelessWidget {
  const NowPlayingSheet({super.key, required this.controller});

  final PlayerController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (_, _) {
        final cs = Theme.of(context).colorScheme;
        final track = controller.currentTrack;
        final isLiked = controller.likedIds.contains(track.id);
        final isDownloaded = controller.downloadedIds.contains(track.id);
        final isCallerTune = controller.callerTuneTrackId == track.id;

        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            gradient: RadialGradient(
              center: const Alignment(0, -0.65),
              radius: 1.0,
              colors: [
                track.accentColor.withValues(alpha: 0.30),
                Theme.of(context).scaffoldBackgroundColor,
              ],
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              child: controller.carMode
                  ? _CarModeView(controller: controller, track: track)
                  : Column(
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: cs.onSurface.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.keyboard_arrow_down_rounded,
                                  size: 30),
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    controller.isRadioMode
                                        ? 'LIVE RADIO'
                                        : track.album,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color:
                                          cs.onSurface.withValues(alpha: 0.65),
                                    ),
                                  ),
                                  Text(
                                    track.youtubeVideoId != null
                                        ? 'Full Official Song'
                                        : controller.audioQuality,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: cs.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                              ),
                              onPressed: () => controller.setCarMode(true),
                              child: const Text('Car'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        SegmentedButton<NowPlayingTab>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: NowPlayingTab.cover,
                              label: Text('Cover'),
                            ),
                            ButtonSegment(
                              value: NowPlayingTab.visualizer,
                              label: Text('Spectrum'),
                            ),
                            ButtonSegment(
                              value: NowPlayingTab.lyrics,
                              label: Text('Lyrics'),
                            ),
                          ],
                          selected: {controller.nowPlayingTab},
                          onSelectionChanged: (sel) =>
                              controller.setNowPlayingTab(sel.first),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: IndexedStack(
                            index: controller.nowPlayingTab.index,
                            children: [
                              track.youtubeVideoId != null
                                  ? Center(
                                      child: AspectRatio(
                                        aspectRatio: 16 / 9,
                                        child: YouTubeFullPlayerView(
                                          videoId: track.youtubeVideoId!,
                                          controller: controller,
                                        ),
                                      ),
                                    )
                                  : Center(
                                      child: AspectRatio(
                                        aspectRatio: 1,
                                        child: Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(28),
                                            child: controller
                                                        .artworkForTrack(track) !=
                                                    null
                                                ? Image.network(
                                                    controller
                                                        .artworkForTrack(track)!,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (_, _, _) =>
                                                        Image.asset(
                                                      track.coverAsset,
                                                      fit: BoxFit.cover,
                                                    ),
                                                  )
                                                : Image.asset(
                                                    track.coverAsset,
                                                    fit: BoxFit.cover,
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                              _SpectrumView(
                                  controller: controller, track: track),
                              _LyricsView(controller: controller, track: track),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    controller.isRadioMode &&
                                            controller.activeStation != null
                                        ? controller.activeStation!.name
                                        : track.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    '${track.artist} · ${track.language} · ${track.year}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color:
                                          cs.onSurface.withValues(alpha: 0.7),
                                    ),
                                  ),
                                  Text(
                                    track.youtubeVideoId != null
                                        ? 'Playing complete official song via YouTube'
                                        : controller.isLoadingAudio
                                            ? 'Loading real song audio...'
                                            : controller.isPlayingRealStream
                                                ? 'Studio preview (30s) · Tap YT for full song'
                                                : 'Offline preview · Tap YT for full song',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: cs.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton.filledTonal(
                              onPressed: () => controller.toggleLike(track.id),
                              icon: Icon(
                                isLiked
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: isLiked ? cs.primary : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _ActionPill(
                              icon: Icons.music_note_rounded,
                              label: isCallerTune ? 'Tune On' : 'Tune',
                              highlighted: isCallerTune,
                              onTap: () {
                                controller.setCallerTune(track.id);
                                controller.previewCallerTune();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'Caller Tune set to "${track.title}"'),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 6),
                            _ActionPill(
                              icon: isDownloaded
                                  ? Icons.download_done_rounded
                                  : Icons.download_rounded,
                              label: isDownloaded ? 'Saved' : 'Save',
                              highlighted: isDownloaded,
                              onTap: () => controller.toggleDownload(track.id),
                            ),
                            const SizedBox(width: 6),
                            _ActionPill(
                              icon: Icons.playlist_add_rounded,
                              label: 'List',
                              onTap: () => showAddToPlaylistSheet(
                                  context, controller, track),
                            ),
                            const SizedBox(width: 6),
                            _ActionPill(
                              icon: Icons.play_circle_outline_rounded,
                              label: 'YT',
                              highlighted: track.youtubeVideoId != null,
                              onTap: () => launchYouTubeLink(
                                context,
                                track.youtubeMusicUrl,
                                track.title,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _ActionPill(
                              icon: Icons.share_rounded,
                              label: 'Share',
                              onTap: () => showShareLyricSheet(
                                  context, controller, track),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Builder(
                          builder: (_) {
                            final totalDuration =
                                controller.effectiveDurationSeconds > 0
                                    ? controller.effectiveDurationSeconds
                                    : 1.0;
                            return Column(
                              children: [
                                Slider(
                                  value: controller.currentPositionSeconds
                                      .clamp(0.0, totalDuration),
                                  max: totalDuration,
                                  onChanged: controller.seekTo,
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        PlayerController.formatDuration(
                                            controller.currentPositionSeconds),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: cs.onSurface
                                              .withValues(alpha: 0.65),
                                        ),
                                      ),
                                      Text(
                                        PlayerController.formatDuration(
                                            totalDuration),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: cs.onSurface
                                              .withValues(alpha: 0.65),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              onPressed: controller.toggleShuffle,
                              icon: Icon(
                                Icons.shuffle_rounded,
                                color: controller.shuffle
                                    ? cs.primary
                                    : cs.onSurface.withValues(alpha: 0.65),
                              ),
                            ),
                            IconButton(
                              onPressed: controller.previousTrack,
                              icon: const Icon(Icons.skip_previous_rounded,
                                  size: 36),
                            ),
                            IconButton.filled(
                              style: IconButton.styleFrom(
                                minimumSize: const Size(66, 66),
                                backgroundColor: cs.primary,
                                foregroundColor: cs.onPrimary,
                              ),
                              onPressed: controller.togglePlayPause,
                              icon: Icon(
                                controller.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 36,
                              ),
                            ),
                            IconButton(
                              onPressed: controller.nextTrack,
                              icon:
                                  const Icon(Icons.skip_next_rounded, size: 36),
                            ),
                            IconButton(
                              onPressed: controller.cyclePlaybackRepeatMode,
                              icon: Icon(
                                controller.repeatMode == PlaybackRepeatMode.one
                                    ? Icons.repeat_one_rounded
                                    : Icons.repeat_rounded,
                                color: controller.repeatMode != PlaybackRepeatMode.off
                                    ? cs.primary
                                    : cs.onSurface.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    minimumSize: Size.zero,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 6),
                                  ),
                                  onPressed: () =>
                                      showSpeedSheet(context, controller),
                                  child: Text('${controller.playbackSpeed}x'),
                                ),
                                const SizedBox(width: 6),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    minimumSize: Size.zero,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 6),
                                  ),
                                  onPressed: () =>
                                      showEqualizerSheet(context, controller),
                                  icon:
                                      const Icon(Icons.tune_rounded, size: 17),
                                  label: const Text('EQ'),
                                ),
                                const SizedBox(width: 6),
                                TextButton(
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    minimumSize: Size.zero,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 6),
                                  ),
                                  onPressed: () =>
                                      showSleepTimerSheet(context, controller),
                                  child: const Text('Sleep'),
                                ),
                                const SizedBox(width: 6),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    minimumSize: Size.zero,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 6),
                                  ),
                                  onPressed: () =>
                                      showQueueSheet(context, controller),
                                  icon: const Icon(Icons.queue_music_rounded,
                                      size: 17),
                                  label:
                                      Text('Q (${controller.queue.length})'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: highlighted
                ? cs.primary.withValues(alpha: 0.16)
                : cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: highlighted ? cs.primary.withValues(alpha: 0.5) : cs.outline,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 19, color: highlighted ? cs.primary : cs.onSurface),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: highlighted ? cs.primary : cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LyricsView extends StatelessWidget {
  const _LyricsView({required this.controller, required this.track});
  final PlayerController controller;
  final Track track;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final activeIdx = controller.activeLyricIndex;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Synced Lyrics · tap to seek',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface.withValues(alpha: 0.65),
                  ),
                ),
                TextButton(
                  onPressed: controller.toggleLyricsTranslation,
                  child: Text(controller.showLyricsTranslation
                      ? 'Hide Eng'
                      : 'Show Eng'),
                ),
              ],
            ),
            const Divider(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: track.lyrics.length,
                itemBuilder: (_, idx) {
                  final line = track.lyrics[idx];
                  final isCurrent = idx == activeIdx;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () =>
                        controller.seekTo(line.timestampSeconds.toDouble()),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? cs.primary.withValues(alpha: 0.14)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            line.text,
                            style: TextStyle(
                              fontSize: isCurrent ? 16 : 14.5,
                              fontWeight:
                                  isCurrent ? FontWeight.w800 : FontWeight.w500,
                              color: isCurrent
                                  ? cs.primary
                                  : cs.onSurface.withValues(alpha: 0.78),
                            ),
                          ),
                          if (controller.showLyricsTranslation)
                            Text(
                              line.translation,
                              style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurface.withValues(alpha: 0.55),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpectrumView extends StatelessWidget {
  const _SpectrumView({required this.controller, required this.track});
  final PlayerController controller;
  final Track track;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final phase = controller.currentPositionSeconds * 2.5;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 34),
              child: SizedBox(
                height: 150,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: List.generate(24, (i) {
                    final amp = controller.isPlaying
                        ? (0.25 + 0.7 * (0.5 + 0.5 * sin(phase + i * 0.55)))
                        : 0.18 + 0.08 * sin(i * 0.6);
                    return Container(
                      width: 6,
                      height: 140 * amp,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: i.isEven
                            ? cs.primary
                            : cs.onSurface.withValues(alpha: 0.35),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '${track.bpm} BPM · ${controller.eqPreset} EQ · ${controller.audioQuality}',
            style: TextStyle(
              fontSize: 12,
              color: cs.onSurface.withValues(alpha: 0.65),
            ),
          ),
        ],
      ),
    );
  }
}

class _CarModeView extends StatelessWidget {
  const _CarModeView({required this.controller, required this.track});
  final PlayerController controller;
  final Track track;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Chip(
                label: Text('DRIVE MODE',
                    style: TextStyle(
                        color: cs.primary, fontWeight: FontWeight.w800)),
              ),
              OutlinedButton(
                onPressed: () => controller.setCarMode(false),
                child: const Text('Exit'),
              ),
            ],
          ),
        ),
        Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Image.asset(track.coverAsset,
                  width: 190, height: 190, fit: BoxFit.cover),
            ),
            const SizedBox(height: 18),
            Text(track.title,
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            Text(track.artist,
                style: TextStyle(
                    fontSize: 16, color: cs.onSurface.withValues(alpha: 0.7))),
          ],
        ),
        Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton.filledTonal(
                  style: IconButton.styleFrom(minimumSize: const Size(64, 64)),
                  onPressed: controller.previousTrack,
                  icon: const Icon(Icons.skip_previous_rounded, size: 36),
                ),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    minimumSize: const Size(92, 92),
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                  ),
                  onPressed: controller.togglePlayPause,
                  icon: Icon(
                    controller.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 48,
                  ),
                ),
                IconButton.filledTonal(
                  style: IconButton.styleFrom(minimumSize: const Size(64, 64)),
                  onPressed: controller.nextTrack,
                  icon: const Icon(Icons.skip_next_rounded, size: 36),
                ),
              ],
            ),
            const SizedBox(height: 18),
            FilledButton.tonalIcon(
              onPressed: () => showSongIdSheet(context, controller),
              icon: const Icon(Icons.mic_rounded),
              label: const Text('Voice Song ID'),
            ),
          ],
        ),
      ],
    );
  }
}
