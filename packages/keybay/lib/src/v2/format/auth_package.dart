part of 'store_format.dart';

/// Policy 3 adds a sealed vault secret and per-method confirmations over
/// classical X25519 HPKE (Suite 2). Policy 2 (0.2.0) had neither; it is retired
/// and fails closed without conversion.
const int v2MethodsPolicy = 3;
const int v2MethodsSuite = 2;

/// Policy 4 (Suite 3) adds per-method KEM selection with hybrid post-quantum
/// X-Wing (`ML-KEM-768 + X25519`) HPKE as the enrollment default while allowing
/// carried-over classical X25519 survivors from Policy 3 vaults until upgraded.
const int v2PqMethodsPolicy = 4;
const int v2PqMethodsSuite = 3;

const int v2MaxMethods = 8;
const int v2MaxPasskeyRecordBytes = 12 * 1024;
const int v2MaxMethodLabelBytes = 256;
const int v2MethodConfirmationBytes = 32;
const int v2VaultSecretBytes = 32;
const int v2MethodX25519PublicKeyBytes = 32;
const int v2MethodX25519EnvelopeBytes = 80;
const int v2MethodXWingPublicKeyBytes = 1216;
const int v2MethodXWingEnvelopeBytes = 1168;
const int v2SealedVaultSecretBytes =
    V2StoreLimits.nonceBytes + v2VaultSecretBytes + V2StoreLimits.tagBytes;
const int v2MethodsPackageMaxBytes =
    16 +
    8 +
    1 +
    v2SealedVaultSecretBytes +
    4 +
    v2MaxMethods *
        (154 +
            v2MethodConfirmationBytes +
            v2MaxMethodLabelBytes +
            v2MaxPasskeyRecordBytes);
const int v2PqMethodsPackageMaxBytes =
    16 +
    8 +
    1 +
    v2SealedVaultSecretBytes +
    4 +
    v2MaxMethods *
        (43 +
            v2MethodXWingPublicKeyBytes +
            v2MethodXWingEnvelopeBytes +
            v2MethodConfirmationBytes +
            v2MaxMethodLabelBytes +
            v2MaxPasskeyRecordBytes);

/// The route used to recover a method's wrapping key.
enum V2AuthMethodKind { passphrase, systemPasskey, hardwarePasskey }

/// The HPKE KEM algorithm protecting one authentication method's store-key
/// envelope.
enum V2MethodKem {
  /// Classical RFC 9180 DHKEM(X25519, HKDF-SHA256) (Policy 3 and carried-over
  /// Policy 4 survivors).
  x25519(
    wireTag: 1,
    publicKeyBytes: v2MethodX25519PublicKeyBytes,
    keyEnvelopeBytes: v2MethodX25519EnvelopeBytes,
  ),

  /// Hybrid post-quantum X-Wing (`ML-KEM-768 + X25519`, HPKE KEM `0x647a`)
  /// used for all Suite 3 / Policy 4 enrollments and upgrades.
  xwing(
    wireTag: 2,
    publicKeyBytes: v2MethodXWingPublicKeyBytes,
    keyEnvelopeBytes: v2MethodXWingEnvelopeBytes,
  );

  const V2MethodKem({
    required this.wireTag,
    required this.publicKeyBytes,
    required this.keyEnvelopeBytes,
  });

  final int wireTag;
  final int publicKeyBytes;
  final int keyEnvelopeBytes;
}

/// One immutable, bounded method inside the platform-authenticated package.
///
/// This format owns encrypted material only. Passkey metadata remains opaque:
/// the engine validates its schema, route, and stable credential identity.
final class V2AuthMethodEnvelope {
  factory V2AuthMethodEnvelope({
    required List<int> methodId,
    required V2AuthMethodKind kind,
    required String label,
    required List<int> salt,
    required int profileId,
    required List<int> publicKey,
    required List<int> keyEnvelope,
    required List<int> confirmation,
    V2MethodKem kem = V2MethodKem.x25519,
    List<int> passkeyRecord = const <int>[],
  }) {
    if (label.length > v2MaxMethodLabelBytes) _limit();
    final labelBytes = utf8.encode(label);
    if (labelBytes.length > v2MaxMethodLabelBytes) _limit();
    // Encoding unpaired UTF-16 surrogates would silently replace the label.
    if (utf8.decode(labelBytes) != label) _invalid();
    if (passkeyRecord.length > v2MaxPasskeyRecordBytes) _limit();
    if (!_containsOnlyBytes(passkeyRecord)) _invalid();
    if (kind == V2AuthMethodKind.passphrase) {
      _validatedProfileId(profileId);
      if (passkeyRecord.isNotEmpty) _invalid();
    } else {
      if (profileId != 0 || passkeyRecord.isEmpty) _invalid();
      _decodeMethodUtf8(passkeyRecord);
    }
    return V2AuthMethodEnvelope._(
      methodId: _fixedCopy(methodId, V2StoreLimits.methodIdBytes),
      kind: kind,
      kem: kem,
      label: label,
      salt: _fixedCopy(salt, V2StoreLimits.argonSaltBytes),
      profileId: profileId,
      publicKey: _fixedCopy(publicKey, kem.publicKeyBytes),
      keyEnvelope: _fixedCopy(keyEnvelope, kem.keyEnvelopeBytes),
      confirmation: _fixedCopy(confirmation, v2MethodConfirmationBytes),
      passkeyRecord: Uint8List.fromList(passkeyRecord),
    );
  }

  V2AuthMethodEnvelope._({
    required Uint8List methodId,
    required this.kind,
    required this.kem,
    required this.label,
    required Uint8List salt,
    required this.profileId,
    required Uint8List publicKey,
    required Uint8List keyEnvelope,
    required Uint8List confirmation,
    required Uint8List passkeyRecord,
  }) : _methodId = methodId,
       _salt = salt,
       _publicKey = publicKey,
       _keyEnvelope = keyEnvelope,
       _confirmation = confirmation,
       _passkeyRecord = passkeyRecord;

  final Uint8List _methodId;
  final V2AuthMethodKind kind;
  final V2MethodKem kem;
  final String label;
  final Uint8List _salt;
  final int profileId;
  final Uint8List _publicKey;
  final Uint8List _keyEnvelope;
  final Uint8List _confirmation;
  final Uint8List _passkeyRecord;
  bool _isCleared = false;

  Uint8List get methodId => _copyBytes(_methodId);
  Uint8List get salt => _copyBytes(_salt);
  Uint8List get publicKey => _copyBytes(_publicKey);
  Uint8List get keyEnvelope => _copyBytes(_keyEnvelope);

  /// MAC over the vault secret under a key only this method's credential
  /// derives. It does not depend on the store key or epoch, so it survives
  /// rotation and rewrapping without the credential.
  Uint8List get confirmation => _copyBytes(_confirmation);
  Uint8List get passkeyRecord => _copyBytes(_passkeyRecord);

  /// Replaces the store-key envelope without changing the method identity.
  V2AuthMethodEnvelope withKeyEnvelope(List<int> bytes) =>
      _copy(keyEnvelope: bytes);

  /// Replaces mutable provider metadata after successful authentication.
  V2AuthMethodEnvelope withPasskeyRecord(List<int> bytes) =>
      _copy(passkeyRecord: bytes);

  V2AuthMethodEnvelope _copy({
    List<int>? keyEnvelope,
    List<int>? passkeyRecord,
  }) {
    _ensureAvailable();
    return V2AuthMethodEnvelope(
      methodId: _methodId,
      kind: kind,
      kem: kem,
      label: label,
      salt: _salt,
      profileId: profileId,
      publicKey: _publicKey,
      keyEnvelope: keyEnvelope ?? _keyEnvelope,
      confirmation: _confirmation,
      passkeyRecord: passkeyRecord ?? _passkeyRecord,
    );
  }

  Uint8List _copyBytes(Uint8List bytes) {
    _ensureAvailable();
    return Uint8List.fromList(bytes);
  }

  void _ensureAvailable() {
    if (_isCleared) {
      throw StateError('The authentication method has been cleared.');
    }
  }

  /// Clears owned method metadata buffers. Idempotent.
  void clear() => _clear();

  void _clear() {
    if (_isCleared) return;
    for (final bytes in <Uint8List>[
      _methodId,
      _salt,
      _publicKey,
      _keyEnvelope,
      _confirmation,
      _passkeyRecord,
    ]) {
      bytes.fillRange(0, bytes.length, 0);
    }
    _isCleared = true;
  }
}

/// A canonical directory of independent methods, each wrapping the store key.
///
/// [sealedVaultSecret] is the vault secret sealed under a store-key subkey for
/// this epoch. Each method's confirmation is a MAC over that secret, so only a
/// credential holder can vouch for a vault; the platform root alone cannot.
///
/// Input envelopes are cloned so clearing this package cannot invalidate the
/// caller's envelopes or another package. Returned envelopes cannot be mutated.
final class V2MethodsPackage extends V2KeyPackage {
  factory V2MethodsPackage({
    required List<int> storeId,
    required int epoch,
    required List<int> sealedVaultSecret,
    required List<V2AuthMethodEnvelope> methods,
    int? policy,
  }) {
    if (methods.isEmpty || methods.length > v2MaxMethods) _limit();
    final hasXWing = methods.any((method) => method.kem == V2MethodKem.xwing);
    final resolvedPolicy =
        policy ?? (hasXWing ? v2PqMethodsPolicy : v2MethodsPolicy);
    if (resolvedPolicy != v2MethodsPolicy &&
        resolvedPolicy != v2PqMethodsPolicy) {
      throw const V2FormatFailure(V2FormatFailureCode.unsupportedPolicy);
    }
    if (resolvedPolicy == v2MethodsPolicy && hasXWing) _invalid();

    final owned = <V2AuthMethodEnvelope>[];
    try {
      for (final method in methods) {
        owned.add(method._copy());
      }
      owned.sort(
        (first, second) => _compareBytes(first._methodId, second._methodId),
      );
      var passphrases = 0;
      Uint8List? previous;
      for (final method in owned) {
        if (previous != null &&
            _compareBytes(previous, method._methodId) >= 0) {
          _invalid();
        }
        if (method.kind == V2AuthMethodKind.passphrase && ++passphrases > 1) {
          _invalid();
        }
        previous = method._methodId;
      }
      return V2MethodsPackage._(
        storeId: storeId,
        epoch: epoch,
        policy: resolvedPolicy,
        sealedVaultSecret: _fixedCopy(
          sealedVaultSecret,
          v2SealedVaultSecretBytes,
        ),
        methods: List<V2AuthMethodEnvelope>.unmodifiable(owned),
      );
    } on Object {
      for (final method in owned) {
        method._clear();
      }
      rethrow;
    }
  }

  V2MethodsPackage._({
    required super.storeId,
    required super.epoch,
    required this.policy,
    required Uint8List sealedVaultSecret,
    required List<V2AuthMethodEnvelope> methods,
  }) : _sealedVaultSecret = sealedVaultSecret,
       _methods = methods;

  /// Policy wire version: [v2MethodsPolicy] (3) or [v2PqMethodsPolicy] (4).
  final int policy;
  final Uint8List _sealedVaultSecret;
  final List<V2AuthMethodEnvelope> _methods;

  Uint8List get sealedVaultSecret {
    _ensureAvailable();
    return Uint8List.fromList(_sealedVaultSecret);
  }

  List<V2AuthMethodEnvelope> get methods {
    _ensureAvailable();
    return _methods;
  }

  @override
  void clear() {
    if (_isCleared) return;
    for (final method in _methods) {
      method._clear();
    }
    _sealedVaultSecret.fillRange(0, _sealedVaultSecret.length, 0);
    _markCleared();
  }
}

Uint8List _encodeMethodsPackage(V2MethodsPackage package) {
  package._ensureAvailable();
  final isPqPolicy = package.policy == v2PqMethodsPolicy;
  final out = BytesBuilder(copy: false)
    ..add(package._storeId)
    ..add(_u64(package.epoch))
    ..addByte(package.policy)
    ..add(package._sealedVaultSecret)
    ..add(_u32(package._methods.length));
  for (final method in package._methods) {
    final label = utf8.encode(method.label);
    out
      ..add(method._methodId)
      ..addByte(switch (method.kind) {
        V2AuthMethodKind.passphrase => 1,
        V2AuthMethodKind.systemPasskey => 2,
        V2AuthMethodKind.hardwarePasskey => 3,
      });
    if (isPqPolicy) {
      out.addByte(method.kem.wireTag);
    }
    out
      ..add(_u32(label.length))
      ..add(label)
      ..add(method._salt)
      ..addByte(method.profileId)
      ..add(method._publicKey)
      ..add(method._keyEnvelope)
      ..add(method._confirmation)
      ..add(_u32(method._passkeyRecord.length))
      ..add(method._passkeyRecord);
  }
  return out.takeBytes();
}

V2MethodsPackage _decodeMethodsPackage(
  Uint8List bytes, {
  required int expectedPolicy,
}) {
  final isPqPolicy = expectedPolicy == v2PqMethodsPolicy;
  final maxBytes = isPqPolicy
      ? v2PqMethodsPackageMaxBytes
      : v2MethodsPackageMaxBytes;
  if (bytes.length > maxBytes) _limit();
  final reader = _Reader(bytes);
  final storeId = reader.takeBytes(16);
  final epochBytes = reader.takeBytes(8);
  final epoch = ByteData.sublistView(epochBytes).getUint64(0);
  if (reader.takeBytes(1).single != expectedPolicy) _invalid();
  final sealedVaultSecret = reader.takeBytes(v2SealedVaultSecretBytes);
  final count = reader.u32();
  if (count < 1 || count > v2MaxMethods) _limit();
  final methods = <V2AuthMethodEnvelope>[];
  Uint8List? previous;
  try {
    for (var index = 0; index < count; index++) {
      final methodId = reader.takeBytes(16);
      if (previous != null && _compareBytes(previous, methodId) >= 0) {
        _invalid();
      }
      final kindTag = reader.takeBytes(1).single;
      final kind = switch (kindTag) {
        1 => V2AuthMethodKind.passphrase,
        2 => V2AuthMethodKind.systemPasskey,
        3 => V2AuthMethodKind.hardwarePasskey,
        _ => _invalid(),
      };
      final V2MethodKem kem;
      if (isPqPolicy) {
        final kemTag = reader.takeBytes(1).single;
        kem = switch (kemTag) {
          1 => V2MethodKem.x25519,
          2 => V2MethodKem.xwing,
          _ => _invalid(),
        };
      } else {
        kem = V2MethodKem.x25519;
      }
      final labelLength = reader.u32();
      if (labelLength > v2MaxMethodLabelBytes) _limit();
      final label = _decodeMethodUtf8(reader.takeBytes(labelLength));
      final salt = reader.takeBytes(16);
      final profileId = reader.takeBytes(1).single;
      final publicKey = reader.takeBytes(kem.publicKeyBytes);
      final keyEnvelope = reader.takeBytes(kem.keyEnvelopeBytes);
      final confirmation = reader.takeBytes(v2MethodConfirmationBytes);
      final recordLength = reader.u32();
      if (recordLength > v2MaxPasskeyRecordBytes) _limit();
      final passkeyRecord = reader.takeBytes(recordLength);
      methods.add(
        V2AuthMethodEnvelope(
          methodId: methodId,
          kind: kind,
          kem: kem,
          label: label,
          salt: salt,
          profileId: profileId,
          publicKey: publicKey,
          keyEnvelope: keyEnvelope,
          confirmation: confirmation,
          passkeyRecord: passkeyRecord,
        ),
      );
      previous = methodId;
    }
    if (!reader.isAtEnd) _invalid();
    return V2MethodsPackage(
      storeId: storeId,
      epoch: epoch,
      policy: expectedPolicy,
      sealedVaultSecret: sealedVaultSecret,
      methods: methods,
    );
  } finally {
    for (final method in methods) {
      method._clear();
    }
  }
}

String _decodeMethodUtf8(List<int> bytes) {
  try {
    return utf8.decode(bytes, allowMalformed: false);
  } on FormatException {
    _invalid();
  }
}
