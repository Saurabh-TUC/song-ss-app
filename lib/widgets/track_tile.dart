import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';
import '../state/player_controller.dart';
import 'shared_modals.dart';

class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.controller,
    this.rank,
  });

  final Track track;
  final PlayerController controller;
  final int? rank;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isCurrent =
        controller.currentTrackId == track.id && !controller.isRadioMode;
    final isLiked = controller.likedIds.contains(track.id);
    final isCallerTune = controller.callerTuneTrackId == track.id;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => controller.playTrack(track.id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: isCurrent ? cs.surfaceContainerHighest : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCurrent ? cs.outline : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            if (rank != null)
              SizedBox(
                width: 24,
                child: Text(
                  '$rank',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: rank! <= 3
                        ? cs.primary
                        : cs.onSurface.withValues(alpha: 0.55),
                  ),
                ),
              ),
            if (rank != null) const SizedBox(width: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  controller.artworkForTrack(track) != null
                      ? Image.network(
                          controller.artworkForTrack(track)!,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Image.asset(
                            track.coverAsset,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Image.asset(
                          track.coverAsset,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                        ),
                  if (isCurrent)
                    Container(
                      width: 48,
                      height: 48,
                      color: Colors.black45,
                      child: Icon(
                        controller.isPlaying
                            ? Icons.equalizer_rounded
                            : Icons.pause_rounded,
                        color: cs.primary,
                        size: 22,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isCurrent ? cs.primary : cs.onSurface,
                          ),
                        ),
                      ),
                      if (track.explicit) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: cs.outline,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'E',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                      if (track.youtubeVideoId != null) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            track.isFromYouTube ? 'YT LIVE' : 'YT',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                        ),
                      ],
                      if (isCallerTune) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: cs.primary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            'Tune',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${track.artist} · ${track.language} · ${track.year}',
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
                isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 20,
                color: isLiked
                    ? cs.primary
                    : cs.onSurface.withValues(alpha: 0.55),
              ),
              tooltip: isLiked ? 'Unlike' : 'Like',
            ),
            IconButton(
              onPressed: () => showTrackOptionsSheet(context, controller, track),
              icon: Icon(
                Icons.more_vert_rounded,
                size: 19,
                color: cs.onSurface.withValues(alpha: 0.6),
              ),
              tooltip: 'More options',
            ),
          ],
        ),
      ),
    );
  }
}
