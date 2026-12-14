<!-- keybay-watcher-assessment: {"schema":1,"report_id":"github-49237404900-1","status":"needs_attention","summary":"No new Keybay vulnerability; Flatpak patched-host qualification and existing provider follow-ups remain open.","actions":[{"label":"Flatpak confinement baseline and qualification","url":"https://github.com/danReynolds/keybay/issues/148"},{"label":"Apple provider qualification","url":"https://github.com/danReynolds/keybay/issues/76"},{"label":"Android provider qualification and alias assurance","url":"https://github.com/danReynolds/keybay/issues/117"},{"label":"Device-access design documentation","url":"https://github.com/danReynolds/keybay/issues/132"}]} -->

# Assessment

Assessed December 14, 2026 against current main
`8f5ae1a4ea3ad5aece5f89908f98b07153ca2ae7`, which is also the report
source. Status: **needs attention** for a new maintained Flatpak-host baseline
and qualification action plus retained Apple and Android provider qualification
and device-access documentation. All three watchers completed. No plausible
undisclosed Keybay vulnerability, private investigation, watcher-health action,
or new mobile physical-device trigger was established. Raw blob:
`777a6a93a4faabc97b0fa965fdb430ec8ba05cd7` (unchanged).

## Delta and reuse

The 121 signals comprise **83 new, 9 updated, and 29 exact repeats** compared
with all assessed history: dependencies 0/0/2, platforms 72/0/11, and peers
11/9/16. Updated markers are the same peer issues or pull requests with newer
update timestamps.

Since the December 11 assessment, main changed only for the 0.6.0 release:
package version and release metadata, CLI presentation, changelogs, and resolved
demo/example metadata. Provider runtime, security architecture, platform
implementation, tests, the Go reference, and dependency versions relevant to
these signals are unchanged. Exact repeats therefore retain their prior
mechanism-specific dispositions. The large new platform delta comes from the
watcher discovering the current Android bulletin and an expanded set of public
Linux distribution advisories; it is not a dependency graph change.

## Dependencies — repeated dispositions remain current

- **GO-2026-5932 — not applicable to reachable imports.** The advisory is
  scoped to unmaintained OpenPGP packages. Keybay's nonshipping Go reference
  imports ChaCha20-Poly1305 and no affected OpenPGP package; its tests pass.
- **dbus 0.8.1 — no current Keybay repair established.** The release fails
  calls after a failed connection instead of hanging and reports subscription
  errors. Keybay remains exactly pinned to 0.7.15, restricts the transport to a
  local Unix session bus, acknowledges subscription setup, propagates
  asynchronous subscription failures, and places one total deadline around
  operation and cleanup. No unbounded provider path was found.

The live advisory and changelog, resolved imports, current Linux transport, and
relevant tests were examined.

## Platforms — Flatpak qualification action; no Keybay code defect found

- **Flatpak confinement — public action #148.** Twenty-two new Flatpak records
  include public sandbox escapes and host-integrity failures. In particular,
  CVE-2026-133845 can expose an unfiltered session-bus descriptor to a sandbox,
  and CVE-2026-34078/CVE-2026-90616 can expose arbitrary host files and host
  execution. Those host failures can defeat the conditional confinement behind
  Keybay's candidate `app-bound` Flatpak label; local fixed identity, grant
  checks, exact Secret Portal validation, domain separation, and no fallback
  cannot restore a bypassed sandbox boundary. Existing qualification is still
  valid only for its recorded functional setup (Ubuntu 24.04, Flatpak 1.14.6,
  XDG Desktop Portal 1.18.4), not as patched-host evidence for later public
  advisories. [Issue #148](https://github.com/danReynolds/keybay/issues/148)
  requires a distribution-backport-aware supported baseline, exact package
  receipts, documentation scoping, and a fresh native two-application lane.
  The action also covers three new portal-package advisories; they affect other
  portal interfaces, but patched portal packages belong in the same host
  baseline.
- **Native D-Bus records — availability only for Keybay's path.** Three new
  markers add the prior privileged-monitor crash class, a native-libdbus
  forged-signal-as-reply path, and daemon suppression of legitimate replies.
  Dart `dbus` dispatches signals separately from method-return/error replies,
  so the forged-reply mechanism does not transfer. A daemon that suppresses a
  reply can deny service, but Keybay's total deadlines bound the wait. Four
  exact repeated native D-Bus records retain their prior dispositions.
  Maintained distribution fixes remain required.
- **OpenSSL records — no matching vault/provider primitive.** Forty-three new
  distro records cover TLS/DTLS/QUIC state and resource handling, certificate
  and message parsing, specialized EVP cipher behavior, timing, and oversized
  inputs. Keybay's vault cryptography uses its bundled native implementation,
  Android uses JCA, and Linux provider transport is local Unix D-Bus; no cited
  affected OpenSSL path is a Keybay vault or provider operation. Host and
  Keypass/libfido2 closures still require maintained patched packages, but
  these records are not direct Dart dependency findings.
- **Android December bulletin — no new Keybay-specific trigger.** The bulletin
  covers Framework, System, media, cell broadcast, GPU, and vendor components
  and requires the December 5 patch level. It does not identify Android
  Keystore alias, `unlockedDeviceRequired`, key-continuity, or cleanup behavior.
  Existing issue #117 retains the residual native/physical qualification and
  alias-assurance work; this bulletin does not require a separate device run.
- **Apple and prior platform repeats — existing actions retained.** The four
  Apple groups still touch provider custody assumptions without establishing
  access to Keybay's exact login-Keychain item or signed Data Protection group;
  issue #76 remains the bounded updated-host qualification action. Prior
  Android and Linux markers retain their assessed mechanisms and limits.

The complete distro advisory set, Android and Apple bulletins, current
provider invariants, historical qualification scope, and public fixes were
examined. Public host bugs do not establish a separate undisclosed Keybay
vulnerability. The platform watcher succeeded.

## Peers — no additional transferable failure established

- **React Native Keychain Android #840/#841/#842/#843 and updated #837 —
  existing action only.** These cover transient lookup replacement, orphaned
  keys, failed-commit cleanup deleting committed keys, and nullable failure
  logging. Keybay performs definitive lookup, uses fixed rotation slots,
  authenticates before mutation, commits the store before retiring the old
  alias, rechecks authority before abort cleanup, and retains uncertain state
  rather than deleting it. Focused regressions cover false absence, post-rename
  failure, failed verification, and cleanup retry. Issue #117 remains the
  applicable native assurance action; no broader destructive path was found.
- **Apple update/accessibility signals — no matching read migration.** Flutter
  Secure Storage #1320 migrates item accessibility opportunistically on read,
  and React Native Keychain #821 updates exact accounts in place instead of
  delete/add. Keybay reads without policy migration and changes device access
  only through an explicit exact-item update or authenticated Android rotation.
  Flutter's iOS plugin-registration failure does not apply to Keybay's native
  FFI path. Existing Apple qualification #76 remains sufficient.
- **Windows and command-line Keychain signals — outside Keybay mechanisms.**
  Python/Go Windows duplicate and UTF-16 items are outside supported provider
  scope. Go keyring's macOS value-size report concerns `/usr/bin/security -i`;
  Keybay calls Security.framework directly and stores a bounded fixed root.
  Username enumeration is also outside Keybay's fixed provider addressing and
  encrypted-record enumeration.
- **Build, example, dependency, and CI items — no runtime transfer.** The
  remaining Flutter, Go, Python, and Rust changes update Gradle, examples,
  workflows, dependencies, or packaging without establishing a shared Keybay
  runtime failure.

The complete new and updated public issue/PR bodies, relevant production
diffs, current provider/filesystem source, design invariants, and tests were
reviewed. No peer signal warrants another public issue, private advisory, or
physical-device run.

## Validation and limits

Focused current-source validation covers Android definitive lookup and
non-destructive rotation cleanup, Apple exact-item device-access behavior,
Secret Service and Secret Portal failure/lifetime handling, Flatpak identity
and no-fallback selection, and the nonshipping Go reference. The required
watcher format, analysis, Dart and Python watcher tests, workflow lint,
generated-summary review, publication plan, final diff scope, and raw-blob
verification are recorded by the publication procedure.

This assessment is monitoring evidence, not a release certificate. The new
Flatpak action is native Linux host qualification, not a mobile physical-device
trigger. Historical functional receipts do not establish resistance to later
public sandbox escapes. Synthetic, simulator, and hosted CI results do not
replace the physical Apple and Android qualification retained in #76 and #117.
Issue #132 remains a documentation alignment action, not evidence of a
provider vulnerability.
