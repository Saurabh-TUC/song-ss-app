import 'package:material_ui/material_ui.dart';

import '../data/seed_catalog.dart';
import '../state/player_controller.dart';
import '../widgets/shared_modals.dart';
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
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final catalog = controller.filteredCatalog;
    final quickPicks = catalog.take(6).toList();
    final charts = [...catalog]
      ..sort((a, b) => a.trendRank.compareTo(b.trendRank));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        // Brand Header
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: cs.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.graphic_eq_rounded,
                  color: cs.onPrimary, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Song.ss',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  Text(
                    _greeting(),
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              onPressed: () => showYouTubeSyncSheet(context, controller),
              icon: const Icon(Icons.sync_rounded, size: 20),
              tooltip: 'Sync YouTube & YT Music',
            ),
            const SizedBox(width: 4),
            IconButton.filledTonal(
              onPressed: () => showSongIdSheet(context, controller),
              icon: const Icon(Icons.mic_rounded, size: 20),
              tooltip: 'Song.ss Sound ID',
            ),
            const SizedBox(width: 4),
            IconButton.filledTonal(
              onPressed: () => showNotificationsSheet(context, controller),
              icon: const Icon(Icons.notifications_outlined, size: 20),
              tooltip: 'Notifications',
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Type Filter Pills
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
                  onSelected: (_) => controller.setHomeFilter(f),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),

        // Multi-language Bar (Hindi, Haryanvi, Bhojpuri & more)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  'Lang:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ),
              ...kLanguages.map((lang) {
                final active = controller.selectedLanguage == lang;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(lang, style: const TextStyle(fontSize: 12)),
                    selected: active,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => controller.setLanguage(lang),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Era / Decade Selector (1950s → 2020s / 2026)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  'Era:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ),
              ...kDecades.map((era) {
                final active = controller.selectedDecade == era;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(era, style: const TextStyle(fontSize: 12)),
                    selected: active,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => controller.setDecade(era),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (controller.homeFilter == 'Podcasts')
          PodcastListSection(controller: controller, onOpenNowPlaying: onOpenNowPlaying)
        else if (controller.homeFilter == 'Radio')
          RadioStationGrid(controller: controller)
        else ...[
          // Quick 2-column grid (or YouTube Sync prompt when filter has no local tracks)
          if (quickPicks.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    const Icon(Icons.play_circle_outline_rounded,
                        size: 36, color: Color(0xFFEF4444)),
                    const SizedBox(height: 8),
                    Text(
                      'No local songs for ${controller.selectedLanguage} · ${controller.selectedDecade}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap below to pull live releases from YouTube & YouTube Music.',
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
                      label: const Text('Sync from YouTube'),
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
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(13),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => controller.playTrack(t.id),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: current ? cs.primary : cs.outline,
                        ),
                      ),
                      child: Row(
                        children: [
                          Image.asset(t.coverAsset,
                              width: 56, height: 56, fit: BoxFit.cover),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              t.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: current ? cs.primary : cs.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 18),

          // Hero Daily Mix Banner
          if (catalog.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(
                        catalog.first.coverAsset,
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daily Mix · ${controller.selectedLanguage}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            catalog.first.album,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Handpicked Hindi, Punjabi, Lo-Fi & Indie grooves.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                ),
                                onPressed: () {
                                  controller.playTrack(catalog.first.id);
                                  onOpenNowPlaying();
                                },
                                icon: const Icon(Icons.play_arrow_rounded,
                                    size: 18),
                                label: const Text('Play Mix'),
                              ),
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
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
            ),
          const SizedBox(height: 20),

          // Made For You Carousel
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Made For You',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              TextButton(
                onPressed: () => controller.setTab(3),
                child: const Text('See all'),
              ),
            ],
          ),
          const SizedBox(height: 6),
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
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      controller.playPlaylist(pl.id);
                      onOpenNowPlaying();
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.asset(
                                firstTrack.coverAsset,
                                width: 144,
                                height: 144,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              right: 8,
                              bottom: 8,
                              child: CircleAvatar(
                                radius: 17,
                                backgroundColor: cs.primary,
                                foregroundColor: cs.onPrimary,
                                child:
                                    const Icon(Icons.play_arrow_rounded, size: 20),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          pl.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${pl.trackIds.length} songs · ${pl.mood}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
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

          // Trending Hot Charts
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Song.ss Hot Charts',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              Text(
                'Updated daily',
                style: TextStyle(
                  fontSize: 12,
                  color: cs.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...charts.take(5).toList().asMap().entries.map(
                (entry) => TrackTile(
                  track: entry.value,
                  controller: controller,
                  rank: entry.key + 1,
                ),
              ),
          const SizedBox(height: 20),

          // Artists You'll Love
          const Text("Artists You'll Love",
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: kSeedArtists.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, idx) {
                final a = kSeedArtists[idx];
                final following = controller.followedArtistIds.contains(a.id);
                return SizedBox(
                  width: 98,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: following ? cs.primary : cs.outline,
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
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 28,
                        child: following
                            ? FilledButton.tonal(
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10),
                                ),
                                onPressed: () =>
                                    controller.toggleFollowArtist(a.id),
                                child: const Text('Following',
                                    style: TextStyle(fontSize: 11)),
                              )
                            : OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                ),
                                onPressed: () =>
                                    controller.toggleFollowArtist(a.id),
                                child: const Text('Follow',
                                    style: TextStyle(fontSize: 11)),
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
    );
  }
}
