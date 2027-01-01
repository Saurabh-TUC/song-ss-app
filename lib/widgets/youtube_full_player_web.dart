import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import '../state/player_controller.dart';
import 'shared_modals.dart';

/// Full-length official YouTube IFrame Player embedded directly inside
/// Song.ss Web via `HtmlElementView` loading `player.html` with a two-way
/// `postMessage` bridge — zero 30-second limit on the web app too!
/// Falls back cleanly to crisp album artwork (never cropped error text)
/// whenever a compact thumbnail is shown or a video cannot embed.
class YouTubeFullPlayerView extends StatefulWidget {
  const YouTubeFullPlayerView({
    super.key,
    required this.videoId,
    required this.controller,
    this.compact = false,
  });

  final String videoId;
  final PlayerController controller;
  final bool compact;

  @override
  State<YouTubeFullPlayerView> createState() => _YouTubeFullPlayerViewState();
}

class _YouTubeFullPlayerViewState extends State<YouTubeFullPlayerView> {
  static int _viewCounter = 0;

  late final String _viewType;
  web.HTMLIFrameElement? _iframe;
  JSFunction? _messageHandler;
  String? _loadedVideoId;
  bool _playerReady = false;
  bool _hasEmbedError = false;
  bool _lastIsPlaying = false;
  double _lastVolume = 0.85;
  double _lastSpeed = 1.0;
  int _lastSeekNonce = 0;

  String _playerSrc(String videoId, {required bool autoplay, int start = 0}) {
    final base = Uri.base.resolve('player.html');
    return base.replace(
      queryParameters: {
        'v': videoId,
        'autoplay': autoplay ? '1' : '0',
        if (start > 0) 'start': '$start',
      },
    ).toString();
  }

  @override
  void initState() {
    super.initState();
    _loadedVideoId = widget.videoId;
    _lastIsPlaying = widget.controller.isPlaying;
    _lastVolume = widget.controller.volume;
    _lastSpeed = widget.controller.playbackSpeed;
    _lastSeekNonce = widget.controller.seekNonce;
    _viewType = 'songss-yt-player-${_viewCounter++}';

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final iframe =
          web.document.createElement('iframe') as web.HTMLIFrameElement;
      iframe.src = _playerSrc(
        widget.videoId,
        autoplay: widget.controller.isPlaying,
        start: widget.controller.currentPositionSeconds.floor(),
      );
      iframe.allow =
          'autoplay; encrypted-media; picture-in-picture; fullscreen';
      iframe.setAttribute('allowfullscreen', 'true');
      iframe.setAttribute('referrerpolicy', 'strict-origin-when-cross-origin');
      iframe.style
        ..border = '0'
        ..width = '100%'
        ..height = '100%'
        ..backgroundColor = '#0a0a0a';
      _iframe = iframe;
      return iframe;
    });

    _messageHandler = ((web.Event event) {
      final msgEvent = event as web.MessageEvent;
      final data = msgEvent.data.dartify();
      if (data is! Map) return;
      if (data['source'] != 'songss-player') return;
      _handleBridgeMap(data);
    }).toJS;
    web.window.addEventListener('message', _messageHandler);

    widget.controller.addListener(_syncFromController);
  }

  void _postCommand(Map<String, Object?> payload) {
    final cw = _iframe?.contentWindow;
    if (cw == null) return;
    final msg = {'target': 'songss-player', ...payload}.jsify();
    cw.postMessage(msg, '*'.toJS);
  }

  void _handleBridgeMap(Map<Object?, Object?> data) {
    final type = data['type']?.toString();
    if (type == 'ready') {
      _playerReady = true;
      if (_hasEmbedError && mounted) setState(() => _hasEmbedError = false);
      final dur = (data['duration'] as num?)?.toDouble() ?? 0;
      if (dur > 0) {
        widget.controller.syncExternalProgress(
          widget.controller.currentPositionSeconds,
          dur,
        );
      }
      _postCommand({
        'cmd': 'volume',
        'value': (widget.controller.volume * 100).round(),
      });
      if (widget.controller.playbackSpeed != 1.0) {
        _postCommand({'cmd': 'rate', 'value': widget.controller.playbackSpeed});
      }
      if (!widget.controller.isPlaying) {
        _postCommand({'cmd': 'pause'});
      }
    } else if (type == 'tick') {
      final cur = (data['time'] as num?)?.toDouble() ?? 0;
      final dur = (data['duration'] as num?)?.toDouble() ?? 0;
      widget.controller.syncExternalProgress(cur, dur);
    } else if (type == 'error') {
      if (mounted) setState(() => _hasEmbedError = true);
    } else if (type == 'state') {
      final code = (data['code'] as num?)?.toInt();
      if (code == 0) {
        widget.controller.handleExternalTrackEnded();
      } else if (code == 1) {
        if (_hasEmbedError && mounted) setState(() => _hasEmbedError = false);
        if (!widget.controller.isPlaying) {
          widget.controller.setExternalPlaying(true);
        }
      } else if (code == 2 && widget.controller.isPlaying) {
        widget.controller.setExternalPlaying(false);
      }
    }
  }

  void _syncFromController() {
    final nextVid = widget.controller.currentTrack.youtubeVideoId;
    if (nextVid != null && nextVid.isNotEmpty && nextVid != _loadedVideoId) {
      _loadedVideoId = nextVid;
      if (_hasEmbedError && mounted) setState(() => _hasEmbedError = false);
      if (_playerReady) {
        _postCommand({
          'cmd': 'load',
          'videoId': nextVid,
          'autoplay': widget.controller.isPlaying,
        });
      } else {
        _iframe?.src = _playerSrc(
          nextVid,
          autoplay: widget.controller.isPlaying,
        );
      }
    }

    if (!_playerReady) return;
    if (widget.controller.seekNonce != _lastSeekNonce) {
      _lastSeekNonce = widget.controller.seekNonce;
      _postCommand({
        'cmd': 'seek',
        'seconds': widget.controller.pendingSeekSeconds,
      });
    }
    if (widget.controller.isPlaying != _lastIsPlaying) {
      _lastIsPlaying = widget.controller.isPlaying;
      _postCommand({'cmd': _lastIsPlaying ? 'play' : 'pause'});
    }
    if (widget.controller.volume != _lastVolume) {
      _lastVolume = widget.controller.volume;
      _postCommand({'cmd': 'volume', 'value': (_lastVolume * 100).round()});
    }
    if (widget.controller.playbackSpeed != _lastSpeed) {
      _lastSpeed = widget.controller.playbackSpeed;
      _postCommand({'cmd': 'rate', 'value': _lastSpeed});
    }
  }

  @override
  void didUpdateWidget(covariant YouTubeFullPlayerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.videoId != _loadedVideoId) {
      _loadedVideoId = widget.videoId;
      if (_hasEmbedError) _hasEmbedError = false;
      if (_playerReady) {
        _postCommand({
          'cmd': 'load',
          'videoId': widget.videoId,
          'autoplay': widget.controller.isPlaying,
        });
      } else {
        _iframe?.src = _playerSrc(
          widget.videoId,
          autoplay: widget.controller.isPlaying,
        );
      }
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncFromController);
    if (_messageHandler != null) {
      web.window.removeEventListener('message', _messageHandler);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final track = widget.controller.currentTrack;
    final art = widget.controller.artworkForTrack(track);
    final radius = BorderRadius.circular(widget.compact ? 8 : 16);

    Widget artFallback() {
      return Stack(
        fit: StackFit.expand,
        children: [
          if (art != null)
            Image.network(
              art,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  Image.asset(track.coverAsset, fit: BoxFit.cover),
            )
          else
            Image.asset(track.coverAsset, fit: BoxFit.cover),
          if (!widget.compact) ...[
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.12),
                    Colors.black.withValues(alpha: 0.65),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1DB954),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                  ),
                  onPressed: () => launchYouTubeLink(
                    context,
                    track.youtubeMusicUrl,
                    track.title,
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: const Text(
                    'Play Full Song on YT Music',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                  ),
                ),
              ),
            ),
          ],
        ],
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: ColoredBox(
        color: const Color(0xFF0A0A0A),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Keep iframe mounted underneath so playback stays ready/active
            if (!widget.compact)
              HtmlElementView(viewType: _viewType)
            else
              IgnorePointer(
                child: Opacity(
                  opacity: _hasEmbedError ? 0.0 : 1.0,
                  child: HtmlElementView(viewType: _viewType),
                ),
              ),
            // Show crisp album art instead of ugly cropped error/loading text
            if (widget.compact || _hasEmbedError) artFallback(),
          ],
        ),
      ),
    );
  }
}
