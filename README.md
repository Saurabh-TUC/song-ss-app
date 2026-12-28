# Song.ss

A mobile-first music streaming app inspired by **Spotify**, **JioSaavn**, and **Gaana** — featuring curated **Hindi, Haryanvi, and Bhojpuri** music spanning **1950–2026**, live **YouTube Data API v3** sync, synced lyrics, radio, podcasts, caller tunes, 5-band EQ, and more.

## Live App & Android APK

- **Web App (GitHub Pages)**: [https://saurabh-tuc.github.io/song-ss-app/](https://saurabh-tuc.github.io/song-ss-app/)
- **Android APK Download**: [Download `Song.ss.apk` (49.9 MB)](https://saurabh-tuc.github.io/song-ss-app/downloads/Song.ss.apk)

## Key Features

- **1950–2026 Catalog & Era Filters**: Browse **Hindi**, **Haryanvi**, and **Bhojpuri** music (plus Punjabi, English, Tamil, Telugu, Classical) filtered by decade (`1950s`–`2020s`)
- **Official YouTube & YouTube Music Sync**: Connect your own **YouTube Data API v3** key (under **Profile → YouTube & YT Music Sync** or via `--dart-define=YOUTUBE_API_KEY=...`) to search, paginate, and pull fresh releases dynamically
- **Full-Screen Now Playing**: Cover / Spectrum Visualizer / Synced Karaoke Lyrics switcher, English translation toggle, Car / Drive Mode, Shuffle, Repeat (`off` / `all` / `one`), Playback Speed (`0.75x–2.0x`), Queue reorder, and Share Lyric Card
- **JioSaavn & Gaana Highlights**: One-tap Caller Tune activation, 24/7 Live FM Radio stations, Podcasts with episode progress bars, Offline Downloads manager, and Song.ss Sound ID
- **Audio & Personalization**: 5-band Equalizer (6 presets + custom sliders), Sleep Timer, Audio Quality selector (`64k` to `Lossless HD`), Dark/Light mode, Song.ss Wrapped stats, and custom playlists

## Run Locally

```bash
flutter pub get
flutter test
flutter run

# Optional: pass a YouTube Data API v3 key at build time
flutter run --dart-define=YOUTUBE_API_KEY=YOUR_KEY
```

## Build Android APK

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`
