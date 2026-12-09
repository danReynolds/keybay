# Keybay security

Keybay encrypts local application secrets. Platform protection is mandatory;
passphrases and passkeys optionally add another cryptographic requirement.

Use maintained, patched operating systems and providers. There has been no
independent human security audit. The [review guide](doc/external-review.md)
records exact source/release baselines, prior reviews and outstanding work.

## Storage model

Each application has one atomically replaced encrypted file. An encrypted,
authenticated manifest holds record names; values are separate
XChaCha20-Poly1305 frames. A random store key derives separate manifest/frame
keys and is wrapped by the platform-protected key package.

| Host | Platform protection | Level | Without a passphrase or passkey |
| --- | --- | --- | --- |
| iOS | Data Protection Keychain, exact signed group | App-bound | Other apps cannot read values |
| Android 12+ | Non-exportable Android Keystore key | App-bound | Other apps cannot read values |
| Entitled macOS | Data Protection Keychain, exact signed group | App-bound | Other apps cannot read values; file isolation needs App Sandbox |
| Unentitled macOS / CLI | Explicit login-Keychain item | Account-level | Programs running as you can read every value by running the app or CLI |
| Ordinary Linux desktop | Secret Service item | Account-level | Programs running as you can read every value |

[Security levels by platform](doc/security-levels.md) gives the full exposure
matrix, including backups and the Flatpak candidate, and what a passphrase or
passkey changes. [Architecture](doc/architecture.md) walks through how the vault
works.

The [Flatpak candidate](doc/platforms/linux.md) uses sandbox identity and XDG
Secret Portal, never raw Secret Service. Snap, Windows and unsupported providers
fail closed. [Qualification](doc/qualification-status.md) is configuration-specific.

With enrolled methods, opening requires
`platform AND (passphrase OR passkey A OR passkey B ...)`.
A store supports one passphrase at most and eight methods total. Argon2id
passphrase output or verified Keypass PRF material derives a method-specific
hybrid post-quantum X-Wing (`ML-KEM-768 + X25519`, Suite 3 / Policy 4) keypair
through HKDF (existing classical X25519 Suite 2 / Policy 3 vaults remain
readable and upgrade on auth change or via `session.auth.upgrade()`). HPKE Base
Mode wraps the store key inside a zero-dependency native C99 cryptographic
boundary (`mlkem-native` + `Monocypher`); the platform seals the method
package, which the manifest authenticates. Each method also stores a
credential-keyed confirmation over a vault secret sealed under the store key,
so holding the platform root is not enough to build a store that a genuine
credential accepts. See
[RFC 0003](doc/rfcs/0003-passkey-methods.md) and
[RFC 0004](doc/rfcs/0004-post-quantum-methods.md) for the construction.

On ordinary Linux and unentitled macOS, another same-user program may claim
the namespace and reach platform storage. For a platform-only CLI vault, it can
use `list` and secret-referencing `run` without a credential prompt. Enroll a
passphrase or hardware passkey to make platform/file access alone insufficient.
A pseudo-terminal or UI prompt is not an authorization boundary.

System passkeys need a supported app host and domain association. Direct
hardware RP namespaces do not authenticate the calling executable. Ordinary
passkey login or a biometric success boolean cannot replace verified PRF
material. Synced passkeys do not bypass the mandatory platform root.

## What Keybay protects

- Managed persistent files contain no plaintext record values.
- A file alone is insufficient without the platform root; enrolled methods
  additionally require one matching credential.
- Corruption, wrong keys and unsupported state fail before returning plaintext.
- Concurrent writers commit one complete authenticated generation.
- Stored data cannot redirect platform selection.

Record operations and `auth.list()` never prompt or acquire a provider, even
on failure. Open, auth changes and reset may invoke trusted provider UI.
The [security architecture](doc/architecture.md) and
[storage RFC](doc/rfcs/0001-per-application-stores.md) define the invariants
and threat model.

## What Keybay does not protect

Keybay does not defend against root/kernel compromise, injected or malicious
host code, keyloggers, terminal/screen capture, denial of service by actors able
to delete state, or rollback to an older authentic snapshot. Returned plaintext
is ordinary application data. An attacker controlling an unlocked session can
change its protection policy. Removing a method does not change the vault
secret, so its former holder, with the platform root and file, could still
substitute a store that the remaining methods accept.

Auth changes rotate the current store key and re-encrypt records. They do not
revoke old snapshots, issuer tokens or provider credentials. Removing the last
method returns to platform-only protection. Use `session.auth.replacePassphrase`
to replace a passphrase atomically without dropping to platform-only protection
(rotating the vault secret as well when replacing the sole method).
Credential-based open never enrolls or repairs state.

Reset deletes files and deletable provider state, retaining coordination locks.
Flatpak also retains its portal secret. The next open creates a fresh store key;
restoring an old complete snapshot can restore its former access policy.

Buffer clearing is best-effort, not proof of erasure of VM/OS/dependency copies.
All vault cryptography (X-Wing, X25519, XChaCha20-Poly1305, ChaCha20-Poly1305,
HKDF-SHA256, HMAC-SHA256, SHA-256, and Argon2id) runs inside a bundled native
C99 library (`mlkem-native` + `Monocypher`) that explicitly wipes its 64 MiB
Argon2 working buffer, stack intermediates, and all FFI scratch buffers via
`crypto_wipe` before releasing them.
Keybay hardens the process at its first open, before any secret loads. In
release and profile builds, core files are off and, on Linux, the process is
non-dumpable, so same-user debuggers and `/proc/<pid>/mem` reads are refused.
Debug builds keep debuggers working. `Keybay.processHardening` reports what
applied and never falls back; a failure is reported, not fatal. The CLI hardens
before every command; release builds stop only if core files stay enabled. A
build can opt out with `--dart-define=keybay.process_hardening=false`, which
removes these protections ([SDK guide](doc/sdk.md#process-hardening)).
Hardening cannot help against root, code injected at launch, anything attached
before it runs, or keystrokes read under X11. In a user namespace (Flatpak,
toolbox, rootless containers) the user's programs outside it keep ptrace
access, and the status reports the debugger protection as failed.

CLI `get` rejects captured/redirected output, but that disclosure guard is not
authorization. `run` gives referenced secrets to its child. Copy releases a
secret to the OS clipboard: macOS marks it current-host-only and
sensitive/transient and auto-clears it after 30 seconds (or on TUI exit) only
if the pasteboard `changeCount` has not changed; Linux Wayland passes
`--sensitive` to `wl-copy` when supported and clears the clipboard after 30
seconds (or on TUI exit). Clipboard managers may still retain copied values,
and clearing the clipboard cannot erase their history.

## Engineering and evidence

Runtime dependencies are exact-pinned. CI checks the hosted dependency closure,
formatting, analysis, adversarial tests and affected provider lanes. Simulators,
fakes and readiness probes do not establish physical secure-hardware behavior.

- [External review](doc/external-review.md): code/test map, advisory maintenance,
  qualification gaps and review procedure.
- [Security review record](doc/security-review.md): prior AI reviews and findings;
  these predate the complete passkey integration.
- [Release readiness](doc/release-readiness.md): published artifacts versus newer
  source. Current source rejects V1 and retired V2 singleton formats without
  migration; published 0.2.0 retains the latter conversion.

## Reporting

Use [private vulnerability reporting](https://github.com/danReynolds/keybay/security/advisories/new)
or **me@danreynolds.ca**. Do not disclose security bugs in public issues.
Critical and High findings block the next release.

## Verifying releases

SDK (`v*`) and CLI (`keybay_cli-v*`) tags are signed with the maintainer's
release SSH key. The exception is 0.3.0: `v0.3.0` and `keybay_cli-v0.3.0` were
published unsigned, so the checks below fail for them. Signing resumed with
0.3.1.

```text
me@danreynolds.ca ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDtnuwBbMwdKZu2YlUnDdhW7t0bp7JlCjUZR8/JOQae6
SHA256:4ozSnfVaMzZ/qrzo51I8FPKawmZSIojAB5Ll+qhguFM
```

Cross-check it against GitHub's list of the maintainer's
[signing keys](https://api.github.com/users/danReynolds/ssh_signing_keys).
It is not one of the authentication keys at `github.com/danReynolds.keys`.
In a clone of this repository, save the first line above as
`keybay-allowed-signers`, then verify a tag (`v0.3.2` for the SDK):

```sh
git -c gpg.ssh.allowedSignersFile=keybay-allowed-signers verify-tag keybay_cli-v0.3.2
```

Since 0.1.1, a CLI tag's annotation records the SHA-256 of that release's
`release-manifest.json`, which lists every archive's SHA-256 and the Homebrew
formula's. The [SDK](.github/workflows/audit-release.yml) and
[CLI](.github/workflows/audit-cli-release.yml) release audits re-verify these
tags; the CLI audit also checks the manifest chain and re-checks the newest
release and published formula daily. The
[CLI guide](packages/keybay_cli/README.md#verify-a-release-download) covers
downloads.
