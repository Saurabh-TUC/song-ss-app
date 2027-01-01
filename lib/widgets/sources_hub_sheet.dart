import 'package:material_ui/material_ui.dart';

import '../state/player_controller.dart';
import 'shared_modals.dart';

/// Unified **All Music Sources** hub modeled directly after the reference table:
/// Audius · Jamendo · Spotify SDK/API · YouTube & YT Music · Internet Archive · JioSaavn/Gaana.
Future<void> showSourcesHubSheet(
  BuildContext context,
  PlayerController controller,
) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: _SourcesHubBody(controller: controller),
    ),
  );
}

class _SourcesHubBody extends StatefulWidget {
  const _SourcesHubBody({required this.controller});
  final PlayerController controller;

  @override
  State<_SourcesHubBody> createState() => _SourcesHubBodyState();
}

class _SourcesHubBodyState extends State<_SourcesHubBody> {
  late final TextEditingController _jamendoCtrl;
  late final TextEditingController _spotifyIdCtrl;
  late final TextEditingController _spotifyTokenCtrl;
  late final TextEditingController _ytKeyCtrl;
  late final TextEditingController _queryCtrl;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    _jamendoCtrl =
        TextEditingController(text: widget.controller.jamendoService.clientId);
    _spotifyIdCtrl =
        TextEditingController(text: widget.controller.spotifyService.clientId);
    _spotifyTokenCtrl = TextEditingController(
      text: widget.controller.spotifyService.accessToken,
    );
    _ytKeyCtrl =
        TextEditingController(text: widget.controller.youtubeService.apiKey);
    _queryCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _jamendoCtrl.dispose();
    _spotifyIdCtrl.dispose();
    _spotifyTokenCtrl.dispose();
    _ytKeyCtrl.dispose();
    _queryCtrl.dispose();
    super.dispose();
  }

  void _saveCredentials() {
    widget.controller.setJamendoClientId(_jamendoCtrl.text);
    widget.controller.setSpotifyCredentials(
      clientId: _spotifyIdCtrl.text,
      accessToken: _spotifyTokenCtrl.text,
    );
    widget.controller.setYouTubeApiKey(_ytKeyCtrl.text);
  }

  Future<void> _syncAll() async {
    _saveCredentials();
    setState(() => _statusMsg = 'Syncing all active music sources…');
    try {
      final res = await widget.controller.syncAllSources(
        keyword: _queryCtrl.text,
      );
      if (!mounted) return;
      setState(() {
        _statusMsg =
            'Added ${res.added} track(s) from ${res.sources.join(', ')}!';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMsg = e
            .toString()
            .replaceFirst('Bad state: ', '')
            .replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ctrl = widget.controller;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (_, _) {
        final audiusCount =
            ctrl.allTracks.where((t) => t.isFromAudius).length;
        final deezerCount =
            ctrl.allTracks.where((t) => t.isFromDeezer).length;
        final jamendoCount =
            ctrl.allTracks.where((t) => t.isFromJamendo).length;
        final archiveCount =
            ctrl.allTracks.where((t) => t.isFromArchive).length;
        final spotifyCount =
            ctrl.allTracks.where((t) => t.isFromSpotify).length;
        final ytCount = ctrl.allTracks
            .where((t) => t.youtubeVideoId != null && t.youtubeVideoId!.isNotEmpty)
            .length;

        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.86,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
              children: [
                const Text(
                  'All Music Streaming Sources',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tap Sync All to pull 150+ global full-length MP3 tracks (Audius), '
                  'Deezer global charts, Archive open audio, plus your Jamendo, '
                  'Spotify, and YouTube / YT Music keys.',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurface.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 14),

                // Global Sync Query + Master Sync Button
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _queryCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Optional song / artist / language…',
                          prefixIcon: Icon(Icons.search_rounded, size: 20),
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: ctrl.isSyncingYouTube ? null : _syncAll,
                      icon: ctrl.isSyncingYouTube
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            )
                          : const Icon(Icons.sync_rounded, size: 18),
                      label: const Text('Sync All'),
                    ),
                  ],
                ),
                if (_statusMsg != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _statusMsg!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: cs.primary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // 1. Audius — Full-Length, No Login, Free
                _SourceCard(
                  title: 'Audius',
                  subtitle: 'Global Indie / Pop / Hip-Hop / Regional Full MP3',
                  badge: 'FREE · FULL · LOCK',
                  badgeColor: cs.primary,
                  meta: 'Full-Length: Yes · Login: No · Loaded: $audiusCount',
                  enabled: ctrl.enabledSources.contains('audius'),
                  onToggle: (_) => ctrl.toggleSource('audius'),
                ),
                const SizedBox(height: 10),

                // 1b. Deezer — Global Commercial Catalog & Charts, No Login
                _SourceCard(
                  title: 'Deezer (Global Charts)',
                  subtitle: 'Worldwide commercial search, HQ art & 30s previews',
                  badge: 'FREE · CATALOG · 30S',
                  badgeColor: const Color(0xFFA855F7),
                  meta: 'Preview: 30s (Full via YT/Spotify) · Login: No · Loaded: $deezerCount',
                  enabled: ctrl.enabledSources.contains('deezer'),
                  onToggle: (_) => ctrl.toggleSource('deezer'),
                ),
                const SizedBox(height: 10),

                // 2. Jamendo — Full-Length Royalty-Free, No User Login, Free Client ID
                _SourceCard(
                  title: 'Jamendo',
                  subtitle: 'Independent / Royalty-Free MP3 (v3.0 API)',
                  badge: ctrl.jamendoService.hasClientId
                      ? 'ACTIVE · FULL · LOCK'
                      : 'FREE KEY · FULL',
                  badgeColor: const Color(0xFF8B5CF6),
                  meta: 'Full-Length: Yes · Login: No · Loaded: $jamendoCount',
                  enabled: ctrl.enabledSources.contains('jamendo'),
                  onToggle: (_) => ctrl.toggleSource('jamendo'),
                  extra: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _jamendoCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Jamendo Client ID (Free)',
                          hintText: 'Get free ID at devportal.jamendo.com',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              _saveCredentials();
                              setState(() => _statusMsg = 'Jamendo ID saved!');
                            },
                            icon: const Icon(Icons.save_rounded, size: 16),
                            label: const Text('Save'),
                          ),
                          TextButton.icon(
                            onPressed: () => launchYouTubeLink(
                              context,
                              'https://devportal.jamendo.com/',
                              'Jamendo Dev Portal',
                            ),
                            icon: const Icon(Icons.open_in_new_rounded, size: 16),
                            label: const Text('Get Free ID'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // 3. Spotify SDK / Web API — Mainstream Commercial (Premium)
                _SourceCard(
                  title: 'Spotify SDK / Web API',
                  subtitle: 'Mainstream Commercial (Spotify Premium for full audio)',
                  badge: ctrl.spotifyService.isConnected
                      ? 'CONNECTED'
                      : 'LOGIN · PREMIUM',
                  badgeColor: const Color(0xFF1DB954),
                  meta: 'Full-Length: Premium Users · Loaded: $spotifyCount',
                  enabled: ctrl.enabledSources.contains('spotify'),
                  onToggle: (_) => ctrl.toggleSource('spotify'),
                  extra: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _spotifyIdCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Spotify Client ID (Free Dev App)',
                          hintText: 'developer.spotify.com/dashboard',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _spotifyTokenCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Spotify Access Token (OAuth Bearer)',
                          hintText: 'Paste token to search Spotify catalog live',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              _saveCredentials();
                              setState(
                                () => _statusMsg = 'Spotify settings saved!',
                              );
                            },
                            icon: const Icon(Icons.save_rounded, size: 16),
                            label: const Text('Save'),
                          ),
                          if (_spotifyIdCtrl.text.trim().isNotEmpty)
                            TextButton.icon(
                              onPressed: () {
                                _saveCredentials();
                                launchYouTubeLink(
                                  context,
                                  ctrl.spotifyService.buildAuthorizeUrl(),
                                  'Spotify Sign In',
                                );
                              },
                              icon: const Icon(Icons.login_rounded, size: 16),
                              label: const Text('Sign in'),
                            ),
                          TextButton.icon(
                            onPressed: () => launchYouTubeLink(
                              context,
                              'https://developer.spotify.com/dashboard',
                              'Spotify Dashboard',
                            ),
                            icon: const Icon(Icons.open_in_new_rounded, size: 16),
                            label: const Text('Dev Portal'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // 4. YouTube & YouTube Music
                _SourceCard(
                  title: 'YouTube & YouTube Music',
                  subtitle: 'Official full songs in-app + Zero-key Paste Link',
                  badge: ctrl.youtubeService.hasApiKey
                      ? 'API ACTIVE'
                      : '44 + LINK IMPORT',
                  badgeColor: const Color(0xFFFF0033),
                  meta: 'Full-Length: Yes · Loaded: $ytCount',
                  enabled: ctrl.enabledSources.contains('youtube'),
                  onToggle: (_) => ctrl.toggleSource('youtube'),
                  extra: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _ytKeyCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'YouTube Data API v3 Key (Optional)',
                          hintText: 'Unlocks live unlimited YT/YT Music search',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              _saveCredentials();
                              setState(
                                () => _statusMsg = 'YouTube API key saved!',
                              );
                            },
                            icon: const Icon(Icons.save_rounded, size: 16),
                            label: const Text('Save'),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              showPasteYouTubeLinkSheet(context, ctrl);
                            },
                            icon: const Icon(Icons.link_rounded, size: 16),
                            label: const Text('Paste YT Link'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // 5. Internet Archive — Open / Public-Domain Full MP3
                _SourceCard(
                  title: 'Internet Archive',
                  subtitle: 'Public-domain / open audio & classical MP3s',
                  badge: 'FREE · FULL · LOCK',
                  badgeColor: const Color(0xFF0EA5E9),
                  meta: 'Full-Length: Yes · Login: No · Loaded: $archiveCount',
                  enabled: ctrl.enabledSources.contains('archive'),
                  onToggle: (_) => ctrl.toggleSource('archive'),
                ),
                const SizedBox(height: 10),

                // 6. JioSaavn & Gaana deep-link openers
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'JioSaavn & Gaana (Direct App Launch)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'DRM-protected catalogs open straight in the official apps.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: cs.onSurface.withValues(alpha: 0.65),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            ActionChip(
                              label: const Text('JioSaavn ↗'),
                              onPressed: () => launchYouTubeLink(
                                context,
                                'https://www.jiosaavn.com/',
                                'JioSaavn',
                              ),
                            ),
                            ActionChip(
                              label: const Text('Gaana ↗'),
                              onPressed: () => launchYouTubeLink(
                                context,
                                'https://gaana.com/',
                                'Gaana',
                              ),
                            ),
                            ActionChip(
                              label: const Text('Spotify ↗'),
                              onPressed: () => launchYouTubeLink(
                                context,
                                'https://open.spotify.com/',
                                'Spotify',
                              ),
                            ),
                            ActionChip(
                              label: const Text('YT Music ↗'),
                              onPressed: () => launchYouTubeLink(
                                context,
                                'https://music.youtube.com/',
                                'YT Music',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.badgeColor,
    required this.meta,
    required this.enabled,
    required this.onToggle,
    this.extra,
  });

  final String title;
  final String subtitle;
  final String badge;
  final Color badgeColor;
  final String meta;
  final bool enabled;
  final ValueChanged<bool> onToggle;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: badgeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurface.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meta,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: cs.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(value: enabled, onChanged: onToggle),
              ],
            ),
            if (extra != null) ...[
              const SizedBox(height: 10),
              extra!,
            ],
          ],
        ),
      ),
    );
  }
}
