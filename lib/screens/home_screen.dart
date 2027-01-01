import 'package:material_ui/material_ui.dart';

import '../data/seed_catalog.dart';
import '../state/player_controller.dart';
import '../widgets/shared_modals.dart';
import '../widgets/track_artwork.dart';
import '../widgets/track_tile.dart';
import 'radio_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final catalog = controller.filteredCatalog;
    final quickPicks = catalog.take(6).toList();
    final charts = [...catalog]
      ..sort((a, b) => a.trendRank.compareTo(b.trendRank));
    final heroTrack = controller.currentTrack;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.28, 0.5],
          colors: [
            isDark
                ? Color.alphaBlend(
                    heroTrack.accentColor.withValues(alpha: 0.34),
                    const Color(0xFF0A0A0A),
                  )
                : Color.alphaBlend(
                    heroTrack.accentColor.withValues(alpha: 0.14),
                    cs.surface,
                  ),
            Theme.of(context).scaffoldBackgroundColor,
            Theme.of(context).scaffoldBackgroundColor,
          ],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          // Brand Header
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.asset(
                  'assets/images/app_icon.png',
                  width: 36,
                  height: 36,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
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
                          ? 'Song.ss · Syncing live full-length tracks…'
                          : 'Song.ss · ${controller.allTracks.length} Full Songs (1950–2026)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: cs.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => showYouTubeSyncSheet(context, controller),
                icon: const Icon(Icons.sync_rounded, size: 22),
                tooltip: 'Sync YouTube & YT Music',
              ),
              IconButton(
                onPressed: () => showSongIdSheet(context, controller),
                icon: const Icon(Icons.mic_rounded, size: 22),
                tooltip: 'Song.ss Sound ID',
              ),
              IconButton(
                onPressed: () => showNotificationsSheet(context, controller),
                icon: const Icon(Icons.notifications_outlined, size: 22),
                tooltip: 'Notifications',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Spotify-style top pill switcher
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Music', 'Podcasts', 'Radio'].map((f) {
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
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),

          // Language pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: kLanguages.map((lang) {
                final active = controller.selectedLanguage == lang;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _SlimPill(
                    label: lang,
                    selected: active,
                    onTap: () => controller.setLanguage(lang),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),

          // Decade / Era pills (1950s → 2020s)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: kDecades.map((era) {
                final active = controller.selectedDecade == era;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _SlimPill(
                    label: era,
                    selected: active,
                    onTap: () => controller.setDecade(era),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          if (controller.homeFilter == 'Podcasts')
            PodcastListSection(
              controller: controller,
              onOpenNowPlaying: onOpenNowPlaying,
            )
          else if (controller.homeFilter == 'Radio')
            RadioStationGrid(controller: controller)
          else ...[
            // Quick 2-column Jump Back In Grid
            if (quickPicks.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.play_circle_filled_rounded,
                        size: 38,
                        color: Color(0xFF1DB954),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No local songs for ${controller.selectedLanguage} · ${controller.selectedDecade}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Sync live official releases from YouTube & YT Music.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () =>
                            showYouTubeSyncSheet(context, controller),
                        icon: const Icon(Icons.sync_rounded),
                        label: const Text('Sync Live Songs'),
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
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  mainAxisExtent: 56,
                ),
                itemBuilder: (_, idx) {
                  final t = quickPicks[idx];
                  final current =
                      controller.currentTrackId == t.id && controller.isPlaying;
                  return Material(
                    color: isDark
                        ? const Color(0xFF232323)
                        : cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => controller.playTrack(t.id),
                      child: Row(
                        children: [
                          TrackArtwork(
                            track: t,
                            controller: controller,
                            width: 56,
                            height: 56,
                            borderRadius: 0,
                          ),
                          const SizedBox(width: 8),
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
                              padding: const EdgeInsets.only(right: 6),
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

            // Featured Daily Mix Hero Card
            if (catalog.isNotEmpty)
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    colors: [
                      isDark
                          ? Color.alphaBlend(
                              catalog.first.accentColor.withValues(alpha: 0.45),
                              const Color(0xFF1A1A1A),
                            )
                          : Color.alphaBlend(
                              catalog.first.accentColor.withValues(alpha: 0.16),
                              Colors.white,
                            ),
                      isDark ? const Color(0xFF181818) : Colors.white,
                    ],
                  ),
                ),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    TrackArtwork(
                      track: catalog.first,
                      controller: controller,
                      width: 90,
                      height: 90,
                      borderRadius: 10,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DAILY MIX · ${controller.selectedLanguage.toUpperCase()}',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: cs.primary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            catalog.first.album,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Complete full-length official tracks · Zero 30s cutoff.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurface.withValues(alpha: 0.7),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: cs.primary,
                                  foregroundColor: Colors.black,
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                ),
                                onPressed: () {
                                  controller.playTrack(catalog.first.id);
                                  onOpenNowPlaying();
                                },
                                icon: const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Play',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                ),
                                onPressed: () {
                                  controller.toggleShuffle();
                                  controller.nextTrack();
                                  onOpenNowPlaying();
                                },
                                child: const Text('Shuffle'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 22),

            // Live Lock-Screen Ready Open MP3s (Audius)
            if (controller.allTracks.any((t) => t.supportsLockScreen)) ...[
              Row(
                children: [
                  Icon(Icons.lock_open_rounded, size: 18, color: cs.primary),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Screen-Lock Ready (Full MP3)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  Text(
                    '${controller.allTracks.where((t) => t.supportsLockScreen).length} live',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 182,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: controller.allTracks
                      .where((t) => t.supportsLockScreen)
                      .take(15)
                      .length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final lt = controller.allTracks
                        .where((t) => t.supportsLockScreen)
                        .take(15)
                        .elementAt(idx);
                    return SizedBox(
                      width: 132,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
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
                                  borderRadius: 10,
                                ),
                                Positioned(
                                  left: 6,
                                  top: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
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
                              '${lt.artist} · ${lt.language}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: cs.onSurface.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Made For You Carousel
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Made For You',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 19,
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
              height: 196,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: controller.playlists.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, idx) {
                  final pl = controller.playlists[idx];
                  final firstTrack = controller.trackById(pl.trackIds.first);
                  return SizedBox(
                    width: 144,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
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
                                width: 144,
                                height: 144,
                                borderRadius: 10,
                              ),
                              Positioned(
                                right: 8,
                                bottom: 8,
                                child: CircleAvatar(
                                  radius: 19,
                                  backgroundColor: cs.primary,
                                  foregroundColor: Colors.black,
                                  child: const Icon(
                                    Icons.play_arrow_rounded,
                                    size: 24,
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
                            '${pl.trackIds.length} full songs · ${pl.mood}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 22),

            // Song.ss Hot Charts
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Song.ss Hot Charts',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Top ${charts.take(8).length} · Full audio',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...charts.take(8).toList().asMap().entries.map(
                  (entry) => TrackTile(
                    track: entry.value,
                    controller: controller,
                    rank: entry.key + 1,
                  ),
                ),
            const SizedBox(height: 22),

            // Artists You'll Love
            const Text(
              "Artists You'll Love",
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: kSeedArtists.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (_, idx) {
                  final a = kSeedArtists[idx];
                  final following = controller.followedArtistIds.contains(a.id);
                  return SizedBox(
                    width: 96,
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: following ? cs.primary : Colors.white24,
                              width: 2,
                            ),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              a.coverAsset,
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          a.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 26,
                          child: following
                              ? FilledButton.tonal(
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                  ),
                                  onPressed: () =>
                                      controller.toggleFollowArtist(a.id),
                                  child: const Text(
                                    'Following',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                )
                              : OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                  ),
                                  onPressed: () =>
                                      controller.toggleFollowArtist(a.id),
                                  child: const Text(
                                    'Follow',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SlimPill extends StatelessWidget {
  const _SlimPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: selected
          ? cs.primary
          : (isDark ? const Color(0xFF232323) : const Color(0xFFE5EAE7)),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? Colors.black : cs.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
