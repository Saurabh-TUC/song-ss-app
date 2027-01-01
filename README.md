# Song.ss v2.2 — Android Music App

An **Android-first**, Spotify-style music app built with **Flutter** featuring a refined **Midnight Velvet + Electric Mint** theme, **clean Home screen**, **prominent Sync button**, **in-app GitHub APK Update button**, **Android screen-lock playback**, and **zero-key YouTube / YouTube Music link playback**.

## Download for Android
- **Direct APK Download (v2.2.0 · Build 7):** https://saurabh-tuc.github.io/song-ss-app/downloads/Song.ss.apk
- *(Installs directly over earlier versions — `com.songss.song_ss`, `versionCode=7`)*
- *(GitHub Pages also hosts `player.html` and `version.json` for in-app playback and the Settings **Update** button.)*

## UI Screenshots (v2.2.0 — Midnight Velvet + Mint)

| Clean Home + Sync Button | Search + YT Link + Platforms | Settings + Update Button |
| :---: | :---: | :---: |
| <img src="screenshots/01_home.png" width="240" alt="Song.ss Clean Home Screen" /> | <img src="screenshots/03_search.png" width="240" alt="Song.ss Search Screen" /> | <img src="screenshots/06_profile.png" width="240" alt="Song.ss Settings & Update Button" /> |

| Now Playing (Full Song) | Screen-Lock Ready (Full MP3) | Radio & Podcasts |
| :---: | :---: | :---: |
| <img src="screenshots/02_now_playing.png" width="240" alt="Song.ss Now Playing" /> | <img src="screenshots/07_lockscreen_catalog.png" width="240" alt="Song.ss Lock-Screen Ready" /> | <img src="screenshots/04_radio.png" width="240" alt="Song.ss Radio Screen" /> |

## What's New in v2.2.0
1. **Direct In-App `Update` Button (`Profile → App Updates`):** Checks `version.json` on GitHub Pages in real time and downloads the newest `Song.ss.apk` directly on your Android phone with one tap.
2. **Play ANY Song from YouTube / YouTube Music (All Languages Worldwide):**
   - **Zero-key `Paste YT Link`:** Copy any `youtube.com`, `youtu.be`, or `music.youtube.com` link and paste it straight into Song.ss — pulls the real title, artist & HQ thumbnail via YouTube's public `oEmbed` API and plays the complete song in-app!
   - **Persistent YouTube Data API v3 Key:** Add your optional key once in **Sync / API Key** (saved permanently via `SharedPreferences`) to search & play all live YouTube & YouTube Music songs inside the app.
   - **Open Global Full-Length Catalog (Audius):** Auto-loads 60+ live trending & regional full-length MP3 tracks on launch and searches live with **screen-lock playback enabled**.
3. **Cleaner Home Screen + Prominent `Sync` Pill:** Replaced stacked pill rows with one clean filter bar + **Filter** modal (18 global & Indian languages + eras `1950s`–`2020s`), a prominent green **Sync** pill in the header, a crisp **2×2 Quick Grid**, and a **Play Any Song on YouTube** shortcut card.
4. **Refined UI & Theme:** Upgraded to the layered **Midnight Velvet + Electric Mint** palette (`#090B0E` / `#171C24` / `#1ED760`), soft pill buttons, mint active nav pill, and cohesive Light Mode.
5. **Android Screen-Lock Playback:** Full foreground media service (`audio_service` + `audio_session` + `WAKE_LOCK`) keeps `LOCK · FULL` MP3 tracks playing continuously with Android lock-screen controls.

## Notes
- YouTube embeds require YouTube's player origin (`player.html`) and pause on screen-lock per YouTube's policy (YouTube Premium is required by YouTube for screen-off YT playback).
- Audius direct MP3 streams (`LOCK · FULL`) keep playing with the Android screen locked with zero API key or subscription.
