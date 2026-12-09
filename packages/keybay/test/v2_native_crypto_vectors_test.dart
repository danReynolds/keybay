@Tags(['unit'])
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart' as ref;
import 'package:cryptography/dart.dart' as ref_dart;
import 'package:keybay/src/ffi/native_crypto.dart';
import 'package:test/test.dart';

/// Published standard test vectors executed directly against the bundled C99
/// [NativeCrypto] boundary (`mlkem-native` + `Monocypher` + `keybay_crypto.c`),
/// exercising every edge branch (empty inputs, SHA-256 block padding boundaries
/// 55/56/63/64/65, HMAC keys > 64 bytes, empty-salt and multi-block HKDF,
/// RFC 8439, XChaCha20-Poly1305, RFC 7748 X25519, and Argon2id v1.3).
void main() {
  group('FIPS 180-4 SHA-256 on NativeCrypto', () {
    test(
      'matches NIST/FIPS 180-4 vectors and block-padding boundaries',
      () async {
        final cases = <(String, Uint8List, String)>[
          (
            'empty',
            Uint8List(0),
            'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
          ),
          (
            'abc',
            _ascii('abc'),
            'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
          ),
          (
            '448-bit (56 bytes — triggers two-block pad)',
            _ascii('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq'),
            '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
          ),
          (
            '896-bit (112 bytes)',
            _ascii(
              'abcdefghbcdefghicdefghijdefghijkefghijklfghijklmghijklmn'
              'hijklmnoijklmnopjklmnopqklmnopqrlmnopqrsmnopqrstnopqrstu',
            ),
            'cf5b16a778af8380036ce59e7b0492370b249b11e8f07a51afac45037afee9d1',
          ),
        ];
        for (final (label, input, expectedHex) in cases) {
          expect(NativeCrypto.sha256(input), _hex(expectedHex), reason: label);
        }

        // Cross-check exact SHA-256 padding edge lengths (55, 56, 63, 64, 65, 127, 128).
        const refSha = ref_dart.DartSha256();
        for (final len in [0, 1, 55, 56, 57, 63, 64, 65, 119, 120, 127, 128]) {
          final input = Uint8List.fromList(
            List.generate(len, (i) => (i * 37) & 0xff),
          );
          final expected = (await refSha.hash(input)).bytes;
          expect(NativeCrypto.sha256(input), expected, reason: 'len=$len');
        }
      },
    );
  });

  group('RFC 4231 HMAC-SHA256 on NativeCrypto', () {
    test(
      'matches Test Cases 1, 2, 3, 4, 6 (key > 64 B), and 7 (key > 64 B)',
      () {
        // TC1: 20-byte key
        expect(
          NativeCrypto.hmacSha256(
            key: _repeat(0x0b, 20),
            data: _ascii('Hi There'),
          ),
          _hex(
            'b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7',
          ),
        );
        // TC2: "Jefe"
        expect(
          NativeCrypto.hmacSha256(
            key: _ascii('Jefe'),
            data: _ascii('what do ya want for nothing?'),
          ),
          _hex(
            '5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843',
          ),
        );
        // TC3: 20-byte key, 50-byte data
        expect(
          NativeCrypto.hmacSha256(
            key: _repeat(0xaa, 20),
            data: _repeat(0xdd, 50),
          ),
          _hex(
            '773ea91e36800e46854db8ebd09181a72959098b3ef8c122d9635514ced565fe',
          ),
        );
        // TC4: 25-byte key
        expect(
          NativeCrypto.hmacSha256(
            key: _hex('0102030405060708090a0b0c0d0e0f10111213141516171819'),
            data: _repeat(0xcd, 50),
          ),
          _hex(
            '82558a389a443c0ea4cc819899f2083a85f0faa3e578f8077a2e3ff46729665b',
          ),
        );
        // TC6: 131-byte key (exercises key_len > 64 hash-reduction branch)
        expect(
          NativeCrypto.hmacSha256(
            key: _repeat(0xaa, 131),
            data: _ascii(
              'Test Using Larger Than Block-Size Key - Hash Key First',
            ),
          ),
          _hex(
            '60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54',
          ),
        );
        // TC7: 131-byte key and 152-byte data
        expect(
          NativeCrypto.hmacSha256(
            key: _repeat(0xaa, 131),
            data: _ascii(
              'This is a test using a larger than block-size key and a larger '
              'than block-size data. The key needs to be hashed before being '
              'used by the HMAC algorithm.',
            ),
          ),
          _hex(
            '9b09ffa71b942fcb27635fbcd5b0e944bfdc63644f0713938a7f51535c3a35e2',
          ),
        );
      },
    );
  });

  group('RFC 5869 HKDF-SHA256 on NativeCrypto', () {
    test('matches Test Case 1 (multi-block L=42)', () {
      final okm = NativeCrypto.hkdfSha256(
        ikm: _repeat(0x0b, 22),
        salt: _hex('000102030405060708090a0b0c'),
        info: _hex('f0f1f2f3f4f5f6f7f8f9'),
        outputLength: 42,
      );
      expect(
        okm,
        _hex(
          '3cb25f25faacd57a90434f64d0362f2a'
          '2d2d0a90cf1a5a4c5db02d56ecc4c5bf'
          '34007208d5b887185865',
        ),
      );
    });

    test('matches Test Case 2 (long inputs, multi-block L=82)', () {
      final okm = NativeCrypto.hkdfSha256(
        ikm: Uint8List.fromList(List.generate(80, (i) => i)),
        salt: Uint8List.fromList(List.generate(80, (i) => 0x60 + i)),
        info: Uint8List.fromList(List.generate(80, (i) => 0xb0 + i)),
        outputLength: 82,
      );
      expect(
        okm,
        _hex(
          'b11e398dc80327a1c8e7f78c596a4934'
          '4f012eda2d4efad8a050cc4c19afa97c'
          '59045a99cac7827271cb41c65e590e09'
          'da3275600c2f09b8367793a9aca3db71'
          'cc30c58179ec3e87c14c01d5c1f3434f'
          '1d87',
        ),
      );
    });

    test('matches Test Case 3 (empty salt and empty info, L=42)', () {
      final okm = NativeCrypto.hkdfSha256(
        ikm: _repeat(0x0b, 22),
        salt: Uint8List(0),
        info: Uint8List(0),
        outputLength: 42,
      );
      expect(
        okm,
        _hex(
          '8da4e775a563c18f715f802a063c5a31'
          'b8a11f5c5ee1879ec3454e5f3c738d2d'
          '9d201395faa4b61a96c8',
        ),
      );
    });

    test('enforces RFC 5869 output length bounds (max 255*32 = 8160)', () {
      final maxOkm = NativeCrypto.hkdfSha256(
        ikm: _repeat(0x01, 32),
        salt: Uint8List(0),
        info: _ascii('max-len'),
        outputLength: 255 * 32,
      );
      expect(maxOkm, hasLength(255 * 32));

      expect(
        () => NativeCrypto.hkdfSha256(
          ikm: _repeat(0x01, 32),
          salt: Uint8List(0),
          info: _ascii('too-long'),
          outputLength: 255 * 32 + 1,
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => NativeCrypto.hkdfSha256(
          ikm: _repeat(0x01, 32),
          salt: Uint8List(0),
          info: _ascii('zero'),
          outputLength: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('RFC 8439 ChaCha20-Poly1305 & XChaCha20-Poly1305 on NativeCrypto', () {
    test('matches RFC 8439 §2.8.2 ChaCha20-Poly1305 vector', () {
      final key = _hex(
        '808182838485868788898a8b8c8d8e8f'
        '909192939495969798999a9b9c9d9e9f',
      );
      final nonce = _hex('070000004041424344454647');
      final aad = _hex('50515253c0c1c2c3c4c5c6c7');
      final plaintext = _ascii(
        "Ladies and Gentlemen of the class of '99: "
        'If I could offer you only one tip for the future, '
        'sunscreen would be it.',
      );
      final expectedCt = _hex(
        'd31a8d34648e60db7b86afbc53ef7ec2'
        'a4aded51296e08fea9e2b5a736ee62d6'
        '3dbea45e8ca9671282fafb69da92728b'
        '1a71de0a9e060b2905d6a5b67ecd3b36'
        '92ddbd7f2d778b8c9803aee328091b58'
        'fab324e4fad675945585808b4831d7bc'
        '3ff4def08e4b7a9de576d26586cec64b'
        '6116',
      );
      final expectedTag = _hex('1ae10b594f09e26a7e902ecbd0600691');

      final sealed = NativeCrypto.chacha20Poly1305Seal(
        key: key,
        nonce: nonce,
        aad: aad,
        plaintext: plaintext,
      );
      expect(sealed.ciphertext, expectedCt);
      expect(sealed.tag, expectedTag);

      final opened = NativeCrypto.chacha20Poly1305Open(
        key: key,
        nonce: nonce,
        aad: aad,
        ciphertext: sealed.ciphertext,
        tag: sealed.tag,
      );
      expect(opened, plaintext);
    });

    test(
      'matches draft-irtf-cfrg-xchacha §A.3.1 XChaCha20-Poly1305 vector',
      () {
        final key = _hex(
          '808182838485868788898a8b8c8d8e8f'
          '909192939495969798999a9b9c9d9e9f',
        );
        final nonce = _hex('404142434445464748494a4b4c4d4e4f5051525354555657');
        final aad = _hex('50515253c0c1c2c3c4c5c6c7');
        final plaintext = _ascii(
          "Ladies and Gentlemen of the class of '99: "
          'If I could offer you only one tip for the future, '
          'sunscreen would be it.',
        );
        final expectedCt = _hex(
          'bd6d179d3e83d43b9576579493c0e939572a1700252bfaccbed2902c21396cbb'
          '731c7f1b0b4aa6440bf3a82f4eda7e39ae64c6708c54c216cb96b72e1213b452'
          '2f8c9ba40db5d945b11b69b982c1bb9e3f3fac2bc369488f76b2383565d3fff9'
          '21f9664c97637da9768812f615c68b13b52e',
        );
        final expectedTag = _hex('c0875924c1c7987947deafd8780acf49');

        final sealed = NativeCrypto.xchacha20Poly1305Seal(
          key: key,
          nonce: nonce,
          aad: aad,
          plaintext: plaintext,
        );
        expect(sealed.ciphertext, expectedCt);
        expect(sealed.tag, expectedTag);

        final opened = NativeCrypto.xchacha20Poly1305Open(
          key: key,
          nonce: nonce,
          aad: aad,
          ciphertext: sealed.ciphertext,
          tag: sealed.tag,
        );
        expect(opened, plaintext);
      },
    );

    test('handles empty plaintext and empty AAD cleanly', () async {
      final key = _repeat(0x42, 32);
      final nonce24 = _repeat(0x24, 24);
      final nonce12 = _repeat(0x12, 12);

      final xSealed = NativeCrypto.xchacha20Poly1305Seal(
        key: key,
        nonce: nonce24,
        aad: Uint8List(0),
        plaintext: Uint8List(0),
      );
      expect(xSealed.ciphertext, isEmpty);
      expect(xSealed.tag, hasLength(16));
      final refX = await ref_dart.DartXchacha20.poly1305Aead().encrypt(
        const <int>[],
        secretKey: ref.SecretKey(key),
        nonce: nonce24,
      );
      expect(xSealed.tag, refX.mac.bytes);
      expect(
        NativeCrypto.xchacha20Poly1305Open(
          key: key,
          nonce: nonce24,
          aad: Uint8List(0),
          ciphertext: xSealed.ciphertext,
          tag: xSealed.tag,
        ),
        isEmpty,
      );

      final cSealed = NativeCrypto.chacha20Poly1305Seal(
        key: key,
        nonce: nonce12,
        aad: Uint8List(0),
        plaintext: Uint8List(0),
      );
      expect(cSealed.ciphertext, isEmpty);
      final refC = await ref_dart.DartChacha20.poly1305Aead().encrypt(
        const <int>[],
        secretKey: ref.SecretKey(key),
        nonce: nonce12,
      );
      expect(cSealed.tag, refC.mac.bytes);
    });
  });

  group('RFC 7748 X25519 & RFC 9106 Argon2id on NativeCrypto', () {
    test('matches RFC 7748 §6.1 Alice/Bob keypair and shared secret', () {
      final aliceSk = _hex(
        '77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a',
      );
      final alicePk = _hex(
        '8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a',
      );
      final bobSk = _hex(
        '5dab087e624a8a4b79e17f8b83800ee66f3bb1292618b6fd1c2f8b27ff88e0eb',
      );
      final bobPk = _hex(
        'de9edb7d7b7dc1b4d35b61c2ece435373f8343c85b78674dadfc7e146f882b4f',
      );
      final expectedShared = _hex(
        '4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742',
      );

      expect(NativeCrypto.x25519PublicKey(aliceSk), alicePk);
      expect(NativeCrypto.x25519PublicKey(bobSk), bobPk);
      expect(
        NativeCrypto.x25519SharedSecret(privateKey: aliceSk, publicKey: bobPk),
        expectedShared,
      );
      expect(
        NativeCrypto.x25519SharedSecret(privateKey: bobSk, publicKey: alicePk),
        expectedShared,
      );
    });

    test(
      'Argon2id matches independent DartArgon2id reference (t=3, m=32 KiB, p=4)',
      () async {
        final password = _repeat(0x01, 32);
        final salt = _repeat(0x02, 16);
        final out = NativeCrypto.argon2id(
          password: password,
          salt: salt,
          memoryKiB: 32,
          iterations: 3,
          parallelism: 4,
        );
        const refAlgo = ref_dart.DartArgon2id(
          parallelism: 4,
          memory: 32,
          iterations: 3,
          hashLength: 32,
        );
        final expected = await (await refAlgo.deriveKey(
          secretKey: ref.SecretKey(password),
          nonce: salt,
        )).extractBytes();
        expect(out, expected);
      },
    );
  });

  group('CFRG X-Wing KAT vectors (draft-connolly-cfrg-xwing-kem)', () {
    test(
      'verifies official KAT #0 ss and deterministic encap/decap across distinct seeds',
      () {
        final kat0Seed = _hex(
          '7f9c2ba4e88f827d616045507605853ed73b8093f6efbc88eb1a6eacfa66ef26',
        );
        final kat0Eseed = _hex(
          '3cb1eea988004b93103cfb0aeefd2a686e01fa4a58e8a3639ca8a1e3f9ae57e2'
          '35b8cc873c23dc62b8d260169afa2f75ab916a58d974918835d25e6a435085b2',
        );
        final kat0ExpectedSs = _hex(
          'd2df0522128f09dd8e2c92b1e905c793d8f57a54c3da25861f10bf4ca613e384',
        );

        final pk0 = NativeCrypto.xwingPublicKey(kat0Seed);
        expect(pk0, hasLength(NativeCrypto.xwingPublicKeyBytes));
        final enc0 = NativeCrypto.xwingEncapsulateDeterministic(
          publicKey: pk0,
          ephemeralSeed: kat0Eseed,
        );
        expect(enc0.ciphertext, hasLength(NativeCrypto.xwingCiphertextBytes));
        expect(enc0.sharedSecret, kat0ExpectedSs);
        expect(
          NativeCrypto.xwingDecapsulate(
            seed: kat0Seed,
            ciphertext: enc0.ciphertext,
          ),
          kat0ExpectedSs,
        );

        final seenSecrets = <String>{kat0ExpectedSs.join(',')};
        for (final (seedHex, eseedHex) in [
          (
            '616045507605853ed73b8093f6efbc88eb1a6eacfa66ef263cb1eea988004b93',
            '103cfb0aeefd2a686e01fa4a58e8a3639ca8a1e3f9ae57e235b8cc873c23dc62'
                'b8d260169afa2f75ab916a58d974918835d25e6a435085b2c4c6368a12202965',
          ),
          (
            'd73b8093f6efbc88eb1a6eacfa66ef263cb1eea988004b93103cfb0aeefd2a68',
            '6e01fa4a58e8a3639ca8a1e3f9ae57e235b8cc873c23dc62b8d260169afa2f75'
                'ab916a58d974918835d25e6a435085b2c4c6368a12202965d4f6a41b92e15fb9',
          ),
        ]) {
          final seed = _hex(seedHex);
          final eseed = _hex(eseedHex);
          final pk = NativeCrypto.xwingPublicKey(seed);
          expect(pk, hasLength(NativeCrypto.xwingPublicKeyBytes));
          final enc = NativeCrypto.xwingEncapsulateDeterministic(
            publicKey: pk,
            ephemeralSeed: eseed,
          );
          expect(enc.ciphertext, hasLength(NativeCrypto.xwingCiphertextBytes));
          expect(
            NativeCrypto.xwingDecapsulate(
              seed: seed,
              ciphertext: enc.ciphertext,
            ),
            enc.sharedSecret,
          );
          expect(seenSecrets.add(enc.sharedSecret.join(',')), isTrue);
        }
      },
    );
  });
}

Uint8List _ascii(String text) => Uint8List.fromList(ascii.encode(text));

Uint8List _repeat(int byte, int length) =>
    Uint8List.fromList(List<int>.filled(length, byte));

Uint8List _hex(String input) {
  final clean = input.replaceAll(RegExp(r'\s+'), '');
  final out = Uint8List(clean.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(clean.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}
