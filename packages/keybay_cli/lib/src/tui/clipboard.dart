import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'clipboard_contract.dart';
export 'clipboard_contract.dart';

/// Resolved write-and-clear clipboard transport for the TUI.
final class SystemClipboard {
  const SystemClipboard({required this.write, required this.clear});

  final Future<void> Function(String) write;
  final Future<void> Function() clear;
}

/// Wayland `wl-copy` arguments, adding `--sensitive` when supported by the
/// installed `wl-clipboard` (2.3+) so clipboard managers skip secret history.
List<String> linuxWaylandCopyArguments({required bool sensitive}) => [
  if (sensitive) '--sensitive',
  '--type',
  'text/plain;charset=utf-8',
];

Future<bool?> _probeWlCopySensitive(String executable) async {
  Process? child;
  try {
    child = await Process.start(
      executable,
      const ['--help'],
      includeParentEnvironment: false,
      environment: const {'LANG': 'C.UTF-8'},
    );
    await child.stdin.close();
    const decoder = Utf8Decoder(allowMalformed: true);
    final stdoutFuture = child.stdout
        .transform(decoder)
        .join()
        .catchError((_) => '');
    final stderrFuture = child.stderr
        .transform(decoder)
        .join()
        .catchError((_) => '');
    final results = await Future.wait<Object?>([
      child.exitCode,
      stdoutFuture,
      stderrFuture,
    ]).timeout(const Duration(seconds: 2));
    if (results[0] != 0) return null;
    final text = '${results[1]}\n${results[2]}';
    return text.contains('--sensitive');
  } on Object {
    child?.kill(ProcessSignal.sigkill);
    return null;
  }
}

/// Resolve one explicit write-only transport before reading any record. There
/// is no PATH lookup, shell, OSC 52 fallback, or clipboard read API.
Future<void> Function(String)? systemCopy() => systemClipboard()?.write;

/// Resolve write and best-effort clear transports for the active desktop.
SystemClipboard? systemClipboard() {
  if (Platform.isMacOS) {
    final pasteboard = MacPasteboard();
    return SystemClipboard(
      write: (text) async {
        try {
          pasteboard.write(text);
        } on Object {
          throw const TuiCopyException();
        }
      },
      clear: () async {
        try {
          pasteboard.clearIfUnchanged();
        } on Object {
          // Best-effort clipboard clearing must never interrupt the TUI.
        }
      },
    );
  }
  if (!Platform.isLinux) return null;
  final env = Platform.environment;
  final waylandDisplay = env['WAYLAND_DISPLAY'] ?? '';
  final wayland = waylandDisplay.isNotEmpty;
  final xdgRuntime = env['XDG_RUNTIME_DIR'] ?? '';
  if (wayland &&
      (waylandDisplay.contains('/') ||
          waylandDisplay.contains('..') ||
          waylandDisplay.contains('\u0000') ||
          !xdgRuntime.startsWith('/') ||
          xdgRuntime.split('/').contains('..') ||
          xdgRuntime.contains('\u0000'))) {
    return null;
  }
  final executable = wayland ? '/usr/bin/wl-copy' : '/usr/bin/xclip';
  if ((!wayland &&
          !RegExp(r'^:[0-9]+(?:\.[0-9]+)?$').hasMatch(env['DISPLAY'] ?? '')) ||
      !File(executable).existsSync()) {
    return null;
  }
  bool? waylandSensitive;
  final clearArguments = wayland
      ? const ['--clear']
      : const ['-selection', 'clipboard', '-in'];
  final environment = <String, String>{
    'LANG': 'C.UTF-8',
    for (final key in [
      'DISPLAY',
      'WAYLAND_DISPLAY',
      'XDG_RUNTIME_DIR',
      'XAUTHORITY',
      'HOME',
    ])
      if (env[key] case final value?) key: value,
  };
  Future<void> runTool(List<String> args, List<int> inputBytes) async {
    Process? child;
    StreamSubscription<List<int>>? output;
    StreamSubscription<List<int>>? errors;
    try {
      child = await Process.start(
        executable,
        args,
        environment: environment,
        includeParentEnvironment: false,
      );
      output = child.stdout.listen((_) {});
      errors = child.stderr.listen((_) {});
      final process = child;
      await (() async {
        if (inputBytes.isNotEmpty) {
          process.stdin.add(inputBytes);
        }
        await process.stdin.close();
        if (await process.exitCode != 0) throw const TuiCopyException();
      })().timeout(const Duration(seconds: 3));
    } on Object {
      child?.kill(ProcessSignal.sigkill);
      throw const TuiCopyException();
    } finally {
      await output?.cancel();
      await errors?.cancel();
    }
  }

  return SystemClipboard(
    write: (text) async {
      final bool sensitive;
      if (wayland) {
        final cached = waylandSensitive;
        if (cached != null) {
          sensitive = cached;
        } else {
          final probed = await _probeWlCopySensitive(executable);
          if (probed != null) waylandSensitive = probed;
          sensitive = probed ?? false;
        }
      } else {
        sensitive = false;
      }
      final args = wayland
          ? linuxWaylandCopyArguments(sensitive: sensitive)
          : const ['-selection', 'clipboard', '-in', '-target', 'UTF8_STRING'];
      final bytes = utf8.encode(text);
      try {
        await runTool(args, bytes);
      } finally {
        bytes.fillRange(0, bytes.length, 0);
      }
    },
    clear: () async {
      try {
        await runTool(clearArguments, const <int>[]);
      } on Object {
        // Best-effort clipboard clearing must never interrupt the TUI.
      }
    },
  );
}

/// `NSPasteboardContentsCurrentHostOnly`: no Continuity/Universal Clipboard.
const int _currentHostOnly = 1;

/// The nspasteboard.org markers asking clipboard managers not to show or
/// record an item. They are conventions each manager chooses to honor.
const List<String> _sensitiveMarkers = [
  'org.nspasteboard.ConcealedType',
  'org.nspasteboard.TransientType',
];

/// AppKit's typed string API avoids pbcopy's RTF/EPS type inference. Temporary
/// native UTF-8 buffers are cleared, and an autorelease pool scopes NSStrings.
/// The optional named board is only for isolated native qualification.
final class MacPasteboard {
  MacPasteboard() {
    DynamicLibrary.open('/System/Library/Frameworks/AppKit.framework/AppKit');
  }
  static final _objc = DynamicLibrary.open('/usr/lib/libobjc.A.dylib');
  static final _class = _objc
      .lookupFunction<
        Pointer<Void> Function(Pointer<Utf8>),
        Pointer<Void> Function(Pointer<Utf8>)
      >('objc_getClass');
  static final _selector = _objc
      .lookupFunction<
        Pointer<Void> Function(Pointer<Utf8>),
        Pointer<Void> Function(Pointer<Utf8>)
      >('sel_registerName');
  static final _send = _objc
      .lookupFunction<
        Pointer<Void> Function(Pointer<Void>, Pointer<Void>),
        Pointer<Void> Function(Pointer<Void>, Pointer<Void>)
      >('objc_msgSend');
  static final _sendArg = _objc
      .lookupFunction<
        Pointer<Void> Function(Pointer<Void>, Pointer<Void>, Pointer<Void>),
        Pointer<Void> Function(Pointer<Void>, Pointer<Void>, Pointer<Void>)
      >('objc_msgSend');
  static final _set = _objc
      .lookupFunction<
        Int8 Function(
          Pointer<Void>,
          Pointer<Void>,
          Pointer<Void>,
          Pointer<Void>,
        ),
        int Function(Pointer<Void>, Pointer<Void>, Pointer<Void>, Pointer<Void>)
      >('objc_msgSend');
  static final _prepare = _objc
      .lookupFunction<
        IntPtr Function(Pointer<Void>, Pointer<Void>, UintPtr),
        int Function(Pointer<Void>, Pointer<Void>, int)
      >('objc_msgSend');
  static final _intResult = _objc
      .lookupFunction<
        IntPtr Function(Pointer<Void>, Pointer<Void>),
        int Function(Pointer<Void>, Pointer<Void>)
      >('objc_msgSend');
  static final _void = _objc
      .lookupFunction<
        Void Function(Pointer<Void>, Pointer<Void>),
        void Function(Pointer<Void>, Pointer<Void>)
      >('objc_msgSend');

  int? _lastWrittenChangeCount;

  Pointer<Void> _name(
    String value,
    Pointer<Void> Function(Pointer<Utf8>) call,
  ) {
    final bytes = value.toNativeUtf8();
    try {
      return call(bytes);
    } finally {
      calloc.free(bytes);
    }
  }

  Pointer<Void> _sel(String value) => _name(value, _selector);
  Pointer<Void> _cls(String value) => _name(value, _class);
  Pointer<Void> _string(String value) {
    final bytes = value.toNativeUtf8();
    final length = bytes.length + 1;
    try {
      return _sendArg(
        _cls('NSString'),
        _sel('stringWithUTF8String:'),
        bytes.cast(),
      );
    } finally {
      bytes.cast<Uint8>().asTypedList(length).fillRange(0, length, 0);
      calloc.free(bytes);
    }
  }

  void write(String value, {String? boardName}) {
    if (value.contains('\u0000')) throw const TuiCopyException();
    final pool = _send(
      _send(_cls('NSAutoreleasePool'), _sel('alloc')),
      _sel('init'),
    );
    try {
      final board = boardName == null
          ? _send(_cls('NSPasteboard'), _sel('generalPasteboard'))
          : _sendArg(
              _cls('NSPasteboard'),
              _sel('pasteboardWithName:'),
              _string(boardName),
            );
      if (board == nullptr) throw const TuiCopyException();
      final text = _string(value);
      if (text == nullptr) throw const TuiCopyException();
      // Keep the value off other devices (Universal Clipboard) and mark it with
      // the nspasteboard.org concealed/transient conventions that clipboard
      // history tools honor. Markers precede the value, so a failure leaves no
      // unmarked secret on the board.
      _prepare(
        board,
        _sel('prepareForNewContentsWithOptions:'),
        _currentHostOnly,
      );
      final empty = _string('');
      for (final (string, type) in [
        for (final marker in _sensitiveMarkers) (empty, marker),
        (text, 'public.utf8-plain-text'),
      ]) {
        if (_set(board, _sel('setString:forType:'), string, _string(type)) ==
            0) {
          throw const TuiCopyException();
        }
      }
      _lastWrittenChangeCount = _intResult(board, _sel('changeCount'));
    } finally {
      _void(pool, _sel('drain'));
    }
  }

  /// Clears the pasteboard only when its `changeCount` still matches the last
  /// secret written by this instance, avoiding clobbering newer user copies.
  /// Returns true when the pasteboard was cleared.
  bool clearIfUnchanged({String? boardName}) {
    final expected = _lastWrittenChangeCount;
    if (expected == null) return false;
    final pool = _send(
      _send(_cls('NSAutoreleasePool'), _sel('alloc')),
      _sel('init'),
    );
    try {
      final board = boardName == null
          ? _send(_cls('NSPasteboard'), _sel('generalPasteboard'))
          : _sendArg(
              _cls('NSPasteboard'),
              _sel('pasteboardWithName:'),
              _string(boardName),
            );
      if (board == nullptr) return false;
      _lastWrittenChangeCount = null;
      final current = _intResult(board, _sel('changeCount'));
      if (current != expected) return false;
      _intResult(board, _sel('clearContents'));
      return true;
    } finally {
      _void(pool, _sel('drain'));
    }
  }
}
