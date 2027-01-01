# Song.ss v2.3 — Android Music App

An **Android-first**, Spotify-style music app built with **Flutter** featuring a unified **All Music Streaming Sources Hub** (**Audius · Jamendo · Spotify SDK/Web API · YouTube & YouTube Music · Internet Archive · JioSaavn / Gaana**), a **Midnight Velvet + Electric Mint** theme, **clean Home screen**, **in-app GitHub APK Update button**, and **Android screen-lock playback**.

## Download for Android
- **Direct APK Download (v2.3.0 · Build 8):** https://saurabh-tuc.github.io/song-ss-app/downloads/Song.ss.apk
- *(Installs directly over earlier versions — `com.songss.song_ss`, `versionCode=8`)*
- *(GitHub Pages also hosts `player.html` and `version.json` for in-app playback and the Settings **Update** button.)*

## Integrated Music Streaming Sources (v2.3.0)

| Source | Catalog / Style | Full-Length Audio | Login / Key | Cost | Screen-Lock MP3 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Audius** | Indie / Electronic / Hip-Hop / Global MP3 | **Yes** | No | Free | **Yes** |
| **Jamendo** | Independent / Royalty-Free MP3 (v3.0 API) | **Yes** | Free Client ID (`devportal.jamendo.com`) | Free (Non-commercial) | **Yes** |
| **Spotify SDK / Web API** | Mainstream Commercial | **Premium Users** | Yes (Spotify account + Client ID / OAuth token) | Free (API) / Premium (Full playback) | Opens Spotify |
| **YouTube & YT Music** | Worldwide Official Songs & Videos | **Yes** (44 built-in + unlimited link import) | Optional YouTube Data API v3 key | Free | Pauses on screen lock per YT policy |
| **Internet Archive** | Open / Public-Domain Classical & Audio MP3 | **Yes** | No | Free | **Yes** |
| **JioSaavn & Gaana** | DRM-protected commercial catalogs | Direct app launch | Official app | Free / Sub | Handled by official app |

## UI Screenshots (v2.3.0 — Midnight Velvet + Mint)

| Clean Home + Sync Button | All Music Sources Hub | Settings + Update Button |
| :---: | :---: | :---: |
| <img src="screenshots/01_home.png" width="240" alt="Song.ss Clean Home Screen" /> | <img src="screenshots/08_sources_hub.png" width="240" alt="Song.ss All Music Sources Hub" /> | <img src="screenshots/06_profile.png" width="240" alt="Song.ss Settings & Update Button" /> |

| Search + YT Link + Platforms | Now Playing (Full Song) | Screen-Lock Ready (Full MP3) |
| :---: | :---: | :---: |
| <img src="screenshots/03_search.png" width="240" alt="Song.ss Search Screen" /> | <img src="screenshots/02_now_playing.png" width="240" alt="Song.ss Now Playing" /> | <img src="screenshots/07_lockscreen_catalog.png" width="240" alt="Song.ss Lock-Screen Ready" /> |

## What's New in v2.3.0
1. **Unified `All Music Streaming Sources` Hub:** Tap **Sync** on Home/Search or **All Sources** in Profile to toggle sources on/off, save credentials permanently via `SharedPreferences`, see live track counts per source, and tap **Sync All** to refresh every active platform in parallel.
2. **Jamendo v3.0 Full-Length MP3 Integration:** Paste your free Jamendo Client ID once to search & stream full-length royalty-free MP3 tracks with Android screen-lock playback.
3. **Spotify Web API / OAuth Integration:** Enter your Spotify Client ID (for one-tap OAuth Sign In) and Bearer Access Token to search Spotify's commercial catalog inside Song.ss and open tracks directly on Spotify (full-length commercial playback requires Spotify Premium).
4. **Internet Archive Open Audio Integration:** Zero-key full-length MP3 streaming for open/public-domain music & classical collections with screen-lock support.
5. **Multi-Source Search Fan-Out & Badges:** Live search queries every enabled & connected source simultaneously, tagging tracks clearly as `LOCK · AUDIUS`, `LOCK · JAMENDO`, `LOCK · ARCHIVE`, `SPOTIFY`, `FULL · YT`, or `30S`.

## Privacy & Licensing Notes
- No API keys, OAuth tokens, or secrets are embedded in this public repository — credentials you add are stored locally on your Android device only.
- Song.ss never bypasses DRM or scrapes copyrighted audio streams from YouTube, Spotify, JioSaavn, or Gaana.
