import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';
import '../state/player_controller.dart';
import '../widgets/shared_modals.dart';
import '../widgets/track_artwork.dart';

/// Full-screen Spotify-style Now Playing overlay.
/// The persistent `YouTubeFullPlayerView` is rendered by `MainShell` directly
/// into the reserved 16:9 stage so minimizing NEVER stops audio playback!
class NowPlayingOverlay extends StatelessWidget {
  const NowPlayingOverlay({
    super.key,
    required this.controller,
    required this.videoStageHeight,
  });

  final PlayerController controller;
  final double videoStageHeight;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final track = controller.currentTrack;
    final isLiked = controller.likedIds.contains(track.id);
    final isDownloaded = controller.downloadedIds.contains(track.id);
    final isCallerTune = controller.callerTuneTrackId == track.id;
    final totalDuration = controller.effectiveDurationSeconds > 0
        ? controller.effectiveDurationSeconds
        : 1.0;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.55, 1.0],
          colors: [
            Color.alphaBlend(
              track.accentColor.withValues(alpha: 0.72),
              const Color(0xFF141414),
            ),
            const Color(0xFF121212),
            const Color(0xFF0A0A0A),
          ],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
          child: controller.carMode
              ? _CarModeView(controller: controller, track: track)
              : Column(
                  children: [
                    // Top Bar
                    SizedBox(
                      height: 48,
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: controller.minimizeNowPlaying,
                            tooltip: 'Minimize (keeps playing)',
                            icon: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  controller.isRadioMode
                                      ? 'PLAYING FROM LIVE RADIO'
                                      : 'PLAYING FROM ALBUM',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.1,
                                    color: Colors.white70,
                                  ),
                                ),
                                Text(
                                  controller.isRadioMode &&
                                          controller.activeStation != null
                                      ? controller.activeStation!.name
                                      : track.album,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => showTrackOptionsSheet(
                              context,
                              controller,
                              track,
                            ),
                            icon: const Icon(
                              Icons.more_horiz_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Segmented view switcher (Player / Lyrics / Spectrum)
                    SizedBox(
                      height: 36,
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _ModePill(
                              label: 'Player',
                              active: controller.nowPlayingTab ==
                                  NowPlayingTab.cover,
                              onTap: () => controller
                                  .setNowPlayingTab(NowPlayingTab.cover),
                            ),
                            const SizedBox(width: 8),
                            _ModePill(
                              label: 'Lyrics',
                              active: controller.nowPlayingTab ==
                                  NowPlayingTab.lyrics,
                              onTap: () => controller
                                  .setNowPlayingTab(NowPlayingTab.lyrics),
                            ),
                            const SizedBox(width: 8),
                            _ModePill(
                              label: 'Spectrum',
                              active: controller.nowPlayingTab ==
                                  NowPlayingTab.visualizer,
                              onTap: () => controller
                                  .setNowPlayingTab(NowPlayingTab.visualizer),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Main Stage (reserves exact slot for MainShell's persistent YouTubeFullPlayerView)
                    Expanded(
                      child: switch (controller.nowPlayingTab) {
                        NowPlayingTab.cover => Center(
                            child: (!track.isDirectFullStream &&
                                    track.isFullLength)
                                ? SizedBox(height: videoStageHeight)
                                : AspectRatio(
                                    aspectRatio: 1,
                                    child: Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: TrackArtwork(
                                        track: track,
                                        controller: controller,
                                        borderRadius: 16,
                                      ),
                                    ),
                                  ),
                          ),
                        NowPlayingTab.lyrics =>
                          _LyricsView(controller: controller, track: track),
                        NowPlayingTab.visualizer =>
                          _SpectrumView(controller: controller, track: track),
                      },
                    ),
                    const SizedBox(height: 12),

                    // Track Info + Heart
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
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${track.artist} · ${track.language} · ${track.year}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: Colors.white70,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    track.supportsLockScreen
                                        ? Icons.lock_open_rounded
                                        : (track.isFullLength
                                            ? Icons.verified_rounded
                                            : Icons.info_outline_rounded),
                                    size: 13,
                                    color: track.isFullLength
                                        ? cs.primary
                                        : Colors.amber,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      track.supportsLockScreen
                                          ? 'Full MP3 · Keeps playing on Screen Lock'
                                          : (track.isFullLength
                                              ? 'Full Official Song · Uninterrupted in-app'
                                              : '30s Discovery Preview · Tap YT for full'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: track.isFullLength
                                            ? cs.primary
                                            : Colors.amber,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => controller.toggleLike(track.id),
                          icon: Icon(
                            isLiked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 28,
                            color: isLiked ? cs.primary : Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Spotify-style Thin Seekbar
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3.5,
                        activeTrackColor: Colors.white,
                        inactiveTrackColor: Colors.white24,
                        thumbColor: Colors.white,
                        thumbShape:
                            const RoundSliderThumbShape(enabledThumbRadius: 6),
                        overlayShape:
                            const RoundSliderOverlayShape(overlayRadius: 14),
                      ),
                      child: Slider(
                        value: controller.currentPositionSeconds
                            .clamp(0.0, totalDuration),
                        max: totalDuration,
                        onChanged: controller.seekTo,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            PlayerController.formatDuration(
                              controller.currentPositionSeconds,
                            ),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            PlayerController.formatDuration(totalDuration),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Transport Controls
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: controller.toggleShuffle,
                          icon: Icon(
                            Icons.shuffle_rounded,
                            color: controller.shuffle
                                ? cs.primary
                                : Colors.white70,
                            size: 24,
                          ),
                        ),
                        IconButton(
                          onPressed: controller.previousTrack,
                          icon: const Icon(
                            Icons.skip_previous_rounded,
                            size: 38,
                            color: Colors.white,
                          ),
                        ),
                        Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: controller.togglePlayPause,
                            child: SizedBox(
                              width: 66,
                              height: 66,
                              child: Icon(
                                controller.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 38,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: controller.nextTrack,
                          icon: const Icon(
                            Icons.skip_next_rounded,
                            size: 38,
                            color: Colors.white,
                          ),
                        ),
                        IconButton(
                          onPressed: controller.cyclePlaybackRepeatMode,
                          icon: Icon(
                            controller.repeatMode == PlaybackRepeatMode.one
                                ? Icons.repeat_one_rounded
                                : Icons.repeat_rounded,
                            color: controller.repeatMode !=
                                    PlaybackRepeatMode.off
                                ? cs.primary
                                : Colors.white70,
                            size: 24,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Bottom Action Strip (clean, responsive on 360px)
                    SizedBox(
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _FooterAction(
                              icon: Icons.directions_car_rounded,
                              label: 'Car',
                              onTap: () => controller.setCarMode(true),
                            ),
                            _FooterAction(
                              icon: Icons.music_note_rounded,
                              label: isCallerTune ? 'Tune On' : 'Tune',
                              active: isCallerTune,
                              onTap: () {
                                controller.setCallerTune(track.id);
                                controller.previewCallerTune();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Caller Tune set to "${track.title}"',
                                    ),
                                  ),
                                );
                              },
                            ),
                            _FooterAction(
                              icon: isDownloaded
                                  ? Icons.download_done_rounded
                                  : Icons.download_rounded,
                              label: isDownloaded ? 'Saved' : 'Save',
                              active: isDownloaded,
                              onTap: () => controller.toggleDownload(track.id),
                            ),
                            _FooterAction(
                              icon: Icons.speed_rounded,
                              label: '${controller.playbackSpeed}x',
                              onTap: () =>
                                  showSpeedSheet(context, controller),
                            ),
                            _FooterAction(
                              icon: Icons.tune_rounded,
                              label: 'EQ',
                              onTap: () =>
                                  showEqualizerSheet(context, controller),
                            ),
                            _FooterAction(
                              icon: Icons.bedtime_outlined,
                              label: 'Sleep',
                              active: controller.sleepTimerSeconds > 0 ||
                                  controller.sleepEndOfTrack,
                              onTap: () =>
                                  showSleepTimerSheet(context, controller),
                            ),
                            _FooterAction(
                              icon: Icons.open_in_new_rounded,
                              label: 'YT',
                              active: track.isFullLength,
                              onTap: () => launchYouTubeLink(
                                context,
                                track.youtubeMusicUrl,
                                track.title,
                              ),
                            ),
                            _FooterAction(
                              icon: Icons.queue_music_rounded,
                              label: 'Q (${controller.queue.length})',
                              onTap: () => showQueueSheet(context, controller),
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
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.white12,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active ? Colors.black : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _FooterAction extends StatelessWidget {
  const _FooterAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? const Color(0xFF1DB954) : Colors.white70;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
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
    final activeIdx = controller.activeLyricIndex;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          track.accentColor.withValues(alpha: 0.45),
          const Color(0xFF141414),
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Lyrics & Credits',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              TextButton(
                onPressed: controller.toggleLyricsTranslation,
                child: Text(
                  controller.showLyricsTranslation ? 'Hide notes' : 'Show notes',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ],
          ),
          Expanded(
            child: ListView.builder(
              itemCount: track.lyrics.length,
              itemBuilder: (_, idx) {
                final line = track.lyrics[idx];
                final isCurrent = idx == activeIdx;
                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () =>
                      controller.seekTo(line.timestampSeconds.toDouble()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          line.text,
                          style: TextStyle(
                            fontSize: isCurrent ? 20 : 17,
                            fontWeight: FontWeight.w800,
                            color: isCurrent ? Colors.white : Colors.white54,
                          ),
                        ),
                        if (controller.showLyricsTranslation) ...[
                          const SizedBox(height: 3),
                          Text(
                            line.translation,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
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
    final phase = controller.currentPositionSeconds * 2.6;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(20),
            ),
            child: SizedBox(
              height: 130,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: List.generate(24, (i) {
                  final amp = controller.isPlaying
                      ? (0.24 + 0.72 * (0.5 + 0.5 * sin(phase + i * 0.55)))
                      : 0.16 + 0.08 * sin(i * 0.6);
                  return Container(
                    width: 6,
                    height: 124 * amp,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: i.isEven ? cs.primary : Colors.white54,
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '${track.bpm} BPM · ${controller.eqPreset} EQ · ${controller.audioQuality}',
            style: const TextStyle(fontSize: 12, color: Colors.white70),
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
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF1DB954).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'DRIVE MODE',
                  style: TextStyle(
                    color: Color(0xFF1DB954),
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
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
            TrackArtwork(
              track: track,
              controller: controller,
              width: 190,
              height: 190,
              borderRadius: 20,
            ),
            const SizedBox(height: 18),
            Text(
              track.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            Text(
              track.artist,
              style: const TextStyle(fontSize: 16, color: Colors.white70),
            ),
          ],
        ),
        Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  onPressed: controller.previousTrack,
                  icon: const Icon(
                    Icons.skip_previous_rounded,
                    size: 44,
                    color: Colors.white,
                  ),
                ),
                Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: controller.togglePlayPause,
                    child: SizedBox(
                      width: 88,
                      height: 88,
                      child: Icon(
                        controller.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 52,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: controller.nextTrack,
                  icon: const Icon(
                    Icons.skip_next_rounded,
                    size: 44,
                    color: Colors.white,
                  ),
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
