import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/main_shell.dart';
import 'services/songss_audio_handler.dart';
import 'state/player_controller.dart';
import 'theme/app_theme.dart';

SongSsAudioHandler? _globalAudioHandler;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final handler = await AudioService.init<SongSsAudioHandler>(
      builder: () => SongSsAudioHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.songss.song_ss.playback',
        androidNotificationChannelName: 'Song.ss Playback',
        androidNotificationChannelDescription:
            'Keeps full-length music playing when your screen is locked.',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
      ),
    );
    await handler.configureAudioSession();
    _globalAudioHandler = handler;
  } catch (e) {
    debugPrint('Song.ss AudioService init skipped: $e');
  }
  runApp(SongSsApp(audioHandler: _globalAudioHandler));
}

class SongSsApp extends StatefulWidget {
  const SongSsApp({
    super.key,
    this.audioHandler,
    this.autoLoadLiveCatalog = true,
  });

  final SongSsAudioHandler? audioHandler;
  final bool autoLoadLiveCatalog;

  @override
  State<SongSsApp> createState() => _SongSsAppState();
}

class _SongSsAppState extends State<SongSsApp> {
  late final PlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PlayerController(
      audioHandler: widget.audioHandler,
      resolveStreamsOnline: widget.autoLoadLiveCatalog,
    );
    if (widget.autoLoadLiveCatalog) {
      unawaited(_controller.bootstrapLiveCatalog());
    }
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
