# Song.ss ready-to-upload playback patch

## Included replacement files
Copy the `lib/` folder from this ZIP into the root of your existing Flutter repository and allow the two files to be replaced:

- `lib/services/itunes_music_service.dart`
- `lib/services/audio_playback_service.dart`

## What this patch changes
1. Correctly labels Apple's iTunes results as 30-second previews.
2. Uses a 30-second duration for those preview entries instead of the full album-track duration returned by the catalog.
3. Stops audio at the end of a preview instead of looping the same excerpt repeatedly.
4. Keeps the existing YouTube full-song route in your current app untouched.

## Important limitation
This does NOT unlock full-length songs from Apple's preview URLs. Full-track playback still requires a provider that grants playback rights, or the existing official YouTube IFrame route for tracks with a YouTube video ID. Do not describe iTunes previews as full songs.

## Apply and test
From the repository root:

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Then test:
- Play an iTunes-sourced result: it should be identified as a 30-sec preview and should not loop.
- Play a track with a valid YouTube video ID: it should continue through the app's existing embedded YouTube player.

This patch changes playback-source behaviour only. It is not a full redesign of the app screens. The included `design/songss_ui_concept.png` is a visual concept reference, not a screenshot captured from a running build.
