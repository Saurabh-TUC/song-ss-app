import 'package:material_ui/material_ui.dart';

import '../data/seed_catalog.dart';
import '../state/player_controller.dart';
import '../widgets/shared_modals.dart';
import '../widgets/track_artwork.dart';
import '../widgets/track_tile.dart';
import 'radio_screen.dart';

/// Clean, airy, Android-first Home screen for Song.ss v2.2.
/// Replaces stacked filter rows with a single slim bar + Filter sheet,
/// a prominent labeled Sync pill right in the header, a 2×2 Quick Grid,
/// a Play Any YouTube Link shortcut, and crisp carousels.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.onOpenNowPlaying,
  });

  final PlayerController controller;
  final VoidCallback onOpenNowPlaying;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => ListenableBuilder(
        listenable: controller,
        builder: (_, _) {
          final cs = Theme.of(ctx).colorScheme;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filter Music',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          controller.setLanguage('All');
                          controller.setDecade('All Eras');
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'LANGUAGE / REGION',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: cs.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kLanguages.map((lang) {
                      final active = controller.selectedLanguage == lang;
                      return ChoiceChip(
                        label: Text(lang),
                        selected: active,
                        showCheckmark: false,
                        onSelected: (_) => controller.setLanguage(lang),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'ERA / DECADE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: cs.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kDecades.map((era) {
                      final active = controller.selectedDecade == era;
                      return ChoiceChip(
                        label: Text(era),
                        selected: active,
                        showCheckmark: false,
                        onSelected: (_) => controller.setDecade(era),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Apply'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final catalog = controller.filteredCatalog;
    final quickPicks = catalog.take(4).toList();
    final charts = [...catalog]
      ..sort((a, b) => a.trendRank.compareTo(b.trendRank));
    final lockScreenTracks =
        controller.allTracks.where((t) => t.supportsLockScreen).toList();
    final heroTrack = controller.currentTrack;
    final hasCustomFilter = controller.selectedLanguage != 'All' ||
        controller.selectedDecade != 'All Eras';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.24, 0.45],
          colors: [
            isDark
                ? Color.alphaBlend(
                    heroTrack.accentColor.withValues(alpha: 0.30),
                    const Color(0xFF090B0E),
                  )
                : Color.alphaBlend(
                    heroTrack.accentColor.withValues(alpha: 0.12),
                    cs.surface,
                  ),
            Theme.of(context).scaffoldBackgroundColor,
            Theme.of(context).scaffoldBackgroundColor,
          ],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          // Clean Brand Header with prominent Sync pill
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  'assets/images/app_icon.png',
                  width: 38,
                  height: 38,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _greeting(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      controller.isLoadingLiveCatalog
                          ? 'Syncing full-length tracks…'
                          : '${controller.allTracks.length} songs ready',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurface.withValues(alpha: 0.62),
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: cs.primary,
                  foregroundColor: cs.onPrimary,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                ),
                onPressed: () => showYouTubeSyncSheet(context, controller),
                icon: controller.isSyncingYouTube
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.black,
                        ),
                      )
                    : const Icon(Icons.sync_rounded, size: 17),
                label: const Text(
                  'Sync',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: () => showNotificationsSheet(context, controller),
                icon: const Icon(Icons.notifications_outlined, size: 22),
                tooltip: 'Notifications',
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Single clean filter row (no clutter!)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ...['All', 'Music', 'Podcasts', 'Radio'].map((f) {
                  final active = controller.homeFilter == f;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: active,
                      showCheckmark: false,
                      onSelected: (_) => controller.setHomeFilter(f),
                    ),
                  );
                }),
                ActionChip(
                  avatar: Icon(
                    Icons.tune_rounded,
                    size: 16,
                    color: hasCustomFilter ? cs.primary : cs.onSurface,
                  ),
                  label: Text(
                    hasCustomFilter
                        ? '${controller.selectedLanguage} · ${controller.selectedDecade}'
                        : 'Filter',
                  ),
                  onPressed: () => _showFilterSheet(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          if (controller.homeFilter == 'Podcasts')
            PodcastListSection(
              controller: controller,
              onOpenNowPlaying: onOpenNowPlaying,
            )
          else if (controller.homeFilter == 'Radio')
            RadioStationGrid(controller: controller)
          else ...[
            // Clean 2×2 Quick Picks Grid
            if (quickPicks.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(Icons.music_off_rounded,
                          size: 36, color: cs.primary),
                      const SizedBox(height: 8),
                      Text(
                        'No local matches for ${controller.selectedLanguage} · ${controller.selectedDecade}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () =>
                            showYouTubeSyncSheet(context, controller),
                        icon: const Icon(Icons.sync_rounded),
                        label: const Text('Sync from YouTube / Audius'),
                      ),
                    ],
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: quickPicks.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 60,
                ),
                itemBuilder: (_, idx) {
                  final t = quickPicks[idx];
                  final current =
                      controller.currentTrackId == t.id && controller.isPlaying;
                  return Material(
                    color: isDark
                        ? const Color(0xFF171C24)
                        : cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => controller.playTrack(t.id),
                      child: Row(
                        children: [
                          TrackArtwork(
                            track: t,
                            controller: controller,
                            width: 60,
                            height: 60,
                            borderRadius: 0,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              t.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                                color: current ? cs.primary : cs.onSurface,
                              ),
                            ),
                          ),
                          if (current)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Icon(
                                Icons.equalizer_rounded,
                                size: 16,
                                color: cs.primary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 20),

            // Play ANY song from YouTube / YT Music — clean shortcut card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: cs.primary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.play_circle_filled_rounded,
                            color: cs.primary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Play Any Song on YouTube',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Paste any YouTube / YT Music link or sync live',
                                style: TextStyle(
                                  fontSize: 12,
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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                          ),
                          onPressed: () =>
                              showPasteYouTubeLinkSheet(context, controller),
                          icon: const Icon(Icons.link_rounded, size: 17),
                          label: const Text('Paste YT Link'),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                          ),
                          onPressed: () => controller.setTab(1),
                          icon: const Icon(Icons.search_rounded, size: 17),
                          label: const Text('Search All'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Screen-Lock Ready (Full MP3) Carousel
            if (lockScreenTracks.isNotEmpty) ...[
              Row(
                children: [
                  Icon(Icons.lock_open_rounded, size: 17, color: cs.primary),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Screen-Lock Ready',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  Text(
                    '${lockScreenTracks.length} live',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 178,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: lockScreenTracks.take(15).length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final lt = lockScreenTracks[idx];
                    return SizedBox(
                      width: 132,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => controller.playTrack(lt.id),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                TrackArtwork(
                                  track: lt,
                                  controller: controller,
                                  width: 132,
                                  height: 132,
                                  borderRadius: 12,
                                ),
                                Positioned(
                                  left: 7,
                                  top: 7,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.72),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      PlayerController.formatDuration(
                                        lt.durationSeconds,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              lt.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              lt.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: cs.onSurface.withValues(alpha: 0.62),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Made For You
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Made For You',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => controller.setTab(3),
                  child: const Text('See all'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 192,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: controller.playlists.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, idx) {
                  final pl = controller.playlists[idx];
                  final firstTrack = controller.trackById(pl.trackIds.first);
                  return SizedBox(
                    width: 142,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        controller.playPlaylist(pl.id);
                        onOpenNowPlaying();
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              TrackArtwork(
                                track: firstTrack,
                                controller: controller,
                                width: 142,
                                height: 142,
                                borderRadius: 12,
                              ),
                              Positioned(
                                right: 8,
                                bottom: 8,
                                child: CircleAvatar(
                                  radius: 18,
                                  backgroundColor: cs.primary,
                                  foregroundColor: cs.onPrimary,
                                  child: const Icon(
                                    Icons.play_arrow_rounded,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Text(
                            pl.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${pl.trackIds.length} songs · ${pl.mood}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurface.withValues(alpha: 0.62),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            // Trending Now (clean 6-track list)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Song.ss Hot Charts',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Top 6',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...charts.take(6).toList().asMap().entries.map(
                  (entry) => TrackTile(
                    track: entry.value,
                    controller: controller,
                    rank: entry.key + 1,
                  ),
                ),
          ],
        ],
      ),
    );
  }
}
