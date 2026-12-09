/// Software package sealing for platform providers with exportable root bytes.
library;

import 'dart:typed_data';

import '../ffi/native_crypto.dart';
import 'device_access.dart';
import 'entropy_source.dart';
import 'format/store_format.dart';
import 'platform_protector.dart';

/// An operation-scoped platform lease backed by an exportable 256-bit root.
///
/// The platform provider remains responsible for durable root custody. This
/// helper owns only the short-lived root copy handed to it and implements the
/// common XChaCha20-Poly1305 package format inside the native C99 crypto
/// boundary. The exact caller-provided AAD is authenticated without
/// interpretation.
final class ExportableRootLease implements PlatformRootLease {
  ExportableRootLease({
    required Uint8List root,
    required ProviderState providerState,
    V2EntropySource? entropy,
  }) : _root = _copyRoot(root),
       _providerState = ProviderState(providerState.copyBytes()),
       _entropy = entropy ?? SecureV2EntropySource();

  final ProviderState _providerState;
  final V2EntropySource _entropy;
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
    if (plaintext.length >
        V2StoreLimits.sealedPackageBytes - V2StoreLimits.sealedFrameOverhead) {
      throw const PlatformProtectorFailure(
        PlatformProtectorFailureCode.operationFailed,
      );
    }

    // These copies happen before any async boundary, so later caller mutation
    // cannot alter the cryptographic operation.
    final plaintextCopy = Uint8List.fromList(plaintext);
    final aadCopy = Uint8List.fromList(aad);
    try {
      final nonce = _entropy.randomBytes(V2StoreLimits.nonceBytes);
      final box = NativeCrypto.xchacha20Poly1305Seal(
        key: _root,
        nonce: nonce,
        aad: aadCopy,
        plaintext: plaintextCopy,
      );
      final sealed =
          Uint8List(nonce.length + box.ciphertext.length + box.tag.length)
            ..setRange(0, nonce.length, nonce)
            ..setRange(
              nonce.length,
              nonce.length + box.ciphertext.length,
              box.ciphertext,
            )
            ..setRange(
              nonce.length + box.ciphertext.length,
              nonce.length + box.ciphertext.length + box.tag.length,
              box.tag,
            );
      if (sealed.isEmpty || sealed.length > V2StoreLimits.sealedPackageBytes) {
        throw const PlatformProtectorFailure(
          PlatformProtectorFailureCode.operationFailed,
        );
      }
      return sealed;
    } on PlatformProtectorFailure {
      rethrow;
    } on V2EntropyFailure {
      rethrow;
    } on Object {
      throw const PlatformProtectorFailure(
        PlatformProtectorFailureCode.operationFailed,
      );
    } finally {
      _clear(plaintextCopy);
    }
  }

  @override
  Future<Uint8List> openPackage({
    required Uint8List sealedPackage,
    required Uint8List aad,
  }) async {
    _ensureOpen();
    if (sealedPackage.length < V2StoreLimits.sealedFrameOverhead ||
        sealedPackage.length > V2StoreLimits.sealedPackageBytes) {
      throw const PlatformProtectorFailure(
        PlatformProtectorFailureCode.authenticationFailed,
      );
    }

    final sealedCopy = Uint8List.fromList(sealedPackage);
    final aadCopy = Uint8List.fromList(aad);
    try {
      final tagStart = sealedCopy.length - V2StoreLimits.tagBytes;
      final nonce = Uint8List.sublistView(
        sealedCopy,
        0,
        V2StoreLimits.nonceBytes,
      );
      final ciphertext = Uint8List.sublistView(
        sealedCopy,
        V2StoreLimits.nonceBytes,
        tagStart,
      );
      final tag = Uint8List.sublistView(sealedCopy, tagStart);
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
    } on PlatformProtectorFailure {
      rethrow;
    } on Object {
      throw const PlatformProtectorFailure(
        PlatformProtectorFailureCode.operationFailed,
      );
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _clear(_root);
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

Uint8List _copyRoot(Uint8List root) {
  if (root.length != V2StoreLimits.storeKeyBytes) {
    throw ArgumentError.value('<redacted>', 'root', 'invalid root length');
  }
  return Uint8List.fromList(root);
}

void _clear(Uint8List bytes) => bytes.fillRange(0, bytes.length, 0);
