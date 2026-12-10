import 'dart:io';

import '../finding.dart';
import '../http.dart' as http;
import '../osv.dart' show isSafeAdvisoryId;

typedef LatestVersionLookup = Future<String> Function(String name);
typedef GitHubLatestLookup =
    Future<String> Function(String repository, String source);
typedef GitHubAdvisoryLookup =
    Future<List<({String id, String url})>> Function(String repository);

final _package = RegExp(r'^[a-z][a-z0-9_]{0,63}$');
final _githubRepo = RegExp(
  r'^[A-Za-z0-9][A-Za-z0-9_.-]{0,38}/[A-Za-z0-9][A-Za-z0-9_.-]{0,99}$',
);
final _version = RegExp(r'^[0-9A-Za-z][0-9A-Za-z._+-]{0,63}$');
final _ghsaUrl = RegExp(
  r'^https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/security/advisories/GHSA-[a-z0-9]{4}-[a-z0-9]{4}-[a-z0-9]{4}$',
);

Map<String, String> _githubHeaders() {
  final token = Platform.environment['GITHUB_TOKEN'];
  return <String, String>{
    'Accept': 'application/vnd.github+json',
    'X-GitHub-Api-Version': '2022-11-28',
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };
}

Future<String> pubLatest(String name) async {
  final payload = await http.fetchJson(
    Uri.parse('https://pub.dev/api/packages/$name'),
  );
  final root = _object(payload, 'pub.dev response');
  final latest = _object(root['latest'], 'pub.dev latest release');
  final version = latest['version'];
  if (version is! String || !_version.hasMatch(version)) {
    throw FormatException('pub.dev returned an unsafe version: $version');
  }
  return version;
}

Future<String> githubLatest(String repository, String source) async {
  if (!_githubRepo.hasMatch(repository)) {
    throw FormatException('unsafe GitHub repository: $repository');
  }
  final headers = _githubHeaders();
  if (source == 'release') {
    final payload = await http.fetchJson(
      Uri.parse('https://api.github.com/repos/$repository/releases/latest'),
      headers: headers,
    );
    final root = _object(payload, 'GitHub latest release');
    final tag = root['tag_name'];
    if (tag is! String || !_version.hasMatch(tag)) {
      throw FormatException('GitHub returned an unsafe release tag: $tag');
    }
    return tag;
  }
  if (source == 'tag') {
    final payload = await http.fetchJson(
      Uri.parse('https://api.github.com/repos/$repository/tags?per_page=1'),
      headers: headers,
    );
    if (payload is! List || payload.isEmpty) {
      throw FormatException('GitHub returned no tags for $repository');
    }
    final first = _object(payload.first, 'GitHub tag');
    final name = first['name'];
    if (name is! String || !_version.hasMatch(name)) {
      throw FormatException('GitHub returned an unsafe tag name: $name');
    }
    return name;
  }
  throw FormatException('unsupported GitHub version source: $source');
}

Future<List<({String id, String url})>> githubSecurityAdvisories(
  String repository,
) async {
  if (!_githubRepo.hasMatch(repository)) {
    throw FormatException('unsafe GitHub repository: $repository');
  }
  final payload = await http.fetchJson(
    Uri.parse('https://api.github.com/repos/$repository/security-advisories'),
    headers: _githubHeaders(),
  );
  if (payload is! List) {
    throw FormatException(
      'GitHub advisories response for $repository was not a list',
    );
  }
  final advisories = <({String id, String url})>[];
  for (final raw in payload) {
    final item = _object(raw, 'GitHub security advisory');
    final id = item['ghsa_id'];
    final htmlUrl = item['html_url'];
    if (id is! String || !isSafeAdvisoryId(id)) {
      throw FormatException('GitHub returned an unsafe GHSA ID: $id');
    }
    if (htmlUrl is! String || !_ghsaUrl.hasMatch(htmlUrl)) {
      throw FormatException('GitHub returned an unsafe advisory URL: $htmlUrl');
    }
    advisories.add((id: id, url: htmlUrl));
  }
  return advisories;
}

Future<List<WatcherFinding>> dependencyReleaseFindings(
  Map<String, Object?> config, {
  LatestVersionLookup? latestVersion,
  GitHubLatestLookup? githubLatestVersion,
  GitHubAdvisoryLookup? githubAdvisories,
}) async {
  final pubLookup = latestVersion ?? pubLatest;
  final ghLookup = githubLatestVersion ?? githubLatest;
  final ghAdvisoryLookup = githubAdvisories ?? githubSecurityAdvisories;
  final rawPackages = config['packages'];
  if (rawPackages is! List || rawPackages.isEmpty) {
    throw const FormatException(
      'dependency watcher needs a non-empty reviewed packages list',
    );
  }
  final result = <WatcherFinding>[];
  for (final rawPackage in rawPackages) {
    final package = _object(rawPackage, 'critical package definition');
    final ecosystem = package['ecosystem'];
    final name = package['name'];
    final reviewed = package['reviewed_version'];
    final url = package['url'];
    if (reviewed is! String || !_version.hasMatch(reviewed)) {
      throw FormatException('invalid reviewed version for $name');
    }
    if (ecosystem == 'Pub') {
      if (name is! String || !_package.hasMatch(name)) {
        throw FormatException('unsupported reviewed dependency: $package');
      }
      if (url != 'https://pub.dev/packages/$name') {
        throw FormatException('invalid package URL for $name');
      }
      final latest = await pubLookup(name);
      if (!_version.hasMatch(latest)) {
        throw FormatException('pub.dev returned an unsafe version: $latest');
      }
      if (latest == reviewed) {
        continue;
      }
      final markerVersion = latest.replaceAll(RegExp(r'[^0-9A-Za-z_.-]'), '-');
      result.add(
        WatcherFinding(
          watcher: 'dependencies',
          marker: 'keybay-dependency-release-pub-$name-$markerVersion',
          title: 'Reviewed dependency release: $name $latest',
          subjects: <String>[
            'Pub/$name: reviewed $reviewed; published $latest',
          ],
          references: <({String label, String url})>[
            (label: 'Pub/$name', url: url as String),
          ],
        ),
      );
      continue;
    }
    if (ecosystem == 'GitHub') {
      final source = package['source'];
      if (name is! String || !_githubRepo.hasMatch(name)) {
        throw FormatException('unsupported GitHub dependency: $package');
      }
      if (source != 'release' && source != 'tag') {
        throw FormatException('invalid GitHub source for $name: $source');
      }
      if (url != 'https://github.com/$name') {
        throw FormatException('invalid GitHub URL for $name');
      }
      final slug = name.toLowerCase().replaceAll('/', '-');
      final latest = await ghLookup(name, source as String);
      if (!_version.hasMatch(latest)) {
        throw FormatException('GitHub returned an unsafe version: $latest');
      }
      if (latest != reviewed) {
        final markerVersion = latest.replaceAll(
          RegExp(r'[^0-9A-Za-z_.-]'),
          '-',
        );
        result.add(
          WatcherFinding(
            watcher: 'dependencies',
            marker: 'keybay-dependency-release-github-$slug-$markerVersion',
            title: 'Reviewed native dependency release: $name $latest',
            subjects: <String>[
              'GitHub/$name: reviewed $reviewed; upstream $latest',
            ],
            references: <({String label, String url})>[
              (label: 'GitHub/$name', url: url as String),
            ],
          ),
        );
      }
      for (final advisory in await ghAdvisoryLookup(name)) {
        if (!isSafeAdvisoryId(advisory.id) ||
            !_ghsaUrl.hasMatch(advisory.url)) {
          throw FormatException(
            'GitHub returned an unsafe advisory for $name: $advisory',
          );
        }
        result.add(
          WatcherFinding(
            watcher: 'dependencies',
            marker: 'keybay-dependency-advisory-github-$slug-${advisory.id}',
            title: 'Reviewed native dependency advisory: $name ${advisory.id}',
            subjects: <String>[
              'GitHub/$name: published repository advisory ${advisory.id}',
            ],
            references: <({String label, String url})>[
              (label: advisory.id, url: advisory.url),
            ],
          ),
        );
      }
      continue;
    }
    throw FormatException('unsupported reviewed dependency: $package');
  }
  return result;
}

Map<String, Object?> _object(Object? value, String label) {
  if (value is! Map) {
    throw FormatException('$label must be an object');
  }
  final result = <String, Object?>{};
  for (final entry in value.entries) {
    if (entry.key is! String) {
      throw FormatException('$label had a non-string key');
    }
    result[entry.key as String] = entry.value;
  }
  return result;
}
