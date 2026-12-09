import 'dart:math';
import 'dart:typed_data';

import 'package:keybay/src/ffi/native_crypto.dart';
import 'package:keybay/src/v2/device_access.dart';
import 'package:keybay/src/v2/platform_protector.dart';

/// Shared software sealer for disposable V2 platform-boundary tests.
final class SoftwareRootLease implements PlatformRootLease {
  SoftwareRootLease({
    required Uint8List root,
    required ProviderState providerState,
  }) : _root = Uint8List.fromList(root),
       _providerState = ProviderState(providerState.copyBytes());

  final ProviderState _providerState;
  Uint8List _root;
  bool _closed = false;

  @override
  ProviderState get providerState => _providerState;

  @override
  KeybayPlatformKeySecurity get keySecurity =>
      KeybayPlatformKeySecurity.unreported;

  @override
  Future<Uint8List> sealPackage({
    required Uint8List plaintext,
    required Uint8List aad,
  }) async {
    _ensureOpen();
    final plaintextCopy = Uint8List.fromList(plaintext);
    final aadCopy = Uint8List.fromList(aad);
    try {
      final nonce = randomTestBytes(24);
      final sealed = NativeCrypto.xchacha20Poly1305Seal(
        key: _root,
        nonce: nonce,
        aad: aadCopy,
        plaintext: plaintextCopy,
      );
      return Uint8List.fromList(<int>[
        ...nonce,
        ...sealed.ciphertext,
        ...sealed.tag,
      ]);
    } finally {
      clearTestBytes(plaintextCopy);
      clearTestBytes(aadCopy);
    }
  }

  @override
  Future<Uint8List> openPackage({
    required Uint8List sealedPackage,
    required Uint8List aad,
  }) async {
    _ensureOpen();
    const nonceLength = 24;
    const tagLength = 16;
    if (sealedPackage.length < nonceLength + tagLength) {
      throw const PlatformProtectorFailure(
        PlatformProtectorFailureCode.authenticationFailed,
      );
    }
    final sealedCopy = Uint8List.fromList(sealedPackage);
    final aadCopy = Uint8List.fromList(aad);
    try {
      final nonce = Uint8List.fromList(
        Uint8List.sublistView(sealedCopy, 0, nonceLength),
      );
      final tagStart = sealedCopy.length - tagLength;
      final ciphertext = Uint8List.fromList(
        Uint8List.sublistView(sealedCopy, nonceLength, tagStart),
      );
      final tag = Uint8List.fromList(
        Uint8List.sublistView(sealedCopy, tagStart),
      );
      try {
        return NativeCrypto.xchacha20Poly1305Open(
          key: _root,
          nonce: nonce,
          aad: aadCopy,
          ciphertext: ciphertext,
          tag: tag,
        );
      } on NativeCryptoAuthException {
        throw const PlatformProtectorFailure(
          PlatformProtectorFailureCode.authenticationFailed,
        );
      } finally {
        clearTestBytes(ciphertext);
      }
    } finally {
      clearTestBytes(sealedCopy);
      clearTestBytes(aadCopy);
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    clearTestBytes(_root);
    _root = Uint8List(0);
  }

  void _ensureOpen() {
    if (_closed) {
      throw const PlatformProtectorFailure(
        PlatformProtectorFailureCode.leaseClosed,
      );
    }
  }
}

Uint8List randomTestBytes(int length) {
  final random = Random.secure();
  final bytes = Uint8List(length);
  for (var index = 0; index < bytes.length; index++) {
    bytes[index] = random.nextInt(256);
  }
  return bytes;
}

bool sameTestBytes(List<int> first, List<int> second) {
  if (first.length != second.length) return false;
  var difference = 0;
  for (var index = 0; index < first.length; index++) {
    difference |= first[index] ^ second[index];
  }
  return difference == 0;
}

void clearTestBytes(Uint8List bytes) => bytes.fillRange(0, bytes.length, 0);
