# Song.ss v2.1 — Full-Length Music App with Screen-Lock Playback

A **Spotify × JioSaavn × Gaana**-inspired mobile & web music app built with **Flutter**, combining:
- **100+ instant full-length songs on launch** (**44** curated official YouTube tracks spanning Hindi 1951–2026, Haryanvi, Bhojpuri, Punjabi & English + **60+ live open full-length MP3 tracks** from **Audius**!)
- **Live search across millions of open full-length tracks** via Audius (zero API key) + optional **YouTube Data API v3**
- **One-tap cross-platform search & launch** for **Spotify**, **JioSaavn**, **Gaana**, and **YouTube Music**
- **True Android screen-lock & notification playback** (`audio_service` Foreground Media Service + `WAKE_LOCK` + `AudioSession`) for direct full-length MP3 streams!

## Live Links
- **Live Web App:** https://saurabh-tuc.github.io/song-ss-app/
- **Android APK Download (v2.1.0 · Build 6):** https://saurabh-tuc.github.io/song-ss-app/downloads/Song.ss.apk
- **Player Wrapper:** https://saurabh-tuc.github.io/song-ss-app/player.html

## UI Screenshots

| Home (100+ Full Songs) | Now Playing | Search (Spotify / JioSaavn / Gaana / YT) |
| :---: | :---: | :---: |
| <img src="screenshots/01_home.png" width="240" alt="Song.ss Home Screen" /> | <img src="screenshots/02_now_playing.png" width="240" alt="Song.ss Now Playing Screen" /> | <img src="screenshots/03_search.png" width="240" alt="Song.ss Search Screen" /> |

| Screen-Lock Ready (Full MP3) | Radio & Podcasts | Profile & Multi-Platform Hub |
| :---: | :---: | :---: |
| <img src="screenshots/07_lockscreen_catalog.png" width="240" alt="Song.ss Lock-Screen Ready Section" /> | <img src="screenshots/04_radio.png" width="240" alt="Song.ss Radio Screen" /> | <img src="screenshots/06_profile.png" width="240" alt="Song.ss Profile Screen" /> |

## What's New in v2.1.0
- **Beyond 44 Tracks (Keyless Full-Length Live Catalog):** Added [`AudiusMusicService`](lib/services/audius_music_service.dart) (`https://api.audius.co/v1`). Song.ss automatically loads **60+ live full-length MP3 tracks** (Trending, Hindi, Punjabi, Haryanvi, Bhojpuri) on startup alongside the 44 verified official YouTube tracks — and **Search** queries Audius live for full-length songs.
- **Screen-Lock / Background Audio Playback:** Integrated `audio_service` + `audio_session` with [`SongSsAudioHandler`](lib/services/songss_audio_handler.dart), `AudioServiceActivity`, `WAKE_LOCK`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `POST_NOTIFICATIONS`, and lock-screen Play/Pause/Next/Prev/Seek controls. All direct full-length MP3 streams (`LOCK · FULL`) keep playing seamlessly when the phone screen is locked!
- **Multi-Platform Launch Strip:** Search & Track Options include one-tap deep links to **Spotify**, **JioSaavn**, **Gaana**, and **YouTube Music** so any DRM-protected song opens instantly in its official platform.
- **Clean Typography & Ordering:** Curated 1950–2026 classics stay pinned cleanly at the top of Home, while live Audius titles strip underscores and percent-escapes automatically.
- **Honest Preview Handling:** Apple iTunes fallback tracks (if ever used) are clearly badged `30S`, capped at `30s` duration, and use `ReleaseMode.stop`.

## Transparency Note
- Direct full-length **Audius MP3 streams** keep playing with the screen locked on Android with zero subscription or API key.
- **Official YouTube embeds** play complete songs inside the app (and across tabs via the persistent player), and pause on screen-lock per YouTube's Terms of Service unless using YouTube Premium.
- DRM-protected full catalogs from **Spotify, JioSaavn, and Gaana** cannot be legally ripped or scraped into a third-party app; Song.ss provides instant one-tap links into those official platforms instead.
