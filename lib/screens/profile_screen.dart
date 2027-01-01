import 'package:material_ui/material_ui.dart';

import '../data/seed_catalog.dart';
import '../state/player_controller.dart';
import '../widgets/shared_modals.dart';
import '../widgets/track_artwork.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.controller});

  final PlayerController controller;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final callerTune = controller.trackById(controller.callerTuneTrackId);
    final fullCount = controller.allTracks.where((t) => t.isFullLength).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 54,
                height: 54,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Song.ss v2.1',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '$fullCount full songs · Lock-screen MP3 enabled',
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              onPressed: controller.toggleThemeMode,
              icon: Icon(
                controller.themeMode == ThemeMode.dark
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
              ),
              tooltip: 'Toggle theme',
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Song.ss Wrapped Insights
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LISTENING PULSE',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: cs.primary,
                          ),
                        ),
                        const Text(
                          'Song.ss Wrapped',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${controller.streakDays}-day streak',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: cs.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _StatBox(
                      value: '${controller.minutesListened}',
                      label: 'Minutes',
                    ),
                    const SizedBox(width: 8),
                    _StatBox(
                      value: '${controller.tracksPlayedCount}',
                      label: 'Tracks',
                    ),
                    const SizedBox(width: 8),
                    _StatBox(value: '$fullCount', label: 'Full Songs'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Active Caller Tune
        Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: TrackArtwork(
              track: callerTune,
              controller: controller,
              width: 48,
              height: 48,
              borderRadius: 8,
            ),
            title: Text(
              'Caller Tune · ${callerTune.title}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            subtitle: Text('${callerTune.artist} · Tap to preview'),
            trailing: FilledButton.tonal(
              onPressed: () {
                controller.previewCallerTune();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content:
                        Text('Previewing Caller Tune: ${callerTune.title}'),
                  ),
                );
              },
              child: const Text('Preview'),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Multi-Platform & Lock-Screen Playback Hub
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.lock_open_rounded, color: cs.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Multi-Platform & Lock-Screen Audio',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '${controller.allTracks.where((t) => t.supportsLockScreen).length} Audius MP3 (lock-screen) · 44 YouTube Official',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: Colors.black,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () =>
                          showYouTubeSyncSheet(context, controller),
                      child: const Text('Sync'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Audius full MP3 tracks keep playing with screen locked and show '
                  'Android lock-screen controls (Play/Pause/Next/Prev). '
                  'Spotify, JioSaavn & Gaana open directly for DRM-protected catalogs.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: cs.onSurface.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      label: const Text('Spotify ↗'),
                      onPressed: () => launchYouTubeLink(
                        context,
                        'https://open.spotify.com/',
                        'Spotify',
                      ),
                    ),
                    ActionChip(
                      label: const Text('JioSaavn ↗'),
                      onPressed: () => launchYouTubeLink(
                        context,
                        'https://www.jiosaavn.com/',
                        'JioSaavn',
                      ),
                    ),
                    ActionChip(
                      label: const Text('Gaana ↗'),
                      onPressed: () => launchYouTubeLink(
                        context,
                        'https://gaana.com/',
                        'Gaana',
                      ),
                    ),
                    ActionChip(
                      label: const Text('YT Music ↗'),
                      onPressed: () => launchYouTubeLink(
                        context,
                        'https://music.youtube.com/',
                        'YouTube Music',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Audio & Playback Preferences
        Card(
          child: Column(
            children: [
              ListTile(
                title: const Text(
                  'Audio Quality',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Streaming quality mode'),
                trailing: DropdownButton<String>(
                  value: controller.audioQuality,
                  underline: const SizedBox.shrink(),
                  items: kAudioQualities
                      .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) controller.setAudioQuality(v);
                  },
                ),
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text(
                  '5-Band Equalizer',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('Preset: ${controller.eqPreset}'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showEqualizerSheet(context, controller),
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text(
                  'Sleep Timer',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  controller.sleepTimerSeconds > 0
                      ? '${(controller.sleepTimerSeconds / 60).ceil()}m remaining'
                      : controller.sleepEndOfTrack
                          ? 'End of current track'
                          : 'Off',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showSleepTimerSheet(context, controller),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text(
                  'Gapless Playback',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Seamless transitions between tracks'),
                value: controller.gapless,
                onChanged: (_) => controller.toggleGapless(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text(
                  'Autoplay Similar',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Keep music playing automatically'),
                value: controller.autoplaySimilar,
                onChanged: (_) => controller.toggleAutoplaySimilar(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text(
                  'Normalize Volume',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Balanced loudness across albums'),
                value: controller.normalizeVolume,
                onChanged: (_) => controller.toggleNormalizeVolume(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text(
                  'Explicit Content Filter',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Hide tracks marked explicit'),
                value: controller.explicitFilter,
                onChanged: (_) => controller.toggleExplicitFilter(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Preferred Music Languages
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Music Languages',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kLanguages.where((l) => l != 'All').map((lang) {
                    final active = controller.preferredLanguages.contains(lang);
                    return FilterChip(
                      label: Text(lang),
                      selected: active,
                      showCheckmark: false,
                      onSelected: (_) =>
                          controller.togglePreferredLanguage(lang),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                color: cs.onSurface.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
