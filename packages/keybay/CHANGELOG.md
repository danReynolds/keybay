# Changelog

## 0.6.1

- Lockstep release with `keybay_cli` 0.6.1 (adds inline `-e` / `--stdin` secret
  delivery, smart argument quoting, and TUI-synced CLI colors). No SDK API or
  vault format changes from 0.6.0.

## 0.6.0

- Expand automated security watchers to cover the vendored C99 cryptography
  boundary (`mlkem-native`, `Monocypher`) and Linux native TCB dependencies
  (`libfido2`, Ubuntu release base image, and native build toolchain).
- Add ASan/UBSan C99 native crypto test coverage in CI and GitHub CodeQL
  static analysis for C/C++ native code.
- Lockstep release with `keybay_cli` 0.6.0; the vault format is unchanged from
  0.5.x.

## 0.5.1

- Remove `package:cryptography` from runtime dependencies (moving root-record
  SHA-256 to the C99 native boundary and retiring legacy Dart Argon2 glue),
  shrinking the runtime dependency closure to 22 packages.
- Replace platform-specific POSIX `stat` struct ABI offsets and Linux
  `/proc/self/fd` probing with a portable C99 `keybay_posix_fstat` helper
  enforcing `st_uid == geteuid()` and hardlink rejection across macOS, iOS,
  Linux, and Android.
- Harden the C99 native build hook (`-fstack-protector-strong`,
  `-D_FORTIFY_SOURCE=2`, `-Wl,-z,relro,-z,now` on ELF, Apple static archive
  symbol localization, `-isysroot` on macOS, volatile `keybay_wipe`, and direct
  native crypto vector tests).
- Fix macOS `CFFIXED_USER_HOME` resolution, harden `resolveMacOSAccountHome()`,
  and harden `Keybay.reset()` and Linux `prlimit64` process hardening.
- Fix concurrent Android `setDeviceAccess()` slot rotation races on lock-free
  `open()` / auth-rotation preparation to return retryable `storeStateConflict`
  instead of false `platformKeyInvalidated`, improve Android Keystore2
  `containsAlias` / `deleteEntry` reliability and failed `createOnly()` cleanup,
  and handle locked-device Apple `whenUnlocked` transition read-back.
- Enforce local `unix:`-only Linux session D-Bus transport (refusing `tcp:` and
  compound addresses, falling back to `$XDG_RUNTIME_DIR/bus`, disabling
  introspection), serialize bounded Secret Portal teardown, `fstat`-validate
  `XDG_DATA_HOME`, harden Flatpak `Context.filesystems` grant normalization,
  and reject ASCII/C1 control bytes in hardware PINs.
- Harden Dart `pubspec.yaml` application-identity discovery (stopping at
  world-writable directories, rejecting symlinks, handling YAML document
  boundaries and multiline quoted scalars), classify post-key-match
  `keyEnvelope` / upgrade crypto failures as `storeAuthenticationFailed`, and
  consolidate the full security specification into `doc/architecture.md`.
- The vault format is unchanged from 0.5.0.

## 0.5.0

- Upgrade authentication method envelopes to hybrid post-quantum X-Wing
  (`ML-KEM-768 + X25519` HPKE Base Mode, suite 3 / methods policy 4) for all
  new passphrase and passkey enrollments, protecting stored vaults against
  harvest-now, decrypt-later quantum attacks while retaining classical X25519
  security.
- Move all vault and method cryptographic primitives (X-Wing / ML-KEM-768,
  X25519, XChaCha20-Poly1305, ChaCha20-Poly1305, Argon2id, SHA-256, HMAC,
  HKDF) behind a zero-dependency constant-time C99 native boundary built via
  Dart's native build hook (`pq-code-package/mlkem-native v2.1.0` +
  `LoupVaillant/Monocypher 4.0.3` + FIPS 180-4 SHA-256). No Rust toolchain or
  external crate downloads are required.
- Preserve full read compatibility with existing 0.3.x / 0.4.x classical
  policy 3 vaults. Add `AuthMethod.isPostQuantum` and
  `KeybayAuthManager.upgrade(...)` to upgrade existing enrollments in place
  without creating duplicate passkeys.
- Add `KeybayAuthManager.replacePassphrase(...)` to replace an enrolled
  passphrase in a single atomic vault commit (re-validating the current
  passphrase and eliminating the unprotected window between remove and add).
- Exclude macOS vault files and directories from Time Machine backups
  (`NSURLIsExcludedFromBackupKey` / `com.apple.metadata:com_apple_backup_excludeItem`)
  on both entitled and unentitled hosts.
- Inspect Android Keystore `KeyInfo.getSecurityLevel()` on open and device
  access updates, exposing `KeybaySession.platformKeySecurity`
  (`KeybayPlatformKeySecurity`: `strongBox`, `trustedEnvironment`, `software`,
  `unknown`).

## 0.4.0

- Add cross-platform device-lock access policy: `KeybayDeviceAccess`
  (`whenUnlocked` default, `afterFirstUnlock` opt-in for locked-screen
  background work), `KeybayOptions`, `Keybay.open(options: ...)`, and
  `KeybaySession.setDeviceAccess(...)`.
- On Apple Data Protection Keychain (iOS and entitled macOS),
  `setDeviceAccess()` updates the existing Keychain item's accessibility
  attribute in place via `SecItemUpdate` (`WhenUnlockedThisDeviceOnly` ↔
  `AfterFirstUnlockThisDeviceOnly`) without re-encrypting stored records or
  weakening device-only non-migrating custody.
- On Android 12+ (API 31+), align the default Keystore policy to
  `whenUnlocked` (`setUnlockedDeviceRequired(true)`) and support atomic
  in-place policy transitions via 2-slot A/B Keystore alias rotation while
  preserving read/transition compatibility with existing 0.3.x stores.
- On desktop login keyrings (unentitled macOS Login Keychain, Linux Secret
  Service, Flatpak Secret Portal), `setDeviceAccess()` verifies the live
  protector without altering the vault or weakening custody.
- Harden the process automatically at every `open()`, before any secret loads.
  In release and profile builds on Linux the process becomes non-dumpable, which
  stops core files and refuses same-user debuggers and `/proc/<pid>/mem` reads;
  macOS and Linux set the soft core-file limit to 0. Debug builds keep debuggers
  working. iOS and Android are unchanged.
- Add `Keybay.processHardening`, a status of what applied: each protection is
  applied, failed or not attempted, with a detail and, when failed, a cause.
  Reading it applies hardening early. A failure is reported, never fatal, and
  never replaced by a weaker policy. On Linux the debugger protection fails
  when a tracer is already attached to any thread, and in a user namespace
  such as Flatpak's. The status also reports the Linux Yama ptrace scope.
- A build can opt out with `--dart-define=keybay.process_hardening=false`,
  which removes these protections.
- The vault format is unchanged from 0.3.0.

## 0.3.2

- Depend on Keypass 0.1.0-dev.3, which builds desktop hardware support against
  OpenSSL 3 or 4. Homebrew's libfido2 now links OpenSSL 4, so desktop builds on
  a current Homebrew failed with `unexpected native dependency libcrypto.4`.
- Keypass 0.1.0-dev.3 also requires saved authenticator state on every
  assertion and removes a development library-path override. The vault format
  is unchanged from 0.3.0.

## 0.3.1

- Document every exported API member. Each `KeybayErrorCode` now says what
  happened and what to do, and session methods describe their return values,
  limits and buffer ownership. The library documentation opens with an example.
- Declare the supported platforms (Android, iOS, Linux and macOS) for pub.dev,
  which had inferred Windows and Linux from the native build hooks.
- The vault format is unchanged from 0.3.0.
- Release tags are signed again; the 0.3.0 tags were not.

## 0.3.0

- Confirm the vault on every method unlock. Each passphrase or passkey method now
  stores an HMAC, keyed from its credential output, over a vault secret sealed
  under the store key (methods policy 3). Previously a party holding only the
  platform root could build a store around a store key of its choosing that a
  genuine credential would open. A credential that matches but fails the
  confirmation reports `storeAuthenticationFailed` and writes nothing. An auth
  change from a session opened platform-only refuses a methods directory that
  appeared under that session's store key.
- Policy 2 stores written by 0.2.0 fail with `unsupportedStoreVersion` without
  changing vault or platform state. To keep one, remove its methods with 0.2.0
  (it becomes platform-only), upgrade, then add them again.

- Remove the obsolete V2 singleton-passphrase format and its automatic migration.
  Such stores now fail with `unsupportedStoreVersion` without changing vault or
  platform state. Platform-only stores keep their existing encoding.

- Remove the internal platform-only open alias; qualification tests use the same
  `open()` path as the public facade.
- Consolidate native dependency bundling in Keypass and release signing,
  archives, and Homebrew publication in RK. Keep floor-SDK local test builds
  separate from release qualification.

## 0.2.0

This is a breaking API and storage-format change from 0.1.x. Existing stores are
not read, migrated, or removed by V2.

- Simplify auth to `add`, `list`, and `remove(AuthMethod)`. Remove update and
  replacement APIs. Each enrollment has a fresh ID; removal rejects foreign or
  stale method objects. Passkey credentials are data only, with optional PIN
  bytes; enrollment labels, open selectors, and cancellation are operation inputs.
  CLI and demo protection screens expose explicit add/remove actions.

- Make `open(credential:)` authentication-only for passphrases and passkeys.
  A missing encrypted file now returns `storeNotFound` without enrolling or
  creating a root. Initialize empty platform-only state with `open()`, then
  explicitly enroll through `session.auth.add` before writing protected values.

- Integrate Keypass system and hardware credentials through `Keybay.open` and
  `session.auth`. Keep mandatory platform protection and the existing
  passphrase protection; support up to eight alternative methods.
- Add authenticated public-key method envelopes so adding/removing a method
  rotates every record without requesting surviving credentials. Persist
  passkey verification state with a compare-and-swap transaction before open
  returns. Upgrade legacy V2 singleton passphrase packages on authenticated open.
- Keep interactive enrollment outside the rotation file lock and reject
  callback reentrancy rather than deadlocking. Pin the reviewed, hosted Keypass
  `0.1.0-dev.2` release; it remains a prerelease dependency.

- Resolve Pub-activated workspace executables from their owning package's
  declaration, without borrowing the workspace root's identity.

- Require the pinned macOS login Keychain file to exist before every root
  operation. A missing file previously let an add fall through to the default
  Keychain; it now fails as `platformProtectorUnavailable`.
- Correct Darwin descriptor metadata on macOS x64 and add Intel regression coverage.
- Keep record operations and authentication listing entirely provider-free;
  cross-runtime protection changes may report `storeAuthenticationFailed`.
- Overwrite the Argon2 workspace before release and harden failure cleanup.
- Clarify retained-root recovery, integration testing and qualification limits.

- Replace the previous storage API with one application store opened through
  `Keybay.open()`, closable sessions, and additive passphrase protection. V1
  stores are not migrated automatically.
- Use one shared authenticated framed-file engine with fixed platform identity,
  file storage, and key-protection profiles, including Flatpak's Secret Portal
  profile. Platform claims are limited to the recorded configurations.
- Reject interaction-forbidden classic macOS Keychain acquisitions before
  native access, preserving prompt-free record operations.
- Bind iOS stores to their signed identity and fixed container-relative location
  so an OS relocation of the preserved application container does not change
  the cryptographic domain.
- Close portal secret reads synchronously on cancellation or timeout so a
  retained provider descriptor cannot keep the application process alive.
- Resolve embedded declared identity for separate native AOT modules, and add
  `keybay_compile --aot-snapshot` for compiling that distribution form.
- Retain accepted independent AI review and native/platform CI evidence. Further
  physical lifecycle qualification is deferred until devices are available;
  maintained-device Argon2 latency/memory acceptance is lower-priority follow-up.
  Neither deferral changes the fixed KDF parameters or establishes a passing
  result for an unmeasured property.

## 0.1.1

- Keep Android containers and wrapped-key sidecars beneath the app's no-backup
  directory. Existing 0.1.0 files-directory stores migrate atomically without
  changing their Keystore alias; two populated locations fail closed instead
  of choosing a winner.
- Make `deleteAll()` a single backend transaction. Production backends clear
  natively or replace the encrypted container once; custom backends must opt in
  through `AtomicDeleteAllBackend` or the call fails closed.
- Bound and cancel Linux `secret-tool` output capture, and make diagnostics
  reject ambiguous probe/presence failures instead of reporting a healthy
  backend.
- Make Linux `getAll()` accept exit 1 only for a byte-silent legacy no-match;
  provider or D-Bus diagnostics now fail typed instead of returning an empty
  store.
- Coordinate first store-key creation by keystore identity across different
  HOME/XDG container roots, without changing existing key or container names.
- Scope every Apple Data Protection Keychain operation to the process's first
  entitled access group and reassert the device-only, non-synchronizing policy
  on duplicate updates.
- Make macOS signing transitions loud: atomic Keychain key creation prevents
  cross-root first-write replacement, and a private non-secret marker refuses
  later entitlement loss or access-group changes instead of selecting an
  empty-looking store.
- Move Linux cross-root coordination into the session-private
  `XDG_RUNTIME_DIR`; a missing or relative runtime directory now fails closed.
- Harden POSIX reads and lock files with `O_NOFOLLOW`, non-blocking type checks,
  descriptor-pinned bounded reads, and private-mode enforcement.
- Report an Android wrapped-key blob with a missing Keystore KEK as unavailable
  rather than as a healthy store with no key yet.

## 0.1.0

First release. A bytes-first, async secret store for Dart — no Flutter, no
platform channels, no native build step — that applies one documented,
OS-backed storage policy for the current runtime and fails closed when that
policy cannot be upheld.

Ships as `keybay`: the package was developed under the working name
`secret_store` and renamed before this first publish (nothing was ever
released under the old name). The container's wire-format constants that
happen to carry the old name — the HKDF info strings `secret_store:v1:*` —
are frozen protocol constants, deliberately not rebranded (see repository
history for the pre-V2 format).

### API

- One production entry point: `SecretStorage(appId:)`. The library resolves the
  scheme per platform; the caller never picks a mechanism, a path, or a key
  home. `SecretStorage.withBackend(...)` is the test hatch.
- Bytes-first (`Uint8List`) with `readString`/`writeString` convenience; an
  optional non-secret `label:` for keystore UIs; `readAll` guarded by a
  `capabilities.enumeration` flag; and a `describe()` diagnostics call for
  the resolved scheme, observed protection signal, and reachable/locked state.
- `appId` and `key` are validated identifiers — `appId` is traversal-proof by
  grammar, since it names the data directory and the keystore service. A sealed
  `SecretStoreException` taxonomy carries stable codes and key *names*, never
  values and never raw subprocess output.

### Platforms — genuine paths exercised with native and simulator harnesses

- **macOS** — native Data Protection Keychain items for an entitled app, chosen
  by a once-per-process probe; `errSecMissingEntitlement` (the normal CLI
  result) selects the authenticated encrypted-file scheme with its key in the
  login Keychain; any other Data Protection Keychain failure throws rather than
  downgrade. Keybay does not claim or report hardware backing for these items.
- **iOS** — native Data Protection Keychain items with a fixed, device-bound
  policy (`…AfterFirstUnlockThisDeviceOnly`, `synchronizable=false`); hardware
  backing is not attested.
- **Linux** — the encrypted file with its key in the Secret Service (GNOME
  Keyring / KWallet) via `secret-tool`; secrets travel on stdin, never argv.
- **Android (12 / API 31+)** — the encrypted file with its key wrapped by an
  AES-256-GCM Android Keystore KEK. StrongBox is requested; when unavailable,
  the normal provider is retried and may be TEE-backed or software-backed. The
  hand-rolled `dart:ffi` JNI shim needs no plugin, platform channel, or
  `package:jni`, so Flutter-less programs can still depend on it. A write-time
  wrap/unwrap self-test refuses a broken Keystore without a plaintext store-key
  fallback.
- Windows is unsupported and resolves to typed `KeystoreUnreachable`. Headless
  operation has no dedicated backend or supported availability contract; an
  absent or locked desktop credential service fails typed.
- Security level is **measured, not assumed** (`describe().level`): Android reads
  the KEK's `KeyInfo`; desktop file-key paths report login binding. Apple native
  items leave the value null rather than infer hardware backing.

### Cryptographic container

- XChaCha20-Poly1305 (AEAD) over a binary TLV payload — secret values stay
  `Uint8List` end to end, never interned `String`s, and no general-purpose
  parser runs on decrypted bytes.
- An HKDF-SHA256 **key-commitment** header field, checked in constant time
  before decryption, so a wrong key or context is a typed `WrongStoreKey`,
  distinct from tamper's `AuthenticationFailed`, and multi-key ciphertext games
  fail closed. HKDF domain separation keeps the raw keystore key off the AEAD
  path.
- Crypto runs through concrete `Dart*` implementations constructed directly, not
  the swappable `Cryptography.instance` locator a host app could repoint, and is
  exercised against RFC 8439 / RFC 5869 / draft-arciszewski test vectors plus
  fuzz and edge cases.
- `Random.secure()` only. Native staging buffers that held key or secret bytes
  are zeroed before they are freed (managed-heap copies cannot be reliably
  scrubbed — the Dart heap, and on Android the intermediate Java arrays key
  material transits — and the package does not claim otherwise).

### At rest and on disk

- The encrypted file is 0600-from-birth via a small POSIX FFI shim
  (`O_CREAT|O_EXCL`, `fsync`, atomic rename, parent-directory fsync) — none of
  which `dart:io` can express. Reads refuse a group/other-accessible container,
  key file, or store directory (the OpenSSH stance) and refuse non-regular
  files.
- Writers are serialized on two layers: a per-path, isolate-local FIFO mutex,
  and an exclusive advisory `flock` around every mutating read-modify-write that
  additionally excludes other isolates *and* other processes — so a lost update,
  or two first-writers minting rival store keys, cannot happen (a contended lock
  fails typed as `StoreBusy`, never hangs). Reads stay lock-free, since an atomic
  replace is never torn. No rollback protection — AEAD is not anti-rollback.

### Supply chain

- Exactly one third-party runtime dependency (`cryptography`), exact-pinned, its
  transitive closure entirely dart-lang official — enforced by a
  dependency-closure firewall test. A CI canary fails the build when a newer
  `cryptography` is published, so the pin moves only by a reviewed decision. CI
  actions are pinned by commit SHA and the workflow token is read-only by
  default.
