import 'package:material_ui/material_ui.dart';

import '../state/player_controller.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({
    super.key,
    required this.controller,
    required this.onExpand,
  });

  final PlayerController controller;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final track = controller.currentTrack;
    final progress = (controller.currentPositionSeconds / track.durationSeconds)
        .clamp(0.0, 1.0);
    final isLiked = controller.likedIds.contains(track.id);

    final title = controller.isRadioMode && controller.activeStation != null
        ? controller.activeStation!.name
        : track.title;
    final subtitle = controller.isRadioMode && controller.activeStation != null
        ? 'LIVE · ${controller.activeStation!.listeners}'
        : '${track.artist} · ${track.language}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      child: Material(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
        elevation: 6,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onExpand,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cs.outline),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 2.5,
                  backgroundColor: cs.outlineVariant,
                  color: cs.primary,
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: controller.artworkForTrack(track) != null
                            ? Image.network(
                                controller.artworkForTrack(track)!,
                                width: 42,
                                height: 42,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Image.asset(
                                  track.coverAsset,
                                  width: 42,
                                  height: 42,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Image.asset(
                                track.coverAsset,
                                width: 42,
                                height: 42,
                                fit: BoxFit.cover,
                              ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurface.withValues(alpha: 0.65),
                              ),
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
                          size: 20,
                          color: isLiked
                              ? cs.primary
                              : cs.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: cs.primary,
                          foregroundColor: cs.onPrimary,
                          minimumSize: const Size(38, 38),
                        ),
                        onPressed: controller.togglePlayPause,
                        icon: Icon(
                          controller.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 22,
                        ),
                      ),
                      IconButton(
                        onPressed: controller.nextTrack,
                        icon: const Icon(Icons.skip_next_rounded, size: 22),
                      ),
                    ],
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
