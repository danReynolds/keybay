import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

const int _statusOk = 0;
const int _statusAuthFailed = 2;

/// Explicitly packaged AOT executables (such as `keybay_compile` and CLI test
/// harnesses built with `dart compile exe`) set this compile-time define to
/// load `libkeybay_crypto` from the host process or the executable's sibling
/// directory. Normal `dart run`, `dart test`, `dart build cli`, and Flutter
/// builds use Dart's automatic `@Native` code-asset binding.
const bool _manualBundle = bool.fromEnvironment('keybay.crypto.manual_bundle');

typedef _Sha256Native = Int32 Function(Pointer<Uint8>, Size, Pointer<Uint8>);
typedef _Sha256Dart = int Function(Pointer<Uint8>, int, Pointer<Uint8>);

typedef _HmacNative =
    Int32 Function(Pointer<Uint8>, Size, Pointer<Uint8>, Size, Pointer<Uint8>);
typedef _HmacDart =
    int Function(Pointer<Uint8>, int, Pointer<Uint8>, int, Pointer<Uint8>);

typedef _HkdfNative =
    Int32 Function(
      Pointer<Uint8>,
      Size,
      Pointer<Uint8>,
      Size,
      Pointer<Uint8>,
      Size,
      Pointer<Uint8>,
      Size,
    );
typedef _HkdfDart =
    int Function(
      Pointer<Uint8>,
      int,
      Pointer<Uint8>,
      int,
      Pointer<Uint8>,
      int,
      Pointer<Uint8>,
      int,
    );

typedef _AeadNative =
    Int32 Function(
      Pointer<Uint8>,
      Pointer<Uint8>,
      Pointer<Uint8>,
      Size,
      Pointer<Uint8>,
      Size,
      Pointer<Uint8>,
      Pointer<Uint8>,
    );
typedef _AeadDart =
    int Function(
      Pointer<Uint8>,
      Pointer<Uint8>,
      Pointer<Uint8>,
      int,
      Pointer<Uint8>,
      int,
      Pointer<Uint8>,
      Pointer<Uint8>,
    );

typedef _Argon2idNative =
    Int32 Function(
      Pointer<Uint8>,
      Size,
      Pointer<Uint8>,
      Size,
      Uint32,
      Uint32,
      Uint32,
      Pointer<Uint8>,
      Size,
    );
typedef _Argon2idDart =
    int Function(
      Pointer<Uint8>,
      int,
      Pointer<Uint8>,
      int,
      int,
      int,
      int,
      Pointer<Uint8>,
      int,
    );

typedef _TwoPtrNative = Int32 Function(Pointer<Uint8>, Pointer<Uint8>);
typedef _TwoPtrDart = int Function(Pointer<Uint8>, Pointer<Uint8>);

typedef _ThreePtrNative =
    Int32 Function(Pointer<Uint8>, Pointer<Uint8>, Pointer<Uint8>);
typedef _ThreePtrDart =
    int Function(Pointer<Uint8>, Pointer<Uint8>, Pointer<Uint8>);

typedef _FourPtrNative =
    Int32 Function(
      Pointer<Uint8>,
      Pointer<Uint8>,
      Pointer<Uint8>,
      Pointer<Uint8>,
    );
typedef _FourPtrDart =
    int Function(
      Pointer<Uint8>,
      Pointer<Uint8>,
      Pointer<Uint8>,
      Pointer<Uint8>,
    );

typedef _WipeNative = Void Function(Pointer<Uint8>, Size);
typedef _WipeDart = void Function(Pointer<Uint8>, int);

typedef _PosixFstatNative =
    Int32 Function(
      Int32,
      Pointer<Int32>,
      Pointer<Uint32>,
      Pointer<Int64>,
      Pointer<Uint32>,
      Pointer<Uint64>,
      Pointer<Int32>,
    );
typedef _PosixFstatDart =
    int Function(
      int,
      Pointer<Int32>,
      Pointer<Uint32>,
      Pointer<Int64>,
      Pointer<Uint32>,
      Pointer<Uint64>,
      Pointer<Int32>,
    );

@Native<_Sha256Native>(symbol: 'keybay_sha256')
external int _assetSha256(Pointer<Uint8> data, int dataLen, Pointer<Uint8> out);

@Native<_HmacNative>(symbol: 'keybay_hmac_sha256')
external int _assetHmacSha256(
  Pointer<Uint8> key,
  int keyLen,
  Pointer<Uint8> data,
  int dataLen,
  Pointer<Uint8> out,
);

@Native<_HkdfNative>(symbol: 'keybay_hkdf_sha256')
external int _assetHkdfSha256(
  Pointer<Uint8> ikm,
  int ikmLen,
  Pointer<Uint8> salt,
  int saltLen,
  Pointer<Uint8> info,
  int infoLen,
  Pointer<Uint8> out,
  int outLen,
);

@Native<_AeadNative>(symbol: 'keybay_xchacha20poly1305_seal')
external int _assetXChaCha20Poly1305Seal(
  Pointer<Uint8> key,
  Pointer<Uint8> nonce,
  Pointer<Uint8> aad,
  int aadLen,
  Pointer<Uint8> plaintext,
  int plaintextLen,
  Pointer<Uint8> outCt,
  Pointer<Uint8> outTag,
);

@Native<_AeadNative>(symbol: 'keybay_xchacha20poly1305_open')
external int _assetXChaCha20Poly1305Open(
  Pointer<Uint8> key,
  Pointer<Uint8> nonce,
  Pointer<Uint8> aad,
  int aadLen,
  Pointer<Uint8> ciphertext,
  int ciphertextLen,
  Pointer<Uint8> tag,
  Pointer<Uint8> outPt,
);

@Native<_AeadNative>(symbol: 'keybay_chacha20poly1305_seal')
external int _assetChaCha20Poly1305Seal(
  Pointer<Uint8> key,
  Pointer<Uint8> nonce,
  Pointer<Uint8> aad,
  int aadLen,
  Pointer<Uint8> plaintext,
  int plaintextLen,
  Pointer<Uint8> outCt,
  Pointer<Uint8> outTag,
);

@Native<_AeadNative>(symbol: 'keybay_chacha20poly1305_open')
external int _assetChaCha20Poly1305Open(
  Pointer<Uint8> key,
  Pointer<Uint8> nonce,
  Pointer<Uint8> aad,
  int aadLen,
  Pointer<Uint8> ciphertext,
  int ciphertextLen,
  Pointer<Uint8> tag,
  Pointer<Uint8> outPt,
);

@Native<_Argon2idNative>(symbol: 'keybay_argon2id')
external int _assetArgon2id(
  Pointer<Uint8> password,
  int passwordLen,
  Pointer<Uint8> salt,
  int saltLen,
  int mCostKib,
  int tCost,
  int pCost,
  Pointer<Uint8> out,
  int outLen,
);

@Native<_TwoPtrNative>(symbol: 'keybay_x25519_public_key')
external int _assetX25519PublicKey(
  Pointer<Uint8> privateKey,
  Pointer<Uint8> outPublicKey,
);

@Native<_ThreePtrNative>(symbol: 'keybay_x25519_shared_secret')
external int _assetX25519SharedSecret(
  Pointer<Uint8> privateKey,
  Pointer<Uint8> publicKey,
  Pointer<Uint8> outShared,
);

@Native<_TwoPtrNative>(symbol: 'keybay_xwing_public_key')
external int _assetXWingPublicKey(
  Pointer<Uint8> seed,
  Pointer<Uint8> outPublicKey,
);

@Native<_FourPtrNative>(symbol: 'keybay_xwing_encaps_deterministic')
external int _assetXWingEncapsDeterministic(
  Pointer<Uint8> publicKey,
  Pointer<Uint8> eseed,
  Pointer<Uint8> outCt,
  Pointer<Uint8> outSs,
);

@Native<_ThreePtrNative>(symbol: 'keybay_xwing_decaps')
external int _assetXWingDecaps(
  Pointer<Uint8> seed,
  Pointer<Uint8> ciphertext,
  Pointer<Uint8> outSs,
);

@Native<_WipeNative>(symbol: 'keybay_wipe')
external void _assetWipe(Pointer<Uint8> ptr, int len);

@Native<_PosixFstatNative>(symbol: 'keybay_posix_fstat')
external int _assetPosixFstat(
  int fd,
  Pointer<Int32> outType,
  Pointer<Uint32> outMode,
  Pointer<Int64> outSize,
  Pointer<Uint32> outUid,
  Pointer<Uint64> outNlink,
  Pointer<Int32> outErrno,
);

final class _ManualLibrary {
  _ManualLibrary(DynamicLibrary lib)
    : sha256 = lib.lookupFunction<_Sha256Native, _Sha256Dart>('keybay_sha256'),
      hmacSha256 = lib.lookupFunction<_HmacNative, _HmacDart>(
        'keybay_hmac_sha256',
      ),
      hkdfSha256 = lib.lookupFunction<_HkdfNative, _HkdfDart>(
        'keybay_hkdf_sha256',
      ),
      xchachaSeal = lib.lookupFunction<_AeadNative, _AeadDart>(
        'keybay_xchacha20poly1305_seal',
      ),
      xchachaOpen = lib.lookupFunction<_AeadNative, _AeadDart>(
        'keybay_xchacha20poly1305_open',
      ),
      chachaSeal = lib.lookupFunction<_AeadNative, _AeadDart>(
        'keybay_chacha20poly1305_seal',
      ),
      chachaOpen = lib.lookupFunction<_AeadNative, _AeadDart>(
        'keybay_chacha20poly1305_open',
      ),
      argon2id = lib.lookupFunction<_Argon2idNative, _Argon2idDart>(
        'keybay_argon2id',
      ),
      x25519PublicKey = lib.lookupFunction<_TwoPtrNative, _TwoPtrDart>(
        'keybay_x25519_public_key',
      ),
      x25519SharedSecret = lib.lookupFunction<_ThreePtrNative, _ThreePtrDart>(
        'keybay_x25519_shared_secret',
      ),
      xwingPublicKey = lib.lookupFunction<_TwoPtrNative, _TwoPtrDart>(
        'keybay_xwing_public_key',
      ),
      xwingEncaps = lib.lookupFunction<_FourPtrNative, _FourPtrDart>(
        'keybay_xwing_encaps_deterministic',
      ),
      xwingDecaps = lib.lookupFunction<_ThreePtrNative, _ThreePtrDart>(
        'keybay_xwing_decaps',
      ),
      wipe = lib.lookupFunction<_WipeNative, _WipeDart>('keybay_wipe'),
      posixFstat = lib.lookupFunction<_PosixFstatNative, _PosixFstatDart>(
        'keybay_posix_fstat',
      );

  final _Sha256Dart sha256;
  final _HmacDart hmacSha256;
  final _HkdfDart hkdfSha256;
  final _AeadDart xchachaSeal;
  final _AeadDart xchachaOpen;
  final _AeadDart chachaSeal;
  final _AeadDart chachaOpen;
  final _Argon2idDart argon2id;
  final _TwoPtrDart x25519PublicKey;
  final _ThreePtrDart x25519SharedSecret;
  final _TwoPtrDart xwingPublicKey;
  final _FourPtrDart xwingEncaps;
  final _ThreePtrDart xwingDecaps;
  final _WipeDart wipe;
  final _PosixFstatDart posixFstat;

  static _ManualLibrary? _cached;

  static _ManualLibrary get instance => _cached ??= _ManualLibrary(_open());

  static DynamicLibrary _open() {
    final process = DynamicLibrary.process();
    if (process.providesSymbol('keybay_sha256')) {
      return process;
    }
    if (Platform.isAndroid) {
      return DynamicLibrary.open('libkeybay_crypto.so');
    }
    final name = Platform.isMacOS || Platform.isIOS
        ? 'libkeybay_crypto.dylib'
        : 'libkeybay_crypto.so';
    final directory = File(Platform.resolvedExecutable).parent.path;
    return DynamicLibrary.open('$directory/$name');
  }
}

/// Exception thrown when a native authenticated decryption or KEM validation
/// fails (bad tag, malformed public key, or non-contributory DH share).
final class NativeCryptoAuthException implements Exception {
  const NativeCryptoAuthException(this.operation);

  final String operation;

  @override
  String toString() => 'NativeCryptoAuthException($operation)';
}

/// Sealed AEAD output returned by [NativeCrypto].
final class NativeAeadSealResult {
  const NativeAeadSealResult({required this.ciphertext, required this.tag});

  final Uint8List ciphertext;
  final Uint8List tag;
}

/// Encapsulation result returned by [NativeCrypto.xwingEncapsulateDeterministic].
final class NativeXWingEncapsResult {
  const NativeXWingEncapsResult({
    required this.ciphertext,
    required this.sharedSecret,
  });

  final Uint8List ciphertext;
  final Uint8List sharedSecret;
}

/// Constant-time native C99 cryptographic primitives bundled by
/// `hook/build.dart` (mlkem-native v2.1.0 + Monocypher 4.0.3 + SHA-256).
///
/// Every native scratch buffer holding key material, plaintext, or shared
/// secrets is tracked in a [_ZeroingArena] and explicitly zeroed before being
/// freed, including if an intermediate allocation throws.
abstract final class NativeCrypto {
  static const int sha256Bytes = 32;
  static const int hmacSha256Bytes = 32;
  static const int aeadKeyBytes = 32;
  static const int aeadTagBytes = 16;
  static const int xchachaNonceBytes = 24;
  static const int chachaNonceBytes = 12;
  static const int x25519KeyBytes = 32;
  static const int xwingSeedBytes = 32;
  static const int xwingPublicKeyBytes = 1216;
  static const int xwingCiphertextBytes = 1120;
  static const int xwingEphemeralSeedBytes = 64;
  static const int xwingSharedSecretBytes = 32;

  static Uint8List sha256(Uint8List data) => _withArena((arena) {
    final dataPtr = arena.copy(data);
    final outPtr = arena.alloc(sha256Bytes);
    final status = _manualBundle
        ? _ManualLibrary.instance.sha256(dataPtr, data.length, outPtr)
        : _assetSha256(dataPtr, data.length, outPtr);
    _check(status, 'sha256');
    return _copyOut(outPtr, sha256Bytes);
  });

  static Uint8List hmacSha256({
    required Uint8List key,
    required Uint8List data,
  }) => _withArena((arena) {
    final keyPtr = arena.copy(key);
    final dataPtr = arena.copy(data);
    final outPtr = arena.alloc(hmacSha256Bytes);
    final status = _manualBundle
        ? _ManualLibrary.instance.hmacSha256(
            keyPtr,
            key.length,
            dataPtr,
            data.length,
            outPtr,
          )
        : _assetHmacSha256(keyPtr, key.length, dataPtr, data.length, outPtr);
    _check(status, 'hmacSha256');
    return _copyOut(outPtr, hmacSha256Bytes);
  });

  static Uint8List hkdfSha256({
    required Uint8List ikm,
    required Uint8List salt,
    required Uint8List info,
    required int outputLength,
  }) {
    if (outputLength <= 0 || outputLength > 255 * 32) {
      throw ArgumentError.value(outputLength, 'outputLength');
    }
    return _withArena((arena) {
      final ikmPtr = arena.copy(ikm);
      final saltPtr = arena.copy(salt);
      final infoPtr = arena.copy(info);
      final outPtr = arena.alloc(outputLength);
      final status = _manualBundle
          ? _ManualLibrary.instance.hkdfSha256(
              ikmPtr,
              ikm.length,
              saltPtr,
              salt.length,
              infoPtr,
              info.length,
              outPtr,
              outputLength,
            )
          : _assetHkdfSha256(
              ikmPtr,
              ikm.length,
              saltPtr,
              salt.length,
              infoPtr,
              info.length,
              outPtr,
              outputLength,
            );
      _check(status, 'hkdfSha256');
      return _copyOut(outPtr, outputLength);
    });
  }

  static NativeAeadSealResult xchacha20Poly1305Seal({
    required Uint8List key,
    required Uint8List nonce,
    required Uint8List aad,
    required Uint8List plaintext,
  }) {
    _requireLength(key, aeadKeyBytes, 'key');
    _requireLength(nonce, xchachaNonceBytes, 'nonce');
    return _withArena((arena) {
      final keyPtr = arena.copy(key);
      final noncePtr = arena.copy(nonce);
      final aadPtr = arena.copy(aad);
      final ptPtr = arena.copy(plaintext);
      final ctPtr = arena.alloc(plaintext.length);
      final tagPtr = arena.alloc(aeadTagBytes);
      final status = _manualBundle
          ? _ManualLibrary.instance.xchachaSeal(
              keyPtr,
              noncePtr,
              aadPtr,
              aad.length,
              ptPtr,
              plaintext.length,
              ctPtr,
              tagPtr,
            )
          : _assetXChaCha20Poly1305Seal(
              keyPtr,
              noncePtr,
              aadPtr,
              aad.length,
              ptPtr,
              plaintext.length,
              ctPtr,
              tagPtr,
            );
      _check(status, 'xchacha20Poly1305Seal');
      return NativeAeadSealResult(
        ciphertext: _copyOut(ctPtr, plaintext.length),
        tag: _copyOut(tagPtr, aeadTagBytes),
      );
    });
  }

  static Uint8List xchacha20Poly1305Open({
    required Uint8List key,
    required Uint8List nonce,
    required Uint8List aad,
    required Uint8List ciphertext,
    required Uint8List tag,
  }) {
    _requireLength(key, aeadKeyBytes, 'key');
    _requireLength(nonce, xchachaNonceBytes, 'nonce');
    _requireLength(tag, aeadTagBytes, 'tag');
    return _withArena((arena) {
      final keyPtr = arena.copy(key);
      final noncePtr = arena.copy(nonce);
      final aadPtr = arena.copy(aad);
      final ctPtr = arena.copy(ciphertext);
      final tagPtr = arena.copy(tag);
      final ptPtr = arena.alloc(ciphertext.length);
      final status = _manualBundle
          ? _ManualLibrary.instance.xchachaOpen(
              keyPtr,
              noncePtr,
              aadPtr,
              aad.length,
              ctPtr,
              ciphertext.length,
              tagPtr,
              ptPtr,
            )
          : _assetXChaCha20Poly1305Open(
              keyPtr,
              noncePtr,
              aadPtr,
              aad.length,
              ctPtr,
              ciphertext.length,
              tagPtr,
              ptPtr,
            );
      _check(status, 'xchacha20Poly1305Open');
      return _copyOut(ptPtr, ciphertext.length);
    });
  }

  static NativeAeadSealResult chacha20Poly1305Seal({
    required Uint8List key,
    required Uint8List nonce,
    required Uint8List aad,
    required Uint8List plaintext,
  }) {
    _requireLength(key, aeadKeyBytes, 'key');
    _requireLength(nonce, chachaNonceBytes, 'nonce');
    return _withArena((arena) {
      final keyPtr = arena.copy(key);
      final noncePtr = arena.copy(nonce);
      final aadPtr = arena.copy(aad);
      final ptPtr = arena.copy(plaintext);
      final ctPtr = arena.alloc(plaintext.length);
      final tagPtr = arena.alloc(aeadTagBytes);
      final status = _manualBundle
          ? _ManualLibrary.instance.chachaSeal(
              keyPtr,
              noncePtr,
              aadPtr,
              aad.length,
              ptPtr,
              plaintext.length,
              ctPtr,
              tagPtr,
            )
          : _assetChaCha20Poly1305Seal(
              keyPtr,
              noncePtr,
              aadPtr,
              aad.length,
              ptPtr,
              plaintext.length,
              ctPtr,
              tagPtr,
            );
      _check(status, 'chacha20Poly1305Seal');
      return NativeAeadSealResult(
        ciphertext: _copyOut(ctPtr, plaintext.length),
        tag: _copyOut(tagPtr, aeadTagBytes),
      );
    });
  }

  static Uint8List chacha20Poly1305Open({
    required Uint8List key,
    required Uint8List nonce,
    required Uint8List aad,
    required Uint8List ciphertext,
    required Uint8List tag,
  }) {
    _requireLength(key, aeadKeyBytes, 'key');
    _requireLength(nonce, chachaNonceBytes, 'nonce');
    _requireLength(tag, aeadTagBytes, 'tag');
    return _withArena((arena) {
      final keyPtr = arena.copy(key);
      final noncePtr = arena.copy(nonce);
      final aadPtr = arena.copy(aad);
      final ctPtr = arena.copy(ciphertext);
      final tagPtr = arena.copy(tag);
      final ptPtr = arena.alloc(ciphertext.length);
      final status = _manualBundle
          ? _ManualLibrary.instance.chachaOpen(
              keyPtr,
              noncePtr,
              aadPtr,
              aad.length,
              ctPtr,
              ciphertext.length,
              tagPtr,
              ptPtr,
            )
          : _assetChaCha20Poly1305Open(
              keyPtr,
              noncePtr,
              aadPtr,
              aad.length,
              ctPtr,
              ciphertext.length,
              tagPtr,
              ptPtr,
            );
      _check(status, 'chacha20Poly1305Open');
      return _copyOut(ptPtr, ciphertext.length);
    });
  }

  static Uint8List argon2id({
    required Uint8List password,
    required Uint8List salt,
    required int memoryKiB,
    required int iterations,
    required int parallelism,
    int outputLength = 32,
  }) {
    if (outputLength != 32) {
      throw ArgumentError.value(outputLength, 'outputLength', 'Expected 32');
    }
    _requirePositiveUint32(memoryKiB, 'memoryKiB');
    _requirePositiveUint32(iterations, 'iterations');
    _requirePositiveUint32(parallelism, 'parallelism');
    return _withArena((arena) {
      final pwdPtr = arena.copy(password);
      final saltPtr = arena.copy(salt);
      final outPtr = arena.alloc(outputLength);
      final status = _manualBundle
          ? _ManualLibrary.instance.argon2id(
              pwdPtr,
              password.length,
              saltPtr,
              salt.length,
              memoryKiB,
              iterations,
              parallelism,
              outPtr,
              outputLength,
            )
          : _assetArgon2id(
              pwdPtr,
              password.length,
              saltPtr,
              salt.length,
              memoryKiB,
              iterations,
              parallelism,
              outPtr,
              outputLength,
            );
      _check(status, 'argon2id');
      return _copyOut(outPtr, outputLength);
    });
  }

  static Uint8List x25519PublicKey(Uint8List privateKey) {
    _requireLength(privateKey, x25519KeyBytes, 'privateKey');
    return _withArena((arena) {
      final skPtr = arena.copy(privateKey);
      final pkPtr = arena.alloc(x25519KeyBytes);
      final status = _manualBundle
          ? _ManualLibrary.instance.x25519PublicKey(skPtr, pkPtr)
          : _assetX25519PublicKey(skPtr, pkPtr);
      _check(status, 'x25519PublicKey');
      return _copyOut(pkPtr, x25519KeyBytes);
    });
  }

  static Uint8List x25519SharedSecret({
    required Uint8List privateKey,
    required Uint8List publicKey,
  }) {
    _requireLength(privateKey, x25519KeyBytes, 'privateKey');
    _requireLength(publicKey, x25519KeyBytes, 'publicKey');
    return _withArena((arena) {
      final skPtr = arena.copy(privateKey);
      final pkPtr = arena.copy(publicKey);
      final ssPtr = arena.alloc(x25519KeyBytes);
      final status = _manualBundle
          ? _ManualLibrary.instance.x25519SharedSecret(skPtr, pkPtr, ssPtr)
          : _assetX25519SharedSecret(skPtr, pkPtr, ssPtr);
      _check(status, 'x25519SharedSecret');
      return _copyOut(ssPtr, x25519KeyBytes);
    });
  }

  static Uint8List xwingPublicKey(Uint8List seed) {
    _requireLength(seed, xwingSeedBytes, 'seed');
    return _withArena((arena) {
      final seedPtr = arena.copy(seed);
      final pkPtr = arena.alloc(xwingPublicKeyBytes);
      final status = _manualBundle
          ? _ManualLibrary.instance.xwingPublicKey(seedPtr, pkPtr)
          : _assetXWingPublicKey(seedPtr, pkPtr);
      _check(status, 'xwingPublicKey');
      return _copyOut(pkPtr, xwingPublicKeyBytes);
    });
  }

  static NativeXWingEncapsResult xwingEncapsulateDeterministic({
    required Uint8List publicKey,
    required Uint8List ephemeralSeed,
  }) {
    _requireLength(publicKey, xwingPublicKeyBytes, 'publicKey');
    _requireLength(ephemeralSeed, xwingEphemeralSeedBytes, 'ephemeralSeed');
    return _withArena((arena) {
      final pkPtr = arena.copy(publicKey);
      final seedPtr = arena.copy(ephemeralSeed);
      final ctPtr = arena.alloc(xwingCiphertextBytes);
      final ssPtr = arena.alloc(xwingSharedSecretBytes);
      final status = _manualBundle
          ? _ManualLibrary.instance.xwingEncaps(pkPtr, seedPtr, ctPtr, ssPtr)
          : _assetXWingEncapsDeterministic(pkPtr, seedPtr, ctPtr, ssPtr);
      _check(status, 'xwingEncapsulateDeterministic');
      return NativeXWingEncapsResult(
        ciphertext: _copyOut(ctPtr, xwingCiphertextBytes),
        sharedSecret: _copyOut(ssPtr, xwingSharedSecretBytes),
      );
    });
  }

  static Uint8List xwingDecapsulate({
    required Uint8List seed,
    required Uint8List ciphertext,
  }) {
    _requireLength(seed, xwingSeedBytes, 'seed');
    _requireLength(ciphertext, xwingCiphertextBytes, 'ciphertext');
    return _withArena((arena) {
      final seedPtr = arena.copy(seed);
      final ctPtr = arena.copy(ciphertext);
      final ssPtr = arena.alloc(xwingSharedSecretBytes);
      final status = _manualBundle
          ? _ManualLibrary.instance.xwingDecaps(seedPtr, ctPtr, ssPtr)
          : _assetXWingDecaps(seedPtr, ctPtr, ssPtr);
      _check(status, 'xwingDecapsulate');
      return _copyOut(ssPtr, xwingSharedSecretBytes);
    });
  }

  /// Portable POSIX `fstat(2)` across macOS, iOS, Linux, and Android.
  ///
  /// `type` is `1` for a regular file, `2` for a directory, and `0` otherwise.
  static ({
    int status,
    int type,
    int mode,
    int size,
    int uid,
    int nlink,
    int errno,
  })
  posixFstat(int fd) {
    final outType = malloc<Int32>();
    final outMode = malloc<Uint32>();
    final outSize = malloc<Int64>();
    final outUid = malloc<Uint32>();
    final outNlink = malloc<Uint64>();
    final outErrno = malloc<Int32>();
    try {
      final status = _manualBundle
          ? _ManualLibrary.instance.posixFstat(
              fd,
              outType,
              outMode,
              outSize,
              outUid,
              outNlink,
              outErrno,
            )
          : _assetPosixFstat(
              fd,
              outType,
              outMode,
              outSize,
              outUid,
              outNlink,
              outErrno,
            );
      return (
        status: status,
        type: outType.value,
        mode: outMode.value,
        size: outSize.value,
        uid: outUid.value,
        nlink: outNlink.value,
        errno: outErrno.value,
      );
    } finally {
      malloc
        ..free(outType)
        ..free(outMode)
        ..free(outSize)
        ..free(outUid)
        ..free(outNlink)
        ..free(outErrno);
    }
  }

  static void _requireLength(Uint8List bytes, int expected, String name) {
    if (bytes.length != expected) {
      throw ArgumentError.value(bytes.length, name, 'Expected $expected bytes');
    }
  }

  static void _requirePositiveUint32(int value, String name) {
    if (value <= 0 || value > 0xffffffff) {
      throw ArgumentError.value(value, name, 'Expected 1..0xffffffff');
    }
  }

  static void _check(int status, String operation) {
    if (status == _statusOk) return;
    if (status == _statusAuthFailed) {
      throw NativeCryptoAuthException(operation);
    }
    throw StateError('NativeCrypto.$operation failed with status $status');
  }

  static Uint8List _copyOut(Pointer<Uint8> ptr, int length) {
    if (length == 0) return Uint8List(0);
    return Uint8List.fromList(ptr.asTypedList(length));
  }

  static T _withArena<T>(T Function(_ZeroingArena arena) operation) {
    final arena = _ZeroingArena();
    try {
      return operation(arena);
    } finally {
      arena.dispose();
    }
  }
}

final class _ZeroingArena {
  final List<({Pointer<Uint8> ptr, int len})> _allocations = [];

  Pointer<Uint8> alloc(int length) {
    if (length == 0) return nullptr;
    final ptr = malloc<Uint8>(length);
    _allocations.add((ptr: ptr, len: length));
    return ptr;
  }

  Pointer<Uint8> copy(Uint8List bytes) {
    if (bytes.isEmpty) return nullptr;
    final ptr = alloc(bytes.length);
    ptr.asTypedList(bytes.length).setAll(0, bytes);
    return ptr;
  }

  void dispose() {
    for (final entry in _allocations) {
      try {
        if (_manualBundle) {
          _ManualLibrary.instance.wipe(entry.ptr, entry.len);
        } else {
          _assetWipe(entry.ptr, entry.len);
        }
      } on Object {
        // Fall back to Dart zeroing if native library loading itself failed.
        entry.ptr.asTypedList(entry.len).fillRange(0, entry.len, 0);
      } finally {
        malloc.free(entry.ptr);
      }
    }
    _allocations.clear();
  }
}
