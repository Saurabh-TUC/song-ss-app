import 'dart:convert';

import 'package:http/http.dart' as http;

/// Published release metadata constants (kept in sync with `pubspec.yaml`).
const String kAppVersion = '2.3.0';
const int kAppBuildNumber = 8;
const String kRepoUrl = 'https://github.com/Saurabh-TUC/song-ss-app';
const String kReleasesUrl = 'https://github.com/Saurabh-TUC/song-ss-app/releases';
const String kVersionCheckUrl =
    'https://saurabh-tuc.github.io/song-ss-app/version.json';
const String kApkDownloadUrl =
    'https://saurabh-tuc.github.io/song-ss-app/downloads/Song.ss.apk';

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.currentVersion,
    required this.currentBuild,
    required this.latestVersion,
    required this.latestBuild,
    required this.isUpdateAvailable,
    required this.downloadUrl,
    required this.repoUrl,
  });

  final String currentVersion;
  final int currentBuild;
  final String latestVersion;
  final int latestBuild;
  final bool isUpdateAvailable;
  final String downloadUrl;
  final String repoUrl;
}

/// Checks the GitHub Pages release manifest (`version.json`) so Android users
/// can update Song.ss directly from the repository inside Settings.
class AppUpdateService {
  AppUpdateService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<AppUpdateInfo> checkForUpdates() async {
    final uri = Uri.parse(kVersionCheckUrl).replace(
      queryParameters: {'t': '${DateTime.now().millisecondsSinceEpoch}'},
    );
    final res = await _client.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Update server returned HTTP ${res.statusCode}.');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return parseVersionPayload(data);
  }

  static AppUpdateInfo parseVersionPayload(
    Map<String, dynamic> data, {
    String currentVersion = kAppVersion,
    int currentBuild = kAppBuildNumber,
  }) {
    final latestVersion = (data['version']?.toString() ?? currentVersion).trim();
    final latestBuild =
        int.tryParse(data['build_number']?.toString() ?? '') ?? currentBuild;
    final hasUpdate = latestBuild > currentBuild ||
        _compareSemver(latestVersion, currentVersion) > 0;

    return AppUpdateInfo(
      currentVersion: currentVersion,
      currentBuild: currentBuild,
      latestVersion: latestVersion,
      latestBuild: latestBuild,
      isUpdateAvailable: hasUpdate,
      downloadUrl: kApkDownloadUrl,
      repoUrl: kRepoUrl,
    );
  }

  static int _compareSemver(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (var i = 0; i < 3; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  void dispose() {
    _client.close();
  }
}
