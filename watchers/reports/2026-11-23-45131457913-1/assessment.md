<!-- keybay-watcher-assessment: {"schema":1,"report_id":"github-45131457913-1","status":"needs_attention","summary":"No new Keybay vulnerability; existing provider qualification and design-document alignment remain open.","actions":[{"label":"Apple provider qualification","url":"https://github.com/danReynolds/keybay/issues/76"},{"label":"Android provider qualification and alias assurance","url":"https://github.com/danReynolds/keybay/issues/117"},{"label":"Device-access design documentation","url":"https://github.com/danReynolds/keybay/issues/132"}]} -->

# Assessment

Assessed November 30, 2026 against current main
`821006fa7b72eba38cb210094a598064491baf98`, after the report source
`ada85cd4e44e41e89d391c8fc1f9e874f4846588` and the Keybay 0.4.0
device-access changes. Status: **needs attention** for retained Apple and
Android physical-provider qualification and a safe normative-documentation
correction. All three watchers completed. No plausible undisclosed Keybay
vulnerability, private investigation, new provider repair, or new
physical-device trigger was established. Raw blob:
`8442859639278fa6d7b440153673d06f9f2a8c25` (unchanged).

## Delta and reuse

The 42 signals comprise **9 new, 14 updated, and 19 exact repeats** compared
with prior assessed reports: dependencies 1/0/2, platforms 0/0/11, and peers
8/14/6. Updated markers are the same peer issues or pull requests with newer
update timestamps.

Reuse was not based on an unchanged-provider assumption. Current main added
explicit `whenUnlocked` and `afterFirstUnlock` policy in #130: Android now
rotates a live root between two fixed aliases for an explicit policy change,
and Apple updates the exact existing item accessibility with read-back
verification. The repeated Android, Apple, Flutter Secure Storage migration,
and provider-state signals were reassessed against those changes. Android
still probes `KeyStore.getKey` before `containsAlias`, never generates while
opening a live store, verifies replacement state before retiring the previous
alias, and preserves ambiguous state on failed commit. Apple retains the exact
signed group, fixed service/account, device-only and non-synchronizing
properties. Linux and unentitled-macOS provider mechanisms are unchanged.
Exact repeats retain their earlier outcomes on that revised basis.

## Dependencies — no new reachable finding

- **GO-2026-5932 — not applicable to reachable imports.** The repeated
  advisory affects x/crypto OpenPGP. Keybay's nonshipping Go reference imports
  ChaCha20-Poly1305 and no affected OpenPGP package. The module-level warning
  remains visible and is not evidence of a shipped Keybay vulnerability.
- **dbus 0.8.1 — no security finding; ordinary dependency maintenance.** The
  release makes calls fail rather than hang after connection failure and
  reports signal-subscription errors. Keybay remains pinned to 0.7.15, but its
  Secret Service and Secret Portal paths already impose total deadlines,
  surface subscription/connection failures, cancel outstanding requests, and
  close their fresh clients without a weaker fallback. The release does not
  establish an unbounded Keybay provider operation or require an emergency
  update.
- **Keypass 0.1.0-dev.3 — no finding; already adopted.** Current main is
  exactly pinned to the reviewed version. The repeated marker establishes no
  newer dependency or additional Keybay defect.

The OSV record, dbus and Keypass changelogs, current resolved dependency
graphs, Go imports, Linux provider source, and timeout/error-path tests were
examined.

## Platforms — existing provider qualification retained

- **Android September, October, and November bulletins — no new
  Keybay-specific finding.** The bulletins do not identify Keybay's AES-GCM
  aliases or establish a failure in its current default lock policy, explicit
  rotation, fail-closed open, or cleanup contract. Maintained patched hosts
  remain required. #117 retains the separately known physical-provider and
  residual alias-assurance work; these repeats do not broaden it.
- **Apple September 14 and October 26 — actionable public qualification already
  tracked by #76.** The published Keychain authorization, credential-deletion,
  System Keychain, and permission changes touch the custody boundary, but do
  not establish access to Keybay's exact login-Keychain item or signed Data
  Protection access group. September 28 and November 9 add no separate Keybay
  provider finding. The new device-access option preserves device-only,
  non-synchronizing exact-item behavior, so #76 remains the applicable bounded
  physical-host action.
- **Linux CVE-2026-120749, CVE-2026-128885, CVE-2026-128886, and
  CVE-2026-128987 — no Keybay repair.** These repeated records concern native
  dbus monitor abort, an intentionally compiled `BROKEN_POLL` fallback, a
  nonce-tcp accept/authentication stall, and a native libdbus broken-pipe retry
  loop. Keybay ships a pure-Dart session-bus client, is not a monitor or
  nonce-tcp listener, bounds calls and cleanup, and does not select a weaker
  provider on failure. Hosts should consume distribution fixes.

The Android and Apple bulletin pages, all four distro OSV records, current
provider policy/source/tests, design invariants, and open issues #76 and #117
were examined. The watcher succeeded, so no watcher-health issue is warranted.

## Peers — mechanisms do not transfer

- **Flutter Secure Storage #1306 — not applicable; #117 retained.** Its partial
  RSA-certificate/wrapped-key mitigation preserves some incomplete states, but
  its configurable reset path may still delete data after a transient failure.
  Keybay has no RSA sidecar or automatic reset. Its live open is non-generating,
  create-only uses a definitive key lookup before alias presence, and an
  observable conflicting alias fails closed.
- **Flutter Secure Storage #1309 and #1308 — no matching migration or
  resurrection path.** Keybay's explicit device-access change is not cached
  cipher selection or per-operation biometric migration. It authenticates and
  verifies the new generation before retiring prior Android state. Keybay also
  never probes or revives the peer's legacy Linux schema, and reset verifies
  absence rather than rediscovering retired items.
- **Other Flutter signals — not applicable or maintenance.** #1276 is an
  Android 8 missing-biometric-class report; Keybay requires Android 12/API 31+
  and does not load that plugin class. #1313 is OpenHarmony dispatch, #1312 is
  optional debug-inspector documentation, #1277 is SwiftPM packaging, and
  #1295/#1310/#1302/#1311 are example/build/workflow updates. None changes a
  Keybay boundary.
- **Python keyring #785/#783/#784 — not applicable.** These cover lazy backend
  imports, test-fixture documentation, and a missing macOS discovery API.
  Keybay selects fixed providers and derived addresses directly.
- **Go keyring #153/#156 and #158 — not applicable.** The command-length defect
  uses `security -i`; Keybay calls Security.framework through FFI. The peer's
  opt-in direct framework backend introduces no new Keybay defect or broader
  same-user isolation claim. #109/#134/#150 concern discovery, item
  descriptions, and WSL fallback; Keybay uses typed fixed addressing and has no
  such fallback. #160/#163 are dependency/CI maintenance.
- **Rust keyring #376 — no finding.** It requests Secret Portal support that
  Keybay already implements for its fixed Flatpak profile. #379/#380/#382 are
  dependency and CI maintenance in a library Keybay does not import.

The complete new/updated issue and pull-request bodies and the relevant
production diffs were reviewed. The existing retained-root recovery proposal
#129 remains separate; this report adds no evidence that makes automatic root
replacement safe. No peer signal warrants a new private advisory or
physical-device run.

## Public follow-up, validation, and limits

Review found one safe documentation mismatch introduced independently of the
watcher signals: the normative platform-policy table still describes iOS as
unconditionally `WhenUnlockedThisDeviceOnly` and Android as using one key,
while the platform guides and 0.4.0 implementation describe the explicit
device-access policies and bounded Android two-slot rotation. Issue #132 tracks
alignment without weakening the signed-group, package/UID, device-only,
non-synchronizing, fallback-free, or measured-hardware claims.

Focused current-source validation covers device-access commit/rollback,
Android definitive lookup and alias conflicts, Apple exact-item policy update,
Linux Secret Service total timeouts, Portal subscription/timeout cleanup, and
the nonshipping Go reference. The required watcher format, analysis, Dart and
Python tests, workflow lint, generated-summary review, diff scope, and raw-blob
verification are recorded by the publication procedure.

This assessment is monitoring evidence, not a release certificate. Synthetic,
simulator, and hosted CI results do not replace the physical Apple and Android
qualification retained in #76 and #117.
