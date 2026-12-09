import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

/// Validates a POSIX base directory read from an environment variable such as
/// `HOME`, `XDG_CONFIG_HOME`, or `XDG_STATE_HOME`.
///
/// Rejects relative paths, NUL bytes, root `/`, and any `..` traversal segment.
String? validatePreferenceBaseDirectory(String? value) {
  if (value == null || !value.startsWith('/') || value.contains('\u0000')) {
    return null;
  }
  final segments = value.split('/');
  if (segments.contains('..')) return null;
  var end = value.length;
  while (end > 1 && value.codeUnitAt(end - 1) == 0x2f) {
    end -= 1;
  }
  final normalized = value.substring(0, end);
  return normalized == '/' ? null : normalized;
}

/// Reads a bounded private preference file without following leaf symlinks,
/// without following a symlinked immediate parent directory, and without
/// blocking on non-regular files such as FIFOs.
Future<Uint8List?> readPrivatePreferenceFile(
  File file, {
  required int maximumBytes,
}) async {
  if (await FileSystemEntity.type(file.parent.path, followLinks: false) ==
      FileSystemEntityType.link) {
    return null;
  }
  if (!Platform.isMacOS && !Platform.isLinux) {
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      return null;
    }
    RandomAccessFile? handle;
    try {
      handle = await file.open();
      final bytes = await handle.read(maximumBytes + 1);
      return bytes.length > maximumBytes ? null : bytes;
    } finally {
      try {
        await handle?.close();
      } on Object {
        // Optional local state.
      }
    }
  }

  final libc = DynamicLibrary.process();
  final open = libc
      .lookupFunction<
        Int32 Function(Pointer<Utf8>, Int32),
        int Function(Pointer<Utf8>, int)
      >('open');
  final read = libc
      .lookupFunction<
        IntPtr Function(Int32, Pointer<Uint8>, IntPtr),
        int Function(int, Pointer<Uint8>, int)
      >('read');
  final close = libc.lookupFunction<Int32 Function(Int32), int Function(int)>(
    'close',
  );
  final errnoLoc = libc
      .lookupFunction<Pointer<Int32> Function(), Pointer<Int32> Function()>(
        Platform.isMacOS ? '__error' : '__errno_location',
      );
  final path = file.path.toNativeUtf8();
  late final int fd;
  try {
    // O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC | O_NOCTTY
    final flags =
        _posixNoFollowFlag() |
        (Platform.isMacOS
            ? 0x4 | 0x1000000 | 0x20000
            : 0x800 | 0x80000 | 0x100);
    fd = open(path, flags);
  } finally {
    malloc.free(path);
  }
  if (fd < 0) return null;

  final buffer = calloc<Uint8>(maximumBytes + 1);
  try {
    final descriptorPath = Platform.isLinux
        ? '/proc/self/fd/$fd'
        : '/dev/fd/$fd';
    if (FileStat.statSync(descriptorPath).type != FileSystemEntityType.file) {
      return null;
    }
    var count = 0;
    while (count <= maximumBytes) {
      final n = read(fd, buffer + count, maximumBytes + 1 - count);
      if (n < 0) {
        if (errnoLoc().value == 4 /* EINTR */ ) continue;
        return null;
      }
      if (n == 0) break;
      count += n;
    }
    if (count > maximumBytes) return null;
    return Uint8List.fromList(buffer.asTypedList(count));
  } finally {
    calloc.free(buffer);
    close(fd);
  }
}

/// Atomically writes a private preference file with `0700` parent/staging
/// directories and `0600` file permissions, refusing symlinked parents or
/// non-regular leaf targets.
Future<void> writePrivatePreferenceFile(
  File file,
  String contents, {
  required String tempPrefix,
  required String nonRegularMessage,
}) async {
  final parentKind = await FileSystemEntity.type(
    file.parent.path,
    followLinks: false,
  );
  if (parentKind != FileSystemEntityType.notFound &&
      parentKind != FileSystemEntityType.directory) {
    throw FileSystemException(nonRegularMessage, file.parent.path);
  }
  final kind = await FileSystemEntity.type(file.path, followLinks: false);
  if (kind != FileSystemEntityType.file &&
      kind != FileSystemEntityType.notFound) {
    throw FileSystemException(nonRegularMessage, file.path);
  }
  await file.parent.create(recursive: true);
  if (await FileSystemEntity.type(file.parent.path, followLinks: false) !=
      FileSystemEntityType.directory) {
    throw FileSystemException(nonRegularMessage, file.parent.path);
  }
  _posixChmod(file.parent.path, 0x1c0); // 0700
  final temporary = await file.parent.createTemp(tempPrefix);
  try {
    _posixChmod(temporary.path, 0x1c0); // 0700
    final stage = File('${temporary.path}/preference');
    await stage.writeAsString(contents, flush: true);
    _posixChmod(stage.path, 0x180); // 0600
    final currentKind = await FileSystemEntity.type(
      file.path,
      followLinks: false,
    );
    if (currentKind != FileSystemEntityType.file &&
        currentKind != FileSystemEntityType.notFound) {
      throw FileSystemException(nonRegularMessage, file.path);
    }
    await stage.rename(file.path);
  } finally {
    try {
      await temporary.delete(recursive: true);
    } on FileSystemException {
      // Cleanup failure must not misreport a successfully saved preference.
    }
  }
}

int _posixNoFollowFlag() {
  if (Platform.isMacOS) return 0x0100;
  final abi = Abi.current();
  if (abi == Abi.linuxArm || abi == Abi.linuxArm64) return 0x8000;
  if (abi == Abi.linuxIA32 ||
      abi == Abi.linuxX64 ||
      abi == Abi.linuxRiscv32 ||
      abi == Abi.linuxRiscv64) {
    return 0x20000;
  }
  throw UnsupportedError('Unsupported POSIX O_NOFOLLOW ABI: $abi');
}

void _posixChmod(String path, int mode) {
  if (!Platform.isMacOS && !Platform.isLinux) return;
  final libc = DynamicLibrary.process();
  final chmod = libc
      .lookupFunction<
        Int32 Function(Pointer<Utf8>, Uint32),
        int Function(Pointer<Utf8>, int)
      >('chmod');
  final nativePath = path.toNativeUtf8();
  try {
    chmod(nativePath, mode);
  } finally {
    malloc.free(nativePath);
  }
}
