@Tags(['unit'])
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:keybay/keybay.dart';
import 'package:keybay/src/ffi/native_crypto.dart';
import 'package:keybay/src/v2/format/method_crypto.dart';
import 'package:keybay/src/v2/format/store_crypto.dart';
import 'package:keybay/src/v2/format/store_format.dart';
import 'package:keybay/src/v2/platform_protector.dart';
import 'package:test/test.dart';

import 'support/v2_passkey_backend.dart';
import 'support/v2_test_keybay.dart';

void main() {
  group('Native X-Wing KEM and HPKE Base Mode (KEM 0x647a)', () {
    test('matches official CFRG X-Wing KAT vector #0 across Dart FFI', () {
      final seed = _hex(
        '7f9c2ba4e88f827d616045507605853ed73b8093f6efbc88eb1a6eacfa66ef26',
      );
      final eseed = _hex(
        '3cb1eea988004b93103cfb0aeefd2a686e01fa4a58e8a3639ca8a1e3f9ae57e2'
        '35b8cc873c23dc62b8d260169afa2f75ab916a58d974918835d25e6a435085b2',
      );
      final expectedSharedSecret = _hex(
        'd2df0522128f09dd8e2c92b1e905c793d8f57a54c3da25861f10bf4ca613e384',
      );

      final pk = NativeCrypto.xwingPublicKey(seed);
      expect(pk, hasLength(methodXWingPublicKeyBytes));

      final encap = NativeCrypto.xwingEncapsulateDeterministic(
        publicKey: pk,
        ephemeralSeed: eseed,
      );
      expect(encap.ciphertext, hasLength(methodXWingEncBytes));
      expect(encap.sharedSecret, expectedSharedSecret);

      final decap = NativeCrypto.xwingDecapsulate(
        seed: seed,
        ciphertext: encap.ciphertext,
      );
      expect(decap, expectedSharedSecret);
    });

    test(
      'sealMethodStoreKeyXWing authenticates ciphertext, tag, and context',
      () async {
        final material = _seq(0x11, 32);
        final salt = _seq(0x22, 16);
        final stableContext = Uint8List.fromList(utf8.encode('stable-method'));
        final envelopeContext = Uint8List.fromList(utf8.encode('epoch-1-ctx'));
        final storeKey = _seq(0x33, 32);
        final ephemeralSeed = _seq(0x44, methodXWingEphemeralSeedBytes);

        final x25519Key = await deriveMethodPrivateKey(
          material: material,
          salt: salt,
          context: stableContext,
        );
        final xwingSeed = await deriveMethodXWingSeed(
          material: material,
          salt: salt,
          context: stableContext,
        );
        // Domain separation between classical X25519 and X-Wing derivation.
        expect(xwingSeed, isNot(equals(x25519Key)));

        final pk = await methodXWingPublicKey(seed: xwingSeed);
        expect(pk, hasLength(methodXWingPublicKeyBytes));

        final envelope = await sealMethodStoreKeyXWing(
          publicKey: pk,
          storeKey: storeKey,
          context: envelopeContext,
          ephemeralSeed: ephemeralSeed,
        );
        expect(envelope, hasLength(methodXWingStoreKeyEnvelopeBytes));

        final opened = await openMethodStoreKeyXWing(
          seed: xwingSeed,
          sealedStoreKey: envelope,
          context: envelopeContext,
        );
        expect(opened, storeKey);

        // Tampering in ML-KEM ct, X25519 ct, encrypted store key, or Poly1305 tag
        // must fail authentication cleanly.
        for (final offset in <int>[
          0,
          543,
          1087,
          1088,
          1119,
          1120,
          1151,
          1152,
          1167,
        ]) {
          final tampered = Uint8List.fromList(envelope)..[offset] ^= 0x01;
          await expectLater(
            openMethodStoreKeyXWing(
              seed: xwingSeed,
              sealedStoreKey: tampered,
              context: envelopeContext,
            ),
            throwsA(
              isA<V2CryptoFailure>().having(
                (f) => f.code,
                'code',
                V2CryptoFailureCode.authenticationFailed,
              ),
            ),
          );
        }

        // Wrong context / AAD fails authentication.
        final wrongContext = Uint8List.fromList(envelopeContext)..[0] ^= 0x01;
        await expectLater(
          openMethodStoreKeyXWing(
            seed: xwingSeed,
            sealedStoreKey: envelope,
            context: wrongContext,
          ),
          throwsA(
            isA<V2CryptoFailure>().having(
              (f) => f.code,
              'code',
              V2CryptoFailureCode.authenticationFailed,
            ),
          ),
        );

        // Non-contributory X25519 ciphertext (all-zero) fails explicitly.
        final nonContribCt = Uint8List.fromList(envelope)
          ..fillRange(1088, 1120, 0);
        await expectLater(
          openMethodStoreKeyXWing(
            seed: xwingSeed,
            sealedStoreKey: nonContribCt,
            context: envelopeContext,
          ),
          throwsA(
            isA<V2CryptoFailure>().having(
              (f) => f.code,
              'code',
              V2CryptoFailureCode.authenticationFailed,
            ),
          ),
        );

        // Non-contributory X25519 public key component is rejected on seal.
        final nonContribPk = Uint8List.fromList(pk)..fillRange(1184, 1216, 0);
        await expectLater(
          sealMethodStoreKeyXWing(
            publicKey: nonContribPk,
            storeKey: storeKey,
            context: envelopeContext,
            ephemeralSeed: ephemeralSeed,
          ),
          throwsA(
            isA<V2CryptoFailure>().having(
              (f) => f.code,
              'code',
              V2CryptoFailureCode.authenticationFailed,
            ),
          ),
        );

        // Malformed ML-KEM-768 public key (coefficients >= q=3329) is rejected.
        final malformedMlKemPk = Uint8List.fromList(pk)..fillRange(0, 32, 0xff);
        await expectLater(
          sealMethodStoreKeyXWing(
            publicKey: malformedMlKemPk,
            storeKey: storeKey,
            context: envelopeContext,
            ephemeralSeed: ephemeralSeed,
          ),
          throwsA(
            isA<V2CryptoFailure>().having(
              (f) => f.code,
              'code',
              V2CryptoFailureCode.authenticationFailed,
            ),
          ),
        );

        // Empty plaintext + empty AAD round-trip across Dart FFI.
        final emptySeal = NativeCrypto.xchacha20Poly1305Seal(
          key: _seq(0x01, 32),
          nonce: _seq(0x02, 24),
          aad: Uint8List(0),
          plaintext: Uint8List(0),
        );
        expect(emptySeal.ciphertext, isEmpty);
        expect(emptySeal.tag, hasLength(16));
        final emptyOpen = NativeCrypto.xchacha20Poly1305Open(
          key: _seq(0x01, 32),
          nonce: _seq(0x02, 24),
          aad: Uint8List(0),
          ciphertext: emptySeal.ciphertext,
          tag: emptySeal.tag,
        );
        expect(emptyOpen, isEmpty);
      },
    );
  });

  group('Suite 3 / Policy 4 wire format', () {
    test('encodes max 8 X-Wing methods inside the 128 KiB package budget', () {
      final maxRecord = Uint8List.fromList(
        List<int>.filled(v2MaxPasskeyRecordBytes, 0x61),
      );
      final maxLabel = 'L' * v2MaxMethodLabelBytes;
      final methods = <V2AuthMethodEnvelope>[
        for (var i = 0; i < v2MaxMethods; i++)
          V2AuthMethodEnvelope(
            methodId: _seq(i * 16, 16),
            kind: V2AuthMethodKind.hardwarePasskey,
            kem: V2MethodKem.xwing,
            label: maxLabel,
            salt: _seq(0x50 + i, 16),
            profileId: 0,
            publicKey: _seq(0x10 + i, v2MethodXWingPublicKeyBytes),
            keyEnvelope: _seq(0x20 + i, v2MethodXWingEnvelopeBytes),
            confirmation: _seq(0x30 + i, v2MethodConfirmationBytes),
            passkeyRecord: maxRecord,
          ),
      ];
      final pkg = V2MethodsPackage(
        storeId: _seq(0x01, 16),
        epoch: 1,
        policy: v2PqMethodsPolicy,
        sealedVaultSecret: _seq(0x09, v2SealedVaultSecretBytes),
        methods: methods,
      );
      addTearDown(pkg.clear);

      final encoded = encodeKeyPackage(pkg);
      expect(encoded, hasLength(v2PqMethodsPackageMaxBytes));
      expect(
        encoded.length + V2StoreLimits.sealedFrameOverhead,
        lessThanOrEqualTo(V2StoreLimits.sealedPackageBytes),
      );

      final decoded = decodeKeyPackage(encoded) as V2MethodsPackage;
      addTearDown(decoded.clear);
      expect(decoded.policy, v2PqMethodsPolicy);
      expect(decoded.methods, hasLength(v2MaxMethods));
      for (final method in decoded.methods) {
        expect(method.kem, V2MethodKem.xwing);
        expect(method.publicKey, hasLength(v2MethodXWingPublicKeyBytes));
        expect(method.keyEnvelope, hasLength(v2MethodXWingEnvelopeBytes));
      }
    });

    test(
      'supports mixed X25519 survivor + X-Wing methods and rejects bad KEM tags',
      () {
        final classical = V2AuthMethodEnvelope(
          methodId: _seq(0x01, 16),
          kind: V2AuthMethodKind.passphrase,
          kem: V2MethodKem.x25519,
          label: 'Legacy passphrase',
          salt: _seq(0x11, 16),
          profileId: v2FirstPassphraseProfile,
          publicKey: _seq(0x21, v2MethodX25519PublicKeyBytes),
          keyEnvelope: _seq(0x31, v2MethodX25519EnvelopeBytes),
          confirmation: _seq(0x41, v2MethodConfirmationBytes),
        );
        final pq = V2AuthMethodEnvelope(
          methodId: _seq(0x02, 16),
          kind: V2AuthMethodKind.passphrase,
          kem: V2MethodKem.xwing,
          label: 'PQ passphrase',
          salt: _seq(0x12, 16),
          profileId: v2FirstPassphraseProfile,
          publicKey: _seq(0x22, v2MethodXWingPublicKeyBytes),
          keyEnvelope: _seq(0x32, v2MethodXWingEnvelopeBytes),
          confirmation: _seq(0x42, v2MethodConfirmationBytes),
        );
        // Policy 3 must reject X-Wing methods.
        expect(
          () => V2MethodsPackage(
            storeId: _seq(0x01, 16),
            epoch: 1,
            policy: v2MethodsPolicy,
            sealedVaultSecret: _seq(0x09, v2SealedVaultSecretBytes),
            methods: [pq],
          ),
          throwsA(
            isA<V2FormatFailure>().having(
              (f) => f.code,
              'code',
              V2FormatFailureCode.invalidEncoding,
            ),
          ),
        );

        final pqPasskey = V2AuthMethodEnvelope(
          methodId: _seq(0x02, 16),
          kind: V2AuthMethodKind.hardwarePasskey,
          kem: V2MethodKem.xwing,
          label: 'PQ passkey',
          salt: _seq(0x12, 16),
          profileId: 0,
          publicKey: _seq(0x22, v2MethodXWingPublicKeyBytes),
          keyEnvelope: _seq(0x32, v2MethodXWingEnvelopeBytes),
          confirmation: _seq(0x42, v2MethodConfirmationBytes),
          passkeyRecord: utf8.encode('{"id":"cred-1"}'),
        );

        final mixed = V2MethodsPackage(
          storeId: _seq(0x01, 16),
          epoch: 2,
          policy: v2PqMethodsPolicy,
          sealedVaultSecret: _seq(0x09, v2SealedVaultSecretBytes),
          methods: [classical, pqPasskey],
        );
        addTearDown(mixed.clear);
        final encoded = encodeKeyPackage(mixed);
        final decoded = decodeKeyPackage(encoded) as V2MethodsPackage;
        addTearDown(decoded.clear);
        expect(decoded.policy, v2PqMethodsPolicy);
        expect(decoded.methods[0].kem, V2MethodKem.x25519);
        expect(decoded.methods[1].kem, V2MethodKem.xwing);

        // Corrupt the first method's KEM wire tag (offset = 101 + 16 + 1 = 118).
        for (final badKem in <int>[0, 3, 0xff]) {
          final mutated = Uint8List.fromList(encoded)..[118] = badKem;
          expect(
            () => decodeKeyPackage(mutated),
            throwsA(
              isA<V2FormatFailure>().having(
                (f) => f.code,
                'code',
                V2FormatFailureCode.invalidEncoding,
              ),
            ),
          );
        }
      },
    );
  });

  group('Engine Suite 3 / Policy 4 & Policy 3 compatibility', () {
    test(
      'new passphrase and passkey enrollments write Suite 3 / Policy 4 X-Wing',
      () async {
        final provider = TestPasskeyProvider();
        final env = V2TestKeybay(
          applicationId: 'dev.keybay.pq-new-vault',
          keypassClient: provider.client,
        );
        addTearDown(() async {
          await env.dispose();
          provider.clear();
        });

        final session = await env.open();
        await session.set('secret', 'quantum-safe-value');
        final phraseMethod = await session.auth.add(
          _phrase('correct-horse-battery-staple'),
          label: 'Primary passphrase',
        );
        expect(phraseMethod.isPostQuantum, isTrue);

        final passkeyMethod = await session.auth.add(
          const PasskeyCredential.system(rpId: 'vault.example.com'),
          label: 'System passkey',
        );
        expect(passkeyMethod.isPostQuantum, isTrue);
        await session.close();

        final inspected = await _inspectLive(env);
        expect(inspected.suite, v2PqMethodsSuite);
        expect(inspected.policy, v2PqMethodsPolicy);
        expect(inspected.kems, [V2MethodKem.xwing, V2MethodKem.xwing]);

        // Unlocking via either method succeeds and preserves isPostQuantum.
        final byPhrase = await env.open(
          credential: _phrase('correct-horse-battery-staple'),
        );
        expect(await byPhrase.get('secret'), 'quantum-safe-value');
        expect(
          (await byPhrase.auth.list()).every((m) => m.isPostQuantum),
          isTrue,
        );
        await byPhrase.close();

        final byPasskey = await env.open(
          credential: const PasskeyCredential.system(rpId: 'vault.example.com'),
        );
        expect(await byPasskey.get('secret'), 'quantum-safe-value');
        await byPasskey.close();
      },
    );

    test(
      'opens legacy Suite 2 / Policy 3 passphrase vault and upgrades via upgrade() and replacePassphrase()',
      () async {
        final env = V2TestKeybay(applicationId: 'dev.keybay.pq-legacy-phrase');
        addTearDown(env.dispose);

        await _seedLegacyPolicy3PassphraseVault(
          env,
          passphrase: 'legacy-passphrase-123',
          label: 'Old Vault Phrase',
          records: {'api/token': 'secret-v3'},
        );

        final before = await _inspectLive(env);
        expect(before.suite, v2MethodsSuite);
        expect(before.policy, v2MethodsPolicy);
        expect(before.kems, [V2MethodKem.x25519]);

        // Opens seamlessly without mutating the store on read-only open.
        final genBeforeOpen = env.files.liveGeneration;
        final session = await env.open(
          credential: _phrase('legacy-passphrase-123'),
        );
        expect(env.files.liveGeneration, genBeforeOpen);
        expect(await session.get('api/token'), 'secret-v3');
        final listedBefore = await session.auth.list();
        expect(listedBefore, hasLength(1));
        expect(listedBefore.single.isPostQuantum, isFalse);
        expect(listedBefore.single.label, 'Old Vault Phrase');

        // Wrong passphrase must fail upgrade cleanly without mutating the vault.
        await expectLater(
          session.auth.upgrade(_phrase('wrong-passphrase')),
          throwsA(
            isA<KeybayException>().having(
              (e) => e.code,
              'code',
              KeybayErrorCode.unlockFailed,
            ),
          ),
        );
        expect(env.files.liveGeneration, genBeforeOpen);

        // Correct passphrase upgrades in place to Suite 3 / Policy 4 X-Wing.
        final upgraded = await session.auth.upgrade(
          _phrase('legacy-passphrase-123'),
        );
        expect(upgraded.id, listedBefore.single.id);
        expect(upgraded.label, 'Old Vault Phrase');
        expect(upgraded.isPostQuantum, isTrue);

        final after = await _inspectLive(env);
        expect(after.suite, v2PqMethodsSuite);
        expect(after.policy, v2PqMethodsPolicy);
        expect(after.kems, [V2MethodKem.xwing]);
        expect(await session.get('api/token'), 'secret-v3');

        // Calling upgrade() again is a verified idempotent no-op.
        final genAfterUpgrade = env.files.liveGeneration;
        final noop = await session.auth.upgrade(
          _phrase('legacy-passphrase-123'),
        );
        expect(noop.id, upgraded.id);
        expect(noop.isPostQuantum, isTrue);
        expect(env.files.liveGeneration, genAfterUpgrade);
        await session.close();

        // Re-opening with the upgraded X-Wing passphrase succeeds.
        final reopened = await env.open(
          credential: _phrase('legacy-passphrase-123'),
        );
        expect(await reopened.get('api/token'), 'secret-v3');
        expect((await reopened.auth.list()).single.isPostQuantum, isTrue);
        await reopened.close();
      },
    );

    test(
      'adds PQ passkey to legacy Policy 3 vault preserving unprompted survivor, then upgrades survivor in place',
      () async {
        final provider = TestPasskeyProvider();
        final env = V2TestKeybay(
          applicationId: 'dev.keybay.pq-mixed-upgrade',
          keypassClient: provider.client,
        );
        addTearDown(() async {
          await env.dispose();
          provider.clear();
        });

        await _seedLegacyPolicy3PassphraseVault(
          env,
          passphrase: 'legacy-phrase',
          label: 'Legacy Phrase',
          records: {'k': 'v'},
        );

        final session = await env.open(credential: _phrase('legacy-phrase'));
        final passkey = await session.auth.add(
          const PasskeyCredential.system(rpId: 'vault.example.com'),
          label: 'New PQ Passkey',
        );
        expect(passkey.isPostQuantum, isTrue);

        // Store is now Suite 3 / Policy 4 with 1 X25519 survivor + 1 X-Wing passkey.
        final mixed = await _inspectLive(env);
        expect(mixed.suite, v2PqMethodsSuite);
        expect(mixed.policy, v2PqMethodsPolicy);
        expect(
          mixed.kems,
          unorderedEquals([V2MethodKem.x25519, V2MethodKem.xwing]),
        );

        // Both methods unlock cleanly!
        await session.close();
        final viaPasskey = await env.open(
          credential: const PasskeyCredential.system(rpId: 'vault.example.com'),
        );
        expect(await viaPasskey.get('k'), 'v');
        final passkeyCeremonies = provider.operationCount;

        // Upgrading the legacy passphrase does NOT prompt the surviving passkey.
        final upgradedPhrase = await viaPasskey.auth.upgrade(
          _phrase('legacy-phrase'),
        );
        expect(upgradedPhrase.isPostQuantum, isTrue);
        expect(provider.operationCount, passkeyCeremonies);

        final allPq = await _inspectLive(env);
        expect(allPq.suite, v2PqMethodsSuite);
        expect(allPq.policy, v2PqMethodsPolicy);
        expect(allPq.kems, [V2MethodKem.xwing, V2MethodKem.xwing]);
        await viaPasskey.close();

        // Both X-Wing methods unlock the final vault.
        final finalPhrase = await env.open(
          credential: _phrase('legacy-phrase'),
        );
        expect(await finalPhrase.get('k'), 'v');
        await finalPhrase.close();
        final finalPasskey = await env.open(
          credential: const PasskeyCredential.system(rpId: 'vault.example.com'),
        );
        expect(await finalPasskey.get('k'), 'v');
        await finalPasskey.close();
      },
    );

    test(
      'rejects suite/policy mismatches (Suite 3 + Policy 3, Suite 2 + Policy 4, Suite 3 + Policy 0)',
      () async {
        // Case 1: Suite 3 carrying Policy 3.
        final env1 = V2TestKeybay(applicationId: 'dev.keybay.pq-mismatch-3-3');
        addTearDown(env1.dispose);
        await _seedLegacyPolicy3PassphraseVault(
          env1,
          passphrase: 'mismatch-phrase',
          label: 'Phrase',
          records: {'k': 'v'},
        );
        await _rewriteSuite(env1, v2PqMethodsSuite);
        await expectLater(
          env1.open(credential: _phrase('mismatch-phrase')),
          throwsA(
            isA<KeybayException>().having(
              (e) => e.code,
              'code',
              KeybayErrorCode.storeAuthenticationFailed,
            ),
          ),
        );

        // Case 2: Suite 2 carrying Policy 4.
        final env2 = V2TestKeybay(applicationId: 'dev.keybay.pq-mismatch-2-4');
        addTearDown(env2.dispose);
        final s2 = await env2.open();
        await s2.auth.add(_phrase('pq-phrase'));
        await s2.close();
        await _rewriteSuite(env2, v2MethodsSuite);
        await expectLater(
          env2.open(credential: _phrase('pq-phrase')),
          throwsA(
            isA<KeybayException>().having(
              (e) => e.code,
              'code',
              KeybayErrorCode.storeAuthenticationFailed,
            ),
          ),
        );

        // Case 3: Suite 3 carrying Policy 0 (platform-only).
        final env3 = V2TestKeybay(applicationId: 'dev.keybay.pq-mismatch-3-0');
        addTearDown(env3.dispose);
        final s3 = await env3.open();
        await s3.close();
        await _rewriteSuite(env3, v2PqMethodsSuite);
        await expectLater(
          env3.open(),
          throwsA(
            isA<KeybayException>().having(
              (e) => e.code,
              'code',
              KeybayErrorCode.storeAuthenticationFailed,
            ),
          ),
        );
      },
    );

    test(
      'upgrade() rejects platform-only store with protectionMismatch',
      () async {
        final env = V2TestKeybay(applicationId: 'dev.keybay.pq-upgrade-plat');
        addTearDown(env.dispose);
        final session = await env.open();
        addTearDown(session.close);
        await expectLater(
          session.auth.upgrade(_phrase('not-configured')),
          throwsA(
            isA<KeybayException>().having(
              (e) => e.code,
              'code',
              KeybayErrorCode.protectionMismatch,
            ),
          ),
        );
      },
    );

    test(
      'upgrades legacy Policy 3 passkey vault in place without creating a second passkey',
      () async {
        final provider = TestPasskeyProvider();
        final env = V2TestKeybay(
          applicationId: 'dev.keybay.pq-legacy-passkey',
          keypassClient: provider.client,
        );
        addTearDown(() async {
          await env.dispose();
          provider.clear();
        });

        await _seedLegacyPolicy3PasskeyVault(
          env,
          provider: provider,
          rpId: 'vault.example.com',
          label: 'Legacy Passkey',
          records: {'passkey/secret': 'value-v3'},
        );

        final createdCountBefore = provider.registrations.length;
        expect(createdCountBefore, 1);

        final session = await env.open(
          credential: const PasskeyCredential.system(rpId: 'vault.example.com'),
        );
        final methodsBefore = await session.auth.list();
        expect(methodsBefore, hasLength(1));
        expect(methodsBefore.single.isPostQuantum, isFalse);

        final upgraded = await session.auth.upgrade(
          const PasskeyCredential.system(rpId: 'vault.example.com'),
        );
        expect(upgraded.id, methodsBefore.single.id);
        expect(upgraded.label, 'Legacy Passkey');
        expect(upgraded.isPostQuantum, isTrue);
        // Must reuse the existing passkey credential (zero duplicates created).
        expect(provider.registrations.length, createdCountBefore);

        final after = await _inspectLive(env);
        expect(after.suite, v2PqMethodsSuite);
        expect(after.policy, v2PqMethodsPolicy);
        expect(after.kems, [V2MethodKem.xwing]);
        expect(await session.get('passkey/secret'), 'value-v3');
        await session.close();

        final reopened = await env.open(
          credential: const PasskeyCredential.system(rpId: 'vault.example.com'),
        );
        expect(await reopened.get('passkey/secret'), 'value-v3');
        expect((await reopened.auth.list()).single.isPostQuantum, isTrue);
        await reopened.close();
      },
    );
  });
}

PassphraseCredential _phrase(String value) =>
    PassphraseCredential(phrase: Uint8List.fromList(utf8.encode(value)));

Uint8List _seq(int start, int length) =>
    Uint8List.fromList(List<int>.generate(length, (i) => (start + i) & 0xff));

Uint8List _hex(String input) {
  final clean = input.replaceAll(RegExp(r'\s+'), '');
  return Uint8List.fromList([
    for (var i = 0; i < clean.length; i += 2)
      int.parse(clean.substring(i, i + 2), radix: 16),
  ]);
}

Future<({int suite, int policy, List<V2MethodKem> kems})> _inspectLive(
  V2TestKeybay env,
) async {
  final pin = (await env.files.openPinnedLive())!;
  final bytes = await pin.readExact(offset: 0, length: pin.length);
  await pin.close();
  final fixed = Uint8List.sublistView(bytes, 0, v2BootstrapCoreFixedBytes);
  final bootstrapLen =
      decodeBootstrapCoreLength(fixed) + v2BootstrapLengthBytes;
  final bootstrap = decodeBootstrap(
    Uint8List.sublistView(bytes, 0, bootstrapLen),
  );
  final lease = (await env.protector.openExisting(
    ProviderState(bootstrap.core.providerState),
    interaction: PlatformInteraction.forbidden,
  ))!;
  Uint8List? plaintext;
  V2MethodsPackage? pkg;
  try {
    plaintext = await lease.openPackage(
      sealedPackage: Uint8List.sublistView(
        bytes,
        bootstrapLen,
        bootstrapLen + bootstrap.sealedPackageLength,
      ),
      aad: encodePlatformPackageAad(
        storageDomain: env.binding.domain.copyBytes(),
        bootstrapCore: bootstrap.core,
      ),
    );
    pkg = decodeKeyPackage(plaintext) as V2MethodsPackage;
    return (
      suite: bootstrap.core.suite,
      policy: pkg.policy,
      kems: [for (final m in pkg.methods) m.kem],
    );
  } finally {
    pkg?.clear();
    plaintext?.fillRange(0, plaintext.length, 0);
    await lease.close();
  }
}

/// Seeds a genuine classical Suite 2 / Policy 3 passphrase-protected vault so
/// tests can verify seamless read & upgrade behavior from legacy vaults.
Future<void> _seedLegacyPolicy3PassphraseVault(
  V2TestKeybay env, {
  required String passphrase,
  required String label,
  required Map<String, String> records,
}) async {
  final creation = await env.protector.createOnly(
    interaction: PlatformInteraction.allowed,
  );
  final lease = creation.lease;
  try {
    final storeId = _seq(0x01, V2StoreLimits.storeIdBytes);
    final storeKey = _seq(0x11, V2StoreLimits.storeKeyBytes);
    final methodId = _seq(0x21, V2StoreLimits.methodIdBytes);
    final salt = _seq(0x31, V2StoreLimits.argonSaltBytes);
    final vaultSecret = _seq(0x41, v2VaultSecretBytes);
    const epoch = 1;

    final material = await env.deriver.derive(
      passphrase: Uint8List.fromList(utf8.encode(passphrase)),
      profileId: v2FirstPassphraseProfile,
      salt: salt,
    );
    final stableCtx = _lengthPrefixed([
      ascii.encode('keybay:v2:methods:1'),
      storeId,
      methodId,
      [V2AuthMethodKind.passphrase.index + 1],
      salt,
      const <int>[],
    ]);
    final privateKey = await deriveMethodPrivateKey(
      material: material,
      salt: salt,
      context: stableCtx,
    );
    final publicKey = await methodPublicKey(privateKey: privateKey);
    final confirmation = await deriveMethodConfirmation(
      material: material,
      salt: salt,
      context: stableCtx,
      publicKey: publicKey,
      vaultSecret: vaultSecret,
    );
    final envelopeCtx = _lengthPrefixed([
      ascii.encode('keybay:v2:methods:1'),
      storeId,
      methodId,
      [V2AuthMethodKind.passphrase.index + 1],
      salt,
      const <int>[],
      (ByteData(8)..setUint64(0, epoch)).buffer.asUint8List(),
      publicKey,
    ]);
    final keyEnvelope = await sealMethodStoreKey(
      publicKey: publicKey,
      storeKey: storeKey,
      context: envelopeCtx,
      ephemeralSeed: _seq(0x51, 32),
    );
    final sealedVaultSecret = await sealVaultSecret(
      storeKey: storeKey,
      storeId: storeId,
      epoch: epoch,
      vaultSecret: vaultSecret,
      nonce: _seq(0x61, V2StoreLimits.nonceBytes),
    );
    final pkg = V2MethodsPackage(
      storeId: storeId,
      epoch: epoch,
      policy: v2MethodsPolicy,
      sealedVaultSecret: sealedVaultSecret,
      methods: [
        V2AuthMethodEnvelope(
          methodId: methodId,
          kind: V2AuthMethodKind.passphrase,
          kem: V2MethodKem.x25519,
          label: label,
          salt: salt,
          profileId: v2FirstPassphraseProfile,
          publicKey: publicKey,
          keyEnvelope: keyEnvelope,
          confirmation: confirmation,
        ),
      ],
    );
    final core = V2BootstrapCore(
      lease.providerState.copyBytes(),
      suite: v2MethodsSuite,
    );
    final domain = env.binding.domain.copyBytes();
    final sealedPackage = await lease.sealPackage(
      plaintext: encodeKeyPackage(pkg),
      aad: encodePlatformPackageAad(storageDomain: domain, bootstrapCore: core),
    );
    final bootstrap = V2Bootstrap(
      core: core,
      sealedPackageLength: sealedPackage.length,
    );
    final sortedKeys = records.keys.toList()..sort();
    final entries = <V2ManifestEntry>[];
    final frames = BytesBuilder(copy: false);
    var nonceSeed = 0x71;
    for (final key in sortedKeys) {
      final frame = await sealRecordFrame(
        storeKey: storeKey,
        storeId: storeId,
        epoch: epoch,
        key: key,
        value: Uint8List.fromList(utf8.encode(records[key]!)),
        nonce: _seq(nonceSeed++, V2StoreLimits.nonceBytes),
      );
      frames.add(frame);
      entries.add(
        V2ManifestEntry(
          key: key,
          frameLength: frame.length,
          frameDigest: digestFrame(frame),
        ),
      );
    }
    final manifest = V2Manifest(entries);
    final sealedManifest = await sealManifest(
      storeKey: storeKey,
      storeId: storeId,
      storageDomain: domain,
      bootstrap: bootstrap,
      sealedPackage: sealedPackage,
      manifest: manifest,
      nonce: _seq(0x91, V2StoreLimits.nonceBytes),
    );
    final full = BytesBuilder(copy: false)
      ..add(encodeBootstrap(bootstrap))
      ..add(sealedPackage)
      ..add(frames.takeBytes())
      ..add(sealedManifest)
      ..add(encodeManifestLength(sealedManifest.length));
    await _installLiveBytes(env, full.takeBytes());
    pkg.clear();
    manifest.clear();
  } finally {
    await lease.close();
  }
}

Future<void> _installLiveBytes(V2TestKeybay env, Uint8List bytes) =>
    env.files.withExclusiveTransaction((tx) async {
      final stage = await tx.createStaging(expectedLength: bytes.length);
      await stage.append(bytes);
      final pin = await stage.finish();
      await pin.close();
      await stage.replaceLive();
    });

Future<void> _rewriteSuite(V2TestKeybay env, int targetSuite) async {
  final pin = (await env.files.openPinnedLive())!;
  final live = await pin.readExact(offset: 0, length: pin.length);
  await pin.close();
  final fixed = Uint8List.sublistView(live, 0, v2BootstrapCoreFixedBytes);
  final bootstrapLen =
      decodeBootstrapCoreLength(fixed) + v2BootstrapLengthBytes;
  final bootstrap = decodeBootstrap(
    Uint8List.sublistView(live, 0, bootstrapLen),
  );
  final lease = (await env.protector.openExisting(
    ProviderState(bootstrap.core.providerState),
    interaction: PlatformInteraction.forbidden,
  ))!;
  try {
    final plaintext = await lease.openPackage(
      sealedPackage: Uint8List.sublistView(
        live,
        bootstrapLen,
        bootstrapLen + bootstrap.sealedPackageLength,
      ),
      aad: encodePlatformPackageAad(
        storageDomain: env.binding.domain.copyBytes(),
        bootstrapCore: bootstrap.core,
      ),
    );
    final wrongCore = V2BootstrapCore(
      bootstrap.core.providerState,
      suite: targetSuite,
    );
    final reSealed = await lease.sealPackage(
      plaintext: plaintext,
      aad: encodePlatformPackageAad(
        storageDomain: env.binding.domain.copyBytes(),
        bootstrapCore: wrongCore,
      ),
    );
    final wrongBootstrap = V2Bootstrap(
      core: wrongCore,
      sealedPackageLength: reSealed.length,
    );
    final mutated = Uint8List.fromList(<int>[
      ...encodeBootstrap(wrongBootstrap),
      ...reSealed,
      ...Uint8List.sublistView(
        live,
        bootstrapLen + bootstrap.sealedPackageLength,
      ),
    ]);
    env.files.replaceLiveBytes(mutated);
  } finally {
    await lease.close();
  }
}

Uint8List _lengthPrefixed(List<List<int>> fields) {
  final out = BytesBuilder(copy: false);
  for (final field in fields) {
    out
      ..add((ByteData(4)..setUint32(0, field.length)).buffer.asUint8List())
      ..add(field);
  }
  return out.takeBytes();
}

Future<void> _seedLegacyPolicy3PasskeyVault(
  V2TestKeybay env, {
  required TestPasskeyProvider provider,
  required String rpId,
  required String label,
  required Map<String, String> records,
}) async {
  final creation = await env.protector.createOnly(
    interaction: PlatformInteraction.allowed,
  );
  final lease = creation.lease;
  final result = await provider
      .client(PasskeyCredential.system(rpId: rpId))
      .create(label: label);
  try {
    final storeId = _seq(0x02, V2StoreLimits.storeIdBytes);
    final storeKey = _seq(0x12, V2StoreLimits.storeKeyBytes);
    final methodId = _seq(0x22, V2StoreLimits.methodIdBytes);
    final salt = _seq(0x32, V2StoreLimits.argonSaltBytes);
    final vaultSecret = _seq(0x42, v2VaultSecretBytes);
    const epoch = 1;

    final recordBytes = Uint8List.fromList(
      utf8.encode(jsonEncode(result.record.toJson())),
    );
    final material = Uint8List.fromList(result.secret);
    final stableCtx = _lengthPrefixed([
      ascii.encode('keybay:v2:methods:1'),
      storeId,
      methodId,
      [V2AuthMethodKind.systemPasskey.index + 1],
      salt,
      ascii.encode(result.record.id),
    ]);
    final privateKey = await deriveMethodPrivateKey(
      material: material,
      salt: salt,
      context: stableCtx,
    );
    final publicKey = await methodPublicKey(privateKey: privateKey);
    final confirmation = await deriveMethodConfirmation(
      material: material,
      salt: salt,
      context: stableCtx,
      publicKey: publicKey,
      vaultSecret: vaultSecret,
    );
    final envelopeCtx = _lengthPrefixed([
      ascii.encode('keybay:v2:methods:1'),
      storeId,
      methodId,
      [V2AuthMethodKind.systemPasskey.index + 1],
      salt,
      ascii.encode(result.record.id),
      (ByteData(8)..setUint64(0, epoch)).buffer.asUint8List(),
      publicKey,
    ]);
    final keyEnvelope = await sealMethodStoreKey(
      publicKey: publicKey,
      storeKey: storeKey,
      context: envelopeCtx,
      ephemeralSeed: _seq(0x52, 32),
    );
    final sealedVaultSecret = await sealVaultSecret(
      storeKey: storeKey,
      storeId: storeId,
      epoch: epoch,
      vaultSecret: vaultSecret,
      nonce: _seq(0x62, V2StoreLimits.nonceBytes),
    );
    final pkg = V2MethodsPackage(
      storeId: storeId,
      epoch: epoch,
      policy: v2MethodsPolicy,
      sealedVaultSecret: sealedVaultSecret,
      methods: [
        V2AuthMethodEnvelope(
          methodId: methodId,
          kind: V2AuthMethodKind.systemPasskey,
          kem: V2MethodKem.x25519,
          label: label,
          salt: salt,
          profileId: 0,
          publicKey: publicKey,
          keyEnvelope: keyEnvelope,
          confirmation: confirmation,
          passkeyRecord: recordBytes,
        ),
      ],
    );
    final core = V2BootstrapCore(
      lease.providerState.copyBytes(),
      suite: v2MethodsSuite,
    );
    final domain = env.binding.domain.copyBytes();
    final sealedPackage = await lease.sealPackage(
      plaintext: encodeKeyPackage(pkg),
      aad: encodePlatformPackageAad(storageDomain: domain, bootstrapCore: core),
    );
    final bootstrap = V2Bootstrap(
      core: core,
      sealedPackageLength: sealedPackage.length,
    );
    final sortedKeys = records.keys.toList()..sort();
    final entries = <V2ManifestEntry>[];
    final frames = BytesBuilder(copy: false);
    var nonceSeed = 0x72;
    for (final key in sortedKeys) {
      final frame = await sealRecordFrame(
        storeKey: storeKey,
        storeId: storeId,
        epoch: epoch,
        key: key,
        value: Uint8List.fromList(utf8.encode(records[key]!)),
        nonce: _seq(nonceSeed++, V2StoreLimits.nonceBytes),
      );
      frames.add(frame);
      entries.add(
        V2ManifestEntry(
          key: key,
          frameLength: frame.length,
          frameDigest: digestFrame(frame),
        ),
      );
    }
    final manifest = V2Manifest(entries);
    final sealedManifest = await sealManifest(
      storeKey: storeKey,
      storeId: storeId,
      storageDomain: domain,
      bootstrap: bootstrap,
      sealedPackage: sealedPackage,
      manifest: manifest,
      nonce: _seq(0x92, V2StoreLimits.nonceBytes),
    );
    final full = BytesBuilder(copy: false)
      ..add(encodeBootstrap(bootstrap))
      ..add(sealedPackage)
      ..add(frames.takeBytes())
      ..add(sealedManifest)
      ..add(encodeManifestLength(sealedManifest.length));
    await _installLiveBytes(env, full.takeBytes());
    pkg.clear();
    manifest.clear();
  } finally {
    result.dispose();
    await lease.close();
  }
}
