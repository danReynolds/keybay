import 'dart:convert';
import 'dart:typed_data';

import 'package:keybay_cli/src/tui/store.dart';

/// Website-only sample data. This is not encrypted storage and is never used
/// by the CLI. No browser storage, native providers or network are involved.
final class DemoStore {
  DemoStore() {
    for (final entry in const {
      'acme-example/openai-api-key': 'sk-demo-not-a-real-key',
      'acme-example/database-url': 'postgres://demo:example@localhost/acme',
      'github/token': 'ghp_demo_not_a_real_token',
      'stripe/test-key': 'sk_test_demo_only',
      'webhook/signing-secret': 'whsec_demo_not_a_real_secret',
    }.entries) {
      _values[entry.key] = Uint8List.fromList(utf8.encode(entry.value));
    }
  }

  final _values = <String, Uint8List>{};
  Uint8List? _phrase;
  bool _initialized = true;
  int _generation = 0;

  Future<TuiSession> open({
    Uint8List? phrase,
    TuiAuthMethod? method,
    Uint8List? pin,
    TuiCancellation? cancellation,
  }) {
    // Validate borrowed input synchronously, before TuiModel clears it.
    if (_phrase != null) {
      if (phrase == null) {
        return Future.error(
          const TuiStoreException('', unlock: TuiUnlockFailure.missing),
        );
      }
      if (phrase.length != _phrase!.length ||
          !Iterable<int>.generate(
            phrase.length,
          ).every((i) => phrase[i] == _phrase![i])) {
        return Future.error(
          const TuiStoreException('', unlock: TuiUnlockFailure.incorrect),
        );
      }
    }
    final fresh = !_initialized;
    _initialized = true;
    return Future.value(_DemoSession(this, _generation, fresh));
  }

  Future<void> reset() async {
    dispose();
    _initialized = false;
  }

  void dispose() {
    for (final value in _values.values) {
      value.fillRange(0, value.length, 0);
    }
    _values.clear();
    _phrase?.fillRange(0, _phrase!.length, 0);
    _phrase = null;
    _generation++;
  }
}

final class _DemoSession implements TuiSession {
  _DemoSession(this.store, this.generation, this.wasInitialized);
  final DemoStore store;
  final int generation;
  @override
  final bool wasInitialized;
  bool closed = false;

  void check() {
    if (closed || generation != store._generation) {
      throw const TuiStoreException(
        'Demo session closed.',
        invalidatesSession: true,
      );
    }
  }

  @override
  Future<List<String>> listKeys() async {
    check();
    return store._values.keys.toList()..sort();
  }

  @override
  Future<List<TuiAuthMethod>> listMethods() async {
    check();
    return store._phrase == null ? const [] : const [_DemoPassphrase()];
  }

  @override
  Future<Uint8List?> getBytes(String key) async {
    check();
    final value = store._values[key];
    return value == null ? null : Uint8List.fromList(value);
  }

  @override
  Future<void> setBytes(String key, Uint8List value) async {
    check();
    // Snapshot before returning, just like the native adapter contract.
    final copy = Uint8List.fromList(value);
    final old = store._values[key];
    old?.fillRange(0, old.length, 0);
    store._values[key] = copy;
  }

  @override
  Future<bool> delete(String key) async {
    check();
    final value = store._values.remove(key);
    value?.fillRange(0, value.length, 0);
    return value != null;
  }

  @override
  Future<void> clearAll() async {
    check();
    for (final key in store._values.keys.toList()) {
      await delete(key);
    }
  }

  @override
  Future<void> addPassphrase(Uint8List phrase) async {
    check();
    if (store._phrase != null) {
      throw const TuiStoreException('A passphrase is already configured.');
    }
    final copy = Uint8List.fromList(phrase);
    store._phrase = copy;
  }

  @override
  Future<void> replacePassphrase(Uint8List phrase) async {
    check();
    if (store._phrase == null) {
      throw const TuiStoreException('No passphrase is configured.');
    }
    final copy = Uint8List.fromList(phrase);
    final old = store._phrase;
    store._phrase = copy;
    old?.fillRange(0, old.length, 0);
  }

  @override
  Future<void> removeMethod(TuiAuthMethod method) async {
    check();
    store._phrase?.fillRange(0, store._phrase!.length, 0);
    store._phrase = null;
  }

  @override
  Future<void> addHardwareKey({
    required String label,
    Uint8List? pin,
    required TuiCancellation cancellation,
  }) => Future.error(
    const TuiStoreException(
      'Hardware keys are unavailable in the website demo.',
    ),
  );

  @override
  Future<void> close() async {
    closed = true;
  }
}

final class _DemoPassphrase implements TuiAuthMethod {
  const _DemoPassphrase();
  @override
  String get id => 'demo-passphrase';
  @override
  String get label => 'Passphrase';
  @override
  TuiAuthKind get kind => TuiAuthKind.passphrase;
  @override
  String? get rpId => null;
}
