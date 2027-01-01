import 'package:material_ui/material_ui.dart';

import '../data/seed_catalog.dart';
import '../state/player_controller.dart';
import '../widgets/shared_modals.dart';
import '../widgets/track_tile.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.controller});

  final PlayerController controller;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _input;

  @override
  void initState() {
    super.initState();
    _input = TextEditingController(text: widget.controller.searchQuery);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _applyQuery(String q) {
    _input.text = q;
    _input.selection = TextSelection.fromPosition(TextPosition(offset: q.length));
    widget.controller.setSearchQuery(q);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ctrl = widget.controller;
    final query = ctrl.searchQuery.trim();
    final tracks = ctrl.searchTracks(query);
    final artists = ctrl.searchArtists(query);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Explore & Search',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            IconButton(
              onPressed: () => showYouTubeSyncSheet(context, ctrl),
              icon: const Icon(Icons.sync_rounded),
              tooltip: 'Sync Live YouTube',
            ),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () => showSongIdSheet(context, ctrl),
              icon: const Icon(Icons.mic_rounded, size: 17),
              label: const Text('Song ID'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Iconic Spotify crisp white search bar
        TextField(
          controller: _input,
          onChanged: ctrl.setSearchQuery,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
          cursorColor: Colors.black,
          decoration: InputDecoration(
            hintText: 'What do you want to listen to?',
            hintStyle: const TextStyle(
              color: Color(0xFF555555),
              fontWeight: FontWeight.w500,
            ),
            prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
            suffixIcon: query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, color: Colors.black),
                    onPressed: () => _applyQuery(''),
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 18),

        if (query.isNotEmpty) ...[
          if (tracks.isEmpty && artists.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 46,
                    color: cs.onSurface.withValues(alpha: 0.45),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No local matches for "$query"',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Search & play the full official song directly on YouTube Music.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () => launchYouTubeLink(
                      context,
                      'https://music.youtube.com/search?q=${Uri.encodeQueryComponent(query)}',
                      query,
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text('Play "$query" on YT Music'),
                  ),
                ],
              ),
            )
          else ...[
            if (artists.isNotEmpty) ...[
              Text(
                'ARTISTS',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: cs.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 8),
              ...artists.map(
                (a) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: ClipOval(
                      child: Image.asset(
                        a.coverAsset,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      ),
                    ),
                    title: Text(
                      a.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${a.genre} · ${a.followers}'),
                    trailing: TextButton(
                      onPressed: () => ctrl.toggleFollowArtist(a.id),
                      child: Text(
                        ctrl.followedArtistIds.contains(a.id)
                            ? 'Following'
                            : 'Follow',
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Text(
              'FULL SONGS (${tracks.length})',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
                color: cs.primary,
              ),
            ),
            const SizedBox(height: 6),
            ...tracks.map((t) => TrackTile(track: t, controller: ctrl)),
          ],
        ] else ...[
          if (ctrl.recentSearches.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'RECENT SEARCHES',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: cs.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                TextButton(
                  onPressed: ctrl.clearRecentSearches,
                  child: const Text('Clear'),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ctrl.recentSearches
                  .map(
                    (s) => ActionChip(
                      label: Text(s),
                      onPressed: () => _applyQuery(s),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 20),
          ],
          const Text(
            'Browse all',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: kMoodCategories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 96,
            ),
            itemBuilder: (_, idx) {
              final c = kMoodCategories[idx];
              return ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Material(
                  color: c.color,
                  child: InkWell(
                    onTap: () => _applyQuery(c.label.split(' ').first),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -12,
                          bottom: -8,
                          child: Transform.rotate(
                            angle: 0.32,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.asset(
                                c.coverAsset,
                                width: 68,
                                height: 68,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: SizedBox(
                            width: 104,
                            child: Text(
                              c.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
