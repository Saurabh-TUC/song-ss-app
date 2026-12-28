import 'package:material_ui/material_ui.dart';

import '../data/seed_catalog.dart';
import '../state/player_controller.dart';
import '../widgets/shared_modals.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.controller});

  final PlayerController controller;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final callerTune = controller.trackById(controller.callerTuneTrackId);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: cs.primary,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Center(
                child: Text(
                  'S',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: cs.onPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Song.ss Member',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                  Text(
                    'Hi-Fi Audio · ${controller.preferredLanguages.length} Languages',
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              onPressed: controller.toggleThemeMode,
              icon: Icon(controller.themeMode == ThemeMode.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded),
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
                          'Your Listening Pulse',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: cs.primary,
                          ),
                        ),
                        const Text('Song.ss Wrapped',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800)),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${controller.streakDays}-day streak',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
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
                    const _StatBox(value: 'Hindi', label: 'Top Lang'),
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
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(callerTune.coverAsset,
                  width: 48, height: 48, fit: BoxFit.cover),
            ),
            title: Text(
              'Active Caller Tune · ${callerTune.title}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            subtitle: Text('${callerTune.artist} · 30s chorus hook'),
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
        const SizedBox(height: 14),

        // YouTube & YouTube Music Live Sync
        Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.play_circle_filled_rounded,
                  color: Color(0xFFEF4444)),
            ),
            title: const Text(
              'YouTube & YT Music Sync',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            subtitle: Text(
              controller.youtubeService.hasApiKey
                  ? '${controller.syncedYouTubeTracks.length} live tracks synced (1950–2026)'
                  : 'Connect YouTube Data API v3 key for live updates',
            ),
            trailing: FilledButton.tonal(
              onPressed: () => showYouTubeSyncSheet(context, controller),
              child: const Text('Sync'),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Audio & Playback Preferences
        Card(
          child: Column(
            children: [
              ListTile(
                title: const Text('Audio Quality',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Streaming & download bitrate'),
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
                title: const Text('5-Band Equalizer',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Preset: ${controller.eqPreset}'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showEqualizerSheet(context, controller),
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text('Sleep Timer',
                    style: TextStyle(fontWeight: FontWeight.w700)),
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
                title: const Text('Gapless Playback',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Seamless transitions between tracks'),
                value: controller.gapless,
                onChanged: (_) => controller.toggleGapless(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Crossfade (4s)',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Blend track endings smoothly'),
                value: controller.crossfade,
                onChanged: (_) => controller.toggleCrossfade(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Normalize Volume',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Balanced loudness across albums'),
                value: controller.normalizeVolume,
                onChanged: (_) => controller.toggleNormalizeVolume(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Autoplay Similar',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Keep music playing after queue ends'),
                value: controller.autoplaySimilar,
                onChanged: (_) => controller.toggleAutoplaySimilar(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Data Saver',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Lower bitrate on cellular data'),
                value: controller.dataSaver,
                onChanged: (_) => controller.toggleDataSaver(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Explicit Content Filter',
                    style: TextStyle(fontWeight: FontWeight.w600)),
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
                const Text('Music Languages',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kLanguages.where((l) => l != 'All').map((lang) {
                    final active = controller.preferredLanguages.contains(lang);
                    return FilterChip(
                      label: Text(lang),
                      selected: active,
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
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Column(
          children: [
            Text(value,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    fontSize: 12, color: cs.onSurface.withValues(alpha: 0.65))),
          ],
        ),
      ),
    );
  }
}
