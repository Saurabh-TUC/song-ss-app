import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../state/player_controller.dart';
import 'shared_modals.dart';

/// Persistent full-length official YouTube IFrame Player embedded natively
/// on Android & iOS via `webview_flutter`. Loading our HTTPS origin wrapper
/// (`https://saurabh-tuc.github.io/song-ss-app/player.html`) avoids YouTube
/// embed errors 150/152/153 and plays the complete 3–6+ minute song.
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
  static const String _playerHost =
      'https://saurabh-tuc.github.io/song-ss-app/player.html';

  WebViewController? _webCtrl;
  String? _loadedVideoId;
  bool _playerReady = false;
  bool _lastIsPlaying = false;
  double _lastVolume = 0.85;
  double _lastSpeed = 1.0;
  bool _hasEmbedError = false;
  int _lastSeekNonce = 0;

  bool get _isTestEnv => Platform.environment.containsKey('FLUTTER_TEST');

  Uri _playerUri(
    String videoId, {
    required bool autoplay,
    int startSeconds = 0,
  }) {
    return Uri.parse(_playerHost).replace(
      queryParameters: {
        'v': videoId,
        'autoplay': autoplay ? '1' : '0',
        if (startSeconds > 0) 'start': '$startSeconds',
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _loadedVideoId = widget.videoId;
    _lastIsPlaying = widget.controller.isPlaying;
    _lastVolume = widget.controller.volume;
    _lastSpeed = widget.controller.playbackSpeed;
    _lastSeekNonce = widget.controller.seekNonce;
    widget.controller.addListener(_syncFromController);

    if (!_isTestEnv) {
      _initWebView();
    }
  }

  void _initWebView() {
    final ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0A0A0A))
      ..addJavaScriptChannel(
        'SongssBridge',
        onMessageReceived: (msg) => _handleBridgeMessage(msg.message),
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (req) {
            final u = req.url;
            if (u.startsWith('https://saurabh-tuc.github.io/') ||
                u.startsWith('https://www.youtube.com/') ||
                u.startsWith('https://www.youtube-nocookie.com/') ||
                u.startsWith('https://accounts.google.com/') ||
                u.startsWith('https://m.youtube.com/') ||
                u.startsWith('about:')) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
        ),
      );

    if (ctrl.platform is AndroidWebViewController) {
      AndroidWebViewController.enableDebugging(false);
      (ctrl.platform as AndroidWebViewController)
          .setMediaPlaybackRequiresUserGesture(false);
    }

    final startSec = widget.controller.currentPositionSeconds.floor();
    ctrl.loadRequest(
      _playerUri(
        widget.videoId,
        autoplay: widget.controller.isPlaying,
        startSeconds: startSec,
      ),
    );
    _webCtrl = ctrl;
  }

  void _handleBridgeMessage(String raw) {
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final type = data['type'] as String?;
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
        _webCtrl?.runJavaScript(
          'window.songssSetVolume(${(widget.controller.volume * 100).round()});',
        );
        if (widget.controller.playbackSpeed != 1.0) {
          _webCtrl?.runJavaScript(
            'window.songssSetRate(${widget.controller.playbackSpeed});',
          );
        }
        if (!widget.controller.isPlaying) {
          _webCtrl?.runJavaScript('window.songssPause();');
        }
      } else if (type == 'tick') {
        final cur = (data['time'] as num?)?.toDouble() ?? 0;
        final dur = (data['duration'] as num?)?.toDouble() ?? 0;
        widget.controller.syncExternalProgress(cur, dur);
      } else if (type == 'error') {
        if (mounted) setState(() => _hasEmbedError = true);
      } else if (type == 'state') {
        final code = (data['code'] as num?)?.toInt();
        // YT.PlayerState: 0 = ENDED, 1 = PLAYING, 2 = PAUSED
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
    } catch (_) {}
  }

  void _syncFromController() {
    final ctrl = _webCtrl;
    if (ctrl == null) return;

    final nextVid = widget.controller.currentTrack.youtubeVideoId;
    if (nextVid != null && nextVid.isNotEmpty && nextVid != _loadedVideoId) {
      _loadedVideoId = nextVid;
      if (_hasEmbedError && mounted) setState(() => _hasEmbedError = false);
      if (_playerReady) {
        ctrl.runJavaScript(
          'window.songssLoad(${jsonEncode(nextVid)}, ${widget.controller.isPlaying});',
        );
      } else {
        ctrl.loadRequest(
          _playerUri(nextVid, autoplay: widget.controller.isPlaying),
        );
      }
    }

    if (_playerReady) {
      if (widget.controller.seekNonce != _lastSeekNonce) {
        _lastSeekNonce = widget.controller.seekNonce;
        ctrl.runJavaScript(
          'window.songssSeek(${widget.controller.pendingSeekSeconds});',
        );
      }
      if (widget.controller.isPlaying != _lastIsPlaying) {
        _lastIsPlaying = widget.controller.isPlaying;
        ctrl.runJavaScript(
          _lastIsPlaying ? 'window.songssPlay();' : 'window.songssPause();',
        );
      }
      if (widget.controller.volume != _lastVolume) {
        _lastVolume = widget.controller.volume;
        ctrl.runJavaScript(
          'window.songssSetVolume(${(_lastVolume * 100).round()});',
        );
      }
      if (widget.controller.playbackSpeed != _lastSpeed) {
        _lastSpeed = widget.controller.playbackSpeed;
        ctrl.runJavaScript('window.songssSetRate($_lastSpeed);');
      }
    }
  }

  @override
  void didUpdateWidget(covariant YouTubeFullPlayerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.videoId != _loadedVideoId && _webCtrl != null) {
      _loadedVideoId = widget.videoId;
      if (_hasEmbedError) _hasEmbedError = false;
      if (_playerReady) {
        _webCtrl!.runJavaScript(
          'window.songssLoad(${jsonEncode(widget.videoId)}, ${widget.controller.isPlaying});',
        );
      } else {
        _webCtrl!.loadRequest(
          _playerUri(widget.videoId, autoplay: widget.controller.isPlaying),
        );
      }
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncFromController);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.compact ? 8 : 16);
    final track = widget.controller.currentTrack;
    final art = widget.controller.artworkForTrack(track);

    Widget artFallback({bool showLabel = false}) {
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
          if (showLabel && !widget.compact) ...[
            Container(color: Colors.black.withValues(alpha: 0.35)),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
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
                    label: Text(
                      _hasEmbedError
                          ? 'Play Full Song on YT Music'
                          : 'Full Official Song Ready',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      );
    }

    if (_webCtrl == null) {
      return ClipRRect(
        borderRadius: radius,
        child: artFallback(showLabel: true),
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: ColoredBox(
        color: const Color(0xFF0A0A0A),
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              ignoring: widget.compact || _hasEmbedError,
              child: WebViewWidget(controller: _webCtrl!),
            ),
            if (_hasEmbedError) artFallback(showLabel: !widget.compact),
          ],
        ),
      ),
    );
  }
}
