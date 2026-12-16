import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'cli_style.dart';
import 'failure.dart';
import 'process_hardening.dart';
import 'terminal.dart';

/// A launch request prepared before opening Keybay. No environment overlay
/// participates in executable selection, and execution never searches again.
final class PreparedCommand {
  PreparedCommand({required this.path, required List<String> arguments})
    : arguments = List.unmodifiable(arguments);
  final String path;
  final List<String> arguments;
}

abstract interface class CommandExecutor {
  PreparedCommand prepare({
    required String executable,
    required List<String> arguments,
    required Map<String, String> environment,
  });
  Future<int> execute({
    required PreparedCommand command,
    required Map<String, String> overlay,
    Uint8List? stdinBytes,
  });
}

abstract interface class ExecveSystem {
  int execve({
    required String path,
    required List<String> arguments,
    required Map<String, String> overlay,
  });
  Future<int> spawnWithStdin({
    required String path,
    required List<String> arguments,
    required Map<String, String> overlay,
    required Uint8List stdinBytes,
  });
  int get errno;
}

final class SystemCommandExecutor implements CommandExecutor {
  SystemCommandExecutor({
    required this.stderr,
    required this.workingDirectory,
    this.style = const CliStyle.plain(),
  });
  final StringSink stderr;
  final String workingDirectory;
  final CliStyle style;
  PosixCommandExecutor? _delegate;
  PosixCommandExecutor get _executor => _delegate ??= PosixCommandExecutor(
    system: NativeExecveSystem(),
    stderr: stderr,
    workingDirectory: workingDirectory,
    style: style,
  );

  @override
  PreparedCommand prepare({
    required String executable,
    required List<String> arguments,
    required Map<String, String> environment,
  }) => _executor.prepare(
    executable: executable,
    arguments: arguments,
    environment: environment,
  );

  @override
  Future<int> execute({
    required PreparedCommand command,
    required Map<String, String> overlay,
    Uint8List? stdinBytes,
  }) => _executor.execute(
    command: command,
    overlay: overlay,
    stdinBytes: stdinBytes,
  );
}

final class PosixCommandExecutor implements CommandExecutor {
  PosixCommandExecutor({
    required this.system,
    required this.stderr,
    required this.workingDirectory,
    this.style = const CliStyle.plain(),
  });
  final ExecveSystem system;
  final StringSink stderr;
  final String workingDirectory;
  final CliStyle style;

  static final _access = DynamicLibrary.process()
      .lookupFunction<
        Int32 Function(Pointer<Utf8>, Int32),
        int Function(Pointer<Utf8>, int)
      >('access');

  @override
  PreparedCommand prepare({
    required String executable,
    required List<String> arguments,
    required Map<String, String> environment,
  }) {
    if (!Platform.isLinux && !Platform.isMacOS) {
      throw UnsupportedError('POSIX launch required');
    }
    var unusable = false;
    final path = environment['PATH'];
    final candidates = executable.contains('/')
        ? [executable]
        : [
            if (path != null)
              for (final directory in path.split(':'))
                directory.isEmpty ? executable : '$directory/$executable',
          ];
    for (final candidate in candidates) {
      final absolute = candidate.startsWith('/')
          ? candidate
          : '$workingDirectory/$candidate';
      try {
        final canonical = File(absolute).resolveSymbolicLinksSync();
        if (FileStat.statSync(canonical).type != FileSystemEntityType.file) {
          unusable = true;
          continue;
        }
        final nativePath = canonical.toNativeUtf8();
        try {
          if (_access(nativePath, 1 /* X_OK */) != 0) {
            unusable = true;
            continue;
          }
        } finally {
          malloc.free(nativePath);
        }
        return PreparedCommand(
          path: canonical,
          arguments: [executable, ...arguments],
        );
      } on FileSystemException catch (error) {
        // Missing/dangling paths are distinct from inaccessible existing ones.
        final code = error.osError?.errorCode;
        if (code != 2 && code != 20) unusable = true;
      }
    }
    throw CliFailure(
      exitCode: unusable ? 126 : 127,
      lines: [
        unusable
            ? 'error: command is not executable: ${terminalQuoted(executable)}'
            : 'error: command not found: ${terminalQuoted(executable)}',
        'Check the inherited PATH or use an executable absolute command path.',
      ],
    );
  }

  @override
  Future<int> execute({
    required PreparedCommand command,
    required Map<String, String> overlay,
    Uint8List? stdinBytes,
  }) async {
    if (stdinBytes != null) {
      final status = await system.spawnWithStdin(
        path: command.path,
        arguments: command.arguments,
        overlay: overlay,
        stdinBytes: stdinBytes,
      );
      if (status >= 0) return status;
      stderr.writeln(
        style.diagnosticLine(
          'error: command is not executable: ${terminalQuoted(command.path)}',
        ),
      );
      stderr.writeln(
        'Check the command format and interpreter (errno ${system.errno}).',
      );
      return 126;
    }
    final result = system.execve(
      path: command.path,
      arguments: command.arguments,
      overlay: overlay,
    );
    if (result != -1) {
      stderr.writeln(
        style.diagnosticLine(
          'error: execve returned unexpectedly; report this bug.',
        ),
      );
      return 1;
    }
    // Resolution succeeded earlier. A disappeared/replaced target, missing
    // interpreter or bad format is now an invocation failure, never a retry.
    stderr.writeln(
      style.diagnosticLine(
        'error: command is not executable: ${terminalQuoted(command.path)}',
      ),
    );
    stderr.writeln(
      'Check the command format and interpreter (errno ${system.errno}).',
    );
    return 126;
  }
}

typedef _NativeExecve =
    Int32 Function(
      Pointer<Utf8>,
      Pointer<Pointer<Utf8>>,
      Pointer<Pointer<Utf8>>,
    );
typedef _DartExecve =
    int Function(Pointer<Utf8>, Pointer<Pointer<Utf8>>, Pointer<Pointer<Utf8>>);
typedef _NativeErrnoLocation = Pointer<Int32> Function();
typedef _DartErrnoLocation = Pointer<Int32> Function();
typedef _NativeSignal = Pointer<Void> Function(Int32, Pointer<Void>);
typedef _DartSignal = Pointer<Void> Function(int, Pointer<Void>);
typedef _NativeSigmask = Int32 Function(Int32, Pointer<Void>, Pointer<Void>);
typedef _DartSigmask = int Function(int, Pointer<Void>, Pointer<Void>);
typedef _NSGetEnviron = Pointer<Pointer<Pointer<Utf8>>> Function();
typedef _NativePipe = Int32 Function(Pointer<Int32>);
typedef _DartPipe = int Function(Pointer<Int32>);
typedef _NativeFcntlInt = Int32 Function(Int32, Int32, VarArgs<(Int32,)>);
typedef _DartFcntlInt = int Function(int, int, int);
typedef _NativeClose = Int32 Function(Int32);
typedef _DartClose = int Function(int);
typedef _NativeWrite = IntPtr Function(Int32, Pointer<Uint8>, IntPtr);
typedef _DartWrite = int Function(int, Pointer<Uint8>, int);
typedef _NativeWaitpid = Int32 Function(Int32, Pointer<Int32>, Int32);
typedef _DartWaitpid = int Function(int, Pointer<Int32>, int);
typedef _NativeSpawnInit = Int32 Function(Pointer<Void>);
typedef _DartSpawnInit = int Function(Pointer<Void>);
typedef _NativeSpawnAddDup2 = Int32 Function(Pointer<Void>, Int32, Int32);
typedef _DartSpawnAddDup2 = int Function(Pointer<Void>, int, int);
typedef _NativeSpawnAddClose = Int32 Function(Pointer<Void>, Int32);
typedef _DartSpawnAddClose = int Function(Pointer<Void>, int);
typedef _NativeSpawnSetFlags = Int32 Function(Pointer<Void>, Int16);
typedef _DartSpawnSetFlags = int Function(Pointer<Void>, int);
typedef _NativeSpawnSetSig = Int32 Function(Pointer<Void>, Pointer<Void>);
typedef _DartSpawnSetSig = int Function(Pointer<Void>, Pointer<Void>);
typedef _NativePosixSpawn =
    Int32 Function(
      Pointer<Int32>,
      Pointer<Utf8>,
      Pointer<Void>,
      Pointer<Void>,
      Pointer<Pointer<Utf8>>,
      Pointer<Pointer<Utf8>>,
    );
typedef _DartPosixSpawn =
    int Function(
      Pointer<Int32>,
      Pointer<Utf8>,
      Pointer<Void>,
      Pointer<Void>,
      Pointer<Pointer<Utf8>>,
      Pointer<Pointer<Utf8>>,
    );

// Signal state the Dart VM alters for its own use, undone at the exec boundary
// so the child starts the way a shell would start it. Verified with a C probe:
// the VM leaves SIGPIPE ignored and SIGTTOU blocked on the calling thread, and
// both an ignored disposition and the thread's mask survive execve.
const int _sigint = 2; // same value on macOS and Linux
const int _sigpipe = 13; // same value on macOS and Linux
const int _eintr = 4; // same value on macOS and Linux
const int _epipe = 32; // same value on macOS and Linux
const int _fSetFd = 2; // F_SETFD on macOS and Linux
const int _fdCloexec = 1; // FD_CLOEXEC on macOS and Linux
const int _posixSpawnSetSigDef = 0x04; // same value on macOS and glibc
const int _posixSpawnSetSigMask = 0x08; // same value on macOS and glibc
// Oversized for both macOS (8-byte pointers) and Linux glibc (80/336-byte
// inline structs).
const int _spawnStructBytes = 512;
final int _sigSetmask = Platform.isMacOS ? 3 : 2; // SIG_SETMASK
// At least sizeof(sigset_t) everywhere keybay runs (Linux 128, macOS 4); a
// zero-filled buffer is the empty set on both, so no sigemptyset binding.
const int _sigsetBytes = 128;
final Pointer<Void> _sigDfl = Pointer<Void>.fromAddress(0); // SIG_DFL
final Pointer<Void> _sigIgn = Pointer<Void>.fromAddress(1); // SIG_IGN

final class NativeExecveSystem implements ExecveSystem {
  NativeExecveSystem() {
    if (!Platform.isMacOS && !Platform.isLinux) {
      throw UnsupportedError('keybay run supports macOS and Linux only');
    }
    final library = DynamicLibrary.process();
    _execve = library.lookupFunction<_NativeExecve, _DartExecve>('execve');
    final errnoSymbol = Platform.isMacOS ? '__error' : '__errno_location';
    _errnoLocation = library
        .lookupFunction<_NativeErrnoLocation, _DartErrnoLocation>(errnoSymbol);
    _signal = library.lookupFunction<_NativeSignal, _DartSignal>('signal');
    _pthreadSigmask = library.lookupFunction<_NativeSigmask, _DartSigmask>(
      'pthread_sigmask',
    );
    _pipe = library.lookupFunction<_NativePipe, _DartPipe>('pipe');
    _fcntlInt = library.lookupFunction<_NativeFcntlInt, _DartFcntlInt>('fcntl');
    _close = library.lookupFunction<_NativeClose, _DartClose>('close');
    _write = library.lookupFunction<_NativeWrite, _DartWrite>('write');
    _waitpid = library.lookupFunction<_NativeWaitpid, _DartWaitpid>('waitpid');
    _spawnFileActionsInit = library
        .lookupFunction<_NativeSpawnInit, _DartSpawnInit>(
          'posix_spawn_file_actions_init',
        );
    _spawnFileActionsDestroy = library
        .lookupFunction<_NativeSpawnInit, _DartSpawnInit>(
          'posix_spawn_file_actions_destroy',
        );
    _spawnFileActionsAddDup2 = library
        .lookupFunction<_NativeSpawnAddDup2, _DartSpawnAddDup2>(
          'posix_spawn_file_actions_adddup2',
        );
    _spawnFileActionsAddClose = library
        .lookupFunction<_NativeSpawnAddClose, _DartSpawnAddClose>(
          'posix_spawn_file_actions_addclose',
        );
    _spawnAttrInit = library.lookupFunction<_NativeSpawnInit, _DartSpawnInit>(
      'posix_spawnattr_init',
    );
    _spawnAttrDestroy = library
        .lookupFunction<_NativeSpawnInit, _DartSpawnInit>(
          'posix_spawnattr_destroy',
        );
    _spawnAttrSetFlags = library
        .lookupFunction<_NativeSpawnSetFlags, _DartSpawnSetFlags>(
          'posix_spawnattr_setflags',
        );
    _spawnAttrSetSigDefault = library
        .lookupFunction<_NativeSpawnSetSig, _DartSpawnSetSig>(
          'posix_spawnattr_setsigdefault',
        );
    _spawnAttrSetSigMask = library
        .lookupFunction<_NativeSpawnSetSig, _DartSpawnSetSig>(
          'posix_spawnattr_setsigmask',
        );
    _posixSpawn = library.lookupFunction<_NativePosixSpawn, _DartPosixSpawn>(
      'posix_spawn',
    );
    // The raw `char **environ`. macOS dylibs cannot import the symbol
    // directly; _NSGetEnviron() is Apple's documented accessor. Linux exports
    // it as a plain data symbol.
    if (Platform.isMacOS) {
      final nsGetEnviron = library.lookupFunction<_NSGetEnviron, _NSGetEnviron>(
        '_NSGetEnviron',
      );
      _environ = () => nsGetEnviron().value;
    } else {
      final environSymbol = library.lookup<Pointer<Pointer<Utf8>>>('environ');
      _environ = () => environSymbol.value;
    }
  }

  late final _DartExecve _execve;
  late final _DartErrnoLocation _errnoLocation;
  late final _DartSignal _signal;
  late final _DartSigmask _pthreadSigmask;
  late final _DartPipe _pipe;
  late final _DartFcntlInt _fcntlInt;
  late final _DartClose _close;
  late final _DartWrite _write;
  late final _DartWaitpid _waitpid;
  late final _DartSpawnInit _spawnFileActionsInit;
  late final _DartSpawnInit _spawnFileActionsDestroy;
  late final _DartSpawnAddDup2 _spawnFileActionsAddDup2;
  late final _DartSpawnAddClose _spawnFileActionsAddClose;
  late final _DartSpawnInit _spawnAttrInit;
  late final _DartSpawnInit _spawnAttrDestroy;
  late final _DartSpawnSetFlags _spawnAttrSetFlags;
  late final _DartSpawnSetSig _spawnAttrSetSigDefault;
  late final _DartSpawnSetSig _spawnAttrSetSigMask;
  late final _DartPosixSpawn _posixSpawn;
  late final Pointer<Pointer<Utf8>> Function() _environ;
  int _lastErrno = 0;

  @override
  int get errno => _lastErrno;

  @override
  int execve({
    required String path,
    required List<String> arguments,
    required Map<String, String> overlay,
  }) {
    _validateNativeStrings(path, arguments, overlay);

    final allocatedStrings = <_NativeString>[];
    Pointer<Pointer<Utf8>>? argumentPointers;
    Pointer<Pointer<Utf8>>? environmentPointers;
    Pointer<Uint8>? emptyMask;
    Pointer<Uint8>? previousMask;
    Pointer<Void>? previousSigpipe;
    var maskChanged = false;
    var rlimitRestored = false;
    try {
      final pathPointer = _allocateString(path, allocatedStrings);
      argumentPointers = _allocateStrings(arguments, allocatedStrings);
      environmentPointers = _buildEnvironmentPointers(
        overlay,
        allocatedStrings,
      );
      // Hand the child shell-default signal state:
      // - SIGPIPE back to SIG_DFL, so a pipeline member dies silently on a
      //   closed pipe instead of surfacing EPIPE errors it never expects — the
      //   same reset CPython's subprocess performs for the dispositions it
      //   ignores. (A parent that deliberately ignored SIGPIPE before invoking
      //   keybay is indistinguishable from the VM's own ignore; shell-default
      //   fidelity wins that tie.)
      // - An empty signal mask via the calling thread (execve keeps that
      //   thread's mask). Neither call can fail with these constant arguments.
      emptyMask = calloc<Uint8>(_sigsetBytes);
      previousMask = calloc<Uint8>(_sigsetBytes);
      previousSigpipe = _signal(_sigpipe, _sigDfl);
      _pthreadSigmask(_sigSetmask, emptyMask.cast(), previousMask.cast());
      maskChanged = true;
      // The program gets the caller's core-file limit; Keybay's zero limit is
      // process hardening, not child policy. execve restores dumpability.
      ProcessHardening.restoreForExec();
      rlimitRestored = true;
      final result = _execve(
        pathPointer,
        argumentPointers,
        environmentPointers,
      );
      // Read errno before the finally block below: its restore calls run on
      // this thread first and must not clobber the exec failure code.
      _lastErrno = _errnoLocation().value;
      return result;
    } finally {
      // A successful exec replaces this process image and never reaches here.
      // On failure, put the VM's signal state back first — the CLI still has
      // diagnostics to write and must not die of its own SIGPIPE — then
      // overwrite every native staging copy before releasing it; the
      // unavoidable Dart heap copies remain documented by SR-7. Inherited
      // environ entry pointers are libc's memory holding only parent values:
      // neither scrubbed nor freed.
      if (rlimitRestored) ProcessHardening.reapplyAfterFailedExec();
      if (maskChanged && previousMask != null) {
        _pthreadSigmask(_sigSetmask, previousMask.cast(), nullptr);
      }
      if (previousSigpipe != null) _signal(_sigpipe, previousSigpipe);
      if (emptyMask != null) calloc.free(emptyMask);
      if (previousMask != null) calloc.free(previousMask);
      for (final allocation in allocatedStrings) {
        try {
          allocation.pointer
              .cast<Uint8>()
              .asTypedList(allocation.byteLength + 1)
              .fillRange(0, allocation.byteLength + 1, 0);
        } finally {
          malloc.free(allocation.pointer);
        }
      }
      if (argumentPointers != null) calloc.free(argumentPointers);
      if (environmentPointers != null) calloc.free(environmentPointers);
    }
  }

  @override
  Future<int> spawnWithStdin({
    required String path,
    required List<String> arguments,
    required Map<String, String> overlay,
    required Uint8List stdinBytes,
  }) async {
    _validateNativeStrings(path, arguments, overlay);
    // On Linux, dart:io's ExitCodeHandler reaps exited children with
    // waitpid(-1, WNOHANG), which can race with a raw posix_spawn child and
    // cause waitpid(childPid) to fail with ECHILD. Route Linux --stdin through
    // Process.start so the child PID is tracked by dart:io while keeping
    // native posix_spawn on macOS (where dart:io tracks PIDs via kqueue).
    if (Platform.isLinux) {
      return _spawnWithStdinLinux(
        path: path,
        arguments: arguments,
        overlay: overlay,
        stdinBytes: stdinBytes,
      );
    }
    return _spawnWithStdinPosix(
      path: path,
      arguments: arguments,
      overlay: overlay,
      stdinBytes: stdinBytes,
    );
  }

  Future<int> _spawnWithStdinLinux({
    required String path,
    required List<String> arguments,
    required Map<String, String> overlay,
    required Uint8List stdinBytes,
  }) async {
    late final Process process;
    var rlimitRestored = false;
    try {
      ProcessHardening.restoreForExec();
      rlimitRestored = true;
      process = await Process.start(
        path,
        arguments.skip(1).toList(),
        environment: overlay,
        includeParentEnvironment: true,
      );
    } on ProcessException catch (error) {
      _lastErrno = error.errorCode;
      return -1;
    } finally {
      if (rlimitRestored) ProcessHardening.reapplyAfterFailedExec();
    }

    final outDone = stdout.addStream(process.stdout);
    final errDone = stderr.addStream(process.stderr);
    final stdinDone = () async {
      try {
        if (stdinBytes.isNotEmpty) {
          process.stdin.add(stdinBytes);
          await process.stdin.flush();
        }
        await process.stdin.close();
      } on IOException {
        // Child exited or closed stdin before consuming all bytes (EPIPE).
      }
    }();
    await Future.wait<void>(<Future<void>>[stdinDone, outDone, errDone]);
    return process.exitCode;
  }

  int _spawnWithStdinPosix({
    required String path,
    required List<String> arguments,
    required Map<String, String> overlay,
    required Uint8List stdinBytes,
  }) {
    final allocatedStrings = <_NativeString>[];
    Pointer<Pointer<Utf8>>? argumentPointers;
    Pointer<Pointer<Utf8>>? environmentPointers;
    Pointer<Int32>? pipeFds;
    Pointer<Int32>? pidPointer;
    Pointer<Int32>? statusPointer;
    Pointer<Uint8>? fileActions;
    Pointer<Uint8>? spawnAttr;
    Pointer<Uint8>? emptyMask;
    Pointer<Uint8>? sigDefaultMask;
    Pointer<Uint8>? payloadBuffer;
    var fileActionsInitialized = false;
    var spawnAttrInitialized = false;
    var readFd = -1;
    var writeFd = -1;
    var rlimitRestored = false;
    Pointer<Void>? previousSigint;
    try {
      pipeFds = calloc<Int32>(2);
      if (_pipe(pipeFds) != 0) {
        _lastErrno = _errnoLocation().value;
        return -1;
      }
      readFd = pipeFds[0];
      writeFd = pipeFds[1];
      if (readFd != 0) _fcntlInt(readFd, _fSetFd, _fdCloexec);
      _fcntlInt(writeFd, _fSetFd, _fdCloexec);

      fileActions = calloc<Uint8>(_spawnStructBytes);
      final actionsInit = _spawnFileActionsInit(fileActions.cast());
      if (actionsInit != 0) {
        _lastErrno = actionsInit;
        return -1;
      }
      fileActionsInitialized = true;
      if (readFd != 0) {
        final dupResult = _spawnFileActionsAddDup2(
          fileActions.cast(),
          readFd,
          0,
        );
        if (dupResult != 0) {
          _lastErrno = dupResult;
          return -1;
        }
        final closeReadResult = _spawnFileActionsAddClose(
          fileActions.cast(),
          readFd,
        );
        if (closeReadResult != 0) {
          _lastErrno = closeReadResult;
          return -1;
        }
      }
      final closeWriteResult = _spawnFileActionsAddClose(
        fileActions.cast(),
        writeFd,
      );
      if (closeWriteResult != 0) {
        _lastErrno = closeWriteResult;
        return -1;
      }

      spawnAttr = calloc<Uint8>(_spawnStructBytes);
      final attrInit = _spawnAttrInit(spawnAttr.cast());
      if (attrInit != 0) {
        _lastErrno = attrInit;
        return -1;
      }
      spawnAttrInitialized = true;
      emptyMask = calloc<Uint8>(_sigsetBytes);
      sigDefaultMask = calloc<Uint8>(_sigsetBytes);
      // Both macOS (Darwin) and Linux (arm64/x86_64 glibc) are little-endian
      // with bit (signo - 1) in the first 32-bit word of sigset_t.
      sigDefaultMask.cast<Uint32>().value = 1 << (_sigpipe - 1);
      final setFlags = _spawnAttrSetFlags(
        spawnAttr.cast(),
        _posixSpawnSetSigDef | _posixSpawnSetSigMask,
      );
      final setSigDef = _spawnAttrSetSigDefault(
        spawnAttr.cast(),
        sigDefaultMask.cast(),
      );
      final setSigMask = _spawnAttrSetSigMask(
        spawnAttr.cast(),
        emptyMask.cast(),
      );
      if (setFlags != 0 || setSigDef != 0 || setSigMask != 0) {
        _lastErrno = setFlags != 0
            ? setFlags
            : (setSigDef != 0 ? setSigDef : setSigMask);
        return -1;
      }

      final pathPointer = _allocateString(path, allocatedStrings);
      argumentPointers = _allocateStrings(arguments, allocatedStrings);
      environmentPointers = _buildEnvironmentPointers(
        overlay,
        allocatedStrings,
      );
      pidPointer = calloc<Int32>();

      ProcessHardening.restoreForExec();
      rlimitRestored = true;
      final spawnResult = _posixSpawn(
        pidPointer,
        pathPointer,
        fileActions.cast(),
        spawnAttr.cast(),
        argumentPointers,
        environmentPointers,
      );
      ProcessHardening.reapplyAfterFailedExec();
      rlimitRestored = false;
      if (spawnResult != 0) {
        _lastErrno = spawnResult;
        return -1;
      }
      final childPid = pidPointer.value;

      // Close the read end in the parent immediately so EOF and EPIPE behave
      // cleanly.
      _close(readFd);
      readFd = -1;

      // Ignore SIGINT in the parent across both stdin streaming and waitpid so
      // the foreground child handles Ctrl+C directly, unblocking any stalled
      // pipe write with EPIPE and guaranteeing our finally block scrubs the
      // native secret buffer before exit.
      previousSigint = _signal(_sigint, _sigIgn);

      if (stdinBytes.isNotEmpty) {
        payloadBuffer = malloc<Uint8>(stdinBytes.length);
        payloadBuffer.asTypedList(stdinBytes.length).setAll(0, stdinBytes);
        var offset = 0;
        while (offset < stdinBytes.length) {
          final written = _write(
            writeFd,
            payloadBuffer + offset,
            stdinBytes.length - offset,
          );
          if (written > 0) {
            offset += written;
            continue;
          }
          if (written == 0) break;
          final err = _errnoLocation().value;
          if (err == _eintr) continue;
          if (err == _epipe) break;
          break;
        }
      }
      _close(writeFd);
      writeFd = -1;

      statusPointer = calloc<Int32>();
      while (true) {
        final waited = _waitpid(childPid, statusPointer, 0);
        if (waited == childPid) break;
        if (waited == -1 && _errnoLocation().value == _eintr) continue;
        _lastErrno = _errnoLocation().value;
        return 1;
      }
      final rawStatus = statusPointer.value;
      final termSignal = rawStatus & 0x7f;
      if (termSignal == 0) {
        return (rawStatus >> 8) & 0xff;
      }
      return 128 + termSignal;
    } finally {
      if (rlimitRestored) ProcessHardening.reapplyAfterFailedExec();
      if (previousSigint != null) _signal(_sigint, previousSigint);
      if (readFd >= 0) _close(readFd);
      if (writeFd >= 0) _close(writeFd);
      if (payloadBuffer != null) {
        try {
          payloadBuffer
              .asTypedList(stdinBytes.length)
              .fillRange(0, stdinBytes.length, 0);
        } finally {
          malloc.free(payloadBuffer);
        }
      }
      if (fileActionsInitialized && fileActions != null) {
        _spawnFileActionsDestroy(fileActions.cast());
      }
      if (spawnAttrInitialized && spawnAttr != null) {
        _spawnAttrDestroy(spawnAttr.cast());
      }
      if (fileActions != null) calloc.free(fileActions);
      if (spawnAttr != null) calloc.free(spawnAttr);
      if (emptyMask != null) calloc.free(emptyMask);
      if (sigDefaultMask != null) calloc.free(sigDefaultMask);
      if (pipeFds != null) calloc.free(pipeFds);
      if (pidPointer != null) calloc.free(pidPointer);
      if (statusPointer != null) calloc.free(statusPointer);
      for (final allocation in allocatedStrings) {
        try {
          allocation.pointer
              .cast<Uint8>()
              .asTypedList(allocation.byteLength + 1)
              .fillRange(0, allocation.byteLength + 1, 0);
        } finally {
          malloc.free(allocation.pointer);
        }
      }
      if (argumentPointers != null) calloc.free(argumentPointers);
      if (environmentPointers != null) calloc.free(environmentPointers);
    }
  }

  /// The child's envp: every raw `environ` entry whose name the manifest does
  /// not overlay passes through as its original pointer — byte-exact,
  /// including values `Platform.environment` cannot represent (it silently
  /// drops entries whose value is not valid UTF-8; verified) — followed by a
  /// freshly encoded `NAME=value` per overlay entry.
  Pointer<Pointer<Utf8>> _buildEnvironmentPointers(
    Map<String, String> overlay,
    List<_NativeString> allocatedStrings,
  ) {
    final overlayNames = <Uint8List>[
      for (final name in overlay.keys) utf8.encode(name),
    ];
    final inherited = <Pointer<Utf8>>[];
    final environ = _environ();
    if (environ != nullptr) {
      for (var index = 0; environ[index] != nullptr; index++) {
        final entry = environ[index];
        final raw = entry.cast<Uint8>();
        var length = 0;
        while (raw[length] != 0) {
          length++;
        }
        if (!overlayShadowsEnvEntry(raw.asTypedList(length), overlayNames)) {
          inherited.add(entry);
        }
      }
    }
    final pointers = calloc<Pointer<Utf8>>(
      inherited.length + overlay.length + 1,
    );
    var index = 0;
    for (final entry in inherited) {
      pointers[index++] = entry;
    }
    for (final entry in overlay.entries) {
      pointers[index++] = _allocateString(
        '${entry.key}=${entry.value}',
        allocatedStrings,
      );
    }
    pointers[index] = nullptr;
    return pointers;
  }
}

/// Whether a raw `environ` entry (the bytes of `NAME=VALUE`, no trailing NUL)
/// names a variable in [overlayNames] (each the UTF-8 bytes of one overlay
/// name). Byte-level on purpose: inherited entries never round-trip through
/// Dart strings. An entry without `=` can never match — overlay names cannot
/// contain `=` — so a parent's malformed entry passes through untouched.
bool overlayShadowsEnvEntry(Uint8List entry, List<Uint8List> overlayNames) {
  var nameLength = 0;
  while (nameLength < entry.length && entry[nameLength] != 0x3d /* '=' */ ) {
    nameLength++;
  }
  if (nameLength == entry.length) {
    return false;
  }
  for (final name in overlayNames) {
    if (name.length != nameLength) {
      continue;
    }
    var matches = true;
    for (var index = 0; index < nameLength; index++) {
      if (entry[index] != name[index]) {
        matches = false;
        break;
      }
    }
    if (matches) {
      return true;
    }
  }
  return false;
}

Pointer<Pointer<Utf8>> _allocateStrings(
  List<String> values,
  List<_NativeString> allocatedStrings,
) {
  final pointers = calloc<Pointer<Utf8>>(values.length + 1);
  for (var index = 0; index < values.length; index++) {
    final pointer = _allocateString(values[index], allocatedStrings);
    pointers[index] = pointer;
  }
  pointers[values.length] = nullptr;
  return pointers;
}

Pointer<Utf8> _allocateString(
  String value,
  List<_NativeString> allocatedStrings,
) {
  final pointer = value.toNativeUtf8(allocator: malloc);
  allocatedStrings.add(_NativeString(pointer, pointer.length));
  return pointer;
}

final class _NativeString {
  const _NativeString(this.pointer, this.byteLength);

  final Pointer<Utf8> pointer;
  final int byteLength;
}

void _validateNativeStrings(
  String path,
  List<String> arguments,
  Map<String, String> overlay,
) {
  if (path.contains('\u0000')) {
    throw StateError('command path contains NUL');
  }
  for (final argument in arguments) {
    if (argument.contains('\u0000')) {
      throw StateError('command argument contains NUL');
    }
  }
  // Only the overlay is materialized as new envp strings; inherited environ
  // entries are already valid environ bytes by construction.
  for (final entry in overlay.entries) {
    if (entry.key.contains('=') ||
        entry.key.contains('\u0000') ||
        entry.value.contains('\u0000')) {
      throw StateError(
        'child environment overlay is not representable as envp',
      );
    }
  }
}
