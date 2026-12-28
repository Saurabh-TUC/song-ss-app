import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Real cross-platform audio engine for Song.ss powered by `audioplayers`.
/// Plays bundled multi-instrument preview WAV assets on Android, iOS, and Web
/// with real pause/resume/speed/volume control and graceful fallback in headless tests.
class AudioPlaybackService {
  AudioPlaybackService({bool enableAudio = true}) : _enabled = enableAudio;

  final bool _enabled;
  AudioPlayer? _player;
  AudioPlayer? _fxPlayer;
  String? _loadedAsset;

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

  /// Configures looping, audio context, and starts playing [assetRelativePath]
  /// (relative to `assets/`, e.g. `audio/hindi_golden.wav`).
  Future<void> playAsset(
    String assetRelativePath, {
    double volume = 1.0,
    double speed = 1.0,
  }) async {
    if (!_ensurePlayers()) return;
    try {
      final p = _player!;
      await p.setReleaseMode(ReleaseMode.loop);
      await p.setVolume(volume.clamp(0.0, 1.0));
      if (_loadedAsset != assetRelativePath) {
        await p.stop();
        await p.setSource(AssetSource(assetRelativePath));
        _loadedAsset = assetRelativePath;
      }
      await p.setPlaybackRate(speed.clamp(0.5, 2.0));
      await p.resume();
    } on MissingPluginException {
      // Safe no-op during headless widget/unit tests.
    } catch (e) {
      debugPrint('Song.ss playAsset error ($assetRelativePath): $e');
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
    try {
      await _player?.dispose();
      await _fxPlayer?.dispose();
    } catch (_) {}
  }
}
