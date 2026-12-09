@TestOn('mac-os || linux')
@Tags(['unit'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:keybay/keybay.dart';
import 'package:test/test.dart';

import 'support/v2_store_crash_worker.dart';

void main() {
  late Directory workerBuildDir;
  late String workerExecutable;

  setUpAll(() async {
    workerBuildDir = Directory.systemTemp.createTempSync('keybay-crash-bin-');
    final package = await Isolate.resolvePackageUri(
      Uri.parse('package:keybay/keybay.dart'),
    );
    final packageRoot = File.fromUri(package!).parent.parent;
    final cryptoDir = '${packageRoot.path}/native/crypto';
    final cc =
        Platform.environment['CC'] ?? (Platform.isMacOS ? 'clang' : 'cc');
    final libName = Platform.isMacOS
        ? 'libkeybay_crypto.dylib'
        : 'libkeybay_crypto.so';
    final libPath = '${workerBuildDir.path}/$libName';
    final ccResult = await Process.run(cc, [
      '-std=c99',
      '-O2',
      '-fPIC',
      '-fvisibility=hidden',
      '-I$cryptoDir',
      if (Platform.isMacOS) ...[
        '-dynamiclib',
        '-Wl,-exported_symbol,_keybay_*',
        '-Wl,-install_name,@rpath/$libName',
      ] else ...[
        '-shared',
        '-Wl,-z,nodelete',
        '-Wl,-soname,$libName',
      ],
      '$cryptoDir/keybay_crypto.c',
      '$cryptoDir/keybay_posix.c',
      '$cryptoDir/third_party/monocypher/monocypher.c',
      '-o',
      libPath,
    ]);
    if (ccResult.exitCode != 0) {
      fail('failed to compile crash worker crypto library: ${ccResult.stderr}');
    }
    workerExecutable = '${workerBuildDir.path}/v2_store_crash_worker';
    final compileResult = await Process.run(Platform.resolvedExecutable, [
      'compile',
      'exe',
      '-Dkeybay.crypto.manual_bundle=true',
      '${packageRoot.path}/test/support/v2_store_crash_worker.dart',
      '-o',
      workerExecutable,
    ], workingDirectory: packageRoot.path);
    if (compileResult.exitCode != 0) {
      fail('failed to compile crash worker: ${compileResult.stderr}');
    }
  });

  tearDownAll(() {
    if (workerBuildDir.existsSync()) {
      workerBuildDir.deleteSync(recursive: true);
    }
  });

  for (final operation in ['write', 'remove']) {
    for (final point in [
      'partial-stage',
      'before-replace',
      'after-replace',
      'acknowledged',
    ]) {
      test(
        '$operation survives SIGKILL at $point with one complete generation',
        () async {
          final created = Directory.systemTemp.createTempSync('keybay-crash-');
          final root = Directory(created.resolveSymbolicLinksSync());
          Process? worker;
          addTearDown(() async {
            worker?.kill(ProcessSignal.sigkill);
            await worker?.exitCode;
            if (root.existsSync()) root.deleteSync(recursive: true);
          });
          for (final dir in [
            root,
            Directory('${root.path}/store'),
            Directory('${root.path}/provider'),
          ]) {
            dir.createSync(recursive: true);
            expect(Process.runSync('chmod', ['700', dir.path]).exitCode, 0);
          }
          final engine = CrashHost(root).engine();
          final initial = await engine.open();
          expect(initial.wasInitialized, isTrue);
          await initial.set('stable', 'acknowledged-value-canary');
          await initial.set('value', 'old-value-canary');
          await initial.auth.add(crashPhrase('original'));
          await initial.close();
          final originalStore = File(
            '${root.path}/store/keybay.v2.store',
          ).readAsBytesSync();
          worker = await Process.start(workerExecutable, [
            root.path,
            operation,
            point,
          ]);
          final output = worker.stdout
              .transform(utf8.decoder)
              .transform(const LineSplitter());
          final errors = worker.stderr.transform(utf8.decoder).join();
          try {
            expect(
              // Includes a cold Dart worker and production Argon2 under CI load.
              await output.first.timeout(const Duration(minutes: 1)),
              'ready:$point',
            );
          } on Object catch (error) {
            worker.kill(ProcessSignal.sigkill);
            final code = await worker.exitCode.timeout(
              const Duration(seconds: 10),
            );
            fail(
              'worker did not reach $point: $error; exit=$code stderr=${await errors}',
            );
          }
          expect(worker.kill(ProcessSignal.sigkill), isTrue);
          expect(
            await worker.exitCode.timeout(const Duration(seconds: 10)),
            -9,
          );
          expect(await errors, isEmpty);

          final replaced = point == 'after-replace' || point == 'acknowledged';
          final recoveredEngine = CrashHost(root).engine();
          final removed = operation == 'remove' && replaced;
          if (operation == 'remove') {
            await expectLater(
              removed
                  ? recoveredEngine.open(credential: crashPhrase('original'))
                  : recoveredEngine.open(),
              throwsA(
                isA<KeybayException>().having(
                  (e) => e.code,
                  'code',
                  removed
                      ? KeybayErrorCode.protectionMismatch
                      : KeybayErrorCode.authRequired,
                ),
              ),
            );
          }
          final recovered = await recoveredEngine.open(
            credential: removed ? null : crashPhrase('original'),
          );
          expect(recovered.wasInitialized, isFalse);
          expect(await recovered.get('stable'), 'acknowledged-value-canary');
          expect(
            await recovered.get('value'),
            operation == 'write' && replaced
                ? 'new-value-canary'
                : 'old-value-canary',
          );
          expect(await recovered.listKeys(), ['stable', 'value']);
          final live = File(
            '${root.path}/store/keybay.v2.store',
          ).readAsBytesSync();
          expect(latin1.decode(live), isNot(contains('value-canary')));
          if (!replaced) expect(live, originalStore);
          expect(
            File('${root.path}/store/keybay.v2.stage').existsSync(),
            isFalse,
          );
          // A successful subsequent mutation proves the dead process released its
          // native lock and abandoned ciphertext cannot obstruct the next writer.
          await recovered.set('after-crash', 'writable');
          await recovered.close();
          await recoveredEngine.reset();
        },
        timeout: const Timeout(Duration(minutes: 2)),
      );
    }
  }
}
