import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../state/player_controller.dart';
import 'shared_modals.dart';

/// Full-length official YouTube IFrame Player embedded natively inside Song.ss
/// on Android & iOS via `webview_flutter`, loading our HTTPS origin wrapper
/// (`https://saurabh-tuc.github.io/song-ss-app/player.html`) so YouTube plays
/// the complete 3–6+ minute song with zero Error 150/152/153 restrictions.
class YouTubeFullPlayerView extends StatefulWidget {
  const YouTubeFullPlayerView({
    super.key,
    required this.videoId,
    required this.controller,
  });

  final String videoId;
  final PlayerController controller;

  @override
  State<YouTubeFullPlayerView> createState() => _YouTubeFullPlayerViewState();
}

class _YouTubeFullPlayerViewState extends State<YouTubeFullPlayerView> {
  static const String _playerHost =
      'https://saurabh-tuc.github.io/song-ss-app/player.html';

  WebViewController? _webCtrl;
  String? _loadedVideoId;
  bool _playerReady = false;
  bool _lastIsPlaying = true;
  double _lastVolume = 0.85;
  double _lastSpeed = 1.0;
  int _lastSeekNonce = 0;

  bool get _isTestEnv => Platform.environment.containsKey('FLUTTER_TEST');

  Uri _playerUri(String videoId, {int startSeconds = 0}) {
    return Uri.parse(_playerHost).replace(
      queryParameters: {
        'v': videoId,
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
      ..setBackgroundColor(const Color(0xFF0B1010))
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
    ctrl.loadRequest(_playerUri(widget.videoId, startSeconds: startSec));
    _webCtrl = ctrl;
  }

  void _handleBridgeMessage(String raw) {
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final type = data['type'] as String?;
      if (type == 'ready') {
        _playerReady = true;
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
      } else if (type == 'state') {
        final code = (data['code'] as num?)?.toInt();
        // YT.PlayerState: 0 = ENDED, 1 = PLAYING, 2 = PAUSED
        if (code == 0) {
          widget.controller.handleExternalTrackEnded();
        } else if (code == 1 && !widget.controller.isPlaying) {
          widget.controller.setExternalPlaying(true);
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
      if (_playerReady) {
        ctrl.runJavaScript('window.songssLoad(${jsonEncode(nextVid)});');
      } else {
        ctrl.loadRequest(_playerUri(nextVid));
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
      if (_playerReady) {
        _webCtrl!.runJavaScript(
          'window.songssLoad(${jsonEncode(widget.videoId)});',
        );
      } else {
        _webCtrl!.loadRequest(_playerUri(widget.videoId));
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
    if (_webCtrl == null) {
      final track = widget.controller.currentTrack;
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(track.coverAsset, fit: BoxFit.cover),
            Container(color: Colors.black54),
            Center(
              child: FilledButton.icon(
                onPressed: () => launchYouTubeLink(
                  context,
                  track.youtubeMusicUrl,
                  track.title,
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Full Song Player'),
              ),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        color: const Color(0xFF0B1010),
        child: WebViewWidget(controller: _webCtrl!),
      ),
    );
  }
}
