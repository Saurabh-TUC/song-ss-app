import 'package:material_ui/material_ui.dart';

import '../state/player_controller.dart';
import 'track_artwork.dart';

/// Spotify-style floating MiniPlayer bar docked above the bottom NavigationBar.
/// When the current track has a verified full-length YouTube video ID, the left
/// slot reserves space (`64×38`) for the **persistent live player** rendered by
/// `MainShell`, so audio continues seamlessly while browsing every tab!
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({
    super.key,
    required this.controller,
    required this.onExpand,
    this.reserveVideoSlot = false,
  });

  final PlayerController controller;
  final VoidCallback onExpand;
  final bool reserveVideoSlot;

  static const double barHeight = 60;
  static const double horizontalMargin = 8;
  static const double videoSlotWidth = 68;
  static const double videoSlotHeight = 38;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final track = controller.currentTrack;
    final totalDur = controller.effectiveDurationSeconds > 0
        ? controller.effectiveDurationSeconds
        : 1.0;
    final progress =
        (controller.currentPositionSeconds / totalDur).clamp(0.0, 1.0);
    final isLiked = controller.likedIds.contains(track.id);

    final bgTint = isDark
        ? Color.alphaBlend(
            track.accentColor.withValues(alpha: 0.42),
            const Color(0xFF181818),
          )
        : Color.alphaBlend(
            track.accentColor.withValues(alpha: 0.14),
            Colors.white,
          );

    final title = controller.isRadioMode && controller.activeStation != null
        ? controller.activeStation!.name
        : track.title;
    final subtitle = controller.isRadioMode && controller.activeStation != null
        ? 'LIVE · ${controller.activeStation!.listeners}'
        : '${track.artist} · ${track.supportsLockScreen ? "Full · Lock-Screen" : (track.isFullLength ? "Full Song" : "30s preview")}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(horizontalMargin, 0, horizontalMargin, 6),
      child: Material(
        color: bgTint,
        borderRadius: BorderRadius.circular(10),
        elevation: 8,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onExpand,
          child: SizedBox(
            height: barHeight,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      // Reserved slot for persistent live YouTube thumbnail (MainShell overlays it)
                      if (reserveVideoSlot)
                        const SizedBox(
                          width: videoSlotWidth,
                          height: videoSlotHeight,
                        )
                      else
                        TrackArtwork(
                          track: track,
                          controller: controller,
                          width: 42,
                          height: 42,
                          borderRadius: 6,
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Row(
                              children: [
                                if (track.isFullLength && controller.isPlaying)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    margin: const EdgeInsets.only(right: 5),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: cs.primary,
                                    ),
                                  ),
                                Expanded(
                                  child: Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: isDark
                                          ? Colors.white70
                                          : cs.onSurface.withValues(alpha: 0.7),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => controller.toggleLike(track.id),
                        icon: Icon(
                          isLiked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 20,
                          color: isLiked
                              ? cs.primary
                              : cs.onSurface.withValues(alpha: 0.8),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: controller.togglePlayPause,
                        icon: Icon(
                          controller.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 28,
                          color: cs.onSurface,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: controller.nextTrack,
                        icon: Icon(
                          Icons.skip_next_rounded,
                          size: 24,
                          color: cs.onSurface.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                // Thin Spotify-style bottom progress hairline
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 2.5,
                      backgroundColor: Colors.white12,
                      color: isDark ? Colors.white : cs.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
