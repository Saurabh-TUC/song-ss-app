# Song.ss v2.4 — Android Music App

An **Android-first**, Spotify-style music app built with **Flutter** featuring **Global Multi-Source Sync** (**Audius 150+ Full MP3 · Deezer Global Charts · Jamendo · Spotify SDK/Web API · YouTube & YouTube Music · Internet Archive · JioSaavn / Gaana**), a **supercharged Global Search**, a **Midnight Velvet + Electric Mint** theme, **in-app GitHub APK Update button**, and **Android screen-lock playback**.

## Download for Android
- **Direct APK Download (v2.4.0 · Build 9):** https://saurabh-tuc.github.io/song-ss-app/downloads/Song.ss.apk
- *(Installs directly over earlier versions — `com.songss.song_ss`, `versionCode=9`)*
- *(GitHub Pages also hosts `player.html` and `version.json` for in-app playback and the Settings **Update** button.)*

## Integrated Music Streaming Sources (v2.4.0)

| Source | Catalog / Style | Audio Length | Login / Key | Cost | Screen-Lock MP3 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Audius** | Global Trending (`week`/`month`), Pop, Hip-Hop, Electronic, R&B, Latin, Hindi, Bollywood, Punjabi, Haryanvi, Bhojpuri, Tamil, Telugu, K-Pop, Lo-Fi, Devotional | **Full-Length MP3** | No | Free | **Yes** |
| **Deezer** | Global Commercial Top Charts & Search (HQ covers) | 30s preview (+ full via YT/Spotify) | No | Free | No (30s preview) |
| **iTunes Search** | Global fallback catalog (CORS-friendly) | 30s AAC preview | No | Free | No (30s preview) |
| **Jamendo** | Independent / Royalty-Free MP3 (v3.0 API) | **Full-Length MP3** | Free Client ID (`devportal.jamendo.com`) | Free (Non-commercial) | **Yes** |
| **Spotify SDK / Web API** | Mainstream Commercial | **Premium Users** | Yes (Client ID / OAuth token) | Free API / Premium playback | Opens Spotify |
| **YouTube & YT Music** | Worldwide Official Songs & Videos | **Full-Length** (44 built-in + zero-key link import) | Optional YouTube Data API v3 key | Free | Pauses on screen lock per YT policy |
| **Internet Archive** | Open / Public-Domain Classical & Audio MP3 | **Full-Length MP3** | No | Free | **Yes** |
| **JioSaavn & Gaana** | DRM-protected commercial catalogs | Direct app launch | Official app | Free / Sub | Handled by official app |

## UI Screenshots (v2.4.0 — Midnight Velvet + Mint)

| Clean Home + Global Catalog | Enhanced Search | All Music Sources Hub |
| :---: | :---: | :---: |
| <img src="screenshots/01_home.png" width="240" alt="Song.ss Clean Home Screen" /> | <img src="screenshots/03_search.png" width="240" alt="Song.ss Enhanced Search" /> | <img src="screenshots/08_sources_hub.png" width="240" alt="Song.ss All Music Sources Hub" /> |

| Settings + Update Button | Now Playing (Full Song) | Screen-Lock Ready (Full MP3) |
| :---: | :---: | :---: |
| <img src="screenshots/06_profile.png" width="240" alt="Song.ss Settings & Update Button" /> | <img src="screenshots/02_now_playing.png" width="240" alt="Song.ss Now Playing" /> | <img src="screenshots/07_lockscreen_catalog.png" width="240" alt="Song.ss Lock-Screen Ready" /> |

## What's New in v2.4.0
1. **Massive Global Sync (Zero API Key):** Launch & **Sync All** now pull **150+ unique full-length MP3 tracks** from Audius across worldwide charts, genres, and languages (Hindi, Bollywood, Punjabi, Haryanvi, Bhojpuri, Tamil, Telugu, Pop, Hip-Hop, Electronic, R&B, Latin, K-Pop, Lo-Fi, Devotional) plus **Deezer Global Top Charts** — alongside Archive, Jamendo, Spotify, and YouTube.
2. **Enhanced Global Search:**
   - **Multi-word relevance scoring** across title, artist, album, language, genre, year/era, and lyrics.
   - **Source filter pills** (`All`, `Full MP3 · Lock`, `YouTube`, `Global 30s`, `Jamendo`, `Spotify`, `Archive`) + **Sort menu** (`Best Match`, `Newest First`, `Longest First`, `Title A–Z`).
   - **Result breakdown bar** showing exact counts for Lock-Screen MP3, YouTube, and Global 30s matches.
   - **YouTube / YT Music link auto-detect** right inside the Search bar (paste any link → instant green **Play Full Song in Song.ss** card!).
   - **Persistent deletable Search History** (`SharedPreferences`) + **Trending Global Searches** chips.
   - **Automatic multi-source fan-out** across Audius, Deezer (with iTunes fallback), Archive, Jamendo, Spotify, and YouTube.

## Privacy & Licensing Notes
- No API keys, OAuth tokens, or secrets are embedded in this public repository — credentials you enter stay on your Android device only.
- Song.ss never scrapes, rips, or bypasses DRM on YouTube, Spotify, JioSaavn, or Gaana.
