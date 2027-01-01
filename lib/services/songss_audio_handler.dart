import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';

/// Bridges Song.ss playback state with Android's lock-screen / notification
/// media controls and audio focus session so direct full-length streams keep
/// playing cleanly when the user locks their phone screen.
class SongSsAudioHandler extends BaseAudioHandler with SeekHandler {
  SongSsAudioHandler();

  VoidCallback? onPlayRequested;
  VoidCallback? onPauseRequested;
  VoidCallback? onNextRequested;
  VoidCallback? onPreviousRequested;
  void Function(Duration position)? onSeekRequested;

  bool _sessionReady = false;

  Future<void> configureAudioSession() async {
    if (_sessionReady) return;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      session.becomingNoisyEventStream.listen((_) {
        onPauseRequested?.call();
      });
      _sessionReady = true;
    } catch (_) {}
  }

  void updateNowPlaying({
    required String id,
    required String title,
    required String artist,
    required String album,
    required Duration duration,
    required Duration position,
    required bool playing,
    required double speed,
    String? artUrl,
  }) {
    final safeUri = (artUrl != null && artUrl.startsWith('http'))
        ? Uri.tryParse(artUrl)
        : null;
    mediaItem.add(
      MediaItem(
        id: id,
        title: title,
        artist: artist,
        album: album,
        duration: duration > Duration.zero ? duration : null,
        artUri: safeUri,
      ),
    );
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: AudioProcessingState.ready,
        playing: playing,
        updatePosition: position,
        speed: speed,
      ),
    );
  }

  @override
  Future<void> play() async => onPlayRequested?.call();

  @override
  Future<void> pause() async => onPauseRequested?.call();

  @override
  Future<void> skipToNext() async => onNextRequested?.call();

  @override
  Future<void> skipToPrevious() async => onPreviousRequested?.call();

  @override
  Future<void> seek(Duration position) async => onSeekRequested?.call(position);
}
