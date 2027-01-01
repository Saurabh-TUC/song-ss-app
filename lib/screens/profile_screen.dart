import 'package:material_ui/material_ui.dart';

import '../data/seed_catalog.dart';
import '../services/app_update_service.dart';
import '../state/player_controller.dart';
import '../widgets/shared_modals.dart';
import '../widgets/track_artwork.dart';

/// Android-first Settings & Profile screen featuring a direct **Update App**
/// button backed by GitHub Pages (`version.json` → `Song.ss.apk`),
/// Multi-Platform Sync hub, Audio Quality, 5-Band EQ, Sleep Timer, and Theme.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.controller});

  final PlayerController controller;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final callerTune = controller.trackById(controller.callerTuneTrackId);
    final fullCount = controller.allTracks.where((t) => t.isFullLength).length;
    final lockCount =
        controller.allTracks.where((t) => t.supportsLockScreen).length;
    final updateInfo = controller.latestUpdateInfo;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      children: [
        // Profile Header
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
                    'Song.ss for Android',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'v$kAppVersion (Build $kAppBuildNumber) · $fullCount songs',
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
              tooltip: 'Toggle Dark/Light Theme',
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Direct GitHub Repo App Updater Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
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
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.system_update_rounded,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'App Updates (GitHub)',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            controller.isCheckingUpdate
                                ? 'Checking GitHub for new APK…'
                                : controller.lastUpdateError != null
                                    ? 'Could not check: ${controller.lastUpdateError}'
                                    : updateInfo == null
                                        ? 'Installed: v$kAppVersion · Build $kAppBuildNumber'
                                        : updateInfo.isUpdateAvailable
                                            ? 'New version available: v${updateInfo.latestVersion} (Build ${updateInfo.latestBuild})!'
                                            : 'Up to date (v${updateInfo.latestVersion} · Build ${updateInfo.latestBuild})',
                            style: TextStyle(
                              fontSize: 12,
                              color: updateInfo?.isUpdateAvailable == true
                                  ? cs.primary
                                  : cs.onSurface.withValues(alpha: 0.65),
                              fontWeight: updateInfo?.isUpdateAvailable == true
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: cs.onPrimary,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: controller.isCheckingUpdate
                          ? null
                          : () async {
                              final info = await controller.checkForAppUpdate();
                              if (!context.mounted) return;
                              if (info == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Could not reach update server. Check internet.',
                                    ),
                                  ),
                                );
                              } else if (info.isUpdateAvailable) {
                                await launchYouTubeLink(
                                  context,
                                  info.downloadUrl,
                                  'Song.ss v${info.latestVersion} APK',
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'You are on the latest version (v${info.latestVersion})!',
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: controller.isCheckingUpdate
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            )
                          : Icon(
                              updateInfo?.isUpdateAvailable == true
                                  ? Icons.download_rounded
                                  : Icons.refresh_rounded,
                              size: 18,
                            ),
                      label: Text(
                        updateInfo?.isUpdateAvailable == true
                            ? 'Download v${updateInfo!.latestVersion} APK'
                            : 'Update',
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () => launchYouTubeLink(
                        context,
                        kApkDownloadUrl,
                        'Song.ss Latest APK',
                      ),
                      icon: const Icon(Icons.android_rounded, size: 17),
                      label: const Text('Latest APK'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () => launchYouTubeLink(
                        context,
                        kRepoUrl,
                        'GitHub Repository',
                      ),
                      icon: const Icon(Icons.code_rounded, size: 17),
                      label: const Text('Repo'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Multi-Platform & Lock-Screen Hub
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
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
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.sync_rounded, color: cs.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'All Music Sources · Sync Hub',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            '$lockCount Lock-Screen MP3 (Audius/Jamendo/Archive) · '
                            '${controller.spotifyService.isConnected ? "Spotify On" : "Spotify Ready"} · '
                            '${controller.youtubeService.hasApiKey ? "YT Key On" : "YT Link Ready"}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () =>
                          showYouTubeSyncSheet(context, controller),
                      icon: const Icon(Icons.hub_rounded, size: 17),
                      label: const Text('All Sources'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () =>
                          showPasteYouTubeLinkSheet(context, controller),
                      icon: const Icon(Icons.link_rounded, size: 17),
                      label: const Text('Paste YT Link'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Stream full-length songs from Audius, Jamendo & Internet Archive '
                  'with Android screen-lock controls. Connect Spotify (Premium for full '
                  'playback) or YouTube Data API v3 once to search & sync globally.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: cs.onSurface.withValues(alpha: 0.62),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Listening Pulse / Wrapped
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Song.ss Wrapped',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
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
                const SizedBox(height: 12),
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
        const SizedBox(height: 14),

        // Active Caller Tune
        Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: TrackArtwork(
              track: callerTune,
              controller: controller,
              width: 46,
              height: 46,
              borderRadius: 10,
            ),
            title: Text(
              'Caller Tune · ${callerTune.title}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            subtitle: Text(callerTune.artist),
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

        // Audio & Playback Settings
        Card(
          child: Column(
            children: [
              ListTile(
                title: const Text(
                  'Audio Quality',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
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
                value: controller.gapless,
                onChanged: (_) => controller.toggleGapless(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text(
                  'Autoplay Similar',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                value: controller.autoplaySimilar,
                onChanged: (_) => controller.toggleAutoplaySimilar(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text(
                  'Normalize Volume',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                value: controller.normalizeVolume,
                onChanged: (_) => controller.toggleNormalizeVolume(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text(
                  'Explicit Content Filter',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                value: controller.explicitFilter,
                onChanged: (_) => controller.toggleExplicitFilter(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Global Languages Preference
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Preferred Languages',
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
          borderRadius: BorderRadius.circular(12),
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
