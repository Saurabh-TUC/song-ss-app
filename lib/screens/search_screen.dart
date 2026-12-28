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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Explore & Search',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            FilledButton.tonalIcon(
              onPressed: () => showSongIdSheet(context, ctrl),
              icon: const Icon(Icons.mic_rounded, size: 18),
              label: const Text('Song ID'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _input,
          onChanged: ctrl.setSearchQuery,
          decoration: InputDecoration(
            hintText: 'Songs, artists, lyrics, moods...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () => _applyQuery(''),
                  )
                : null,
            filled: true,
            fillColor: cs.surfaceContainerHighest,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: cs.outline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: cs.outline),
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (query.isNotEmpty) ...[
          if (tracks.isEmpty && artists.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  Icon(Icons.search_off_rounded,
                      size: 42, color: cs.onSurface.withValues(alpha: 0.45)),
                  const SizedBox(height: 10),
                  Text('No matches for "$query"',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    'Try Hindi, Punjabi, Lo-Fi, or a lyric word like "chai".',
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            if (artists.isNotEmpty) ...[
              Text(
                'ARTISTS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: cs.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 8),
              ...artists.map(
                (a) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: ClipOval(
                      child: Image.asset(a.coverAsset,
                          width: 44, height: 44, fit: BoxFit.cover),
                    ),
                    title: Text(a.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${a.genre} · ${a.followers}'),
                    trailing: TextButton(
                      onPressed: () => ctrl.toggleFollowArtist(a.id),
                      child: Text(ctrl.followedArtistIds.contains(a.id)
                          ? 'Following'
                          : 'Follow'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'SONGS & LYRICS (${tracks.length})',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: cs.onSurface.withValues(alpha: 0.6),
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
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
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
                  .map((s) => ActionChip(
                        label: Text(s),
                        onPressed: () => _applyQuery(s),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 18),
          ],
          const Text(
            'Browse Moods & Genres',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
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
              mainAxisExtent: 92,
            ),
            itemBuilder: (_, idx) {
              final c = kMoodCategories[idx];
              return ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _applyQuery(c.label.split(' ').first),
                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [c.color, const Color(0xFF0F171A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            right: -10,
                            bottom: -10,
                            child: Transform.rotate(
                              angle: 0.24,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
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
                            padding: const EdgeInsets.all(14),
                            child: SizedBox(
                              width: 105,
                              child: Text(
                                c.label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(14),
              title: const Text('Heard a song nearby?',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text(
                'Hum or tap Song.ss Sound ID to match it instantly.',
              ),
              trailing: IconButton.filled(
                onPressed: () => showSongIdSheet(context, ctrl),
                icon: const Icon(Icons.mic_rounded),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
