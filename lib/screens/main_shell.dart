import 'package:material_ui/material_ui.dart';

import '../state/player_controller.dart';
import '../widgets/mini_player.dart';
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
  bool _isNowPlayingOpen = false;

  @override
  void initState() {
    super.initState();
    widget.controller.onOpenFullPlayer = _openNowPlaying;
  }

  @override
  void dispose() {
    if (widget.controller.onOpenFullPlayer == _openNowPlaying) {
      widget.controller.onOpenFullPlayer = null;
    }
    super.dispose();
  }

  void _openNowPlaying() {
    if (_isNowPlayingOpen || !mounted) return;
    _isNowPlayingOpen = true;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.94,
        child: NowPlayingSheet(controller: widget.controller),
      ),
    ).whenComplete(() {
      _isNowPlayingOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (_, _) {
        final screens = [
          HomeScreen(
            controller: controller,
            onOpenNowPlaying: _openNowPlaying,
          ),
          SearchScreen(controller: controller),
          RadioScreen(
            controller: controller,
            onOpenNowPlaying: _openNowPlaying,
          ),
          LibraryScreen(
            controller: controller,
            onOpenNowPlaying: _openNowPlaying,
          ),
          ProfileScreen(controller: controller),
        ];

        return Scaffold(
          body: SafeArea(
            child: Stack(
              children: [
                IndexedStack(
                  index: controller.selectedTab,
                  children: screens,
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: MiniPlayer(
                    controller: controller,
                    onExpand: _openNowPlaying,
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: NavigationBar(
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
                selectedIcon: Icon(Icons.search_rounded),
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
        );
      },
    );
  }
}
