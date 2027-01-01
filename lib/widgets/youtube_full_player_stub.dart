import 'package:material_ui/material_ui.dart';

import '../state/player_controller.dart';

class YouTubeFullPlayerView extends StatelessWidget {
  const YouTubeFullPlayerView({
    super.key,
    required this.videoId,
    required this.controller,
    this.compact = false,
  });

  final String videoId;
  final PlayerController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final track = controller.currentTrack;
    return ClipRRect(
      borderRadius: BorderRadius.circular(compact ? 8 : 16),
      child: Image.asset(track.coverAsset, fit: BoxFit.cover),
    );
  }
}
