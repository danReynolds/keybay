# RFC 0004: Native Constant-Time Cryptography and Hybrid Post-Quantum Methods (Suite 3 / Policy 4)

- Status: Implemented
- Extends: `doc/rfcs/0001-per-application-stores.md`, `doc/rfcs/0003-passkey-methods.md`

## 1. Motivation

Keybay V2 Suite 1 and Suite 2 already provide 256-bit symmetric cryptography
(`XChaCha20-Poly1305`, `ChaCha20-Poly1305`, `HKDF-SHA256`, `HMAC-SHA256`,
`SHA-256`, `Argon2id`) for record frames, manifests, and platform packages.
Two architectural gaps remained:

1. **Harvest-now, decrypt-later exposure on Suite 2 / Policy 3 methods.**
   Policy 3 wraps the 256-bit `Kstore` to each enrolled unlock method using
   classical RFC 9180 HPKE over `DHKEM(X25519, HKDF-SHA256)`. An attacker who
   captures a vault file plus its platform root today could recover `Kstore`
   from a method's 32-byte X25519 public key and 32-byte `enc` share once a
   cryptographically relevant quantum computer (CRQC) exists, bypassing the
   passphrase or passkey layer.
2. **Pure-Dart cryptographic execution.**
   Running X25519, ChaCha20-Poly1305, HKDF, and Argon2id in pure Dart inherits
   VM JIT/GC timing variability, immutable `SecretKeyData` copies, and slow
   pure-Dart 64 MiB Argon2id execution.

## 2. Native Cryptographic Boundary (`keybay_crypto`)

All vault cryptography now executes inside a zero-dependency C99 library
(`packages/keybay/native/crypto`) compiled and bundled automatically by Dart's
native build hook (`packages/keybay/hook/build.dart`) using the host/target C
compiler already required by Dart/Flutter (Xcode Clang, Android NDK Clang, or
Linux `cc`, with zero external network downloads or extra toolchains):

- **ML-KEM-768 + FIPS 202 (SHA3-256 / SHAKE256):** `pq-code-package/mlkem-native`
  `v2.1.0` (Linux Foundation PQCA, CBMC-verified portable C90, constant-time
  value barriers and explicit zeroization)
- **XChaCha20-Poly1305, ChaCha20-Poly1305, X25519, Argon2id v1.3, `crypto_wipe`:**
  `LoupVaillant/Monocypher` `4.0.3` (audited single-file C99)
- **SHA-256, HMAC-SHA256, HKDF-SHA256, and X-Wing combiner:** constant-time C99
  in `keybay_crypto.c`, enforcing pointer-overlap rejection, FIPS 203 public-key
  modulus checks, explicit non-contributory X25519 rejection, and `crypto_wipe`
  over all stack and 64 MiB Argon2 heap buffers before release.

Exact upstream release tags and tarball SHA-256 digests are recorded in
`packages/keybay/native/crypto/UPSTREAM.json`. Every FFI wrapper in
`packages/keybay/lib/src/ffi/native_crypto.dart` tracks native scratch buffers
in a `_ZeroingArena` and zeroes every allocation in `finally` before freeing.

## 3. Suite 3 / Policy 4 Wire Format

### 3.1 Bootstrap & Suite Binding

- `v2PqMethodsSuite = 3` (`0x0003` in `V2BootstrapCore.suite`).
- `v2PqMethodsPolicy = 4` (`0x04` in `V2MethodsPackage.policy`).
- Suite-to-policy binding is enforced strictly on open:
  - `Policy 3` (`V2MethodsPackage`) requires `Suite 2`.
  - `Policy 4` (`V2MethodsPackage`) requires `Suite 3`.
  - Any mismatch fails closed with `KeybayErrorCode.storeAuthenticationFailed`.

### 3.2 Per-Method KEM Tag and X-Wing HPKE Base Mode

Policy 4 adds a 1-byte `kem` identifier immediately after `kind` in each
`V2AuthMethodEnvelope`:

| `kem` byte | Algorithm | `publicKey` length | `keyEnvelope` length | Allowed origin |
| --- | --- | --- | --- | --- |
| `1` | Classical `DHKEM(X25519, HKDF-SHA256)` (`0x0020`) | 32 bytes | 80 bytes | Carried-over Policy 3 survivor only |
| `2` | Hybrid PQ `X-Wing` (`ML-KEM-768 + X25519`, `0x647a`) | 1,216 bytes | 1,168 bytes | All new enrollments and upgrades |

All unknown `kem` tags fail canonical decoding.

For `kem = 2` (X-Wing):
- **Seed derivation:** 32-byte X-Wing decapsulation seed derived via HKDF-SHA256
  from credential material `M` and method `salt` under the distinct domain label
  `keybay:v2:methods4:key:xwing-seed`.
- **HPKE Base Mode (`mode = 0`):**
  - `KEM_ID = 0x647a` (X-Wing), `KDF_ID = 0x0001` (HKDF-SHA256), `AEAD_ID = 0x0003` (ChaCha20-Poly1305).
  - `hpke_suite_id = "HPKE" || 0x647a || 0x0001 || 0x0003`.
  - `info = "keybay:v2:methods4:hpke:store-key" || 0x00 || context`, `aad = context`.
  - Encapsulation consumes 64 fresh CSPRNG bytes (`v2MaximumEntropyRequestBytes = 64`),
    rejects malformed ML-KEM public keys and non-contributory X25519 keys, and
    outputs `enc[1120] || ciphertext[32] || tag[16]` (1,168 bytes).
  - Decapsulation uses `DecapsulationKeyRejectNonContrib` so non-contributory
    X25519 ciphertexts are rejected explicitly.
- **Confirmation MAC:** `deriveMethodConfirmation` length-prefixes the 1,216-byte
  X-Wing public key inside the confirmation transcript, preserving the
  platform-root forgery defense from RFC 0003.

### 3.3 Package Headroom

With 8 maximum-size X-Wing methods (each carrying a 256-byte label and a
12 KiB passkey record), the maximum Policy 4 package plaintext is
`120,125` bytes (`v2PqMethodsPackageMaxBytes`). With 40 bytes of
XChaCha20-Poly1305 framing (`120,165` bytes), it fits inside the existing
`128 KiB` (`131,072` bytes) `V2StoreLimits.sealedPackageBytes` ceiling without
expanding the maximum store size.

## 4. Compatibility and Upgrade Path

- **All new enrollments** (`auth.add`, `auth.replacePassphrase`) use `kem = 2`
  (X-Wing) and write `Suite 3 / Policy 4`.
- **Existing Suite 2 / Policy 3 vaults** remain readable without breaking
  existing unlocks and without mutating the store during read-only `open()`.
  Their methods report `AuthMethod.isPostQuantum == false`.
- **Automatic upgrade on auth change:** Adding a method, replacing a
  passphrase, or removing a method transitions the store to `Suite 3 / Policy 4`.
  Newly enrolled methods use X-Wing (`kem = 2`); unprompted surviving Policy 3
  methods are preserved with `kem = 1` until explicitly upgraded or replaced.
- **In-place upgrade (`KeybayAuthManager.upgrade`):** Verifies an existing
  classical X25519 passphrase or passkey (re-using the existing passkey via
  `unlock` without creating a duplicate credential on the authenticator),
  upgrades its envelope in place to X-Wing (`kem = 2`), rotates `Kstore` and
  all record frames atomically, and updates `isPostQuantum` to `true`. Calling
  `upgrade()` on an already-PQ method in a Suite 3 / Policy 4 store returns the
  method immediately as a no-op without prompting or re-verifying the
  credential.

## 5. Atomic Passphrase Replacement

`KeybayAuthManager.replacePassphrase(PassphraseCredential, {String? label})`
replaces the configured passphrase in a single atomic transaction (rotating
`Kstore`, re-encrypting all records, and rotating `vaultSecret` when replacing
the sole method) so the vault never drops to platform-only protection mid-change.
