import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Real cross-platform audio engine for Song.ss powered by `audioplayers`.
///
/// Key fixes for reliable per-song switching on Android/iOS/Web:
/// - Uses a monotonic [_playToken] so rapid taps cancel stale async loads.
/// - Always calls `stop()` then `play(source)` directly (never stale `setSource` + `resume`).
/// - Supports streaming real studio preview URLs (`UrlSource`) with automatic
///   offline fallback to bundled multi-instrument WAV previews (`AssetSource`).
class AudioPlaybackService {
  AudioPlaybackService({bool enableAudio = true}) : _enabled = enableAudio;

  final bool _enabled;
  AudioPlayer? _player;
  AudioPlayer? _fxPlayer;
  int _playToken = 0;

  /// Active source currently playing (for diagnostics & tests).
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

  /// Plays a remote studio audio stream [url] (or falls back to [fallbackAsset]
  /// if [url] is null or fails to stream offline).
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
      // Stop at the end of preview clips / fallback assets instead of looping endlessly.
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
    try {
      await _player?.dispose();
      await _fxPlayer?.dispose();
    } catch (_) {}
  }
}
