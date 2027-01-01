import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';
import '../state/player_controller.dart';

/// Displays the best available album art for [track] (cached API art,
/// YouTube HQ thumbnail, or bundled local cover asset as instant fallback).
class TrackArtwork extends StatelessWidget {
  const TrackArtwork({
    super.key,
    required this.track,
    required this.controller,
    this.width,
    this.height,
    this.borderRadius = 8,
    this.fit = BoxFit.cover,
  });

  final Track track;
  final PlayerController controller;
  final double? width;
  final double? height;
  final double borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final url = controller.artworkForTrack(track);
    final img = url != null
        ? Image.network(
            url,
            width: width,
            height: height,
            fit: fit,
            frameBuilder: (_, child, frame, sync) {
              if (sync || frame != null) return child;
              return Image.asset(
                track.coverAsset,
                width: width,
                height: height,
                fit: fit,
              );
            },
            errorBuilder: (_, _, _) => Image.asset(
              track.coverAsset,
              width: width,
              height: height,
              fit: fit,
            ),
          )
        : Image.asset(
            track.coverAsset,
            width: width,
            height: height,
            fit: fit,
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: img,
    );
  }
}
