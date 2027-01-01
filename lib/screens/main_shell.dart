import 'package:material_ui/material_ui.dart';

import '../models/music_models.dart';
import '../state/player_controller.dart';
import '../widgets/mini_player.dart';
import '../widgets/youtube_full_player.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'now_playing_sheet.dart';
import 'profile_screen.dart';
import 'radio_screen.dart';
import 'search_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.controller});

  final PlayerController controller;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // Stable key preserves the single WebView / iframe instance across
  // minimized <-> expanded transitions and tab switches.
  final GlobalKey _persistentPlayerKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.controller.onOpenFullPlayer = widget.controller.openNowPlaying;
  }

  @override
  void dispose() {
    if (widget.controller.onOpenFullPlayer == widget.controller.openNowPlaying) {
      widget.controller.onOpenFullPlayer = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final expanded = controller.isNowPlayingExpanded;
        final track = controller.currentTrack;
        final hasVideo = !track.isDirectFullStream &&
            track.youtubeVideoId != null &&
            track.youtubeVideoId!.isNotEmpty;

        final screens = [
          HomeScreen(
            controller: controller,
            onOpenNowPlaying: controller.openNowPlaying,
          ),
          SearchScreen(controller: controller),
          RadioScreen(
            controller: controller,
            onOpenNowPlaying: controller.openNowPlaying,
          ),
          LibraryScreen(
            controller: controller,
            onOpenNowPlaying: controller.openNowPlaying,
          ),
          ProfileScreen(controller: controller),
        ];

        return PopScope(
          canPop: !expanded,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && expanded) controller.minimizeNowPlaying();
          },
          child: Scaffold(
            body: SafeArea(
              bottom: !expanded,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final h = constraints.maxHeight;

                  // Compute exact rectangle for the single persistent YouTube player
                  final bool showMiniPip =
                      !expanded || controller.nowPlayingTab != NowPlayingTab.cover;

                  final double stageWidth = (w - 36).clamp(240.0, 560.0);
                  final double stageHeight =
                      (stageWidth * 9 / 16).clamp(150.0, h * 0.34);
                  final double stageLeft = (w - stageWidth) / 2;
                  // Header (48) + top pad (6) + tabs (36) + gap (12) = 102; bottom controls ≈ 276
                  final double stageTop =
                      102 + ((h - 102 - 276 - stageHeight) / 2).clamp(12.0, 220.0);

                  // MiniPlayer thumbnail slot geometry
                  const double miniLeft = MiniPlayer.horizontalMargin + 10;
                  const double miniW = MiniPlayer.videoSlotWidth;
                  const double miniH = MiniPlayer.videoSlotHeight;
                  final double miniTop =
                      h - 6 - MiniPlayer.barHeight + (MiniPlayer.barHeight - miniH) / 2;

                  // When expanded on Lyrics/Spectrum, keep player visible as a sleek pip corner
                  // so YouTube audio never suspends while reading lyrics!
                  const double cornerW = 68.0;
                  const double cornerH = 38.0;
                  final double cornerLeft = w - 18 - cornerW;
                  const double cornerTop = 62.0;

                  final double pLeft = !expanded
                      ? miniLeft
                      : (controller.nowPlayingTab == NowPlayingTab.cover
                          ? stageLeft
                          : cornerLeft);
                  final double pTop = !expanded
                      ? miniTop
                      : (controller.nowPlayingTab == NowPlayingTab.cover
                          ? stageTop
                          : cornerTop);
                  final double pWidth = !expanded
                      ? miniW
                      : (controller.nowPlayingTab == NowPlayingTab.cover
                          ? stageWidth
                          : cornerW);
                  final double pHeight = !expanded
                      ? miniH
                      : (controller.nowPlayingTab == NowPlayingTab.cover
                          ? stageHeight
                          : cornerH);

                  return Stack(
                    children: [
                      // Layer 1: App Screens
                      IndexedStack(
                        index: controller.selectedTab,
                        children: screens,
                      ),

                      // Layer 2: Floating Spotify-style MiniPlayer
                      if (!expanded)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: MiniPlayer(
                            controller: controller,
                            onExpand: controller.openNowPlaying,
                            reserveVideoSlot: hasVideo,
                          ),
                        ),

                      // Layer 3: Full-screen Spotify-style Now Playing Overlay
                      IgnorePointer(
                        ignoring: !expanded,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 220),
                          opacity: expanded ? 1.0 : 0.0,
                          child: NowPlayingOverlay(
                            controller: controller,
                            videoStageHeight: stageHeight,
                          ),
                        ),
                      ),

                      // Layer 4: SINGLE persistent full-length YouTube Player
                      // (lives in MiniPlayer slot when minimized, big 16:9 stage when expanded!)
                      if (hasVideo)
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          left: pLeft,
                          top: pTop,
                          width: pWidth,
                          height: pHeight,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              YouTubeFullPlayerView(
                                key: _persistentPlayerKey,
                                videoId: track.youtubeVideoId!,
                                controller: controller,
                                compact: showMiniPip,
                              ),
                              if (!expanded)
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: controller.openNowPlaying,
                                  child: const SizedBox.expand(),
                                ),
                              if (expanded &&
                                  controller.nowPlayingTab !=
                                      NowPlayingTab.cover)
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => controller
                                      .setNowPlayingTab(NowPlayingTab.cover),
                                  child: const SizedBox.expand(),
                                ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            bottomNavigationBar: expanded
                ? null
                : Container(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: Theme.of(context)
                              .colorScheme
                              .outlineVariant
                              .withValues(alpha: 0.55),
                          width: 0.8,
                        ),
                      ),
                    ),
                    child: NavigationBar(
                      selectedIndex: controller.selectedTab,
                      onDestinationSelected: controller.setTab,
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.home_outlined),
                          selectedIcon: Icon(Icons.home_rounded),
                          label: 'Home',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.search_rounded),
                          selectedIcon: Icon(Icons.saved_search_rounded),
                          label: 'Search',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.radio_outlined),
                          selectedIcon: Icon(Icons.radio_rounded),
                          label: 'Radio',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.library_music_outlined),
                          selectedIcon: Icon(Icons.library_music_rounded),
                          label: 'Library',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.person_outline_rounded),
                          selectedIcon: Icon(Icons.person_rounded),
                          label: 'Profile',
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
