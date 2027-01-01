import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Cross-platform audio engine for Song.ss powered by `audioplayers`.
///
/// - Plays **full-length direct MP3 streams** (e.g. Audius open streaming API)
///   with Android wake-lock & foreground-service audio context so music keeps
///   playing continuously when the phone screen is locked!
/// - Uses a monotonic [_playToken] so rapid song taps cancel stale async loads.
/// - Exposes real position/duration/completion streams to keep the seekbar,
///   synced lyrics, and Android lock-screen media controls in sync.
class AudioPlaybackService {
  AudioPlaybackService({bool enableAudio = true}) : _enabled = enableAudio;

  final bool _enabled;
  AudioPlayer? _player;
  AudioPlayer? _fxPlayer;
  int _playToken = 0;
  bool _listenersAttached = false;
  bool _contextConfigured = false;

  final List<StreamSubscription<dynamic>> _subs = [];

  /// Active source currently playing (for diagnostics & tests).
  String? activeSourceKey;

  void Function(Duration position)? onPositionChanged;
  void Function(Duration duration)? onDurationChanged;
  VoidCallback? onComplete;

  bool _ensurePlayers() {
    if (!_enabled) return false;
    try {
      _player ??= AudioPlayer();
      _fxPlayer ??= AudioPlayer();
      if (!_contextConfigured) {
        _contextConfigured = true;
        unawaited(
          _player!.setAudioContext(
            AudioContext(
              android: const AudioContextAndroid(
                isSpeakerphoneOn: false,
                stayAwake: true,
                contentType: AndroidContentType.music,
                usageType: AndroidUsageType.media,
                audioFocus: AndroidAudioFocus.gain,
              ),
              iOS: AudioContextIOS(
                category: AVAudioSessionCategory.playback,
                options: const {},
              ),
            ),
          ).catchError((_) {}),
        );
      }
      if (!_listenersAttached) {
        _listenersAttached = true;
        _subs.add(
          _player!.onPositionChanged.listen((pos) {
            onPositionChanged?.call(pos);
          }),
        );
        _subs.add(
          _player!.onDurationChanged.listen((dur) {
            onDurationChanged?.call(dur);
          }),
        );
        _subs.add(
          _player!.onPlayerComplete.listen((_) {
            onComplete?.call();
          }),
        );
      }
      return true;
    } catch (e) {
      debugPrint('Song.ss audio init skipped: $e');
      return false;
    }
  }

  /// Plays a remote full-length audio stream or preview [url] (falling back
  /// to [fallbackAsset] only if [url] is null or cannot load offline).
  Future<void> playTrackSource({
    String? url,
    required String fallbackAsset,
    double volume = 1.0,
    double speed = 1.0,
  }) async {
    final token = ++_playToken;
    if (!_ensurePlayers()) {
      activeSourceKey = url ?? fallbackAsset;
      return;
    }
    final p = _player!;

    try {
      await p.stop();
      if (token != _playToken) return;
      // Stop cleanly at end of track (PlayerController handles repeat / auto-next).
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setVolume(volume.clamp(0.0, 1.0));

      if (url != null && url.isNotEmpty) {
        try {
          activeSourceKey = url;
          await p.play(UrlSource(url));
          if (token != _playToken) return;
          if (speed != 1.0) {
            await p.setPlaybackRate(speed.clamp(0.5, 2.0));
          }
          return;
        } on MissingPluginException {
          return;
        } catch (e) {
          debugPrint('Song.ss stream fallback ($url): $e');
          if (token != _playToken) return;
        }
      }

      activeSourceKey = fallbackAsset;
      await p.play(AssetSource(fallbackAsset));
      if (token != _playToken) return;
      if (speed != 1.0) {
        await p.setPlaybackRate(speed.clamp(0.5, 2.0));
      }
    } on MissingPluginException {
      // Safe no-op during headless widget/unit tests.
    } catch (e) {
      debugPrint('Song.ss playTrackSource error: $e');
    }
  }

  Future<void> seek(Duration position) async {
    if (!_ensurePlayers()) return;
    try {
      await _player!.seek(position);
    } on MissingPluginException {
      // Safe no-op in tests.
    } catch (e) {
      debugPrint('Song.ss seek error: $e');
    }
  }

  Future<void> resume() async {
    if (!_ensurePlayers()) return;
    try {
      await _player!.resume();
    } on MissingPluginException {
      // Safe no-op in tests.
    } catch (e) {
      debugPrint('Song.ss resume error: $e');
    }
  }

  Future<void> pause() async {
    _playToken++; // Cancel any in-flight stream load.
    if (!_ensurePlayers()) return;
    try {
      await _player!.pause();
    } on MissingPluginException {
      // Safe no-op in tests.
    } catch (e) {
      debugPrint('Song.ss pause error: $e');
    }
  }

  Future<void> stop() async {
    _playToken++; // Cancel any in-flight stream load.
    activeSourceKey = null;
    if (!_ensurePlayers()) return;
    try {
      await _player!.stop();
    } on MissingPluginException {
      // Safe no-op in tests.
    } catch (e) {
      debugPrint('Song.ss stop error: $e');
    }
  }

  Future<void> setVolume(double volume) async {
    if (!_ensurePlayers()) return;
    try {
      await _player!.setVolume(volume.clamp(0.0, 1.0));
    } on MissingPluginException {
      // Safe no-op in tests.
    } catch (e) {
      debugPrint('Song.ss setVolume error: $e');
    }
  }

  Future<void> setPlaybackRate(double speed) async {
    if (!_ensurePlayers()) return;
    try {
      await _player!.setPlaybackRate(speed.clamp(0.5, 2.0));
    } on MissingPluginException {
      // Safe no-op in tests.
    } catch (e) {
      debugPrint('Song.ss setPlaybackRate error: $e');
    }
  }

  Future<void> playChime({double volume = 0.85}) async {
    if (!_ensurePlayers()) return;
    try {
      final fx = _fxPlayer!;
      await fx.stop();
      await fx.setVolume(volume.clamp(0.0, 1.0));
      await fx.play(AssetSource('audio/chime.wav'));
    } on MissingPluginException {
      // Safe no-op in tests.
    } catch (e) {
      debugPrint('Song.ss playChime error: $e');
    }
  }

  Future<void> dispose() async {
    _playToken++;
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    try {
      await _player?.dispose();
      await _fxPlayer?.dispose();
    } catch (_) {}
  }
}
