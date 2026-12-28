import 'package:material_ui/material_ui.dart';

import '../data/seed_catalog.dart';
import '../models/music_models.dart';
import '../state/player_controller.dart';
import '../widgets/shared_modals.dart';
import '../widgets/track_tile.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({
    super.key,
    required this.controller,
    required this.onOpenNowPlaying,
  });

  final PlayerController controller;
  final VoidCallback onOpenNowPlaying;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final downloadedTracks = controller.allTracks
        .where((t) => controller.downloadedIds.contains(t.id))
        .toList();
    final followedArtists = kSeedArtists
        .where((a) => controller.followedArtistIds.contains(a.id))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Your Library',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            Row(
              children: [
                if (controller.libraryFilter == LibraryFilter.liked)
                  TextButton(
                    onPressed: controller.cycleLikedSort,
                    child: Text('Sort: ${controller.likedSortMode.name}'),
                  ),
                IconButton.filledTonal(
                  onPressed: () => showCreatePlaylistDialog(context, controller),
                  icon: const Icon(Icons.add_rounded),
                  tooltip: 'Create Playlist',
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              (LibraryFilter.playlists, 'Playlists'),
              (LibraryFilter.liked, 'Liked (${controller.likedIds.length})'),
              (
                LibraryFilter.downloads,
                'Downloads (${controller.downloadedIds.length})'
              ),
              (LibraryFilter.artists, 'Artists'),
            ].map((pair) {
              final active = controller.libraryFilter == pair.$1;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(pair.$2),
                  selected: active,
                  onSelected: (_) => controller.setLibraryFilter(pair.$1),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        switch (controller.libraryFilter) {
          LibraryFilter.playlists => Column(
              children: [
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.add_rounded, color: cs.primary),
                    ),
                    title: const Text('Create New Playlist',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text('Custom title, mood & tracks'),
                    onTap: () => showCreatePlaylistDialog(context, controller),
                  ),
                ),
                ...controller.playlists.map((pl) {
                  final first = controller.trackById(pl.trackIds.first);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(first.coverAsset,
                            width: 52, height: 52, fit: BoxFit.cover),
                      ),
                      title: Text(pl.name,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${pl.trackIds.length} songs · ${pl.mood}'),
                      trailing: IconButton.filled(
                        onPressed: () {
                          controller.playPlaylist(pl.id);
                          onOpenNowPlaying();
                        },
                        icon: const Icon(Icons.play_arrow_rounded),
                      ),
                    ),
                  );
                }),
              ],
            ),
          LibraryFilter.liked => Column(
              children: controller.sortedLikedTracks.isEmpty
                  ? const [
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Text('Tap the heart icon on any song to save it.'),
                      ),
                    ]
                  : controller.sortedLikedTracks
                      .map((t) => TrackTile(track: t, controller: controller))
                      .toList(),
            ),
          LibraryFilter.downloads => Column(
              children: [
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Offline Storage · ${downloadedTracks.length} tracks',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${controller.totalDownloadedMb.toStringAsFixed(1)} MB',
                              style: TextStyle(
                                color: cs.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: (controller.totalDownloadedMb / 200)
                                .clamp(0.0, 1.0),
                            minHeight: 6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Download Quality: ${controller.audioQuality}',
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurface.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ...downloadedTracks
                    .map((t) => TrackTile(track: t, controller: controller)),
              ],
            ),
          LibraryFilter.artists => Column(
              children: followedArtists.isEmpty
                  ? const [
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Text('No followed artists yet.'),
                      ),
                    ]
                  : followedArtists
                      .map(
                        (a) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: ClipOval(
                              child: Image.asset(a.coverAsset,
                                  width: 48, height: 48, fit: BoxFit.cover),
                            ),
                            title: Text(a.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            subtitle: Text('${a.genre} · ${a.followers}'),
                            trailing: FilledButton.tonal(
                              onPressed: () =>
                                  controller.toggleFollowArtist(a.id),
                              child: const Text('Following'),
                            ),
                          ),
                        ),
                      )
                      .toList(),
            ),
        },
      ],
    );
  }
}
