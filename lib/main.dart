import 'dart:convert';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const SongSsApp());

const green = Color(0xFF1DB954);

class Song {
  Song(Map<String, dynamic> j)
      : title = j['trackName'] ?? 'Untitled',
        artist = j['artistName'] ?? 'Unknown',
        art = j['artworkUrl100'] ?? '',
        url = j['previewUrl'] ?? '';
  final String title, artist, art, url;
}

class Player extends ChangeNotifier {
  Player() {
    audio.setReleaseMode(ReleaseMode.stop); // lets "completed" fire
    audio.onPlayerStateChanged.listen((s) {
      playing = s == PlayerState.playing;
      notifyListeners();
    });
    audio.onPositionChanged.listen((p) {
      position = p;
      notifyListeners();
    });
    audio.onDurationChanged.listen((d) {
      duration = d;
      notifyListeners();
    });
    audio.onPlayerComplete.listen((_) {
      finished = true;
      if (repeat) {
        _load();
      } else if (shuffle || index < queue.length - 1) {
        next();
      }
    });
  }

  final audio = AudioPlayer();
  List<Song> queue = [];
  int index = 0, _request = 0;
  bool playing = false, loading = false, finished = false;
  bool shuffle = false, repeat = false;
  String? error;
  Duration position = Duration.zero, duration = Duration.zero;

  Song? get current => queue.isEmpty ? null : queue[index];

  void playFrom(List<Song> songs, int i) {
    queue = List.of(songs);
    index = i;
    _load();
  }

  Future<void> _load() async {
    final request = ++_request; // newest tap wins
    loading = true;
    finished = false;
    error = null;
    position = duration = Duration.zero;
    notifyListeners();
    try {
      await audio.stop();
      if (request != _request) return;
      await audio.play(UrlSource(current!.url));
    } catch (_) {
      if (request == _request) error = 'Could not play this song';
    }
    if (request == _request) {
      loading = false;
      notifyListeners();
    }
  }

  void toggle() {
    if (finished || error != null) {
      _load();
    } else if (playing) {
      audio.pause();
    } else {
      audio.resume();
    }
  }

  void next() {
    if (queue.isEmpty) return;
    var i = (index + 1) % queue.length;
    if (shuffle && queue.length > 1) {
      i = (index + 1 + Random().nextInt(queue.length - 1)) % queue.length;
    }
    index = i;
    _load();
  }

  void previous() {
    if (position.inSeconds > 3) {
      audio.seek(Duration.zero);
    } else {
      index = (index - 1 + queue.length) % queue.length;
      _load();
    }
  }

  void toggleShuffle() {
    shuffle = !shuffle;
    notifyListeners();
  }

  void toggleRepeat() {
    repeat = !repeat;
    notifyListeners();
  }
}

class SongSsApp extends StatelessWidget {
  const SongSsApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Song.ss',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: green,
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF121212),
        ),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  static const chips = [
    'Hindi hits', 'Arijit Singh', 'Haryanvi', 'Bhojpuri',
    'Punjabi', '90s Hindi', 'Kishore Kumar',
  ];
  final player = Player();
  final search = TextEditingController();
  List<Song> songs = [];
  String term = chips.first;
  bool busy = true, failed = false;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    load(term);
  }

  @override
  void dispose() {
    player.audio.dispose();
    player.dispose();
    search.dispose();
    super.dispose();
  }

  Future<void> load(String query) async {
    final request = ++_request;
    setState(() {
      term = query;
      busy = true;
      failed = false;
    });
    try {
      final uri = Uri.https('itunes.apple.com', '/search', {
        'term': query,
        'country': 'IN',
        'media': 'music',
        'entity': 'song',
        'limit': '50',
      });
      final r = await http.get(uri).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) throw Exception();
      final results = jsonDecode(utf8.decode(r.bodyBytes))['results'] as List;
      if (!mounted || request != _request) return;
      songs = results
          .map((j) => Song(j as Map<String, dynamic>))
          .where((s) => s.url.isNotEmpty)
          .toList();
    } catch (_) {
      if (!mounted || request != _request) return;
      failed = true;
    }
    setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: search,
                textInputAction: TextInputAction.search,
                onSubmitted: (v) {
                  if (v.trim().isNotEmpty) load(v.trim());
                },
                decoration: const InputDecoration(
                  hintText: 'What do you want to listen to?',
                  prefixIcon: Icon(Icons.search),
                  filled: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final c in chips)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(c),
                        selected: term == c,
                        onSelected: (_) => load(c),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(child: list()),
            ListenableBuilder(
              listenable: player,
              builder: (context, _) => miniPlayer(context),
            ),
          ]),
        ),
      );

  Widget list() {
    if (busy) return const Center(child: CircularProgressIndicator());
    if (failed) {
      return Center(
        child: FilledButton(
          onPressed: () => load(term),
          child: const Text('No connection. Retry'),
        ),
      );
    }
    if (songs.isEmpty) return const Center(child: Text('No songs found'));
    return ListenableBuilder(
      listenable: player,
      builder: (_, _) => ListView.builder(
        itemCount: songs.length,
        itemBuilder: (_, i) {
          final s = songs[i];
          final active = player.current?.url == s.url;
          return ListTile(
            leading: cover(s, 52),
            title: Text(
              s.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: active ? green : null),
            ),
            subtitle: Text(s.artist, maxLines: 1),
            trailing: active ? const Icon(Icons.graphic_eq, color: green) : null,
            onTap: () => player.playFrom(songs, i),
          );
        },
      ),
    );
  }

  Widget cover(Song s, double size) => Image.network(
        s.art.replaceAll('100x100', '600x600'),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(Icons.music_note, size: size),
      );

  Widget playButton(double size) => player.loading
      ? const CircularProgressIndicator()
      : IconButton(
          iconSize: size,
          onPressed: player.toggle,
          icon: Icon(player.playing ? Icons.pause_circle : Icons.play_circle),
        );

  Widget miniPlayer(BuildContext context) {
    final s = player.current;
    if (s == null) return const SizedBox.shrink();
    return Material(
      color: const Color(0xFF282828),
      child: ListTile(
        leading: cover(s, 48),
        title: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(player.error ?? s.artist, maxLines: 1),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          playButton(36),
          IconButton(onPressed: player.next, icon: const Icon(Icons.skip_next)),
        ]),
        onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (_) => ListenableBuilder(
            listenable: player,
            builder: (_, _) => fullPlayer(),
          ),
        ),
      ),
    );
  }

  Widget fullPlayer() {
    final s = player.current!;
    final total = player.duration.inMilliseconds.toDouble();
    final at = player.position.inMilliseconds.toDouble();
    String time(Duration d) =>
        '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        cover(s, 280),
        const SizedBox(height: 24),
        Text(s.title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        Text(player.error ?? s.artist, textAlign: TextAlign.center),
        Slider(
          max: total > 0 ? total : 1,
          value: total > 0 ? at.clamp(0, total).toDouble() : 0,
          onChanged: total > 0
              ? (v) => player.audio.seek(Duration(milliseconds: v.round()))
              : null,
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(time(player.position)),
          Text(time(player.duration)),
        ]),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          IconButton(
            onPressed: player.toggleShuffle,
            icon: Icon(Icons.shuffle, color: player.shuffle ? green : null),
          ),
          IconButton(
            onPressed: player.previous,
            icon: const Icon(Icons.skip_previous, size: 36),
          ),
          playButton(72),
          IconButton(
            onPressed: player.next,
            icon: const Icon(Icons.skip_next, size: 36),
          ),
          IconButton(
            onPressed: player.toggleRepeat,
            icon: Icon(Icons.repeat_one, color: player.repeat ? green : null),
          ),
        ]),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          icon: const Icon(Icons.open_in_new),
          label: const Text('Full song on YouTube'),
          onPressed: () {
            player.audio.pause();
            launchUrl(
              Uri.https('www.youtube.com', '/results',
                  {'search_query': '${s.title} ${s.artist}'}),
              mode: LaunchMode.externalApplication,
            );
          },
        ),
      ]),
    );
  }
}
