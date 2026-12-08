/// Credential-derived method keys and confirmations, and fixed-suite,
/// single-shot RFC 9180 HPKE (classical X25519 for Policy 3 and hybrid
/// post-quantum X-Wing `ML-KEM-768 + X25519` for Policy 4).
///
/// The store authenticates the complete method directory before trusting any
/// recipient public key. HPKE base mode alone does not authenticate a sender.
/// Every call snapshots borrowed inputs before returning its Future. Returned
/// secrets are caller-owned; temporary buffers owned here and inside the native
/// C99 crypto boundary are explicitly cleared before release.
library;

import 'dart:convert';
import 'dart:typed_data';

import '../../ffi/native_crypto.dart';
import 'store_crypto.dart';

/// Classical X25519 HPKE envelope length for a 32-byte store key:
/// `enc[32] || ciphertext[32] || tag[16]`.
const int methodStoreKeyEnvelopeBytes = 80;

/// Hybrid post-quantum X-Wing public key length (`ML-KEM-768 ek[1184] || X25519 pk[32]`).
const int methodXWingPublicKeyBytes = NativeCrypto.xwingPublicKeyBytes;

/// Hybrid post-quantum X-Wing encapsulated ciphertext length (`ML-KEM-768 ct[1088] || X25519 ct[32]`).
const int methodXWingEncBytes = NativeCrypto.xwingCiphertextBytes;

/// Hybrid post-quantum X-Wing encapsulation randomness length (64 bytes).
const int methodXWingEphemeralSeedBytes = NativeCrypto.xwingEphemeralSeedBytes;

/// Hybrid post-quantum X-Wing HPKE envelope length for a 32-byte store key:
/// `enc[1120] || ciphertext[32] || tag[16]`.
const int methodXWingStoreKeyEnvelopeBytes = methodXWingEncBytes + 32 + 16;

const int _maximumContextBytes = 64 * 1024;
const int _maximumPlaintextBytes = 64 * 1024;
const String _methodPrivateKeyLabel = 'keybay:v2:methods1:key:private';
const String _methodHpkeLabel = 'keybay:v2:methods1:hpke:store-key';
const String _methodXWingSeedLabel = 'keybay:v2:methods4:key:xwing-seed';
const String _methodXWingHpkeLabel = 'keybay:v2:methods4:hpke:store-key';
const String _methodConfirmationKeyLabel = 'keybay:v2:methods2:key:confirm';
const String _methodConfirmationLabel = 'keybay:v2:methods2:confirm';

// RFC 9180 DHKEM(X25519, HKDF-SHA256) suite IDs: KEM 0x0020, KDF 0x0001, AEAD 0x0003.
final Uint8List _kemSuite = Uint8List.fromList([75, 69, 77, 0, 32]);
final Uint8List _hpkeSuite = Uint8List.fromList([
  72,
  80,
  75,
  69,
  0,
  32,
  0,
  1,
  0,
  3,
]);

// draft-ietf-hpke-pq / draft-connolly-cfrg-xwing-kem HPKE suite ID:
// KEM 0x647a (X-Wing), KDF 0x0001 (HKDF-SHA256), AEAD 0x0003 (ChaCha20Poly1305).
final Uint8List _xwingHpkeSuite = Uint8List.fromList([
  72,
  80,
  75,
  69,
  0x64,
  0x7a,
  0,
  1,
  0,
  3,
]);

final Uint8List _version = Uint8List.fromList(ascii.encode('HPKE-v1'));
final Uint8List _empty = Uint8List(0);

/// Derives an X25519 private key from an Argon2 output or verified PRF output.
///
/// [context] is the canonical stable method transcript: store ID, method ID,
/// kind, salt and stable passkey record ID where applicable. It excludes the
/// epoch and mutable credential verification state. [salt] is 16 random bytes.
/// No private-key envelope or private key is persisted in the store.
Future<Uint8List> deriveMethodPrivateKey({
  required Uint8List material,
  required Uint8List salt,
  required Uint8List context,
}) => _deriveMethodSecret(
  label: _methodPrivateKeyLabel,
  material: material,
  salt: salt,
  context: context,
);

/// Derives a 32-byte hybrid post-quantum X-Wing decapsulation seed from
/// credential [material] under a distinct Suite 3 / Policy 4 domain label.
Future<Uint8List> deriveMethodXWingSeed({
  required Uint8List material,
  required Uint8List salt,
  required Uint8List context,
}) => _deriveMethodSecret(
  label: _methodXWingSeedLabel,
  material: material,
  salt: salt,
  context: context,
);

Future<Uint8List> _deriveMethodSecret({
  required String label,
  required Uint8List material,
  required Uint8List salt,
  required Uint8List context,
}) {
  _requireLength(material, 32);
  _requireLength(salt, 16);
  _requireContext(context);
  final owned = _OwnedBytes();
  final materialCopy = owned.copy(material);
  final saltCopy = owned.copy(salt);
  final info = owned.join([
    ascii.encode(label),
    [0],
    context,
  ]);
  return _withOwned(owned, () async {
    final prk = _extract(owned, saltCopy, materialCopy);
    return Uint8List.fromList(_expand(owned, prk, info, 32));
  });
}

/// Computes a method's confirmation over the vault secret.
///
/// HPKE base mode lets anyone holding a recipient public key seal a store key
/// to it, so a successful envelope open alone does not show that a credential
/// holder built the vault. This MAC does: its key derives from the same
/// credential [material] as the private key, under a distinct label, and it
/// covers the vault secret that only the store key reveals. It excludes the
/// store key and epoch, so rotation keeps it valid without the credential.
///
/// Accepts either a 32-byte X25519 public key (Policy 3 / legacy Policy 4
/// survivor) or a 1,216-byte X-Wing public key (Policy 4 hybrid PQ). The public
/// key is length-prefixed inside the transcript.
Future<Uint8List> deriveMethodConfirmation({
  required Uint8List material,
  required Uint8List salt,
  required Uint8List context,
  required Uint8List publicKey,
  required Uint8List vaultSecret,
}) {
  _requireLength(material, 32);
  _requireLength(salt, 16);
  _requireContext(context);
  if (publicKey.length != 32 && publicKey.length != methodXWingPublicKeyBytes) {
    _invalidInput();
  }
  _requireLength(vaultSecret, 32);
  final owned = _OwnedBytes();
  final materialCopy = owned.copy(material);
  final saltCopy = owned.copy(salt);
  final keyInfo = owned.join([
    ascii.encode(_methodConfirmationKeyLabel),
    [0],
    context,
  ]);
  final transcript = owned.join([
    ascii.encode(_methodConfirmationLabel),
    [0],
    _lengthPrefixed(owned, context),
    _lengthPrefixed(owned, publicKey),
    _lengthPrefixed(owned, vaultSecret),
  ]);
  return _withOwned(owned, () async {
    final prk = _extract(owned, saltCopy, materialCopy);
    final key = _expand(owned, prk, keyInfo, 32);
    return Uint8List.fromList(_mac(owned, key, transcript));
  });
}

Uint8List _lengthPrefixed(_OwnedBytes owned, Uint8List field) => owned.join([
  [
    (field.length >> 24) & 255,
    (field.length >> 16) & 255,
    (field.length >> 8) & 255,
    field.length & 255,
  ],
  field,
]);

/// Returns the X25519 public key corresponding to a 32-byte private key.
Future<Uint8List> methodPublicKey({required Uint8List privateKey}) {
  _requireLength(privateKey, 32);
  final owned = _OwnedBytes();
  final privateCopy = owned.copy(privateKey);
  return _withOwned(
    owned,
    () async => NativeCrypto.x25519PublicKey(privateCopy),
  );
}

/// Returns the 1,216-byte X-Wing (`ML-KEM-768 + X25519`) public key for a
/// 32-byte seed.
Future<Uint8List> methodXWingPublicKey({required Uint8List seed}) {
  _requireLength(seed, 32);
  final owned = _OwnedBytes();
  final seedCopy = owned.copy(seed);
  return _withOwned(owned, () async => NativeCrypto.xwingPublicKey(seedCopy));
}

/// Encrypts a store key to an authenticated classical X25519 method public key.
///
/// [context] binds store ID, epoch, method ID and immutable method identity.
/// Supply an independently fresh random [ephemeralSeed] for EVERY envelope.
/// The result is `enc[32] || ciphertext[32] || tag[16]` (no serialized nonce).
Future<Uint8List> sealMethodStoreKey({
  required Uint8List publicKey,
  required Uint8List storeKey,
  required Uint8List context,
  required Uint8List ephemeralSeed,
}) {
  _requireLength(storeKey, 32);
  _requireContext(context);
  final info = _methodInfo(_methodHpkeLabel, context);
  return sealHpkeBase(
    publicKey: publicKey,
    plaintext: storeKey,
    info: info,
    aad: context,
    ephemeralSeed: ephemeralSeed,
  );
}

/// Recovers a provisional store key from a classical X25519 envelope;
/// authenticate the manifest before use.
Future<Uint8List> openMethodStoreKey({
  required Uint8List privateKey,
  required Uint8List sealedStoreKey,
  required Uint8List context,
}) {
  _requireLength(sealedStoreKey, methodStoreKeyEnvelopeBytes);
  _requireContext(context);
  final info = _methodInfo(_methodHpkeLabel, context);
  return openHpkeBase(
    privateKey: privateKey,
    sealed: sealedStoreKey,
    info: info,
    aad: context,
  );
}

/// Encrypts a store key to an authenticated hybrid PQ X-Wing method public key.
///
/// [context] binds store ID, epoch, method ID and immutable method identity.
/// Supply 64 independently fresh random bytes in [ephemeralSeed] for EVERY
/// envelope. The result is `enc[1120] || ciphertext[32] || tag[16]` (1,168 bytes).
Future<Uint8List> sealMethodStoreKeyXWing({
  required Uint8List publicKey,
  required Uint8List storeKey,
  required Uint8List context,
  required Uint8List ephemeralSeed,
}) {
  _requireLength(storeKey, 32);
  _requireContext(context);
  final info = _methodInfo(_methodXWingHpkeLabel, context);
  return sealHpkeXWingBase(
    publicKey: publicKey,
    plaintext: storeKey,
    info: info,
    aad: context,
    ephemeralSeed: ephemeralSeed,
  );
}

/// Recovers a provisional store key from a hybrid PQ X-Wing envelope;
/// authenticate the manifest before use.
Future<Uint8List> openMethodStoreKeyXWing({
  required Uint8List seed,
  required Uint8List sealedStoreKey,
  required Uint8List context,
}) {
  _requireLength(sealedStoreKey, methodXWingStoreKeyEnvelopeBytes);
  _requireContext(context);
  final info = _methodInfo(_methodXWingHpkeLabel, context);
  return openHpkeXWingBase(
    seed: seed,
    sealed: sealedStoreKey,
    info: info,
    aad: context,
  );
}

/// Internal RFC 9180 single-shot primitive, also exercised by published vectors.
///
/// Fixed mode 0 / KEM 0x0020 / KDF 0x0001 / AEAD 0x0003. This is not exported
/// by Keybay's public API. Store code must use [sealMethodStoreKey].
Future<Uint8List> sealHpkeBase({
  required Uint8List publicKey,
  required Uint8List plaintext,
  required Uint8List info,
  required Uint8List aad,
  required Uint8List ephemeralSeed,
}) {
  _requireLength(publicKey, 32);
  _requireLength(ephemeralSeed, 32);
  _requireBound(plaintext.length, _maximumPlaintextBytes);
  _requireBound(info.length, _maximumContextBytes + 128);
  _requireBound(aad.length, _maximumContextBytes);
  final owned = _OwnedBytes();
  final recipient = owned.copy(publicKey);
  final message = owned.copy(plaintext);
  final infoCopy = owned.copy(info);
  final aadCopy = owned.copy(aad);
  final seed = owned.copy(ephemeralSeed);
  return _withOwned(owned, () async {
    // RFC 9180 section 7.1.3: GenerateKeyPair = DeriveKeyPair(random(32)).
    final dkpPrk = _labeledExtract(owned, _kemSuite, _empty, 'dkp_prk', seed);
    final sk = _labeledExpand(owned, _kemSuite, dkpPrk, 'sk', _empty, 32);
    final enc = owned.add(NativeCrypto.x25519PublicKey(sk));
    final dh = _dh(owned, sk, recipient);
    final shared = _extractAndExpand(owned, dh, enc, recipient);
    final schedule = _keySchedule(owned, _hpkeSuite, shared, infoCopy);
    final box = NativeCrypto.chacha20Poly1305Seal(
      key: schedule.key,
      nonce: schedule.nonce,
      aad: aadCopy,
      plaintext: message,
    );
    return _join([enc, box.ciphertext, box.tag]);
  });
}

/// Internal inverse of [sealHpkeBase]; returns caller-owned plaintext.
Future<Uint8List> openHpkeBase({
  required Uint8List privateKey,
  required Uint8List sealed,
  required Uint8List info,
  required Uint8List aad,
}) {
  _requireLength(privateKey, 32);
  if (sealed.length < 48 || sealed.length > _maximumPlaintextBytes + 48) {
    _invalidInput();
  }
  _requireBound(info.length, _maximumContextBytes + 128);
  _requireBound(aad.length, _maximumContextBytes);
  final owned = _OwnedBytes();
  final sk = owned.copy(privateKey);
  final envelope = owned.copy(sealed);
  final infoCopy = owned.copy(info);
  final aadCopy = owned.copy(aad);
  return _withOwned(owned, () async {
    final enc = Uint8List.sublistView(envelope, 0, 32);
    final recipient = owned.add(NativeCrypto.x25519PublicKey(sk));
    final dh = _dh(owned, sk, enc);
    final shared = _extractAndExpand(owned, dh, enc, recipient);
    final schedule = _keySchedule(owned, _hpkeSuite, shared, infoCopy);
    final tagOffset = envelope.length - 16;
    try {
      return NativeCrypto.chacha20Poly1305Open(
        key: schedule.key,
        nonce: schedule.nonce,
        aad: aadCopy,
        ciphertext: Uint8List.sublistView(envelope, 32, tagOffset),
        tag: Uint8List.sublistView(envelope, tagOffset),
      );
    } on NativeCryptoAuthException {
      _authenticationFailed();
    }
  });
}

/// Internal hybrid PQ HPKE Base Mode single-shot primitive.
///
/// Fixed mode 0 / KEM 0x647a (X-Wing) / KDF 0x0001 (HKDF-SHA256) /
/// AEAD 0x0003 (ChaCha20Poly1305).
Future<Uint8List> sealHpkeXWingBase({
  required Uint8List publicKey,
  required Uint8List plaintext,
  required Uint8List info,
  required Uint8List aad,
  required Uint8List ephemeralSeed,
}) {
  _requireLength(publicKey, methodXWingPublicKeyBytes);
  _requireLength(ephemeralSeed, methodXWingEphemeralSeedBytes);
  _requireBound(plaintext.length, _maximumPlaintextBytes);
  _requireBound(info.length, _maximumContextBytes + 128);
  _requireBound(aad.length, _maximumContextBytes);
  final owned = _OwnedBytes();
  final recipient = owned.copy(publicKey);
  final message = owned.copy(plaintext);
  final infoCopy = owned.copy(info);
  final aadCopy = owned.copy(aad);
  final seed = owned.copy(ephemeralSeed);
  return _withOwned(owned, () async {
    final NativeXWingEncapsResult encap;
    try {
      encap = NativeCrypto.xwingEncapsulateDeterministic(
        publicKey: recipient,
        ephemeralSeed: seed,
      );
    } on NativeCryptoAuthException {
      _authenticationFailed();
    }
    final enc = owned.add(encap.ciphertext);
    final shared = owned.add(encap.sharedSecret);
    final schedule = _keySchedule(owned, _xwingHpkeSuite, shared, infoCopy);
    final box = NativeCrypto.chacha20Poly1305Seal(
      key: schedule.key,
      nonce: schedule.nonce,
      aad: aadCopy,
      plaintext: message,
    );
    return _join([enc, box.ciphertext, box.tag]);
  });
}

/// Internal inverse of [sealHpkeXWingBase]; returns caller-owned plaintext.
Future<Uint8List> openHpkeXWingBase({
  required Uint8List seed,
  required Uint8List sealed,
  required Uint8List info,
  required Uint8List aad,
}) {
  _requireLength(seed, 32);
  const overhead = methodXWingEncBytes + 16;
  if (sealed.length < overhead ||
      sealed.length > _maximumPlaintextBytes + overhead) {
    _invalidInput();
  }
  _requireBound(info.length, _maximumContextBytes + 128);
  _requireBound(aad.length, _maximumContextBytes);
  final owned = _OwnedBytes();
  final skSeed = owned.copy(seed);
  final envelope = owned.copy(sealed);
  final infoCopy = owned.copy(info);
  final aadCopy = owned.copy(aad);
  return _withOwned(owned, () async {
    final enc = Uint8List.sublistView(envelope, 0, methodXWingEncBytes);
    final Uint8List shared;
    try {
      shared = owned.add(
        NativeCrypto.xwingDecapsulate(seed: skSeed, ciphertext: enc),
      );
    } on NativeCryptoAuthException {
      _authenticationFailed();
    }
    final schedule = _keySchedule(owned, _xwingHpkeSuite, shared, infoCopy);
    final tagOffset = envelope.length - 16;
    try {
      return NativeCrypto.chacha20Poly1305Open(
        key: schedule.key,
        nonce: schedule.nonce,
        aad: aadCopy,
        ciphertext: Uint8List.sublistView(
          envelope,
          methodXWingEncBytes,
          tagOffset,
        ),
        tag: Uint8List.sublistView(envelope, tagOffset),
      );
    } on NativeCryptoAuthException {
      _authenticationFailed();
    }
  });
}

Uint8List _dh(_OwnedBytes owned, Uint8List privateKey, Uint8List publicKey) {
  try {
    return owned.add(
      NativeCrypto.x25519SharedSecret(
        privateKey: privateKey,
        publicKey: publicKey,
      ),
    );
  } on NativeCryptoAuthException {
    // Mandatory RFC 9180 section 7.1.4 contributory-behavior check.
    _authenticationFailed();
  }
}

Uint8List _extractAndExpand(
  _OwnedBytes owned,
  Uint8List dh,
  Uint8List enc,
  Uint8List recipient,
) {
  final eaePrk = _labeledExtract(owned, _kemSuite, _empty, 'eae_prk', dh);
  return _labeledExpand(
    owned,
    _kemSuite,
    eaePrk,
    'shared_secret',
    owned.join([enc, recipient]),
    32,
  );
}

({Uint8List key, Uint8List nonce}) _keySchedule(
  _OwnedBytes owned,
  Uint8List suite,
  Uint8List shared,
  Uint8List info,
) {
  final pskIdHash = _labeledExtract(
    owned,
    suite,
    _empty,
    'psk_id_hash',
    _empty,
  );
  final infoHash = _labeledExtract(owned, suite, _empty, 'info_hash', info);
  final context = owned.join([
    [0],
    pskIdHash,
    infoHash,
  ]);
  final secret = _labeledExtract(owned, suite, shared, 'secret', _empty);
  return (
    key: _labeledExpand(owned, suite, secret, 'key', context, 32),
    nonce: _labeledExpand(owned, suite, secret, 'base_nonce', context, 12),
  );
}

Uint8List _labeledExtract(
  _OwnedBytes owned,
  Uint8List suite,
  Uint8List salt,
  String label,
  Uint8List ikm,
) => _extract(
  owned,
  salt,
  owned.join([_version, suite, ascii.encode(label), ikm]),
);

Uint8List _labeledExpand(
  _OwnedBytes owned,
  Uint8List suite,
  Uint8List prk,
  String label,
  Uint8List info,
  int length,
) => _expand(
  owned,
  prk,
  owned.join([
    [length >> 8, length & 255],
    _version,
    suite,
    ascii.encode(label),
    info,
  ]),
  length,
);

Uint8List _extract(_OwnedBytes owned, Uint8List salt, Uint8List ikm) =>
    _mac(owned, salt, ikm);

Uint8List _expand(
  _OwnedBytes owned,
  Uint8List prk,
  Uint8List info,
  int length,
) {
  // Every profile output is <= SHA256's output length: exactly one HKDF block.
  if (length < 1 || length > 32) _invalidInput();
  final block = _mac(
    owned,
    prk,
    owned.join([
      info,
      [1],
    ]),
  );
  return owned.copy(Uint8List.sublistView(block, 0, length));
}

Uint8List _mac(_OwnedBytes owned, Uint8List keyBytes, Uint8List input) =>
    owned.add(NativeCrypto.hmacSha256(key: keyBytes, data: input));

Uint8List _methodInfo(String label, Uint8List context) => _join([
  ascii.encode(label),
  [0],
  context,
]);

Uint8List _join(List<List<int>> fields) {
  final length = fields.fold<int>(0, (sum, field) => sum + field.length);
  final bytes = Uint8List(length);
  var offset = 0;
  for (final field in fields) {
    bytes.setRange(offset, offset + field.length, field);
    offset += field.length;
  }
  return bytes;
}

final class _OwnedBytes {
  final List<Uint8List> _buffers = [];

  Uint8List add(Uint8List bytes) {
    _buffers.add(bytes);
    return bytes;
  }

  Uint8List copy(List<int> bytes) => add(Uint8List.fromList(bytes));

  Uint8List join(List<List<int>> fields) => add(_join(fields));

  void clear() {
    for (final bytes in _buffers) {
      bytes.fillRange(0, bytes.length, 0);
    }
    _buffers.clear();
  }
}

Future<T> _withOwned<T>(_OwnedBytes owned, Future<T> Function() operation) {
  try {
    return operation().whenComplete(owned.clear);
  } on Object {
    owned.clear();
    rethrow;
  }
}

void _requireContext(Uint8List context) {
  if (context.isEmpty) _invalidInput();
  _requireBound(context.length, _maximumContextBytes);
}

void _requireBound(int length, int maximum) {
  if (length > maximum) _invalidInput();
}

void _requireLength(Uint8List bytes, int length) {
  if (bytes.length != length) _invalidInput();
}

Never _invalidInput() =>
    throw const V2CryptoFailure(V2CryptoFailureCode.invalidInput);

Never _authenticationFailed() =>
    throw const V2CryptoFailure(V2CryptoFailureCode.authenticationFailed);
