import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:keybay/keybay.dart';

/// Keeps crash artifacts from persisting an open session's secrets.
///
/// A session holds its store key, and the TUI may hold revealed plaintext, so a
/// core file would outlive the operation that authorized them. Every command
/// reads [Keybay.processHardening] before anything else, which applies the
/// SDK's hardening before a passphrase or PIN is read. This class adds only
/// the `keybay run` hand-off: the SDK leaves the hard core limit unchanged, so
/// the program gets the caller's original soft limit immediately before
/// `execve`, which itself restores dumpability.
abstract final class ProcessHardening {
  static int? _callerSoftCoreLimit;

  /// Remembers the caller's soft core limit once, then hardens the process.
  static KeybayProcessHardening apply() {
    _callerSoftCoreLimit ??= _softCoreLimit();
    return Keybay.processHardening;
  }

  /// The error that stops a command, or null. Failed core-dump protection and
  /// actively attached debuggers (or rejected non-dumpable settings) are fatal;
  /// benign user-namespace confinement (toolbox, distrobox, rootless
  /// containers) is reported in the TUI's Security settings instead.
  static String? refusal(KeybayProcessHardening hardening) {
    if (hardening.coreDumps.status == KeybayHardeningStatus.failed) {
      return 'error: could not disable core dumps for this process: '
          '${hardening.coreDumps.detail}.';
    }
    if (hardening.debuggerAttach.status == KeybayHardeningStatus.failed &&
        (hardening.debuggerAttach.cause == KeybayHardeningCause.traced ||
            hardening.debuggerAttach.cause ==
                KeybayHardeningCause.settingRejected)) {
      return 'error: refusing to run while debugger protection failed: '
          '${hardening.debuggerAttach.detail}.';
    }
    return null;
  }

  /// Gives an exec'd program the caller's original soft core limit.
  static void restoreForExec() => _setSoftCoreLimit(_callerSoftCoreLimit);

  /// Reinstates the zero soft limit when `execve` fails and Keybay continues.
  /// Dumpability is unchanged by a failed exec.
  static void reapplyAfterFailedExec() => _setSoftCoreLimit(0);

  static void _setSoftCoreLimit(int? soft) {
    if (soft == null) return;
    final limit = calloc<_Rlimit>();
    try {
      if (_getrlimit(_rlimitCore, limit) != 0) return;
      limit.ref.current = soft;
      _setrlimit(_rlimitCore, limit);
    } finally {
      calloc.free(limit);
    }
  }

  static int? _softCoreLimit() {
    if (!Platform.isMacOS && !Platform.isLinux) return null;
    final limit = calloc<_Rlimit>();
    try {
      return _getrlimit(_rlimitCore, limit) == 0 ? limit.ref.current : null;
    } finally {
      calloc.free(limit);
    }
  }
}

// RLIMIT_CORE is 4 on both Darwin and Linux; rlim_t is 64-bit on every
// supported ABI.
const int _rlimitCore = 4;

final class _Rlimit extends Struct {
  @Uint64()
  external int current;

  @Uint64()
  external int maximum;
}

final DynamicLibrary _libc = DynamicLibrary.process();

final int Function(int, Pointer<_Rlimit>) _getrlimit = _libc
    .lookupFunction<
      Int32 Function(Int32, Pointer<_Rlimit>),
      int Function(int, Pointer<_Rlimit>)
    >('getrlimit');

final int Function(int, Pointer<_Rlimit>) _setrlimit = _libc
    .lookupFunction<
      Int32 Function(Int32, Pointer<_Rlimit>),
      int Function(int, Pointer<_Rlimit>)
    >('setrlimit');
