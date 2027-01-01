import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/seed_catalog.dart';
import '../services/youtube_link_importer.dart';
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
  Timer? _debounce;

  static const List<String> _trendingQueries = [
    'Arijit Singh',
    'Pawan Singh',
    'Masoom Sharma',
    'Diljit Dosanjh',
    'The Weeknd',
    'Lofi Beats',
    '1990s Bollywood',
    'Kishore Kumar',
    'Bhojpuri DJ',
    'K-Pop',
  ];

  static const List<({String id, String label})> _sourceFilters = [
    (id: 'all', label: 'All'),
    (id: 'lock', label: 'Full MP3 · Lock'),
    (id: 'youtube', label: 'YouTube'),
    (id: 'catalog', label: 'Global 30s'),
    (id: 'jamendo', label: 'Jamendo'),
    (id: 'spotify', label: 'Spotify'),
    (id: 'archive', label: 'Archive'),
  ];

  @override
  void initState() {
    super.initState();
    _input = TextEditingController(text: widget.controller.searchQuery);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    super.dispose();
  }

  void _applyQuery(String q) {
    _input.text = q;
    _input.selection = TextSelection.fromPosition(TextPosition(offset: q.length));
    widget.controller.setSearchQuery(q);
    _scheduleOnlineSearch(q);
  }

  void _scheduleOnlineSearch(String q) {
    _debounce?.cancel();
    final trimmed = q.trim();
    if (trimmed.length < 2) return;
    // Skip live search if user pasted a direct YouTube/YT Music URL
    if (YouTubeLinkImporter.extractVideoId(trimmed) != null) return;
    _debounce = Timer(const Duration(milliseconds: 420), () {
      if (!mounted) return;
      unawaited(widget.controller.searchOnline(trimmed));
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ctrl = widget.controller;
    final query = ctrl.searchQuery.trim();
    final detectedYtId =
        query.length >= 11 ? YouTubeLinkImporter.extractVideoId(query) : null;
    final tracks = detectedYtId == null ? ctrl.searchTracks(query) : const [];
    final artists = detectedYtId == null ? ctrl.searchArtists(query) : const [];
    final encoded = Uri.encodeComponent(query);
    final encodedPlus = Uri.encodeQueryComponent(query);

    final lockCount = tracks.where((t) => t.supportsLockScreen).length;
    final ytCount = tracks
        .where((t) => t.youtubeVideoId != null && t.youtubeVideoId!.isNotEmpty)
        .length;
    final catalog30sCount =
        tracks.where((t) => t.isFromDeezer || t.isFromItunes).length;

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
              icon: const Icon(Icons.hub_rounded),
              tooltip: 'All Music Sources',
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

        // Iconic Spotify crisp white search bar (also accepts pasted YouTube links!)
        TextField(
          controller: _input,
          onChanged: (val) {
            ctrl.setSearchQuery(val);
            _scheduleOnlineSearch(val);
          },
          onSubmitted: (val) {
            final v = val.trim();
            if (v.isEmpty) return;
            if (YouTubeLinkImporter.extractVideoId(v) != null) {
              unawaited(ctrl.importYouTubeLink(v).then((_) {
                if (mounted) ctrl.openNowPlaying();
              }));
            } else {
              unawaited(ctrl.searchOnline(v));
            }
          },
          textInputAction: TextInputAction.search,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
          cursorColor: Colors.black,
          decoration: InputDecoration(
            hintText: 'Song, artist, language, or paste YT link…',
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
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => showPasteYouTubeLinkSheet(context, ctrl),
                icon: const Icon(Icons.link_rounded, size: 17),
                label: const Text('Paste YT Link'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => showYouTubeSyncSheet(context, ctrl),
                icon: const Icon(Icons.sync_rounded, size: 17),
                label: const Text('Sync Global'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Smart YouTube / YT Music link detection card right in Search
        if (detectedYtId != null) ...[
          Card(
            color: cs.primary.withValues(alpha: 0.14),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.play_circle_filled_rounded, color: cs.primary),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'YouTube / YT Music Link Detected',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Video ID: $detectedYtId · No API key needed — plays full song inside Song.ss!',
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: ctrl.isImportingLink
                        ? null
                        : () async {
                            try {
                              final t = await ctrl.importYouTubeLink(query);
                              if (!context.mounted) return;
                              ctrl.openNowPlaying();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Playing: ${t.title}')),
                              );
                            } catch (e) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    e
                                        .toString()
                                        .replaceFirst('Exception: ', ''),
                                  ),
                                ),
                              );
                            }
                          },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Play Full Song in Song.ss'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Active search controls: Source Filter pills + Sort selector + Cross-platform launch
        if (query.isNotEmpty && detectedYtId == null) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _sourceFilters.map((f) {
                final selected = ctrl.searchSourceFilter == f.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(
                      f.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? cs.onPrimary : cs.onSurface,
                      ),
                    ),
                    selected: selected,
                    selectedColor: cs.primary,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => ctrl.setSearchSourceFilter(f.id),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _PlatformChip(
                        label: 'YT Music ↗',
                        color: const Color(0xFFFF0033),
                        onTap: () => launchYouTubeLink(
                          context,
                          'https://music.youtube.com/search?q=$encodedPlus',
                          'YT Music: $query',
                        ),
                      ),
                      const SizedBox(width: 6),
                      _PlatformChip(
                        label: 'Spotify ↗',
                        color: const Color(0xFF1DB954),
                        onTap: () => launchYouTubeLink(
                          context,
                          'https://open.spotify.com/search/$encoded',
                          'Spotify: $query',
                        ),
                      ),
                      const SizedBox(width: 6),
                      _PlatformChip(
                        label: 'JioSaavn ↗',
                        color: const Color(0xFF2BC5B4),
                        onTap: () => launchYouTubeLink(
                          context,
                          'https://www.jiosaavn.com/search/song/$encoded',
                          'JioSaavn: $query',
                        ),
                      ),
                      const SizedBox(width: 6),
                      _PlatformChip(
                        label: 'Gaana ↗',
                        color: const Color(0xFFE72C30),
                        onTap: () => launchYouTubeLink(
                          context,
                          'https://gaana.com/search/$encoded',
                          'Gaana: $query',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              PopupMenuButton<String>(
                tooltip: 'Sort search results',
                initialValue: ctrl.searchSortMode,
                onSelected: ctrl.setSearchSortMode,
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'relevance', child: Text('Best Match')),
                  PopupMenuItem(value: 'newest', child: Text('Newest First')),
                  PopupMenuItem(value: 'longest', child: Text('Longest First')),
                  PopupMenuItem(value: 'title', child: Text('Title A–Z')),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.sort_rounded, size: 15, color: cs.primary),
                      const SizedBox(width: 3),
                      Text(
                        switch (ctrl.searchSortMode) {
                          'newest' => 'New',
                          'longest' => 'Long',
                          'title' => 'A–Z',
                          _ => 'Best',
                        },
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (ctrl.isSearchingOnline)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Searching Audius, Deezer, Archive, Jamendo, Spotify & YT…',
                      style: TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          if (tracks.isEmpty && artists.isEmpty && !ctrl.isSearchingOnline)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 46,
                    color: cs.onSurface.withValues(alpha: 0.45),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    ctrl.searchSourceFilter == 'all'
                        ? 'No in-app matches for "$query"'
                        : 'No matches in selected source filter',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Switch filter to All, tap Sync Global, paste a YouTube link, '
                    'or open YT Music / Spotify above.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                  if (ctrl.searchSourceFilter != 'all') ...[
                    const SizedBox(height: 10),
                    FilledButton.tonal(
                      onPressed: () => ctrl.setSearchSourceFilter('all'),
                      child: const Text('Show All Sources'),
                    ),
                  ],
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
            if (tracks.isNotEmpty) ...[
              Text(
                'RESULTS (${tracks.length}) · $lockCount Lock-Screen · $ytCount YT · $catalog30sCount Global 30s',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: cs.primary,
                ),
              ),
              const SizedBox(height: 6),
              ...tracks.map((t) => TrackTile(track: t, controller: ctrl)),
            ],
          ],
        ] else if (query.isEmpty) ...[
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
              runSpacing: 6,
              children: ctrl.recentSearches
                  .map(
                    (s) => InputChip(
                      label: Text(s, style: const TextStyle(fontSize: 12)),
                      onPressed: () => _applyQuery(s),
                      onDeleted: () => ctrl.removeRecentSearch(s),
                      deleteIconColor: cs.onSurface.withValues(alpha: 0.55),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            'TRENDING GLOBAL SEARCHES',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
              color: cs.primary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _trendingQueries
                .map(
                  (s) => ActionChip(
                    avatar: const Icon(Icons.trending_up_rounded, size: 15),
                    label: Text(s, style: const TextStyle(fontSize: 12)),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _applyQuery(s),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 20),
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

class _PlatformChip extends StatelessWidget {
  const _PlatformChip({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}
