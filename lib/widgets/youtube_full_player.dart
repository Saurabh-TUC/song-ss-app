export 'youtube_full_player_stub.dart'
    if (dart.library.js_interop) 'youtube_full_player_web.dart'
    if (dart.library.io) 'youtube_full_player_mobile.dart';
