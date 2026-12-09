# Keybay security architecture

This document is the authoritative security architecture and technical
specification for Keybay V2. It explains how the vault works in plain language,
specifies the exact cryptographic construction and wire layout, states the
threat model and numbered invariants, and documents the platform, native, and
filesystem boundaries.

For a user-facing breakdown of who can read secrets on each platform, see
[Security levels by platform](security-levels.md). For historical normative
decisions, see [RFC 0001](rfcs/0001-per-application-stores.md),
[RFC 0003](rfcs/0003-passkey-methods.md), and
[RFC 0004](rfcs/0004-post-quantum-methods.md).

## Security objective

Keybay protects local application secrets at rest without inventing a Keybay
account or cloud service. Every host application—including the Keybay CLI—gets
exactly one local encrypted **vault**: one platform-protected root key and one
atomically replaced encrypted file.

Platform protection is always required. Optionally, enrolling one or more
authentication **methods** (a passphrase, system passkeys, or hardware passkeys)
makes possession of platform-accessible artifacts alone insufficient to recover
the vault's encryption key.

The architecture is intentionally one-way:

```text
authenticated or declared application identity
              |
              v
fixed host profile  -->  fixed private file root + fixed platform-root location
              |
              v
platform root       -->  authenticated key package (sealedPackage)
              |
              v
random 256-bit store key (K_store)
              |
              +--> HKDF manifest key  -->  encrypted, authenticated manifest
              `--> HKDF frame key     -->  independently encrypted record frames
```

There are no named stores, runtime application IDs, backend selectors,
plaintext modes, legacy migrations, or fallback providers. No failure path ever
falls back to plaintext, process-memory storage, another provider, or retired
formats.

## Mental model in plain English

At its core, Keybay is a **nested envelope (Russian-doll) design**:

1. **OS Root Key (symmetric, in Keychain / Android Keystore / Secret Service):**
   Unlocks `sealedPackage`—the vault's encrypted authorization header.
2. **Inside `sealedPackage`:**
   - **Platform-only mode:** the random 256-bit vault key (`K_store`) sits
     directly inside `sealedPackage`. The OS root key alone opens the vault.
   - **Protected mode (with passphrase or passkeys):** `K_store` is **not**
     stored in the clear inside `sealedPackage`. Instead, `sealedPackage` holds
     one entry per enrolled method (up to 8). Each entry stores that method's
     **hybrid post-quantum public key (X-Wing)** and a separate encrypted copy
     of `K_store` wrapped to that public key.
3. **Your Passphrase or Passkey:**
   Regenerates that method's **private key on the fly** (never written to disk)
   and decrypts that method's copy of `K_store`.
4. **The Vault Key (`K_store`, symmetric):**
   Derives domain-separated subkeys via HKDF-SHA256 to encrypt and authenticate
   the **manifest** and every individual **secret record frame** with
   XChaCha20-Poly1305.

**Why use asymmetric encryption (X-Wing HPKE) only in protected mode?**
Because a vault can have multiple enrolled methods (for example, a passphrase
plus two hardware YubiKeys). Whenever you add or remove a method, Keybay
rotates `K_store` to a brand-new random symmetric key and re-encrypts the
vault. Storing each method's **public key** inside `sealedPackage` lets Keybay
wrap the new `K_store` for every surviving method **without asking you to enter
surviving passphrases or plug in backup YubiKeys**. In platform-only mode, the
OS root key is already available during every operation, so no asymmetric layer
is needed.

## Terms

| Term | Meaning |
| --- | --- |
| Vault (store) | One application's single encrypted file of secrets (`keybay.v2.store`). |
| Record | One named secret in the vault, such as `my-app/openai-api-key`. |
| Application identity | Fixed name selecting the vault's file root and platform root. OS-authenticated on iOS, Android, entitled macOS, and Flatpak; declared via `pubspec.yaml` or AOT compile flag elsewhere. |
| Storage domain | 32-byte SHA-256 commitment to the application identity, host profile, assurance class, and stable storage location; bound into AAD so a vault cannot be transplanted across identities or profiles. |
| Platform root | Key held by the operating system's key store (Keychain, Android Keystore, Secret Service, or XDG Secret Portal). It seals and opens `sealedPackage`. |
| Key package (`sealedPackage`) | Platform-authenticated blob holding the protection policy, `storeId`, `epoch`, and routes to `K_store`. |
| Store key (`K_store`) | Random 32-byte symmetric DEK that derives the manifest, record-frame, and vault-secret subkeys. Replaced with a fresh random key and incremented **epoch** on every protection change. |
| Method | One enrolled passphrase, system passkey, or hardware passkey (up to 8 per vault; at most 1 passphrase). Enrolled methods act as alternatives (`platform AND (method_1 OR method_2 OR ...)`). |
| Key envelope (`keyEnvelope`) | `K_store` encrypted to one method's public key using single-shot RFC 9180 HPKE Base Mode. |
| Vault secret (`S`) and confirmation | A random 32-byte secret sealed under a `K_store` subkey, paired with a per-method HMAC-SHA256 tag over `S` keyed from that method's credential. Together they defeat malicious vault substitution by a platform-root holder. |
| Generation | One immutable on-disk snapshot of the vault file. Readers pin a file descriptor to one generation; writers stage and atomically rename a complete new generation. |
| Session | An open vault handle holding only `K_store` (plus metadata) in memory until closed. |

## Vault file layout and key hierarchy

### On-disk file layout

The vault is one bounded, self-contained binary snapshot with no append log,
journal, tombstones, free list, or in-place mutation:

```text
+---------------+-------------------+---------------------+-------------------+
|   bootstrap   |   sealedPackage   |  record frame 1..N  |  sealed manifest  |
+---------------+-------------------+---------------------+-------------------+
| unencrypted   | sealed by         | each independently  | encrypted under   |
| version,      | platform root     | XChaCha20-Poly1305  | K_manifest; AAD   |
| suite, lengths| (KEK); AAD binds  | under K_frame; AAD  | binds storage     |
| & opaque      | storageDomain +   | binds storeId,      | domain, bootstrap |
| providerState | bootstrapCore     | epoch, type & name  | & sealedPackage   |
+---------------+-------------------+---------------------+-------------------+
```

The unencrypted **bootstrap** begins with the 4-byte magic `KBV2`, a 2-byte
`suite` identifier, a bounded opaque `providerState` (at most 64 bytes,
meaningful only to the already-selected provider), and the 4-byte
`sealedPackageLength`. The bootstrap can never select an application identity,
file path, provider, or deletion target.

### Key hierarchy

```text
platform root (OS Keychain / Android Keystore / Secret Service / Secret Portal)
  `-- seals sealedPackage (AAD: storageDomain + bootstrapCore)
        |
        |-- Platform-only (Suite 1 / Policy 0, 57 B plaintext):
        |     storeId[16] | epoch[8] | policy=0 | K_store[32]
        |
        `-- Protected mode (Suite 3 / Policy 4, hybrid PQ; or legacy Suite 2 / Policy 3):
              storeId[16] | epoch[8] | policy=4 | sealedVaultSecret[72]
              methods[1..8]:
                methodId[16] | kind[1] | kem[1] | profileId[1] | salt[16]
                publicKey[1216 for X-Wing, 32 for X25519]
                keyEnvelope[1168 for X-Wing, 80 for X25519]   <-- HPKE(pk, K_store)
                confirmation[32]                              <-- HMAC(K_confirm, S)
                label[0..256] | passkeyRecord[0..12 KiB]

K_store (random 32 bytes, never used directly as an AEAD key)
  |-- HKDF("keybay:v2:s1:key:manifest")          --> K_manifest     --> sealed manifest
  |-- HKDF("keybay:v2:s1:key:record-frame")      --> K_frame        --> each record frame
  `-- HKDF("keybay:v2:methods2:key:vault-secret")--> K_vault_secret --> sealedVaultSecret (S)
```

### Exact contents of `sealedPackage`

| Field | Mode | Size | Role |
| --- | --- | --- | --- |
| `storeId` | All | 16 B | Random vault identifier bound into every HKDF salt and AEAD AAD to prevent cross-vault replay. |
| `epoch` | All | 8 B (`uint64`) | Monotonically incremented on every protection change (`K_store` rotation); bound into record frames, envelopes, and `sealedVaultSecret`. |
| `policy` | All | 1 B | `0` = platform-only; `4` = Policy 4 hybrid PQ methods (default); `3` = legacy Policy 3 classical methods. Policies `1` and `2` are retired and fail closed. |
| `storeKey` (`K_store`) | Platform-only | 32 B | Present directly only when `policy == 0`. |
| `sealedVaultSecret` | Protected | 72 B (`24+32+16`) | Random 32-byte vault secret `S`, XChaCha20-Poly1305 encrypted under `K_vault_secret` (derived from `K_store`). |
| `methodId` | Per method | 16 B | Stable random identifier for the enrolled method. |
| `kind` | Per method | 1 B | `passphrase`, `systemPasskey`, or `hardwarePasskey`. |
| `kem` | Per method (`policy == 4`) | 1 B | `2` = hybrid PQ X-Wing (`ML-KEM-768 + X25519`); `1` = carried-over classical X25519 survivor from Policy 3. |
| `profileId` | Per method | 1 B | Passphrase KDF profile (`1` = Argon2id v1.3 64 MiB / 3 iter / 4 lanes; `0` for passkeys). Parameters are fixed in code by ID, never trusted from the file. |
| `salt` | Per method | 16 B | Random per-method salt for Argon2id and method HKDF derivations. |
| `publicKey` | Per method | 1,216 B (X-Wing) or 32 B (X25519) | Derived from credential material at enrollment. Enables unprompted re-wrapping of `K_store` during rotation. |
| `keyEnvelope` | Per method | 1,168 B (X-Wing) or 80 B (X25519) | `K_store` encrypted to `publicKey` with RFC 9180 HPKE Base Mode (`enc \|\| ct[32] \|\| tag[16]`). |
| `confirmation` | Per method | 32 B | `HMAC-SHA256` under credential-derived `K_confirm` over `stableContext \|\| publicKey \|\| S`. Proves a genuine credential holder created or confirmed this vault. |
| `label` | Per method | 0–256 B | Optional human-readable method label (e.g., `"YubiKey 5C"`). |
| `passkeyRecord` | Per method | 0–12 KiB | Opaque Keypass verification metadata (credential ID, RP ID, route, signature counter) for passkey methods; empty for passphrases. |

No passphrase, Argon2id output, passkey PRF output, X-Wing seed, X25519 private
key, or reusable credential-equivalent secret is ever written to disk.

## Cryptographic specification

### Primitives and native C99 boundary

All vault cryptography executes inside a zero-dependency, constant-time C99
shared library (`packages/keybay/native/crypto`) compiled and bundled
automatically via Dart native build hooks (`packages/keybay/hook/build.dart`).
Exact upstream release tags and tarball SHA-256 digests are pinned in
`packages/keybay/native/crypto/UPSTREAM.json`.

| Layer | Primitive / Standard | Parameters & Sizes | C99 Implementation |
| --- | --- | --- | --- |
| Symmetric AEAD (vault & platform software seal) | XChaCha20-Poly1305 | 256-bit key, 192-bit random nonce, 128-bit tag | Monocypher `4.0.3` |
| Android platform root AEAD | AES-256-GCM (Android Keystore) | Non-exportable Keystore key (StrongBox / TEE / software) | Android Keystore via JNI FFI |
| Passphrase KDF (Profile 1) | Argon2id v1.3 (RFC 9106) | 64 MiB RAM, 3 iterations, 4 lanes, 16 B salt, 32 B output | Monocypher `4.0.3` (serialized per isolate) |
| Passkey material | WebAuthn / CTAP2 PRF extension | Verified repeatable 32-byte PRF output (never UI boolean) | `keypass` adapter |
| Hybrid PQ KEM (Policy 4 default) | X-Wing (`ML-KEM-768 + X25519`, FIPS 203 + RFC 7748 + SHA3-256 combiner) | 32 B seed, 1,216 B pk, 1,120 B `enc`, 64 B ephemeral seed | `mlkem-native v2.1.0` + Monocypher `4.0.3` + `keybay_crypto.c` |
| Classical KEM (legacy Policy 3 / survivor) | DHKEM(X25519, HKDF-SHA256) (RFC 9180 `0x0020`) | 32 B sk/pk, 32 B `enc` | Monocypher `4.0.3` |
| Asymmetric envelope | RFC 9180 HPKE Base Mode (`mode = 0`) | KEM `0x647a` (X-Wing) or `0x0020` (X25519), KDF `0x0001` (HKDF-SHA256), AEAD `0x0003` (ChaCha20-Poly1305) | `keybay_crypto.c` + Monocypher `4.0.3` |
| KDF, MAC, digests | HKDF-SHA256, HMAC-SHA256, SHA-256 (FIPS 180-4) | 256-bit keys and outputs | `keybay_crypto.c` |
| Memory wiping | Explicit volatile zeroization | Wipes 64 MiB Argon2 buffer, stack intermediates, FFI arenas | `crypto_wipe` + `_ZeroingArena` |

Implementation hardening inside `keybay_crypto.c` enforces:
- FIPS 203 ML-KEM-768 encapsulation-key modulus validation before encapsulation;
- explicit non-contributory X25519 key/ciphertext rejection on both
  encapsulation and decapsulation (`DecapsulationKeyRejectNonContrib`);
- pointer-overlap rejection across FFI buffers; and
- explicit `crypto_wipe` over all native stack buffers and the 64 MiB Argon2
  working buffer before returning.

### Suites and strict policy binding

| Bootstrap `suite` | `sealedPackage` `policy` | Max `sealedPackage` | Status |
| --- | --- | --- | --- |
| `1` | `0` (platform-only) | 4 KiB | Active default for platform-only vaults |
| `2` | `3` (classical X25519 methods) | 128 KiB | Read-compatible legacy; upgrades on auth change or `auth.upgrade()` |
| `3` | `4` (hybrid PQ X-Wing methods) | 128 KiB | Active default for all new protected enrollments and upgrades |
| Any | `1` or `2` (retired 0.1/0.2 formats) | — | Fail closed with `unsupportedStoreVersion` |

Suite-to-policy pairing is enforced strictly on open: Policy 3 requires Suite 2
and Policy 4 requires Suite 3. Any mismatch fails closed with
`KeybayErrorCode.storeAuthenticationFailed`.

### Key derivation and domain separation

Every HKDF derivation and AEAD additional authenticated data (AAD) transcript
uses a distinct ASCII domain label and length-delimited fields so keys and
ciphertexts from one context can never be replayed in another:

| Purpose | Derivation / Transcript |
| --- | --- |
| Manifest subkey (`K_manifest`) | `HKDF-SHA256(ikm=K_store, salt=storeId, info="keybay:v2:s1:key:manifest")` |
| Record-frame subkey (`K_frame`) | `HKDF-SHA256(ikm=K_store, salt=storeId, info="keybay:v2:s1:key:record-frame")` |
| Vault-secret subkey (`K_vault_secret`) | `HKDF-SHA256(ikm=K_store, salt=storeId, info="keybay:v2:methods2:key:vault-secret")` |
| X-Wing decapsulation seed (Policy 4) | `HKDF-SHA256(ikm=material, salt=method.salt, info="keybay:v2:methods4:key:xwing-seed" \|\| 0x00 \|\| stableContext)` |
| Legacy X25519 private key (Policy 3) | `HKDF-SHA256(ikm=material, salt=method.salt, info="keybay:v2:methods1:key:private" \|\| 0x00 \|\| stableContext)` |
| Confirmation key (`K_confirm`) | `HKDF-SHA256(ikm=material, salt=method.salt, info="keybay:v2:methods2:key:confirm" \|\| 0x00 \|\| stableContext)` |
| Confirmation MAC | `HMAC-SHA256(K_confirm, "keybay:v2:methods2:confirm" \|\| 0x00 \|\| lp(stableContext) \|\| lp(publicKey) \|\| lp(S))` |
| HPKE `info` / `aad` (Policy 4 X-Wing) | `info = "keybay:v2:methods4:hpke:store-key" \|\| 0x00 \|\| envelopeContext`, `aad = envelopeContext` |
| HPKE `info` / `aad` (Policy 3 X25519) | `info = "keybay:v2:methods1:hpke:store-key" \|\| 0x00 \|\| envelopeContext`, `aad = envelopeContext` |
| Platform package AAD | `"keybay:v2:s1:aad:platform-package"` + `storageDomain`, `bootstrapCore` |
| Manifest AAD | `"keybay:v2:s1:aad:manifest"` + `storageDomain`, `bootstrap`, `sealedPackage` |
| Record-frame AAD | `"keybay:v2:s1:aad:record-frame"` + `storeId`, `epoch`, `frameType=1`, `recordKeyBytes` |
| Vault-secret AAD | `"keybay:v2:methods2:aad:vault-secret"` + `storeId`, `epoch` |

Where `stableContext` binds `storeId`, `methodId`, `kind`, `salt`, and stable
passkey record ID (excluding `epoch` and mutable passkey counters), while
`envelopeContext` additionally binds `epoch` and `publicKey`. `lp(x)` denotes a
4-byte big-endian length prefix.

### Bounded resource limits

All counts and lengths are validated before allocation or cryptographic work:

- **Records:** at most `4,096` records per vault, `120`-byte record names,
  `1 MiB` per record value.
- **Total file size:** `16 MiB` non-package payload budget; Suite 1 caps
  `sealedPackage` at `4 KiB` within `16 MiB`, while Suites 2 and 3 reserve up
  to `128 KiB` for `sealedPackage` outside the `16 MiB` payload budget
  (`16 MiB + 128 KiB` physical cap). Eight worst-case X-Wing methods with max
  labels and 12 KiB passkey records total `120,165` bytes sealed, fitting
  comfortably inside `128 KiB`.
- **Methods:** at most `8` enrolled methods per vault, including at most `1`
  passphrase.

## Malicious vault substitution

### The attack

HPKE Base Mode encrypts to a recipient's **public key** without authenticating
the sender. Consider an attacker who compromises the **platform root** (for
example, a rogue same-user process on an account-level desktop profile) and
opens `sealedPackage`. They cannot decrypt `K_store` without your passphrase or
YubiKey, **but they can read your enrolled `publicKey`**.

Without an extra defense, that attacker could:
1. Pick their own symmetric key `K_store_evil`.
2. Encrypt `K_store_evil` to your **real** `publicKey` using HPKE Base Mode.
3. Build a forged empty or bait vault under `K_store_evil`, re-seal
   `sealedPackage` with the stolen platform root, and replace the vault file.
4. Wait for you to unlock with your genuine passphrase or YubiKey—HPKE
   decryption would succeed, and any secret you later saved into the vault
   would be readable by the attacker.

### How Keybay defeats it

Keybay stops this by binding a hidden secret inside the real `K_store` to a
credential-keyed MAC on every method. Think of it as a **secret codeword inside
a locked box** paired with a **signed receipt**:

- **`vaultSecret` (`S`)** is a random 32-byte codeword generated when the vault
  first enters protected mode (imagine `"BLUE-MOOSE-94"`).
- **`sealedVaultSecret`** is a locked box holding `S` encrypted under a subkey
  derived from **`K_store`** (`K_vault_secret`). The key to open it is never
  stored anywhere—it is derived on the fly from `K_store`.
- **`confirmation`** is a one-way receipt (`HMAC-SHA256`) computed using
  `K_confirm` (derived from your passphrase/YubiKey) over `S`.

```text
Unlock verification inside _unlockMethod():

1. Passphrase / YubiKey (material)
     |-- HKDF --> X-Wing private key --> open keyEnvelope --> candidate K_store
     `-- HKDF --> K_confirm (in memory)

2. candidate K_store
     `-- HKDF("keybay:v2:methods2:key:vault-secret") --> K_vault_secret
           `-- open sealedVaultSecret (XChaCha20-Poly1305) --> candidate S

3. Check (constant time):
     HMAC-SHA256(K_confirm, ... || publicKey || candidate S) == method.confirmation ?
     `-- mismatch or decrypt failure --> KeybayErrorCode.storeAuthenticationFailed
```

### Why every attacker move fails

| Attacker move | What happens on unlock |
| --- | --- |
| **Leave original `sealedVaultSecret` untouched** | Step 2 derives `K_vault_secret` from `K_store_evil` (wrong key) → AEAD open of `sealedVaultSecret` fails immediately. |
| **Replace `sealedVaultSecret` with fake `S_evil` under `K_store_evil`, and forge `confirmation`** | Attacker does not have your passphrase/YubiKey (`K_confirm`), so they cannot compute a valid HMAC for `S_evil` → Step 3 fails. |
| **Replace `sealedVaultSecret` with fake `S_evil` under `K_store_evil`, and copy-paste your real `confirmation`** | Step 2 hands back `S_evil`; Step 3 computes `HMAC(K_confirm, S_evil)` live and compares it against the copied `confirmation` (which expects real `S`). To make `K_store_evil` open a box containing real `S`, the attacker would have to *know* real `S`—which is locked inside the original `sealedVaultSecret` under the real `K_store` they don't have, and cannot be extracted from the one-way HMAC. Step 3 fails. |

In short: **only the real `K_store` reveals `S`, and only your credential can
vouch for `S`**. Holding only the platform root gives the attacker neither.

### Why this survives rotation without prompting other methods

`confirmation` covers `stableContext`, `publicKey`, and `S`—deliberately
excluding `K_store` and `epoch`. When you legitimately rotate `K_store` to
`K_store_new`, your session already holds the real `K_store`, so Keybay decrypts
`S` from the old box and re-seals the **same `S`** under `K_store_new`. Every
surviving backup method's existing `confirmation` remains valid untouched.

> **Limitation when removing a compromised method:** Removing one method
> rotates `K_store` (stopping that method from decrypting anything written
> afterward), but retains the unchanged `S`. On an account-level platform, a
> former holder of that removed credential who also captured an old snapshot
> (to learn `S`) and has the platform root and file write access could still
> substitute a vault that surviving methods confirm. To rotate `S` as well,
> either replace a sole passphrase atomically with
> `session.auth.replacePassphrase(...)`, or remove all methods and re-enroll
> only the trusted ones. See
> [After a credential is compromised](security-levels.md#after-a-credential-is-compromised).

## Protocol flows

### Opening a vault

**Without a credential (`Keybay.open()`):**
1. Read and validate the bounded bootstrap; acquire the platform root (the only
   step that may show OS/provider UI).
2. Unseal `sealedPackage` with AAD binding `storageDomain` and `bootstrapCore`.
   - If `policy == 0` (platform-only): recover `K_store` and return a session.
     (The first read or write authenticates the manifest; open checks it
     immediately if abandoned staging cleanup is required.)
   - If `policy == 3` or `4` (protected): fail closed with `authRequired` and
     return the public method descriptors so the caller knows which credential
     to prompt for.

**With a credential (`Keybay.open(credential: ...)`):**
1. Acquire the platform root and unseal `sealedPackage`. Verify strict
   suite-to-policy binding (`Suite 2 <-> Policy 3`, `Suite 3 <-> Policy 4`).
2. Select the matching method (ambiguous passkey matches fail before prompting).
3. Obtain 32-byte credential `material` via Argon2id (passphrase) or verified
   Keypass PRF ceremony (passkey).
4. Derive the method's private key/seed, derive its `publicKey`, and verify
   constant-time equality with `method.publicKey`.
5. Decapsulate and open `method.keyEnvelope` with HPKE Base Mode to obtain
   provisional `K_store`.
6. Open `sealedVaultSecret` with `K_store` and verify `method.confirmation` in
   constant time; failure throws `storeAuthenticationFailed`.
7. Authenticate the on-disk manifest with `K_store` (binding `storageDomain`,
   `bootstrap`, and the complete `sealedPackage` bytes).
8. For passkeys whose signature counter advanced, persist the updated
   `passkeyRecord` only if the exact on-disk prefix matches (preventing lost
   concurrent updates).
9. Zero temporary credential buffers and return a session holding only
   `K_store`.

Nothing is returned or written before steps 3–7 succeed. A credential-based
open never creates or enrolls a vault.

### Reading and writing records

- **Read (`get`, `getMany`, `list`):** Pins a file descriptor to one immutable
  on-disk generation, authenticates the manifest under `K_manifest`, checks
  bounded offsets and SHA-256 frame digests, and decrypts only the requested
  record frames under `K_frame`. Frame AAD binds `storeId`, `epoch`, frame
  type, and exact record name so frames cannot be swapped across records,
  epochs, or vaults.
- **Write (`set`, `delete`, `clearAll`):** Serializes under lock, authenticates
  the live generation, copies unchanged frames verbatim as ciphertext, encrypts
  changed values under fresh 192-bit random nonces, writes a new manifest,
  stages the complete replacement file (`0600`), `fsync`s file and directory,
  and atomically renames it over the live file.
- **Zero provider prompts:** Record operations and `auth.list()` never acquire
  the platform root or invoke provider UI, even on failure.

### Changing protection

Keybay supports four atomic protection operations, all of which rotate `K_store`
to a fresh random 256-bit key, increment `epoch`, re-encrypt every record frame
and `S`, and commit the new generation atomically:

- **`auth.add(...)`:** Enrolls a new X-Wing (`kem = 2`, `Suite 3 / Policy 4`)
  method, creates `S` if transitioning from platform-only, and wraps the new
  `K_store` to the new method plus every surviving method's stored public key.
- **`auth.remove(...)`:** Drops one method, rotates `K_store`, and re-wraps to
  surviving public keys (or returns to `Suite 1 / Policy 0` and discards `S`
  when removing the last method).
- **`auth.replacePassphrase(...)`:** Replaces the configured passphrase in a
  single atomic transaction without ever dropping through platform-only
  protection. When the passphrase is the sole enrolled method, `replacePassphrase`
  also rotates `S` to a fresh random 32-byte vault secret.
- **`auth.upgrade(...)`:** Upgrades a legacy classical X25519 (`Policy 3` or
  carried-over `kem = 1`) method in place to hybrid PQ X-Wing (`kem = 2`,
  `Suite 3 / Policy 4`), reusing an existing passkey credential via `unlock`
  without enrolling a duplicate credential on the authenticator. Calling
  `upgrade()` on an already post-quantum method in a Policy 4 store is a
  no-op.

**Platform-only upgrade guard:** A session opened platform-only refuses any
protection change if a methods package has appeared on disk under its own
`K_store`, since an actor holding only the platform root already knows that
platform-only `K_store`.

## Threat model

Keybay is designed to resist:

- disclosure from copied encrypted files, backups, or dotfile repositories;
- other OS users lacking the application's platform/file authority;
- accidental cross-application namespace collisions;
- corruption, wrong keys, frame substitution, truncation, and malformed input;
- malicious vault substitution by a party holding only the platform root;
- harvest-now, decrypt-later quantum attacks against Suite 3 / Policy 4 method
  envelopes (`X-Wing = ML-KEM-768 + X25519`);
- lost updates and split initialization across concurrent processes; and
- recovery of a credential-protected store from platform artifacts alone.

Keybay does **not** claim to resist:

- root/kernel compromise or an attacker injected into the host process;
- a keylogger, screen capture, X11 keystroke sniffing, terminal compromise, or
  a malicious Keybay binary;
- plaintext disclosure after the application explicitly reads a value or passes
  it into a child process environment (`keybay run`);
- deletion or denial of service by an actor able to modify both provider state
  and application files;
- rollback to an older complete authentic snapshot; or
- guaranteed erasure of every Dart VM, GC, OS, or immutable-string copy outside
  the native C99 boundary.

Ordinary unsandboxed Linux and unentitled macOS carry an additional boundary
limit: their declared application namespace is not an OS authorization
boundary, so another same-user process can reach the login keyring and vault
files. Enrolling a passphrase or passkey ensures those artifacts alone cannot
yield `K_store`, but cannot prevent deletion or replacement with a fresh
unprotected store.

## Security guarantees

These normative invariants are claims only where the named platform
configuration has matching executable or retained qualification evidence.

| Invariant | Guarantee |
|---|---|
| `KB-INV-001` | Keybay-managed persistent data artifacts do not contain plaintext record values or passphrases. |
| `KB-INV-002` | Copying the encrypted store without its separately platform-protected root is insufficient to recover records; additional methods require any one configured credential as well. |
| `KB-INV-003` | Missing identity/key material, unsupported versions, corruption, and authentication failure fail closed without returning plaintext or silently creating replacement state. |
| `KB-INV-004` | Process, lock, reboot, reinstall, backup, transfer, and restore behavior matches the documented policy for the qualified platform configuration. |
| `KB-INV-005` | Keybay reports only protection properties established by the running platform and never infers hardware backing from an API or provider name. |
| `KB-INV-006` | Identity, provider, entitlement, confinement, and storage transitions never select a weaker fallback or present abandoned state as a fresh empty store. |
| `KB-INV-007` | Concurrency, interruption, malformed input, and native-boundary stress preserve confidentiality, integrity, bounded resource use, and typed failure behavior. |
| `KB-INV-008` | Backup, synchronization, and cross-device transfer behavior matches the documented nonmigration policy on the reference host configuration. |

## Platform protection levels

These documentation labels describe the OS boundary around the platform root
before an optional Keybay passphrase or passkey. They are not security scores,
runtime attestations, hardware ratings, or release-qualification results. Every
profile uses the exact same authenticated file encryption.

| Level | Meaning | Profiles |
| --- | --- | --- |
| <span class="protection-badge protection-app">App-bound key</span> | The OS or sandbox authenticates the application or signed group before granting key access. | iOS, Android 12+, entitled macOS; the separately qualified Flatpak candidate against other sandboxed apps under its documented confinement (unsandboxed host programs running as the same user can still reach a Flatpak's portal secret through GNOME Keyring). |
| <span class="protection-badge protection-account">Account-level</span> | The application namespace organizes the store but does not provide a portable OS-enforced application boundary. Another authorized same-user process may reach the platform root. | Unentitled macOS (including CLI) and ordinary Linux desktop. |

App-bound key access does not imply identical file isolation or hardware
backing:
- iOS and Android isolate both key and file; entitled macOS still requires App
  Sandbox for file isolation, and Apple access groups can intentionally span
  multiple authorized apps.
- On Android, `session.platformKeySecurity` reports the observed
  `KeyInfo.getSecurityLevel()` (StrongBox, TEE, or software); generic Apple
  Keychain items carry no Keybay Secure Enclave claim.

### Identity and host profiles

Application identity, host-profile code, assurance class, and stable storage
location are committed into the 32-byte `storageDomain`. iOS binds its fixed
relative path inside the OS-managed application container (whose absolute path
may change on update) while validating the canonical root independently. Source
paths, working directories, executable names, and environment variables are
never used as durable application identity.

Each platform selects one fixed profile directly with zero fallback:

| Host profile | Identity | File isolation & backup policy | Platform root |
| --- | --- | --- | --- |
| iOS | Signed application identifier | App-private Application Support; backup exclusion verified | Exact signed Data Protection Keychain group; non-syncing (`whenUnlocked` default, `afterFirstUnlock` opt-in) |
| Android 12+ | Installed package / UID | App-private `noBackupFilesDir` | Non-exportable AES-GCM Android Keystore key; StrongBox requested, observed level reported via `KeyInfo.getSecurityLevel()` |
| Entitled macOS | Signed application identifier | App Sandbox container when sandboxed, otherwise restrictive Application Support; Time Machine exclusion set (`kCFURLIsExcludedFromBackupKey`) | Exact signed Data Protection Keychain group; non-syncing (`whenUnlocked` default, `afterFirstUnlock` opt-in) |
| Unentitled macOS / CLI | Owning `pubspec.yaml` or AOT compile flag | Restrictive `0700` Application Support directory; Time Machine exclusion set | Explicit login-Keychain item |
| Ordinary Linux desktop | Owning `pubspec.yaml` or AOT compile flag | Restrictive `0700` XDG data directory | Secret Service item plus private runtime creation lock |
| Flatpak candidate | `/.flatpak-info` sandbox ID | `<instance-path>/data/keybay-v2` | Domain-separated XDG Secret Portal root (never falls back to Secret Service) |

Snap, Windows, and unsupported provider configurations fail closed. Platform
guides cover per-platform setup, recovery, and qualification in detail:
[iOS](platforms/ios.md), [Android](platforms/android.md),
[macOS](platforms/macos.md), and [Linux](platforms/linux.md), grounded in
[Apple's access-group model](https://developer.apple.com/documentation/security/sharing-access-to-keychain-items-among-a-collection-of-apps),
[Android Keystore](https://developer.android.com/privacy-and-security/keystore),
and the [Secret Service specification](https://specifications.freedesktop.org/secret-service/latest-single/).

## Native, filesystem, and process boundaries

### Code layers

```text
public API
  Keybay / KeybaySession / KeybayAuthManager

common engine
  framed reader + writer + atomic protection rotation
  bounded binary format (Suite 1 / 2 / 3, Policy 0 / 3 / 4)
  Keypass verified PRF adapter

native C99 crypto boundary (libkeybay_crypto via Dart build hooks)
  mlkem-native v2.1.0 (ML-KEM-768 + SHA3/SHAKE)
  Monocypher 4.0.3 (XChaCha20-Poly1305, ChaCha20-Poly1305, X25519, Argon2id, crypto_wipe)
  keybay_crypto.c (X-Wing combiner, HPKE Base Mode, SHA-256 / HMAC / HKDF)

host profile & platform boundaries
  POSIX descriptor-relative no-follow file I/O + advisory locks + atomic rename
  Apple Security/CoreFoundation FFI
  Android Keystore JNI FFI
  Linux Secret Service & XDG Secret Portal over typed D-Bus
  process hardening (RLIMIT_CORE=0, Linux PR_SET_DUMPABLE=0)
```

### Filesystem, concurrency, and reset

- **POSIX safety:** All mutable paths live under a canonical private root
  (`0700` directories, `0600` files) opened descriptor-relative with
  `O_NOFOLLOW` checks, portable C99 `fstat(2)` validation of file type,
  permissions, owner UID (`st_uid == geteuid()`), and single link count
  (`st_nlink == 1`), advisory locks for mutations, private staging files,
  `fsync` of file and directory, and atomic `rename`.
- **Concurrency:** Readers pin an open file descriptor to one immutable
  generation. Mutations serialize under lock; a session whose generation lost a
  protection-changing race becomes stale.
- **Memory hygiene and process hardening:** Credential APIs accept mutable
  bytes, snapshot them synchronously, and clear owned Dart buffers and native
  `_ZeroingArena` / `crypto_wipe` buffers in `finally`. This reduces secret
  lifetime in memory but is not a proof of erasure of Dart VM or OS copies. On
  first open in release/profile builds (and on every CLI command), Keybay
  disables core dumps (`RLIMIT_CORE=0`) and sets Linux `PR_SET_DUMPABLE=0` to
  block same-user ptrace and `/proc/<pid>/mem` reads (inspectable via
  `Keybay.processHardening`).
- **Clear and reset:** `clearAll` commits an empty authenticated snapshot
  without changing protection. `Keybay.reset()` locks the store, revokes the
  live file, removes staging, and deletes the exact provider item where owned,
  while retaining the non-secret coordination lock (and on Flatpak, the
  portal-owned secret). Reset initializes nothing; the next open creates a
  fresh `K_store`.

## Supply chain, verification, and references

- **Dependency closure:** Runtime Dart dependencies are exact-pinned and
  guarded by `packages/keybay/test/dependency_closure_test.dart`. Vendored C99
  components are pinned by upstream release tag and archive SHA-256 in
  `packages/keybay/native/crypto/UPSTREAM.json`.
- **Vector and adversarial verification:** CI verifies independent test vectors
  (RFC 9180 HPKE, draft X-Wing, FIPS 203 ML-KEM-768, RFC 7748 X25519, RFC 9106
  Argon2id, XChaCha20-Poly1305), format fuzz/truncation/substitution tests, and
  multi-platform provider suites.
- **Qualification and reviews:** Simulators and emulators do not establish
  physical hardware security behavior. See
  [device-security-suite.md](device-security-suite.md) for the qualification
  inventory, [qualification-status.md](qualification-status.md) for release
  scope and deferred evidence, [external-review.md](external-review.md) for the
  code/test audit map, and [security-review.md](security-review.md) for prior
  AI security review records (there has been no independent human security
  audit).
- **Normative RFCs:**
  - [RFC 0001: Per-application stores](rfcs/0001-per-application-stores.md)
  - [RFC 0003: Passkey methods and confirmations](rfcs/0003-passkey-methods.md)
  - [RFC 0004: Native C99 crypto and hybrid post-quantum X-Wing methods](rfcs/0004-post-quantum-methods.md)
