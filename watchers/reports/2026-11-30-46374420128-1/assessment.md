<!-- keybay-watcher-assessment: {"schema":1,"report_id":"github-46374420128-1","status":"needs_attention","summary":"No new Keybay finding; existing provider qualification and device-access documentation work remain open.","actions":[{"label":"Apple provider qualification","url":"https://github.com/danReynolds/keybay/issues/76"},{"label":"Android provider qualification and alias assurance","url":"https://github.com/danReynolds/keybay/issues/117"},{"label":"Device-access design documentation","url":"https://github.com/danReynolds/keybay/issues/132"}]} -->

# Assessment

Assessed November 30, 2026 against current main
`a5e208ad02cf70af0f88c2fcea255072dadccb7d`, which differs from the report
source `821006fa7b72eba38cb210094a598064491baf98` only by the completed
November 23 watcher assessment. Status: **needs attention** for the retained
Apple and Android physical-provider qualification and device-access design
documentation. All three watchers completed. No new Keybay vulnerability,
public repair, private investigation, or physical-device trigger was
established. Raw blob: `6b8a146d23b65037fe18bed754da660b2416cb18`
(unchanged).

## Delta and reuse

The 54 signals comprise **12 new, 10 updated, and 32 exact repeats** compared
with assessed history: dependencies 0/0/3, platforms 0/0/11, and peers
12/10/18. Updated markers are the same peer items with newer update timestamps.

Runtime, dependency, provider, locking, format, design, and test source are
unchanged from the November 23 assessment. That review explicitly reassessed
Android and Apple signals after Keybay 0.4.0 added device-access policy and
Android two-slot rotation; it did not rely on an unchanged-provider
assumption. Exact dependency, platform, and peer repeats therefore reuse those
mechanism-specific dispositions. Apple #76, Android #117, and the normative
documentation correction #132 remain open limits.

## Dependencies — prior dispositions remain current

- **GO-2026-5932 — not applicable to reachable imports.** The nonshipping Go
  reference imports ChaCha20-Poly1305 and no affected OpenPGP package.
- **dbus 0.8.1 — no security finding.** Keybay remains pinned to 0.7.15, while
  its Secret Service and Portal paths already bound connection, subscription,
  operation, cancellation, and cleanup failures with no weaker fallback.
- **Keypass 0.1.0-dev.3 — no finding; already adopted.** Current main remains
  exactly pinned to the reviewed version.

The resolved graphs, Go imports, dependency changelogs, Linux provider error
paths, and the November 23 assessment were rechecked. No dependency changed
since that assessment.

## Platforms — existing qualification retained

- **Android September, October, and November bulletins — no new Keybay-specific
  finding.** They do not identify Keybay's aliases or establish a failure in
  its strict default, explicit rotation, fail-closed open, or cleanup contract.
  Maintained patched hosts remain required; #117 retains the bounded physical
  and residual alias-assurance work.
- **Apple September through November records — existing action #76.** The
  published Keychain and permission changes touch provider custody assumptions
  without establishing access to Keybay's exact login-Keychain item or signed
  Data Protection group. The current device-access option preserves exact-item,
  device-only and non-synchronizing behavior. Historical receipts remain
  scoped to their recorded releases and configurations.
- **Linux CVE-2026-120749, CVE-2026-128885, CVE-2026-128886, and
  CVE-2026-128987 — no Keybay repair.** These concern native dbus monitor,
  `BROKEN_POLL`, nonce-tcp, and native libdbus retry paths that Keybay does not
  ship or invoke. Its pure-Dart session-bus calls and cleanup are bounded.

The public bulletin and distro records, current provider invariants, source,
tests, and open qualification issues were examined. The watcher succeeded, so
no watcher-health issue is warranted.

## Peers — no transferable failure established

- **Flutter Secure Storage #1290 — no matching replacement-loss path.** The
  peer stores every record in one replaceable libsecret JSON item, so a dropped
  delete/create replacement can erase unrelated values. Keybay uses direct
  typed D-Bus and `CreateItem(replace=false)` only for its fixed immutable
  provider root, then re-queries and compares the exact encoded bytes before
  accepting creation. Ordinary record writes use authenticated framed files,
  not provider-item replacement; reset verifies exact deletion and absence.
- **Flutter Secure Storage #1315 — not applicable.** It is a Windows
  read-error-to-empty-map overwrite. Keybay has no Windows provider, and its
  record writer pins and authenticates a complete existing generation before
  staging a change. Read failure does not become an empty mutable map.
- **Flutter biometric/migration items — no matching contract.** #1303 repeats
  cached cipher state ignoring requested per-operation biometrics; #1304
  includes a negative-button prompt-hang fix. Keybay does not promise or use a
  per-record biometric prompt, and its Android root explicitly does not require
  per-operation user authentication. #1301/#1314 are Tink/Robolectric updates;
  #1310/#1295 are CI/example maintenance.
- **Go keyring #161 — no matching success-shaped cancellation.** The peer
  discards Secret Service's dismissed-prompt flag. Keybay never calls
  `Unlock`, `Prompt`, or `CreateCollection`; locked state fails closed, and any
  returned non-root prompt path is an interaction-required failure that is not
  invoked. Creation and deletion tests cover prompt refusal.
- **Go keyring #167 and other Go signals — no transfer.** #167 concerns user
  enumeration and opaque-token renewal APIs Keybay does not use. #165/#164 are
  Windows encoding/name behavior, and #160/#166/#163 are dependency/CI
  maintenance. Keybay's fixed root lookup rejects locked, duplicate, malformed,
  or provider-error state.
- **React Native Keychain #788/#798 — not applicable.** They bind biometric
  prompts to a CryptoObject and request fresh prompts for auth-window keys.
  Keybay uses neither mechanism and makes no fresh-biometric-on-read promise.
  Optional Keypass methods recover cryptographic material; UI success alone is
  not accepted as key material.
- **Python and Rust signals — not applicable or maintenance.** Python #788 is
  equality handling and #786/#787 document WSL backends. Rust #362 gates a
  Turso SQLite backend and #383 updates CI tooling. Keybay imports none of
  these mechanisms and has no dynamic WSL or database-provider fallback.

The complete new/updated public issue and pull-request bodies and relevant
production diffs were reviewed. No new public issue, private advisory, or
physical-device run is warranted.

## Validation and limits

Focused current-source validation covers Secret Service insert-only creation,
exact read-back, prompt refusal, total timeouts, exact reset/absence, framed
source authentication before mutation, device-access commit/rollback, and the
nonshipping Go reference. The required watcher format, analysis, Dart and
Python tests, workflow lint, generated-summary review, diff scope, and raw-blob
verification are recorded by the publication procedure.

This assessment is monitoring evidence, not a release certificate. Synthetic,
simulator, and hosted CI results do not replace the physical Apple and Android
qualification retained in #76 and #117. Issue #132 remains a documentation
alignment action, not evidence of a provider vulnerability.
