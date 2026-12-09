import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';

const nativeCryptoAsset = 'src/ffi/native_crypto.dart';
const _libName = 'keybay_crypto';

Future<void> main(List<String> arguments) =>
    build(arguments, buildNativeCrypto);

Future<void> buildNativeCrypto(
  BuildInput input,
  BuildOutputBuilder output,
) async {
  if (!input.config.buildCodeAssets) return;
  final config = input.config.code;
  final os = config.targetOS;
  if (os != OS.macOS && os != OS.linux && os != OS.iOS && os != OS.android) {
    // Keybay fails closed on unsupported host platforms (e.g. Windows).
    return;
  }

  final root = input.packageRoot;
  final cryptoDir = root.resolve('native/crypto/');
  final tracked = await Directory.fromUri(cryptoDir)
      .list(recursive: true, followLinks: false)
      .where(
        (entry) =>
            entry is File && !entry.uri.path.endsWith('keybay_crypto_test.c'),
      )
      .map((entry) => entry.uri)
      .toList();
  output.dependencies.addAll([...tracked, root.resolve('pubspec.yaml')]);

  final objDir = input.outputDirectory.resolve('obj-$pid/');
  final outDir = input.outputDirectory.resolve('crypto/');
  await Directory.fromUri(objDir).create(recursive: true);
  await Directory.fromUri(outDir).create(recursive: true);

  final preferStatic =
      config.linkModePreference == LinkModePreference.static ||
      config.linkModePreference == LinkModePreference.preferStatic;
  final artifactName = _artifactFilename(os, staticLib: preferStatic);
  final staged = File.fromUri(outDir.resolve(artifactName));
  final tmpStaged = File.fromUri(outDir.resolve('$artifactName.$pid.tmp'));

  final toolchain = _resolveToolchain(config);
  final commonFlags = <String>[
    ...toolchain.targetFlags,
    '-std=c99',
    '-O2',
    '-fPIC',
    '-fstack-protector-strong',
    if (os == OS.linux || os == OS.android) ...[
      '-U_FORTIFY_SOURCE',
      '-D_FORTIFY_SOURCE=2',
    ],
    '-fvisibility=hidden',
    '-ffunction-sections',
    '-fdata-sections',
    '-I${cryptoDir.toFilePath()}',
  ];

  final keybayObj = File.fromUri(objDir.resolve('keybay_crypto.o'));
  final posixObj = File.fromUri(objDir.resolve('keybay_posix.o'));
  final monocypherObj = File.fromUri(objDir.resolve('monocypher.o'));

  try {
    await _run(toolchain.compiler, [
      ...toolchain.compilerPrefix,
      ...commonFlags,
      '-Wall',
      '-Wextra',
      '-c',
      cryptoDir.resolve('keybay_crypto.c').toFilePath(),
      '-o',
      keybayObj.path,
    ]);
    await _run(toolchain.compiler, [
      ...toolchain.compilerPrefix,
      ...commonFlags,
      '-Wall',
      '-Wextra',
      '-c',
      cryptoDir.resolve('keybay_posix.c').toFilePath(),
      '-o',
      posixObj.path,
    ]);
    await _run(toolchain.compiler, [
      ...toolchain.compilerPrefix,
      ...commonFlags,
      '-c',
      cryptoDir.resolve('third_party/monocypher/monocypher.c').toFilePath(),
      '-o',
      monocypherObj.path,
    ]);

    if (await tmpStaged.exists()) await tmpStaged.delete();
    if (preferStatic) {
      if (os == OS.macOS || os == OS.iOS) {
        // Relocatable link localizes all Monocypher crypto_* symbols so static
        // archives never collide with or interpose another dependency's symbols.
        final mergedObj = File.fromUri(
          objDir.resolve('keybay_crypto_merged.o'),
        );
        await _run(toolchain.compiler, [
          ...toolchain.compilerPrefix,
          ...toolchain.targetFlags,
          '-r',
          '-nostdlib',
          '-Wl,-exported_symbol,_keybay_*',
          keybayObj.path,
          posixObj.path,
          monocypherObj.path,
          '-o',
          mergedObj.path,
        ]);
        await _run(toolchain.archiver, ['rcs', tmpStaged.path, mergedObj.path]);
      } else {
        await _run(toolchain.archiver, [
          'rcs',
          tmpStaged.path,
          keybayObj.path,
          posixObj.path,
          monocypherObj.path,
        ]);
      }
    } else if (os == OS.macOS || os == OS.iOS) {
      await _run(toolchain.compiler, [
        ...toolchain.compilerPrefix,
        ...toolchain.targetFlags,
        '-dynamiclib',
        '-Wl,-dead_strip',
        '-Wl,-exported_symbol,_keybay_*',
        '-Wl,-headerpad_max_install_names',
        '-Wl,-install_name,@rpath/$artifactName',
        keybayObj.path,
        posixObj.path,
        monocypherObj.path,
        '-o',
        tmpStaged.path,
      ]);
    } else {
      await _run(toolchain.compiler, [
        ...toolchain.compilerPrefix,
        ...toolchain.targetFlags,
        '-shared',
        '-Wl,--gc-sections',
        '-Wl,-z,nodelete',
        '-Wl,-z,relro,-z,now',
        '-Wl,-z,noexecstack',
        if (os == OS.android) '-Wl,-z,max-page-size=16384',
        '-Wl,-soname,$artifactName',
        keybayObj.path,
        posixObj.path,
        monocypherObj.path,
        '-o',
        tmpStaged.path,
      ]);
    }
    // Atomic replace so an already-mmap'd library in another process is never
    // truncated in place.
    await tmpStaged.rename(staged.path);
  } finally {
    if (await tmpStaged.exists()) {
      await tmpStaged.delete();
    }
    final objDirectory = Directory.fromUri(objDir);
    if (await objDirectory.exists()) {
      await objDirectory.delete(recursive: true);
    }
  }

  output.assets.code.add(
    CodeAsset(
      package: input.packageName,
      name: nativeCryptoAsset,
      linkMode: preferStatic ? StaticLinking() : DynamicLoadingBundled(),
      file: staged.uri,
    ),
  );
}

final class _Toolchain {
  const _Toolchain({
    required this.compiler,
    required this.compilerPrefix,
    required this.archiver,
    required this.targetFlags,
  });

  final String compiler;
  final List<String> compilerPrefix;
  final String archiver;
  final List<String> targetFlags;
}

_Toolchain _resolveToolchain(CodeConfig config) {
  final os = config.targetOS;
  final arch = config.targetArchitecture;
  final cCompiler = config.cCompiler;

  if (os == OS.macOS) {
    final archFlag = arch == Architecture.x64 ? 'x86_64' : 'arm64';
    final sysroot = _xcrunSdkPath('macosx');
    return _Toolchain(
      compiler: cCompiler?.compiler.toFilePath() ?? 'clang',
      compilerPrefix: const [],
      archiver: cCompiler?.archiver.toFilePath() ?? 'ar',
      targetFlags: [
        '-arch',
        archFlag,
        '-mmacosx-version-min=${config.macOS.targetVersion}.0',
        if (sysroot != null) ...['-isysroot', sysroot],
      ],
    );
  }

  if (os == OS.iOS) {
    final archFlag = arch == Architecture.x64 ? 'x86_64' : 'arm64';
    final isSim = config.iOS.targetSdk == IOSSdk.iPhoneSimulator;
    final sdk = isSim ? 'iphonesimulator' : 'iphoneos';
    final minFlag = isSim
        ? '-miphonesimulator-version-min=${config.iOS.targetVersion}.0'
        : '-miphoneos-version-min=${config.iOS.targetVersion}.0';
    if (cCompiler != null) {
      final sysroot = _xcrunSdkPath(sdk);
      return _Toolchain(
        compiler: cCompiler.compiler.toFilePath(),
        compilerPrefix: const [],
        archiver: cCompiler.archiver.toFilePath(),
        targetFlags: [
          '-arch',
          archFlag,
          minFlag,
          if (sysroot != null) ...['-isysroot', sysroot],
        ],
      );
    }
    return _Toolchain(
      compiler: 'xcrun',
      compilerPrefix: ['--sdk', sdk, 'clang'],
      archiver: 'ar',
      targetFlags: ['-arch', archFlag, minFlag],
    );
  }

  if (os == OS.android) {
    final targetTriple = switch (arch) {
      Architecture.arm64 => 'aarch64-linux-android',
      Architecture.arm => 'armv7a-linux-androideabi',
      Architecture.x64 => 'x86_64-linux-android',
      Architecture.ia32 => 'i686-linux-android',
      _ => throw UnsupportedError('Unsupported Android architecture: $arch'),
    };
    final api = config.android.targetNdkApi;
    if (cCompiler != null) {
      return _Toolchain(
        compiler: cCompiler.compiler.toFilePath(),
        compilerPrefix: const [],
        archiver: cCompiler.archiver.toFilePath(),
        targetFlags: ['--target=$targetTriple$api'],
      );
    }
    final ndkRoot =
        Platform.environment['ANDROID_NDK_HOME'] ??
        Platform.environment['ANDROID_NDK_ROOT'] ??
        Platform.environment['ANDROID_NDK'];
    if (ndkRoot != null && ndkRoot.isNotEmpty) {
      final hostTag = Platform.isMacOS ? 'darwin-x86_64' : 'linux-x86_64';
      final binDir = '$ndkRoot/toolchains/llvm/prebuilt/$hostTag/bin';
      return _Toolchain(
        compiler: '$binDir/$targetTriple$api-clang',
        compilerPrefix: const [],
        archiver: '$binDir/llvm-ar',
        targetFlags: const [],
      );
    }
    throw StateError(
      'Keybay native crypto Android build requires cCompiler from the Dart/'
      'Flutter toolchain or ANDROID_NDK_HOME.',
    );
  }

  // Linux (host or cross via config.cCompiler).
  return _Toolchain(
    compiler: cCompiler?.compiler.toFilePath() ?? 'cc',
    compilerPrefix: const [],
    archiver: cCompiler?.archiver.toFilePath() ?? 'ar',
    targetFlags: const [],
  );
}

String? _xcrunSdkPath(String sdk) {
  try {
    final result = Process.runSync('xcrun', ['--sdk', sdk, '--show-sdk-path']);
    if (result.exitCode != 0) return null;
    final path = (result.stdout as String).trim();
    return path.isEmpty ? null : path;
  } on Object {
    return null;
  }
}

String _artifactFilename(OS os, {required bool staticLib}) {
  if (staticLib) return 'lib$_libName.a';
  return switch (os) {
    OS.macOS || OS.iOS => 'lib$_libName.dylib',
    OS.linux || OS.android => 'lib$_libName.so',
    _ => throw UnsupportedError('Unsupported target OS: $os'),
  };
}

Future<void> _run(String executable, List<String> arguments) async {
  final ProcessResult result;
  try {
    result = await Process.run(executable, arguments);
  } on ProcessException catch (error) {
    throw StateError(
      'Keybay native crypto build requires a C99 compiler ($executable): $error',
    );
  }
  if (result.exitCode != 0) {
    throw StateError(
      'Keybay native crypto build failed in $executable '
      '(exit ${result.exitCode}).\n${result.stdout}\n${result.stderr}',
    );
  }
}
