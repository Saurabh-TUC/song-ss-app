import 'package:material_ui/material_ui.dart';

import 'screens/main_shell.dart';
import 'state/player_controller.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SongSsApp());
}

class SongSsApp extends StatefulWidget {
  const SongSsApp({super.key});

  @override
  State<SongSsApp> createState() => _SongSsAppState();
}

class _SongSsAppState extends State<SongSsApp> {
  late final PlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PlayerController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) => MaterialApp(
        title: 'Song.ss',
        debugShowCheckedModeBanner: false,
        theme: SongSsTheme.lightTheme(),
        darkTheme: SongSsTheme.darkTheme(),
        themeMode: _controller.themeMode,
        home: MainShell(controller: _controller),
      ),
    );
  }
}
