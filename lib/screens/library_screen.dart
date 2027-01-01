import 'package:material_ui/material_ui.dart';

import '../data/seed_catalog.dart';
import '../models/music_models.dart';
import '../state/player_controller.dart';
import '../widgets/shared_modals.dart';
import '../widgets/track_artwork.dart';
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
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Your Library',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            if (controller.libraryFilter == LibraryFilter.liked)
              TextButton(
                onPressed: controller.cycleLikedSort,
                child: Text('Sort: ${controller.likedSortMode.name}'),
              ),
            IconButton(
              onPressed: () => showCreatePlaylistDialog(context, controller),
              icon: const Icon(Icons.add_rounded, size: 28),
              tooltip: 'Create Playlist',
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              (LibraryFilter.playlists, 'Playlists'),
              (LibraryFilter.liked, 'Liked (${controller.likedIds.length})'),
              (
                LibraryFilter.downloads,
                'Saved (${controller.downloadedIds.length})'
              ),
              (LibraryFilter.artists, 'Artists'),
            ].map((pair) {
              final active = controller.libraryFilter == pair.$1;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(pair.$2),
                  selected: active,
                  showCheckmark: false,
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
                // Pinned Spotify-style Liked Songs Card
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    leading: Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1DB954), Color(0xFF064E3B)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    title: const Text(
                      'Liked Songs',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${controller.likedIds.length} saved full songs',
                    ),
                    trailing: const Icon(Icons.push_pin_rounded, size: 18),
                    onTap: () =>
                        controller.setLibraryFilter(LibraryFilter.liked),
                  ),
                ),
                ...controller.playlists.map((pl) {
                  final first = controller.trackById(pl.trackIds.first);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      leading: TrackArtwork(
                        track: first,
                        controller: controller,
                        width: 54,
                        height: 54,
                        borderRadius: 8,
                      ),
                      title: Text(
                        pl.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Playlist · ${pl.trackIds.length} songs · ${pl.mood}',
                      ),
                      trailing: IconButton(
                        onPressed: () {
                          controller.playPlaylist(pl.id);
                          onOpenNowPlaying();
                        },
                        icon: CircleAvatar(
                          radius: 18,
                          backgroundColor: cs.primary,
                          foregroundColor: Colors.black,
                          child: const Icon(Icons.play_arrow_rounded, size: 22),
                        ),
                      ),
                      onTap: () {
                        controller.playPlaylist(pl.id);
                        onOpenNowPlaying();
                      },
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
                        child: Text('Tap the heart on any song to save it.'),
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
                              'Saved Collection · ${downloadedTracks.length} tracks',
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
                            minHeight: 5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Playback Quality: ${controller.audioQuality}',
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
                        (a) => ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          leading: ClipOval(
                            child: Image.asset(
                              a.coverAsset,
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                            ),
                          ),
                          title: Text(
                            a.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text('Artist · ${a.followers}'),
                          trailing: OutlinedButton(
                            onPressed: () =>
                                controller.toggleFollowArtist(a.id),
                            child: const Text('Following'),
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
