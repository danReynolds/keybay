@Tags(['unit'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:test/test.dart';

void main() {
  test(
    'source and controlled AOT builds resolve the same declared identity',
    () async {
      final packageLibrary = await Isolate.resolvePackageUri(
        Uri.parse('package:keybay/keybay.dart'),
      );
      final packageConfig = await Isolate.packageConfig;
      expect(packageLibrary, isNotNull);
      expect(packageConfig, isNotNull);

      final packageRoot = File.fromUri(packageLibrary!).parent.parent;
      final compileHelper = File(
        '${packageRoot.path}${Platform.pathSeparator}bin'
        '${Platform.pathSeparator}keybay_compile.dart',
      );
      final fixture = Directory.systemTemp.createTempSync(
        'keybay_v2_identity_modes_',
      );
      addTearDown(() {
        if (fixture.existsSync()) fixture.deleteSync(recursive: true);
      });
      final bin = Directory('${fixture.path}${Platform.pathSeparator}bin')
        ..createSync();
      File(
        '${fixture.path}${Platform.pathSeparator}pubspec.yaml',
      ).writeAsStringSync('''
name: identity_fixture
environment:
  sdk: ^3.6.0
keybay:
  application_id: dev.example.mode-fixture
''');
      final entrypoint = File('${bin.path}${Platform.pathSeparator}main.dart')
        ..writeAsStringSync('''
import 'dart:io';
import 'package:keybay/src/process_hardening.dart';
import 'package:keybay/src/v2/application_identity.dart';

Future<void> main() async {
  try {
    final identity =
        await DartApplicationIdentityResolver.resolveCurrentProcess();
    stdout.write('\${identity.stableValue}|\$releaseBuild|\$hardeningEnabled');
  } on ApplicationIdentityFailure catch (error) {
    stderr.write(error);
    exitCode = 2;
  }
}
''');
      final packagesArgument =
          '--packages=${File.fromUri(packageConfig!).path}';

      final source = await Process.run(Platform.resolvedExecutable, <String>[
        '--disable-dart-dev',
        packagesArgument,
        entrypoint.path,
      ]);
      expect(source.exitCode, 0, reason: source.stderr as String?);
      // A source run is a debug build; the compiled outputs below are release
      // builds, so Keybay applies its full process hardening to them.
      expect(source.stdout, 'dev.example.mode-fixture|false|true');

      final output = File(
        '${fixture.path}${Platform.pathSeparator}'
        '${Platform.isWindows ? 'fixture.exe' : 'fixture'}',
      );
      final compilation =
          await Process.run(Platform.resolvedExecutable, <String>[
            '--disable-dart-dev',
            packagesArgument,
            compileHelper.path,
            entrypoint.path,
            '-o',
            output.path,
          ]);
      expect(compilation.exitCode, 0, reason: compilation.stderr as String?);
      expect(output.existsSync(), isTrue);

      final compiled = await Process.run(output.path, const <String>[]);
      expect(compiled.exitCode, 0, reason: compiled.stderr as String?);
      expect(compiled.stdout, 'dev.example.mode-fixture|true|true');

      if (Platform.isMacOS || Platform.isLinux) {
        final module = File('${fixture.path}/application.aot');
        final aotCompilation = await Process.run(Platform.resolvedExecutable, [
          '--disable-dart-dev',
          packagesArgument,
          compileHelper.path,
          '--aot-snapshot',
          '--no-process-hardening',
          entrypoint.path,
          '-o',
          module.path,
        ]);
        expect(aotCompilation.exitCode, 0, reason: '${aotCompilation.stderr}');
        final runtime = File(
          Platform.resolvedExecutable,
        ).parent.uri.resolve('dartaotruntime');
        final aot = await Process.run(runtime.toFilePath(), [module.path]);
        expect(aot.exitCode, 0, reason: '${aot.stderr}');
        expect(aot.stdout, 'dev.example.mode-fixture|true|false');
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  for (final workspace in [false, true]) {
    test(
      'path activation resolves its owner (workspace: $workspace)',
      () async {
        final identityLibrary = await Isolate.resolvePackageUri(
          Uri.parse('package:keybay/src/v2/application_identity.dart'),
        );
        expect(identityLibrary, isNotNull);

        final fixture = Directory.systemTemp.createTempSync(
          'keybay_v2_activation_mode_',
        );
        addTearDown(() {
          if (fixture.existsSync()) fixture.deleteSync(recursive: true);
        });
        final application = Directory(
          '${fixture.path}${Platform.pathSeparator}application',
        )..createSync();
        if (workspace) {
          File('${fixture.path}/pubspec.yaml').writeAsStringSync('''
name: activation_workspace
environment:
  sdk: '>=3.6.0 <4.0.0'
workspace:
  - application
keybay:
  application_id: dev.example.wrong-owner
''');
        }
        final libraryDirectory = Directory(
          '${application.path}${Platform.pathSeparator}lib'
          '${Platform.pathSeparator}src${Platform.pathSeparator}v2',
        )..createSync(recursive: true);
        File.fromUri(identityLibrary!).copySync(
          '${libraryDirectory.path}${Platform.pathSeparator}'
          'application_identity.dart',
        );
        File(
          '${application.path}${Platform.pathSeparator}pubspec.yaml',
        ).writeAsStringSync('''
name: keybay_v2_activation_fixture
${workspace ? 'resolution: workspace' : ''}
environment:
  sdk: '>=3.6.0 <4.0.0'
keybay:
  application_id: dev.example.activated-fixture
''');
        final executableDirectory = Directory(
          '${application.path}${Platform.pathSeparator}bin',
        )..createSync();
        File(
          '${executableDirectory.path}${Platform.pathSeparator}probe.dart',
        ).writeAsStringSync('''
import 'dart:io';
import 'dart:convert';
import 'package:keybay_v2_activation_fixture/src/v2/application_identity.dart';

Future<void> main() async {
  final inputs = await DartRuntimeIdentityInputs.currentProcess();
  final identity = DartApplicationIdentityResolver(inputs).resolve();
  stdout.write(jsonEncode({
    'value': identity.stableValue,
    'source': identity.source.name,
    'script': inputs.script.toString(),
  }));
}
''');
        final cache = Directory(
          '${fixture.path}${Platform.pathSeparator}pub-cache',
        )..createSync();
        final environment = <String, String>{'PUB_CACHE': cache.path};

        final activation = await Process.run(
          Platform.resolvedExecutable,
          <String>[
            'pub',
            'global',
            'activate',
            '--source',
            'path',
            application.path,
          ],
          environment: environment,
        );
        expect(activation.exitCode, 0, reason: '${activation.stderr}');

        final activated = await Process.run(
          Platform.resolvedExecutable,
          const <String>[
            'pub',
            'global',
            'run',
            'keybay_v2_activation_fixture:probe',
          ],
          environment: environment,
          workingDirectory: Directory.systemTemp.path,
        );
        expect(activated.exitCode, 0, reason: '${activated.stderr}');
        final result =
            jsonDecode('${activated.stdout}'.trim().split('\n').last)
                as Map<String, dynamic>;
        expect(result['value'], 'dev.example.activated-fixture');
        final script = File.fromUri(
          Uri.parse(result['script'] as String),
        ).resolveSymbolicLinksSync();
        final sourceScript = File(
          '${executableDirectory.path}/probe.dart',
        ).resolveSymbolicLinksSync();
        // Pub used cached snapshots before Dart 3.14. Newer SDKs can execute
        // the original source instead, with the same process evidence as a
        // direct source launch. Assert the evidence actually used, while both
        // modes must retain the member's declaration over the workspace decoy.
        if (script == sourceScript) {
          expect(result['source'], 'sourcePubspec');
        } else {
          final snapshotRoot = Directory(
            '${workspace ? fixture.path : application.path}'
            '/.dart_tool/pub/bin/keybay_v2_activation_fixture',
          ).resolveSymbolicLinksSync();
          expect(script, startsWith('$snapshotRoot${Platform.pathSeparator}'));
          expect(script, endsWith('.snapshot'));
          expect(result['source'], 'activatedPubspec');
        }
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }

  test('dart install resolves the retained application declaration', () async {
    if (!_supportsDartInstall()) {
      markTestSkipped('dart install requires Dart 3.10 or later');
      return;
    }

    final identityLibrary = await Isolate.resolvePackageUri(
      Uri.parse('package:keybay/src/v2/application_identity.dart'),
    );
    expect(identityLibrary, isNotNull);

    final fixture = Directory.systemTemp.createTempSync(
      'keybay_v2_install_mode_',
    );
    addTearDown(() {
      if (fixture.existsSync()) fixture.deleteSync(recursive: true);
    });
    final application = Directory(
      '${fixture.path}${Platform.pathSeparator}application',
    )..createSync();
    final libraryDirectory = Directory(
      '${application.path}${Platform.pathSeparator}lib'
      '${Platform.pathSeparator}src${Platform.pathSeparator}v2',
    )..createSync(recursive: true);
    File.fromUri(identityLibrary!).copySync(
      '${libraryDirectory.path}${Platform.pathSeparator}'
      'application_identity.dart',
    );
    File(
      '${application.path}${Platform.pathSeparator}pubspec.yaml',
    ).writeAsStringSync('''
name: keybay_v2_install_fixture
environment:
  sdk: '>=3.10.0 <4.0.0'
executables:
  probe:
keybay:
  application_id: dev.example.installed-fixture
''');
    final executableDirectory = Directory(
      '${application.path}${Platform.pathSeparator}bin',
    )..createSync();
    File(
      '${executableDirectory.path}${Platform.pathSeparator}probe.dart',
    ).writeAsStringSync('''
import 'dart:io';
import 'package:keybay_v2_install_fixture/src/v2/application_identity.dart';

Future<void> main() async {
  final identity =
      await DartApplicationIdentityResolver.resolveCurrentProcess();
  stdout.write('\${identity.stableValue}|\${identity.source.name}');
}
''');

    final dartDataHome = Directory(
      '${fixture.path}${Platform.pathSeparator}dart-data',
    )..createSync();
    final cache = Directory('${fixture.path}${Platform.pathSeparator}pub-cache')
      ..createSync();
    final environment = <String, String>{
      'DART_DATA_HOME': dartDataHome.path,
      'PUB_CACHE': cache.path,
    };
    final installation = await Process.run(
      Platform.resolvedExecutable,
      <String>['install', application.path],
      environment: environment,
    );
    expect(installation.exitCode, 0, reason: '${installation.stderr}');

    final installed = File(
      '${dartDataHome.path}${Platform.pathSeparator}install'
      '${Platform.pathSeparator}bin${Platform.pathSeparator}probe'
      '${Platform.isWindows ? '.bat' : ''}',
    );
    expect(installed.existsSync(), isTrue);
    final result = await Process.run(
      installed.path,
      const <String>[],
      environment: environment,
      runInShell: Platform.isWindows,
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, 'dev.example.installed-fixture|dartInstallPubspec');
  }, timeout: const Timeout(Duration(minutes: 2)));
}

bool _supportsDartInstall() {
  final match = RegExp(r'^(\d+)\.(\d+)').firstMatch(Platform.version);
  if (match == null) return false;
  final major = int.parse(match.group(1)!);
  final minor = int.parse(match.group(2)!);
  return major > 3 || (major == 3 && minor >= 10);
}
