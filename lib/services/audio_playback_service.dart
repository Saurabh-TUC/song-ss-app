import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Cross-platform audio engine for Song.ss.
///
/// Remote iTunes URLs are short preview clips. Playback is set to stop at the
/// end of the source rather than looping a 30-second excerpt indefinitely.
class AudioPlaybackService {
  AudioPlaybackService({bool enableAudio = true}) : _enabled = enableAudio;

  final bool _enabled;
  AudioPlayer? _player;
  AudioPlayer? _fxPlayer;
  int _playToken = 0;

  String? activeSourceKey;

  bool _ensurePlayers() {
    if (!_enabled) return false;
    try {
      _player ??= AudioPlayer();
      _fxPlayer ??= AudioPlayer();
      return true;
    } catch (e) {
      debugPrint('Song.ss audio init skipped: $e');
      return false;
    }
  }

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

    final player = _player!;
    try {
      await player.stop();
      if (token != _playToken) return;

      // Do not loop iTunes previews or local demo assets.
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(volume.clamp(0.0, 1.0));

      if (url != null && url.isNotEmpty) {
        try {
          activeSourceKey = url;
          await player.play(UrlSource(url));
          if (token != _playToken) return;
          if (speed != 1.0) {
            await player.setPlaybackRate(speed.clamp(0.5, 2.0));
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
      await player.play(AssetSource(fallbackAsset));
      if (token != _playToken) return;
      if (speed != 1.0) {
        await player.setPlaybackRate(speed.clamp(0.5, 2.0));
      }
    } on MissingPluginException {
      // Safe no-op during headless widget/unit tests.
    } catch (e) {
      debugPrint('Song.ss playTrackSource error: $e');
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
    _playToken++;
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
    _playToken++;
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
    try {
      await _player?.dispose();
      await _fxPlayer?.dispose();
    } catch (_) {}
  }
}
