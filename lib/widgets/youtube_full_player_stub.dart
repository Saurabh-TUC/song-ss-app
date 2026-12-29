import 'package:material_ui/material_ui.dart';

import '../state/player_controller.dart';
import 'shared_modals.dart';

/// Fallback full-length player widget for Web/test environments where
/// `webview_flutter` native Android/iOS WebView is not used.
class YouTubeFullPlayerView extends StatelessWidget {
  const YouTubeFullPlayerView({
    super.key,
    required this.videoId,
    required this.controller,
  });

  final String videoId;
  final PlayerController controller;

  @override
  Widget build(BuildContext context) {
    final track = controller.currentTrack;
    final cs = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(track.coverAsset, fit: BoxFit.cover),
          Container(color: Colors.black.withValues(alpha: 0.58)),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.play_circle_filled_rounded,
                    size: 56, color: cs.primary),
                const SizedBox(height: 8),
                const Text(
                  'Full Official Song Ready',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () => launchYouTubeLink(
                    context,
                    track.youtubeMusicUrl,
                    track.title,
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Play Full Song on YT Music'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
