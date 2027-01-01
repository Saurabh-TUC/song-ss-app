# Song.ss v2.0 — Full-Length Music App

A **Spotify × JioSaavn × Gaana**-inspired mobile & web music app built with **Flutter**, featuring **44 verified full-length official songs** (Hindi 1951–2026, Haryanvi, Bhojpuri, Punjabi & English), a **persistent embedded YouTube IFrame Player** that keeps playing seamlessly while browsing every tab, synced lyrics, spectrum visualizer, live radio stations, podcasts, caller tunes, 5-band equalizer, sleep timer, and Drive Mode.

## Live Links
- **Live Web App:** https://saurabh-tuc.github.io/song-ss-app/
- **Android APK Download (v2.0.0 · Build 5):** https://saurabh-tuc.github.io/song-ss-app/downloads/Song.ss.apk
- **Player Wrapper:** https://saurabh-tuc.github.io/song-ss-app/player.html

## UI Screenshots

| Home | Now Playing | Search |
| :---: | :---: | :---: |
| <img src="screenshots/01_home.png" width="240" alt="Song.ss Home Screen" /> | <img src="screenshots/02_now_playing.png" width="240" alt="Song.ss Now Playing Screen" /> | <img src="screenshots/03_search.png" width="240" alt="Song.ss Search Screen" /> |

| Radio & Podcasts | Your Library | Profile & Settings |
| :---: | :---: | :---: |
| <img src="screenshots/04_radio.png" width="240" alt="Song.ss Radio Screen" /> | <img src="screenshots/05_library.png" width="240" alt="Song.ss Library Screen" /> | <img src="screenshots/06_profile.png" width="240" alt="Song.ss Profile Screen" /> |

## What's New in v2.0.0
- **No 30-Second Cutoff on Catalog Songs:** All **44/44** built-in tracks map to verified official YouTube video IDs (Hindi 1951–2026, Haryanvi 1954–2026, Bhojpuri 1963–2026, Punjabi & English global hits) and play complete full-length official audio via the **official YouTube IFrame Player API**.
- **Persistent Spotify-Style Player:** A single `YouTubeFullPlayerView` stays mounted inside [`MainShell`](lib/screens/main_shell.dart). When you minimize **Now Playing**, it smoothly shrinks into the **MiniPlayer** thumbnail slot so playback continues uninterrupted across **Home, Search, Radio, Library, and Profile** (and across **Player / Lyrics / Spectrum** views).
- **Full-Length Web + Android Support:**
  - **Android/iOS:** Native `webview_flutter` loading our HTTPS origin wrapper (`player.html`) with two-way JS bridge (`SongssBridge`).
  - **Web:** Native `HtmlElementView` iframe player ([`youtube_full_player_web.dart`](lib/widgets/youtube_full_player_web.dart)) with two-way `postMessage` sync.
- **Spotify-Grade Obsidian UI:** Borderless charcoal surfaces (`#0A0A0A` / `#121212` / `#1E1E1E`), `#1DB954` emerald green accents, dynamic album-tinted ambient gradients, real YouTube HQ album art with offline fallback, pill filters, crisp white search bar, and clean `TrackArtwork` fallback on embed errors.
- **All Core Music Features:**
  - Era (`1950s`–`2020s`) & Language filtering (`Hindi`, `Haryanvi`, `Bhojpuri`, `Punjabi`, `English`)
  - Live **YouTube Data API v3** sync (optional API key for unlimited new full-length releases; keyless fallback clearly badged `30S`)
  - Synced lyrics/credits viewer, Spectrum visualizer, Drive Mode (`Car`), Caller Tune preview, 5-Band Equalizer, Sleep Timer, Playback Speed, Shuffle & Repeat (off/all/one), Queue reorder, Playlist creation, Liked Songs, Offline Collection, Dark/Light themes, and **Song.ss Wrapped** stats.

## Build & Verify
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
flutter build web --base-href "/song-ss-app/" --no-wasm-dry-run
```

## Notes
- **Android APK signing:** Signed with the standard Android debug certificate so v2.0.0 (`versionCode=5`) installs cleanly over earlier v1.0.x builds (`com.songss.song_ss`).
- **YouTube embed policy:** Screen-off background playback and regional embed availability are governed by YouTube's official player policies; any embed-restricted track shows a crisp album-art fallback with a one-tap **Play Full Song on YT Music** button.
