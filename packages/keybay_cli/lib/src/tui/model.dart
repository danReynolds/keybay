import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:characters/characters.dart';
import 'package:fleury/fleury_core.dart';
import '../display_safety.dart';
import '../key.dart';
import 'clipboard_contract.dart' show TuiCopyException;
import 'store.dart';
import 'unlock_preference.dart';
import 'appearance.dart';

export 'appearance.dart';

enum TuiView {
  opening,
  unlock,
  recovery,
  firstUse,
  browse,
  create,
  edit,
  delete,
  settings,
  security,
  data,
  appearance,
  passphrase,
  replacePassphrase,
  removePassphrase,
  methods,
  unlockMethods,
  hardware,
  hardwareUnlock,
  removeMethod,
  clear,
  reset,
  failed,
  closing,
}

enum _RecordAction { reveal, edit, copy }

/// The Security settings' one-line summary of the SDK's process hardening.
/// The model stays free of the SDK so the browser demo can share it.
final class TuiHardeningStatus {
  const TuiHardeningStatus(this.label, {required this.complete});

  /// "On", "Partial", "Debug" or "Off".
  final String label;

  /// False when something Keybay hardens is not in effect here.
  final bool complete;
}

enum HardwarePhase { checking, connecting, verifying }

const resetConfirmation = 'RESET';
const tuiIdleTimeout = Duration(minutes: 5);
const tuiNoticeDuration = Duration(seconds: 3);
const tuiClipboardClearDelay = Duration(seconds: 30);

/// How long before the idle exit the warning appears. Long enough to react,
/// short enough that it is not standing advice.
const tuiIdleWarning = Duration(seconds: 30);

/// An operation must be this slow before it is worth telling the user about.
/// A local write settles well inside this, so the ordinary path shows nothing
/// rather than flashing a notice on every save.
const tuiBusyDelay = Duration(milliseconds: 150);

/// Presentation state and one invocation-owned storage session. Widgets never own
/// sessions or initiate background reads. A dismissed read must match _intent
/// before it may disclose its result; submitted mutations are always awaited.
final class TuiModel extends Notifier {
  TuiModel({
    required this.openSession,
    required this.resetStore,
    required this.authorize,
    this.copyText,
    this.clearClipboard,
    this.clipboardClearDelay = tuiClipboardClearDelay,
    required this.onExit,
    this.idleTimeout = tuiIdleTimeout,
    this.supportsHardware = false,
    this.unlockPreference,
    TuiAppearance appearance = const TuiAppearance(),
    this.saveAppearance,
    this.hardwareConnected,
    this.hardwarePollInterval = const Duration(milliseconds: 500),
    this.hardwareConnectionTimeout = const Duration(minutes: 2),
    this.processHardening,
  }) : _appearance = appearance;

  TuiAppearance _appearance;
  TuiAppearance get appearance => _appearance;
  final Future<void> Function(TuiAppearance)? saveAppearance;
  Future<void> _appearanceWrites = Future.value();

  /// Apply immediately, serialize saves, and flush before closing the TUI.
  void setAppearance(TuiAppearance value) {
    if (_ending || busy || value == _appearance) return;
    _appearance = value;
    notify();
    _appearanceWrites = _appearanceWrites.then((_) async {
      try {
        await saveAppearance?.call(value);
      } on Object {
        message(
          'Appearance changed for this session, but could not be saved.',
          failure: true,
        );
      }
    });
  }

  final TuiSessionOpener openSession;
  final Future<void> Function() resetStore;
  final void Function() authorize;
  final Future<void> Function(String)? copyText;
  final Future<void> Function()? clearClipboard;
  final Duration? clipboardClearDelay;
  final void Function() onExit;

  /// The host's idle-exit policy, for display. Null means it is disabled.
  /// The native runner owns enforcement; the annotation preview has no timer.
  final Duration? idleTimeout;
  TuiSession? _session;
  final bool supportsHardware;
  final UnlockPreference? unlockPreference;
  final Future<bool> Function(TuiCancellation)? hardwareConnected;
  final Duration hardwarePollInterval;
  final Duration hardwareConnectionTimeout;

  /// What the SDK's process hardening applied, for the Security settings.
  /// Null in hosts that do not report it, such as the site demo.
  final TuiHardeningStatus? processHardening;
  String? _preferredMethodId;
  List<TuiAuthMethod> methods = const [];
  List<TuiAuthMethod> unlockMethods = const [];
  TuiAuthMethod? selectedMethod;
  TuiAuthMethod? _unlockMethod;
  TuiCancellation? _hardwareCancellation;
  bool hardwareNeedsPin = false;
  bool hardwareCanRetry = true;
  String? hardwareError;
  HardwarePhase hardwarePhase = HardwarePhase.checking;
  bool get cancellingHardware => _hardwareCancellation?.isCancelled ?? false;
  Uint8List? _value;
  String? _valueText;
  int? _valueDisplayWidth;
  Future<void>? _pending;
  Future<void>? _closing;
  Timer? _busyTimer;
  Timer? _clipboardTimer;
  bool _clipboardPendingClear = false;
  Future<void> _clipboardClear = Future.value();
  bool _showsBusy = false;
  int _intent = 0;
  int concealRevision = 0;
  TuiView formReturnView = TuiView.browse;
  bool _ending = false;
  TuiView view = TuiView.opening;
  List<String> keys = const [];
  String? selectedKey;
  String query = '';
  String status = '';
  bool error = false;
  bool resetFromFailure = false;

  /// Whether the failed view should offer to open the store again.
  bool failureRetryable = true;

  /// Authentication feedback belongs to the unlock field, not a global toast.
  String? unlockError;
  int exitCode = 0;

  bool get busy => _pending != null;

  /// Whether an operation has been pending long enough to be worth announcing.
  bool get showsBusy => _showsBusy;
  bool get hasPassphrase =>
      methods.any((m) => m.kind == TuiAuthKind.passphrase);
  bool get hasPasskeys => methods.any((m) => m.kind != TuiAuthKind.passphrase);
  List<TuiAuthMethod> get usableUnlockMethods => unlockMethods
      .where(
        (method) =>
            method.kind == TuiAuthKind.passphrase ||
            supportsHardware && method.kind == TuiAuthKind.hardware,
      )
      .toList();
  bool get canChooseAnotherMethod => usableUnlockMethods.length > 1;
  bool get hasSession => _session != null;
  bool get revealed => view == TuiView.browse && _value != null;
  bool get ending => _ending;

  /// Increments on every message so the presenter can tell a new one from a
  /// rebuild. Expiry belongs to the toast, not to the model.
  int messageRevision = 0;

  /// Identifies the action a result belongs to, so a successful retry can
  /// replace its failure without unrelated feedback hiding that failure.
  Object? messageScope;
  Object? _operationScope;

  /// Decode once per disclosure. Re-decoding on every read would rebuild the
  /// whole record and leave another plaintext copy on the heap each frame.
  String get valueText =>
      _value == null ? '' : (_valueText ??= utf8.decode(_value!));

  /// Cache display measurement with the disclosure, so views need not retain
  /// a plaintext reference merely to recognize the last measured value.
  int get valueDisplayWidth => _value == null
      ? 0
      : (_valueDisplayWidth ??= longestEscapedLine(valueText));

  List<String> get visibleKeys => keys
      .where((key) => key.toLowerCase().contains(query.toLowerCase()))
      .toList();

  void _clearValue() {
    _value?.fillRange(0, _value!.length, 0);
    _value = null;
    _valueText = null;
    _valueDisplayWidth = null;
  }

  void _clearStatus() {
    if (status.isEmpty) return;
    status = '';
    error = false;
    messageRevision++;
  }

  void message(String text, {bool failure = false, Object? scope}) {
    if (_ending) return;
    status = text;
    error = failure;
    messageScope = scope ?? _operationScope ?? view;
    messageRevision++;
    notify();
  }

  void hide() {
    _intent++;
    _clearValue();
    if (!_ending) notify();
  }

  /// Conceal on terminal blur/resize without cancelling an accepted form save.
  /// The active form retains its own masked controllers; no draft lives here.
  void conceal() {
    concealRevision++;
    if (view == TuiView.browse) {
      hide();
    } else if (!_ending) {
      notify();
    }
  }

  void search(String text) {
    if (_ending) return;
    hide();
    query = text;
    final matches = visibleKeys;
    if (!matches.contains(selectedKey)) selectedKey = matches.firstOrNull;
    notify();
  }

  void select(String key) {
    if (_ending || !keys.contains(key)) return;
    hide();
    selectedKey = key;
    _clearStatus();
    notify();
  }

  void clearUnlockError() {
    if (unlockError == null) return;
    unlockError = null;
    if (!_ending) notify();
  }

  /// Leaving the current screen rather than starting new work. Dismissal is
  /// allowed while an operation is pending; opening another mutation or
  /// protection screen is not, because its discarded read still has to settle
  /// before the next SDK call starts.
  bool _dismisses(TuiView next) =>
      next == TuiView.browse ||
      next == TuiView.unlock ||
      next == formReturnView;

  void navigate(TuiView next) {
    if (_ending ||
        (busy && (_hardwareCancellation != null || !_dismisses(next)))) {
      return;
    }
    if ((next == TuiView.hardware || next == TuiView.hardwareUnlock) &&
        !supportsHardware) {
      return;
    }
    if (next == TuiView.hardware || next == TuiView.hardwareUnlock) {
      hardwareNeedsPin = false;
      hardwareCanRetry = true;
      hardwareError = null;
    }
    if (next == TuiView.passphrase && hasPassphrase) return;
    if (next == TuiView.replacePassphrase && !hasPassphrase) return;
    if (next != view &&
        (next == TuiView.create ||
            next == TuiView.passphrase ||
            next == TuiView.replacePassphrase ||
            next == TuiView.reset)) {
      formReturnView = view;
    }
    hide();
    view = next;
    unlockError = null;
    _clearStatus();
    notify();
  }

  Future<void> open([Uint8List? phrase]) {
    if (busy || _ending || hasSession) {
      clearBytes(phrase);
      return Future.value();
    }
    final discovering = phrase == null;
    // Keep the same form through a credential check, including failed retries.
    if (view != TuiView.unlock) view = TuiView.opening;
    unlockError = null;
    resetFromFailure = false;
    failureRetryable = true;
    return _perform(
      (token) async {
        if (discovering) {
          try {
            _preferredMethodId = await unlockPreference?.read();
          } on Object {
            _preferredMethodId = null;
          }
          if (!_current(token)) return;
        }
        TuiSession opened;
        try {
          authorize();
          final opening = openSession(
            phrase: phrase,
            method: phrase == null ? null : _unlockMethod,
          );
          clearBytes(phrase);
          opened = await opening;
        } finally {
          clearBytes(phrase);
        }
        if (!_current(token)) {
          await opened.close();
          return;
        }
        _session = opened;
        await _refresh();
        if (!_current(token)) {
          await _closeSession();
          return;
        }
        view = opened.wasInitialized ? TuiView.firstUse : TuiView.browse;
        _clearStatus();
      },
      opening: true,
      ownedInput: phrase,
    ).then((_) async {
      if (_ending) return;
      if (hasSession) {
        await _rememberUnlock();
      } else if (discovering && view == TuiView.unlockMethods) {
        final usable = usableUnlockMethods;
        final preferred = usable
            .where((m) => m.id == _preferredMethodId)
            .firstOrNull;
        final method = preferred ?? (usable.length == 1 ? usable.single : null);
        if (method != null) await chooseUnlock(method);
      }
    });
  }

  Future<void> _rememberUnlock() async {
    final id = _unlockMethod?.id;
    if (id == null || !hasSession) return;
    _preferredMethodId = id;
    try {
      await unlockPreference?.write(id);
    } on Object {
      // A remembered choice is optional; successful authentication is not.
    }
  }

  Future<void> _refresh() async {
    final session = _session!;
    final names = (await session.listKeys()).toList()..sort();
    final policy = await session.listMethods();
    if (_ending || !identical(session, _session)) return;
    keys = List.unmodifiable(names);
    methods = List.unmodifiable(policy);
    if (!methods.any((m) => m.id == selectedMethod?.id)) {
      selectedMethod = methods.firstOrNull;
    }
    final matches = visibleKeys;
    if (!matches.contains(selectedKey)) selectedKey = matches.firstOrNull;
  }

  bool _current(int token) => !_ending && token == _intent;

  Future<void> read({bool edit = false, bool copy = false}) {
    if (busy ||
        _ending ||
        view != TuiView.browse ||
        selectedKey == null ||
        _session == null) {
      return Future.value();
    }
    if (copy && copyText == null) {
      message('Copy is unavailable on this desktop.', failure: true);
      return Future.value();
    }
    if (!copy && !edit && revealed) {
      hide();
      return Future.value();
    }
    final key = selectedKey!;
    if (edit && !isValidCliKey(key)) {
      message(
        'This name is outside the CLI key grammar and cannot be edited here.',
        failure: true,
      );
      return Future.value();
    }
    if (!copy) hide();
    return _perform(
      (token) async {
        Uint8List? bytes;
        final borrowed = copy && _value != null;
        try {
          bytes = borrowed ? _value : await _session!.getBytes(key);
          if (!_current(token)) return;
          if (bytes == null) {
            await _refresh();
            message('This key no longer exists.', failure: true);
            return;
          }
          final text = decodeTuiValue(bytes);
          authorize();
          if (copy) {
            final delay = clipboardClearDelay;
            final autoClears =
                clearClipboard != null &&
                delay != null &&
                delay > Duration.zero;
            void armClipboardClear() {
              if (clearClipboard == null) return;
              _clipboardTimer?.cancel();
              _clipboardTimer = null;
              _clipboardPendingClear = true;
              if (!_ending && autoClears) {
                _clipboardTimer = Timer(delay, () {
                  _clipboardTimer = null;
                  if (!_clipboardPendingClear) return;
                  _clipboardPendingClear = false;
                  _scheduleClipboardClear();
                });
              }
            }

            // Cancel any armed timer from a prior copy and wait for any
            // in-flight clear before writing so a stale clear cannot overwrite
            // a freshly copied secret. If this copy aborts before writing,
            // re-arm the timer so the prior clipboard secret still auto-clears.
            final hadPendingClear = _clipboardPendingClear;
            _clipboardTimer?.cancel();
            _clipboardTimer = null;
            await _clipboardClear;
            if (!_current(token)) {
              if (hadPendingClear) armClipboardClear();
              return;
            }
            try {
              authorize();
            } on Object {
              if (hadPendingClear) armClipboardClear();
              rethrow;
            }
            try {
              await copyText!(text);
            } on TuiCopyException {
              // The clipboard may have been written before timeout/failure.
              armClipboardClear();
              rethrow;
            }
            armClipboardClear();
            if (_current(token)) {
              if (autoClears) {
                message('Copied! Clears in ${delay.inSeconds}s.');
              } else {
                message('Copied!');
              }
            }
          } else {
            _value = bytes;
            _valueText = null;
            _valueDisplayWidth = null;
            bytes = null;
            if (error && messageScope == _operationScope) _clearStatus();
            if (edit) {
              // Edit is entered from the vault without passing through
              // [navigate], so record its return target here as well.
              formReturnView = TuiView.browse;
              view = TuiView.edit;
            }
          }
        } finally {
          if (!borrowed) clearBytes(bytes);
        }
      },
      scope: (
        copy
            ? _RecordAction.copy
            : edit
            ? _RecordAction.edit
            : _RecordAction.reveal,
        key,
      ),
    );
  }

  /// Transfer the current edit value to an operation-owned field controller.
  /// Called on form mount, never during a build of an existing form.
  String takeEditText() {
    final text = valueText;
    _clearValue();
    return text;
  }

  String? recordNameError(String key, {required bool replace}) {
    if (key.isEmpty) return 'Enter a key name.';
    if (!isValidCliKey(key)) return 'Use a name like api-key or acme/key.';
    if (!replace && keys.contains(key)) {
      return 'That key exists. Choose another name.';
    }
    return null;
  }

  Future<void> save(String key, Uint8List bytes, {required bool replace}) {
    if (busy ||
        _ending ||
        _session == null ||
        (view != TuiView.create && view != TuiView.edit)) {
      clearBytes(bytes);
      return Future.value();
    }
    final nameError = recordNameError(key, replace: replace);
    if (nameError != null) {
      clearBytes(bytes);
      message(nameError, failure: true);
      return Future.value();
    }
    try {
      decodeTuiValue(bytes);
    } on FormatException {
      clearBytes(bytes);
      message('Enter valid UTF-8 without NUL, at most 1 MiB.', failure: true);
      return Future.value();
    }
    return _perform((token) async {
      try {
        final writing = _session!.setBytes(key, bytes);
        clearBytes(bytes);
        await writing;
      } finally {
        clearBytes(bytes);
      }
      await _refresh();
      if (!_current(token)) return;
      // Editing keeps the user's search context. A newly created key only
      // clears a filter when that filter would hide the result.
      if (!replace && !key.toLowerCase().contains(query.toLowerCase())) {
        query = '';
      }
      selectedKey = key;
      view = TuiView.browse;
      message('Saved!');
    }, ownedInput: bytes);
  }

  Future<void> deleteSelected() {
    if (view != TuiView.delete || selectedKey == null) return Future.value();
    final key = selectedKey!;
    return _perform((token) async {
      await _session!.delete(key);
      await _refresh();
      if (_current(token)) {
        view = TuiView.browse;
        message('Deleted!');
      }
    });
  }

  Future<void> clearRecords() {
    if (view != TuiView.clear) return Future.value();
    return _perform((token) async {
      await _session!.clearAll();
      await _refresh();
      if (_current(token)) {
        view = TuiView.browse;
        message('Records cleared; protection retained.');
      }
    });
  }

  Future<void> addPassphrase(Uint8List phrase) {
    if (busy ||
        _ending ||
        _session == null ||
        hasPassphrase ||
        view != TuiView.passphrase) {
      clearBytes(phrase);
      return Future.value();
    }
    if (phrase.isEmpty || phrase.length > 1024) {
      clearBytes(phrase);
      message('Passphrases must be 1–1024 UTF-8 bytes.', failure: true);
      return Future.value();
    }
    return _perform(
      (token) async {
        try {
          final adding = _session!.addPassphrase(phrase);
          clearBytes(phrase);
          await adding;
        } finally {
          clearBytes(phrase);
        }
        await _refresh();
        if (_current(token)) {
          view = TuiView.security;
          message('Passphrase added.');
        }
      },
      protection: true,
      ownedInput: phrase,
    );
  }

  Future<void> replacePassphrase(Uint8List phrase) {
    if (busy ||
        _ending ||
        _session == null ||
        !hasPassphrase ||
        view != TuiView.replacePassphrase) {
      clearBytes(phrase);
      return Future.value();
    }
    if (phrase.isEmpty || phrase.length > 1024) {
      clearBytes(phrase);
      message('Passphrases must be 1–1024 UTF-8 bytes.', failure: true);
      return Future.value();
    }
    return _perform(
      (token) async {
        try {
          final replacing = _session!.replacePassphrase(phrase);
          clearBytes(phrase);
          await replacing;
        } finally {
          clearBytes(phrase);
        }
        await _refresh();
        if (_current(token)) {
          view = TuiView.security;
          message('Passphrase changed.');
        }
      },
      protection: true,
      ownedInput: phrase,
    );
  }

  Future<void> removePassphrase() {
    if (view != TuiView.removePassphrase || !hasPassphrase) {
      return Future.value();
    }
    return _perform((token) async {
      await _session!.removeMethod(
        methods.firstWhere((m) => m.kind == TuiAuthKind.passphrase),
      );
      await _refresh();
      if (_current(token)) {
        view = TuiView.security;
        message(
          methods.isEmpty
              ? 'Passphrase removed; platform protection remains.'
              : 'Passphrase removed; remaining unlock methods retained.',
        );
      }
    }, protection: true);
  }

  Future<void> chooseUnlock(TuiAuthMethod method) async {
    if (busy || _ending || hasSession || !unlockMethods.contains(method)) {
      return;
    }
    if (method.kind == TuiAuthKind.system) return;
    _unlockMethod = method;
    navigate(
      method.kind == TuiAuthKind.passphrase
          ? TuiView.unlock
          : TuiView.hardwareUnlock,
    );
    if (method.kind == TuiAuthKind.hardware) await hardwareAttempt();
  }

  void selectMethod(TuiAuthMethod method) {
    if (busy || _ending || !methods.contains(method)) return;
    selectedMethod = method;
    notify();
  }

  String get hardwareLabel => _unlockMethod?.label ?? 'Hardware key';
  String? get hardwareMethodId => _unlockMethod?.id;

  Future<void> hardwareAttempt({
    String label = 'Hardware key',
    Uint8List? pin,
  }) {
    final enrolling = view == TuiView.hardware;
    if (busy ||
        _ending ||
        !supportsHardware ||
        !hardwareCanRetry ||
        (!enrolling && view != TuiView.hardwareUnlock) ||
        (enrolling
            ? !hasSession
            : _unlockMethod?.kind != TuiAuthKind.hardware)) {
      clearBytes(pin);
      return Future.value();
    }
    hardwareError = null;
    hardwarePhase = !enrolling && pin == null && hardwareConnected != null
        ? HardwarePhase.checking
        : HardwarePhase.verifying;
    final cancellation = TuiCancellation();
    _hardwareCancellation = cancellation;
    return _perform(
          (token) async {
            try {
              authorize();
              if (!enrolling && pin == null && hardwareConnected != null) {
                if (!await _waitForHardware(token, cancellation)) return;
                authorize();
              }
              if (enrolling) {
                final adding = _session!.addHardwareKey(
                  label: label,
                  pin: pin,
                  cancellation: cancellation,
                );
                clearBytes(pin);
                await adding;
                await _refresh();
                if (!_ending) {
                  view = TuiView.security;
                  message(
                    cancellation.isCancelled
                        ? 'Hardware key added before cancellation completed.'
                        : 'Hardware key added.',
                  );
                }
              } else {
                final opening = openSession(
                  method: _unlockMethod,
                  pin: pin,
                  cancellation: cancellation,
                );
                clearBytes(pin);
                final opened = await opening;
                if (!_current(token) || cancellation.isCancelled) {
                  await opened.close();
                  return;
                }
                _session = opened;
                await _refresh();
                if (!_current(token) || cancellation.isCancelled) {
                  await _closeSession();
                  return;
                }
                view = TuiView.browse;
                _clearStatus();
              }
            } finally {
              clearBytes(pin);
            }
          },
          opening: !enrolling,
          protection: enrolling,
          hardware: true,
          ownedInput: pin,
        )
        .then((_) async {
          if (!enrolling &&
              !cancellation.isCancelled &&
              !_ending &&
              hasSession) {
            await _rememberUnlock();
          }
        })
        .whenComplete(() {
          if (identical(_hardwareCancellation, cancellation)) {
            _hardwareCancellation = null;
          }
        });
  }

  Future<bool> _waitForHardware(int token, TuiCancellation cancellation) async {
    final elapsed = Stopwatch()..start();
    while (_current(token) && !cancellation.isCancelled) {
      authorize();
      final connected = await hardwareConnected!(cancellation);
      if (!_current(token) || cancellation.isCancelled) return false;
      if (connected) {
        hardwarePhase = HardwarePhase.verifying;
        notify();
        return true;
      }
      if (elapsed.elapsed >= hardwareConnectionTimeout) {
        throw const TuiStoreException(
          'No key connected. Connect it and try again.',
          hardware: true,
        );
      }
      if (hardwarePhase != HardwarePhase.connecting) {
        hardwarePhase = HardwarePhase.connecting;
        notify();
      }
      await Future.any([
        Future<void>.delayed(hardwarePollInterval),
        cancellation.cancelled,
      ]);
    }
    return false;
  }

  Future<void> cancelHardware() async {
    if (_ending) return;
    final signal = _hardwareCancellation;
    if (signal != null) {
      _intent++;
      signal.cancel();
      notify();
      await _pending;
    }
    if (_ending || view == TuiView.failed || view == TuiView.security) return;
    // A pending callback must fully drain before navigation permits a retry.
    _hardwareCancellation = null;
    if (hasSession) {
      navigate(TuiView.security);
    } else if (canChooseAnotherMethod) {
      navigate(TuiView.unlockMethods);
    } else {
      await close();
    }
  }

  Future<void> removeSelectedMethod() {
    final method = selectedMethod;
    if (view != TuiView.removeMethod || method == null || !hasSession) {
      return Future.value();
    }
    return _perform((token) async {
      await _session!.removeMethod(method);
      await _refresh();
      if (_current(token)) {
        view = TuiView.security;
        message(
          methods.isEmpty
              ? 'Unlock method removed; platform protection remains.'
              : 'Unlock method removed; remaining methods retained.',
        );
      }
    }, protection: true);
  }

  Future<void> reset(String confirmation) {
    if (view != TuiView.reset || confirmation != resetConfirmation) {
      message('Type $resetConfirmation to confirm.', failure: true);
      return Future.value();
    }
    return _perform((token) async {
      await _closeSession();
      await resetStore();
      if (!_ending) {
        status = 'Keybay reset. No replacement store was created.';
        // Complete this action before close waits on the pending operation.
        scheduleMicrotask(() => unawaited(close()));
      }
    }, resetting: true);
  }

  Future<void> _perform(
    Future<void> Function(int) operation, {
    bool opening = false,
    bool protection = false,
    bool resetting = false,
    bool hardware = false,
    Uint8List? ownedInput,
    Object? scope,
  }) {
    if (busy || _ending) {
      clearBytes(ownedInput);
      return Future.value();
    }
    final token = ++_intent;
    final completion = Completer<void>();
    _pending = completion.future;
    _operationScope = scope ?? view;
    // Starting a retry does not resolve the previous failure.
    _busyTimer = Timer(tuiBusyDelay, () {
      if (_ending || _pending == null) return;
      _showsBusy = true;
      notify();
    });
    notify();
    unawaited(() async {
      try {
        authorize();
        await operation(token);
      } on TuiStoreException catch (failure) {
        if (_ending) return;
        _clearValue();
        var text = failure.message;
        if (hardware &&
            (failure.hardware ||
                failure.unlock == TuiUnlockFailure.incorrect) &&
            !failure.invalidatesSession) {
          hardwareNeedsPin = hardwareNeedsPin || failure.needsPin;
          hardwareCanRetry = failure.retryHardware;
          hardwareError = failure.needsPin && !failure.pinRejected
              ? null
              : failure.message;
          // Stay on the form for a deliberate retry, with no cached PIN.
          if (hasSession && !failure.needsPin) {
            hardwareError =
                '${failure.message} A passkey may remain on the key if setup had begun.';
          }
          text = '';
        } else if (resetting) {
          await _closeSession();
          view = TuiView.failed;
          resetFromFailure = failure.resetIncomplete;
          failureRetryable = true;
        } else if (opening) {
          await _closeSession();
          if (failure.methods.isNotEmpty) {
            unlockMethods = List.unmodifiable(failure.methods);
            _unlockMethod =
                unlockMethods.length == 1 &&
                    unlockMethods.single.kind == TuiAuthKind.passphrase
                ? unlockMethods.single
                : null;
          }
          view = failure.unlock == null
              ? TuiView.failed
              : unlockMethods.isNotEmpty && _unlockMethod == null
              ? TuiView.unlockMethods
              : TuiView.unlock;
          failureRetryable = failure.retryable;
          if (view == TuiView.unlock) {
            unlockError = failure.unlock == TuiUnlockFailure.incorrect
                ? 'Could not unlock. Check your passphrase and try again.'
                : null;
            text = '';
          }
          if (view == TuiView.unlockMethods) text = '';
          resetFromFailure = failure.canReset;
        } else if (protection || failure.invalidatesSession) {
          await _closeSession();
          view = TuiView.failed;
          resetFromFailure = false;
          failureRetryable = true;
          text = '$text\nReopen to authenticate the current state.';
        }
        if (text.isEmpty) {
          _clearStatus();
        } else {
          message(text, failure: true);
        }
      } on TuiCopyException {
        if (!_ending) {
          message(
            'Copy could not be confirmed. The clipboard may have changed.',
            failure: true,
          );
        }
      } on FormatException {
        if (!_ending) {
          message(
            'This value cannot be used as UTF-8 text without NUL (limit: 1 MiB).',
            failure: true,
          );
        }
      } on Object {
        await _closeSession();
        if (!_ending) {
          view = TuiView.failed;
          resetFromFailure = false;
          failureRetryable = true;
          message(
            'The operation failed. Reopen to inspect current state.',
            failure: true,
          );
        }
      } finally {
        clearBytes(ownedInput);
        _busyTimer?.cancel();
        _busyTimer = null;
        _showsBusy = false;
        _pending = null;
        _operationScope = null;
        completion.complete();
        if (!_ending) notify();
      }
    }());
    return completion.future;
  }

  Future<void> _closeSession() async {
    final session = _session;
    _session = null;
    keys = const [];
    selectedKey = null;
    methods = const [];
    selectedMethod = null;
    _clearValue();
    await session?.close();
  }

  Future<void> close({int code = 0}) => _closing ??= _close(code);

  void _scheduleClipboardClear() {
    _clipboardClear = _clipboardClear.then((_) => _clearClipboardBestEffort());
  }

  Future<void> _clearClipboardBestEffort() async {
    try {
      await clearClipboard?.call();
    } on Object {
      // Best-effort clipboard clearing must not fail the session or exit.
    }
  }

  Future<void> _close(int code) async {
    _ending = true;
    _hardwareCancellation?.cancel();
    _clipboardTimer?.cancel();
    _clipboardTimer = null;
    unlockError = null;
    _clearStatus();
    exitCode = code;
    _intent++;
    _clearValue();
    view = TuiView.closing;
    notify();
    try {
      await _pending;
      await _closeSession();
      _clipboardTimer?.cancel();
      _clipboardTimer = null;
      if (_clipboardPendingClear) {
        _clipboardPendingClear = false;
        _scheduleClipboardClear();
      }
    } finally {
      await _clipboardClear;
      await _appearanceWrites;
      onExit();
    }
  }

  @override
  void dispose() {
    _busyTimer?.cancel();
    _clipboardTimer?.cancel();
    super.dispose();
  }
}

void clearBytes(Uint8List? bytes) => bytes?.fillRange(0, bytes.length, 0);

String decodeTuiValue(Uint8List bytes) {
  if (bytes.length > tuiRecordValueBytes || bytes.contains(0)) {
    throw const FormatException();
  }
  return utf8.decode(bytes, allowMalformed: false);
}

const _widths = DefaultWidthResolver();

/// Cells [escaped] text occupies as the renderer draws it: each grapheme
/// cluster of the text as displayed, including clusters that escaping forms
/// across what were separate stored characters.
int _drawnWidth(String escaped, CellWidthPolicy policy) {
  if (isPrintableAscii(escaped)) return escaped.length;
  var width = 0;
  for (final cluster in escaped.characters) {
    width += _widths.widthOfGrapheme(cluster, policy);
  }
  return width;
}

/// Cells the escaped form of one line occupies. The line must not contain LF.
int escapedLineWidth(String line) =>
    _drawnWidth(safeTuiText(line), CellWidthPolicy.spec);

/// Width of the widest escaped display line.
int longestEscapedLine(String text) {
  var longest = 0;
  for (final line in safeTuiText(text).split('\n')) {
    final width = _drawnWidth(line, CellWidthPolicy.spec);
    if (width > longest) longest = width;
  }
  return longest;
}

/// Splits one escaped line into rows of at most [width] cells under [policy],
/// never breaking a grapheme cluster. A cluster wider than the whole row still
/// gets its own row. [policy] must be the one the rows are painted with.
List<String> wrapEscapedLine(
  String line,
  int width, {
  CellWidthPolicy policy = CellWidthPolicy.spec,
}) {
  if (line.isEmpty) return const [''];
  if (isPrintableAscii(line)) {
    return [
      for (var start = 0; start < line.length; start += width)
        line.substring(start, min(start + width, line.length)),
    ];
  }
  final rows = <String>[];
  final row = StringBuffer();
  var used = 0;
  for (final cluster in line.characters) {
    final cells = _widths.widthOfGrapheme(cluster, policy);
    if (used > 0 && used + cells > width) {
      rows.add(row.toString());
      row.clear();
      used = 0;
    }
    row.write(cluster);
    used += cells;
  }
  if (row.isNotEmpty) rows.add(row.toString());
  return rows;
}

/// Rewrites what [escapeCluster] hides, preserving the exact source separately
/// for Copy/Edit. No stored byte can become a terminal command or vanish, and
/// ordinary international text stays readable.
String safeTuiText(String text) {
  if (isPrintableAscii(text, allowNewlines: true)) {
    return text.contains(r'\') ? text.replaceAll(r'\', r'\\') : text;
  }
  final out = StringBuffer();
  for (final cluster in text.characters) {
    out.write(escapeCluster(cluster));
  }
  return out.toString();
}

/// Method names occupy one row even if stored metadata contains newlines.
String safeTuiLabel(String text) => safeTuiText(text).replaceAll('\n', r'\n');
