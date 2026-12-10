import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../dependencies/watcher.dart';

const config = <String, Object?>{
  'packages': <Object?>[
    <String, Object?>{
      'ecosystem': 'Pub',
      'name': 'keypass',
      'reviewed_version': '0.1.0-dev.3',
      'url': 'https://pub.dev/packages/keypass',
    },
    <String, Object?>{
      'ecosystem': 'GitHub',
      'name': 'pq-code-package/mlkem-native',
      'source': 'release',
      'reviewed_version': 'v2.1.0',
      'url': 'https://github.com/pq-code-package/mlkem-native',
    },
    <String, Object?>{
      'ecosystem': 'GitHub',
      'name': 'Yubico/libfido2',
      'source': 'tag',
      'reviewed_version': '1.17.0',
      'url': 'https://github.com/Yubico/libfido2',
    },
  ],
};

void main() {
  test('reviewed dependency versions and empty advisories are quiet', () async {
    final found = await dependencyReleaseFindings(
      config,
      latestVersion: (_) async => '0.1.0-dev.3',
      githubLatestVersion: (repo, _) async =>
          repo == 'Yubico/libfido2' ? '1.17.0' : 'v2.1.0',
      githubAdvisories: (_) async => const [],
    );
    expect(found, isEmpty);
  });

  test(
    'new reviewed Pub and GitHub releases and advisories are report-ready',
    () async {
      final found = await dependencyReleaseFindings(
        config,
        latestVersion: (_) async => '0.1.0-dev.4+1',
        githubLatestVersion: (repo, source) async {
          if (repo == 'Yubico/libfido2') {
            expect(source, 'tag');
            return '1.17.1';
          }
          expect(source, 'release');
          return 'v2.1.1';
        },
        githubAdvisories: (repo) async => repo == 'pq-code-package/mlkem-native'
            ? const [
                (
                  id: 'GHSA-1234-5678-abcd',
                  url:
                      'https://github.com/pq-code-package/mlkem-native/security/advisories/GHSA-1234-5678-abcd',
                ),
              ]
            : const [],
      );
      expect(found.map((f) => f.marker), [
        'keybay-dependency-release-pub-keypass-0.1.0-dev.4-1',
        'keybay-dependency-release-github-pq-code-package-mlkem-native-v2.1.1',
        'keybay-dependency-advisory-github-pq-code-package-mlkem-native-GHSA-1234-5678-abcd',
        'keybay-dependency-release-github-yubico-libfido2-1.17.1',
      ]);
    },
  );

  test(
    'committed reviewed.json matches vendored C99 UPSTREAM.json and pubspec pins',
    () {
      final reviewed =
          jsonDecode(
                File('watchers/dependencies/reviewed.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      final packages = (reviewed['packages'] as List)
          .cast<Map<String, dynamic>>();
      final byName = <String, Map<String, dynamic>>{
        for (final p in packages) p['name'] as String: p,
      };

      // Every vendored C99 component in UPSTREAM.json must be tracked at its exact tag.
      final upstream =
          jsonDecode(
                File(
                  'packages/keybay/native/crypto/UPSTREAM.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      final components = upstream['components'] as Map<String, dynamic>;
      for (final component in components.values.cast<Map<String, dynamic>>()) {
        final repoUrl = component['repository'] as String;
        final repoName = repoUrl.replaceFirst('https://github.com/', '');
        final entry = byName[repoName];
        expect(
          entry,
          isNotNull,
          reason:
              'UPSTREAM.json component $repoName must be watched in reviewed.json',
        );
        expect(entry!['ecosystem'], 'GitHub');
        expect(entry['reviewed_version'], component['tag']);
        expect(entry['url'], repoUrl);
      }

      // Every Pub entry in reviewed.json must match packages/keybay/pubspec.yaml exact pin.
      final pubspec = File('packages/keybay/pubspec.yaml').readAsStringSync();
      for (final entry in packages.where((p) => p['ecosystem'] == 'Pub')) {
        final name = entry['name'] as String;
        final version = entry['reviewed_version'] as String;
        expect(
          RegExp(
            '^  $name: ${RegExp.escape(version)}\$',
            multiLine: true,
          ).hasMatch(pubspec),
          isTrue,
          reason:
              'reviewed.json Pub entry $name ($version) drifted from packages/keybay/pubspec.yaml',
        );
      }

      // Every listed lockfile must exist.
      final lockfiles = File(
        'watchers/dependencies/lockfiles.txt',
      ).readAsLinesSync().where((l) => l.trim().isNotEmpty);
      expect(lockfiles, contains('apps/keybay_demo/pubspec.lock'));
      for (final path in lockfiles) {
        expect(
          File(path).existsSync(),
          isTrue,
          reason: 'missing lockfile $path',
        );
      }
    },
  );
}
