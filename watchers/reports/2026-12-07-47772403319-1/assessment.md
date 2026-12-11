<!-- keybay-watcher-assessment: {"schema":1,"report_id":"github-47772403319-1","status":"needs_attention","summary":"No new Keybay vulnerability; existing Apple, Android, and device-access documentation actions remain open.","actions":[{"label":"Apple provider qualification","url":"https://github.com/danReynolds/keybay/issues/76"},{"label":"Android provider qualification and alias assurance","url":"https://github.com/danReynolds/keybay/issues/117"},{"label":"Device-access design documentation","url":"https://github.com/danReynolds/keybay/issues/132"}]} -->

# Assessment

Assessed December 11, 2026 against current main
`91ba2e6bd30b1fb04443dc49b6b5475e36454610`, after the report source
`4b7a5a9f71e70b2e66b0cd290206f1977bc116e6` and the Keybay 0.5.0/0.5.1
security-hardening changes. Status: **needs attention** for retained Apple and
Android physical-provider qualification and device-access documentation.
All three watchers completed. No plausible undisclosed Keybay vulnerability,
private investigation, new provider repair, watcher-health action, or new
physical-device trigger was established. Raw blob:
`e0fa9fb3e841ecd6c9d15896450e600a6031681e` (unchanged).

## Delta and reuse

The 62 signals comprise **21 new, 13 updated, and 28 exact repeats** compared
with assessed history: dependencies 10/0/3, platforms 0/0/11, and peers
11/13/14. Updated markers are the same peer issues or pull requests with newer
update timestamps.

Reuse is not based on unchanged implementation. Current main substantially
revised native cryptography, Android and Apple provider handling, Linux D-Bus
and portal lifetime enforcement, authenticated store mutation, filesystem
durability, and process hardening after the November 30 assessment. Exact
repeats were rechecked against those current mechanisms and tests. Apple #76,
Android #117, and documentation alignment #132 remain open limits.

## Dependencies — new findings already resolved on current main

- **Ten new Ruby advisories — resolved on current main.** The report source's
  Rails example locks `rack 3.2.8`, `websocket-driver 0.8.2`, and
  `websocket-extensions 0.1.5`. Current main, updated by
  [PR #140](https://github.com/danReynolds/keybay/pull/140), locks Rack 3.2.9,
  WebSocket Driver 0.9.2, and WebSocket Extensions 0.3.0. Those versions include
  the published fixes for CVE-2026-140011, CVE-2026-140015,
  CVE-2026-140016, CVE-2026-142590 through CVE-2026-142594, and
  CVE-2026-144293/CVE-2026-144294. The packages occur only in the example Rails
  graph, not the shipped Dart SDK or CLI runtime. No additional public repair
  issue is needed.
- **GO-2026-5932 — not applicable to reachable imports.** The repeated
  advisory affects OpenPGP. Keybay's nonshipping Go reference imports
  ChaCha20-Poly1305 from `x/crypto`; the current dependency closure contains no
  affected OpenPGP package.
- **dbus 0.8.1 — no current Keybay finding.** The repeated release fixes hangs
  after failed connections and surfaces subscription errors. Keybay remains on
  0.7.15, but current code restricts the transport to local Unix sockets and
  imposes total deadlines, late-result lifetime fences, acknowledged match
  registration, guarded asynchronous subscription failures, cancellation, and
  bounded teardown. The release does not expose an unbounded current provider
  path.
- **Keypass 0.1.0-dev.3 — no finding; already adopted.** Current main remains
  exactly pinned to the reviewed archive.

The live OSV and upstream advisory records, current and source lockfiles,
resolved dependency closures, dbus and Keypass changelogs, Linux transport
source, and relevant tests were examined.

## Platforms — existing qualification retained

- **Android September through November bulletins — no new Keybay-specific
  finding.** The live bulletins do not identify Keybay's aliases or establish a
  failure in its strict device-access, continuity, reset, or cleanup contract.
  Current main performs definitive key lookup before alias presence, propagates
  ambiguous failures, retains unusable aliases for explicit reset, and limits
  failed-create cleanup to an alias created by that attempt. Maintained patched
  hosts remain required; #117 retains residual native/physical qualification
  and alias-assurance work.
- **Apple September through November records — existing action #76.** The
  Keychain authorization, credential-deletion, System Keychain, and permission
  changes touch provider custody assumptions but do not establish access to
  Keybay's exact login-Keychain item or signed Data Protection group. Current
  main retains exact fixed queries, ThisDeviceOnly/non-synchronizing access,
  bounded reads, and exact-item reset. Existing physical qualification remains
  scoped and outstanding; these repeats add no separate trigger.
- **Linux CVE-2026-120749, CVE-2026-128885, CVE-2026-128886, and
  CVE-2026-128987 — no Keybay repair.** These concern native daemon monitor
  handling, `BROKEN_POLL`, nonce-tcp server authentication, and native libdbus
  broken-pipe retry behavior. Keybay uses a pure-Dart client, rejects non-Unix
  or compound bus addresses, and bounds calls and cleanup. Distribution fixes
  remain necessary because daemon denial of service can make the provider
  unavailable.

All referenced bulletin and distro records, current provider invariants,
source, tests, and open qualification issues were examined. The platform
watcher succeeded, so no watcher-health issue is warranted.

## Peers — no transferable failure established

- **React Native Keychain #837 — no matching destructive read path.** The peer
  repairs key regeneration after credential access failure. Keybay's Android
  live-open path only probes the existing alias, verifies continuity, and reads
  security metadata; it cannot generate or delete. Explicit policy rotation
  stages the inactive fixed slot and retires the previous alias only after the
  authenticated store commit. #117 remains the narrower residual assurance
  action.
- **Flutter Secure Storage #1318 — no matching durability mechanism.** The
  peer uses asynchronous SharedPreferences deletion. Keybay authenticates and
  stages a complete snapshot, synchronizes the file, atomically replaces it,
  and synchronizes the directory; Darwin additionally requires `F_FULLFSYNC`.
- **Flutter Secure Storage #1290 — no matching libsecret replacement path.**
  Keybay uses typed D-Bus `CreateItem(replace=false)` for its fixed root,
  re-queries the exact address, and compares encoded bytes before accepting
  creation. Record mutations do not replace the provider root; reset revalidates
  identity, deletes the exact item, and verifies absence.
- **Go keyring #168/#161 — no matching prompt path.** Keybay Secret Service
  never invokes `Unlock`, `Prompt`, or `CreateCollection`; prompt-required
  states fail closed. The separate Portal adapter validates exact sender, path,
  interface, member, signature, and status, owns a fresh connection, and bounds
  subscription cancellation and teardown.
- **Windows read/write signals — outside supported provider scope.** Flutter
  Secure Storage #1315/#1316 and Go keyring #165/#164 concern Windows. The
  broader failure class was rechecked: Keybay authenticates the existing
  generation before mutation, so a read or authentication failure cannot
  become a fresh empty mutable store.
- **Biometric, migration, discovery, and backend-selection signals — no shared
  contract.** Keybay does not use per-operation Android biometric keys, cached
  cipher migration, dynamic WSL/Portal backend selection, macOS account
  discovery, or optional SQLite key stores. It fixes each provider profile and
  derives exact addresses from authenticated platform identity. The remaining
  dependency, build, documentation, and CI changes do not affect a Keybay
  runtime boundary.

The complete new and updated public issue/PR bodies, relevant production
diffs, current provider/filesystem source, design invariants, and tests were
reviewed. No peer signal warrants a new issue, private advisory, or
physical-device run.

## Validation and limits

Focused current-source validation covers dependency closure, Android definitive
lookup and live-open non-mutation, Apple exact-item/device-access behavior,
Secret Service insert-only creation and prompt refusal, Portal signal and
lifetime enforcement, authenticated generation mutation, crash recovery, and
durable POSIX staging. The nonshipping Go reference closure and tests also
pass. The required watcher format, analysis, Dart and Python watcher tests,
workflow lint, generated-summary review, diff scope, and raw-blob verification
are recorded by the publication procedure.

This assessment is monitoring evidence, not a release certificate. Synthetic,
simulator, and hosted CI results do not replace the physical Apple and Android
qualification retained in #76 and #117. Issue #132 remains a documentation
alignment action, not evidence of a provider vulnerability.
