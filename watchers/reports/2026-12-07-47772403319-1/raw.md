<!-- keybay-watcher-report: {"schema":1,"report_id":"github-47772403319-1","run_id":"47772403319","attempt":"1","event":"schedule","commit":"4b7a5a9f71e70b2e66b0cd290206f1977bc116e6","run_url":"https://github.com/danReynolds/keybay/actions/runs/47772403319","started_at":"2026-12-07T07:32:22.000Z","statuses":{"dependencies":"findings","platforms":"findings","peers":"findings"}} -->

# Raw security watcher report

This is immutable discovery output. A finding means “review this,” not “Keybay is vulnerable.”

- Report: [`github-47772403319-1`](https://github.com/danReynolds/keybay/actions/runs/47772403319) (attempt `1`)
- Started: `2026-12-07T07:32:22.000Z`
- Source commit: `4b7a5a9f71e70b2e66b0cd290206f1977bc116e6`
- GitHub event: `schedule`

## Dependencies

Sources: OSV against every committed lockfile, plus new releases of specifically reviewed dependencies.

Status: **findings**

- **Resolved dependency advisory: CVE-2026-140011**
  - Subjects: `Committed resolved dependency graph`
  - References: [CVE-2026-140011](https://osv.dev/vulnerability/CVE-2026-140011)
  - Marker: `keybay-dependency-osv-CVE-2026-140011`

- **Resolved dependency advisory: CVE-2026-140015**
  - Subjects: `Committed resolved dependency graph`
  - References: [CVE-2026-140015](https://osv.dev/vulnerability/CVE-2026-140015)
  - Marker: `keybay-dependency-osv-CVE-2026-140015`

- **Resolved dependency advisory: CVE-2026-140016**
  - Subjects: `Committed resolved dependency graph`
  - References: [CVE-2026-140016](https://osv.dev/vulnerability/CVE-2026-140016)
  - Marker: `keybay-dependency-osv-CVE-2026-140016`

- **Resolved dependency advisory: CVE-2026-142590**
  - Subjects: `Committed resolved dependency graph`
  - References: [CVE-2026-142590](https://osv.dev/vulnerability/CVE-2026-142590)
  - Marker: `keybay-dependency-osv-CVE-2026-142590`

- **Resolved dependency advisory: CVE-2026-142591**
  - Subjects: `Committed resolved dependency graph`
  - References: [CVE-2026-142591](https://osv.dev/vulnerability/CVE-2026-142591)
  - Marker: `keybay-dependency-osv-CVE-2026-142591`

- **Resolved dependency advisory: CVE-2026-142592**
  - Subjects: `Committed resolved dependency graph`
  - References: [CVE-2026-142592](https://osv.dev/vulnerability/CVE-2026-142592)
  - Marker: `keybay-dependency-osv-CVE-2026-142592`

- **Resolved dependency advisory: CVE-2026-142593**
  - Subjects: `Committed resolved dependency graph`
  - References: [CVE-2026-142593](https://osv.dev/vulnerability/CVE-2026-142593)
  - Marker: `keybay-dependency-osv-CVE-2026-142593`

- **Resolved dependency advisory: CVE-2026-142594**
  - Subjects: `Committed resolved dependency graph`
  - References: [CVE-2026-142594](https://osv.dev/vulnerability/CVE-2026-142594)
  - Marker: `keybay-dependency-osv-CVE-2026-142594`

- **Resolved dependency advisory: CVE-2026-144293**
  - Subjects: `Committed resolved dependency graph`
  - References: [CVE-2026-144293](https://osv.dev/vulnerability/CVE-2026-144293)
  - Marker: `keybay-dependency-osv-CVE-2026-144293`

- **Resolved dependency advisory: CVE-2026-144294**
  - Subjects: `Committed resolved dependency graph`
  - References: [CVE-2026-144294](https://osv.dev/vulnerability/CVE-2026-144294)
  - Marker: `keybay-dependency-osv-CVE-2026-144294`

- **Resolved dependency advisory: GO-2026-5932**
  - Subjects: `Committed resolved dependency graph`
  - References: [GO-2026-5932](https://osv.dev/vulnerability/GO-2026-5932)
  - Marker: `keybay-dependency-osv-GO-2026-5932`

- **Reviewed dependency release: dbus 0.8.1**
  - Subjects: `Pub/dbus: reviewed 0.7.15; published 0.8.1`
  - References: [Pub/dbus](https://pub.dev/packages/dbus)
  - Marker: `keybay-dependency-release-pub-dbus-0.8.1`

- **Reviewed dependency release: keypass 0.1.0-dev.3**
  - Subjects: `Pub/keypass: reviewed 0.1.0-dev.2; published 0.1.0-dev.3`
  - References: [Pub/keypass](https://pub.dev/packages/keypass)
  - Marker: `keybay-dependency-release-pub-keypass-0.1.0-dev.3`

## Platforms

Sources: Apple security releases, Android security bulletins, and narrow Linux credential-provider advisories.

Status: **findings**

- **Android platform advisory triage: 2026-09-01**
  - Subjects: `Android Security Bulletin 2026-09-01`
  - References: [Android Security Bulletin 2026-09-01](https://source.android.com/docs/security/bulletin/2026/2026-09-01)
  - Marker: `keybay-platform-android-2026-09-01`

- **Android platform advisory triage: 2026-10-01**
  - Subjects: `Android Security Bulletin 2026-10-01`
  - References: [Android Security Bulletin 2026-10-01](https://source.android.com/docs/security/bulletin/2026/2026-10-01)
  - Marker: `keybay-platform-android-2026-10-01`

- **Android platform advisory triage: 2026-11-01**
  - Subjects: `Android Security Bulletin 2026-11-01`
  - References: [Android Security Bulletin 2026-11-01](https://source.android.com/docs/security/bulletin/2026/2026-11-01)
  - Marker: `keybay-platform-android-2026-11-01`

- **Apple platform advisory triage: 2026-09-14**
  - Subjects: `iOS 26.7 and iPadOS 26.7`, `iOS 27 and iPadOS 27`, `macOS Golden Gate 27`, `macOS Sequoia 15.8`, `macOS Tahoe 26.7`
  - References: [iOS 26.7 and iPadOS 26.7](https://support.apple.com/en-us/149041), [iOS 27 and iPadOS 27](https://support.apple.com/en-us/149034), [macOS Golden Gate 27](https://support.apple.com/en-us/149035), [macOS Sequoia 15.8](https://support.apple.com/en-us/149043), [macOS Tahoe 26.7](https://support.apple.com/en-us/149042)
  - Marker: `keybay-platform-apple-2026-09-14-c7dfdd14254e`

- **Apple platform advisory triage: 2026-09-28**
  - Subjects: `iOS 26.7.1 and iPadOS 26.7.1`, `macOS Sequoia 15.8.1`, `macOS Tahoe 26.7.1`
  - References: [iOS 26.7.1 and iPadOS 26.7.1](https://support.apple.com/en-us/149226), [macOS Sequoia 15.8.1](https://support.apple.com/en-us/149229), [macOS Tahoe 26.7.1](https://support.apple.com/en-us/149228)
  - Marker: `keybay-platform-apple-2026-09-28-30eb9ecf1ec4`

- **Apple platform advisory triage: 2026-10-26**
  - Subjects: `iOS 18.7.11 and iPadOS 18.7.11`, `iOS 26.7.2 and iPadOS 26.7.2`, `iOS 27.2 and iPadOS 27.2`, `macOS Golden Gate 27.2`, `macOS Sequoia 15.8.2`, `macOS Tahoe 26.7.2`
  - References: [iOS 18.7.11 and iPadOS 18.7.11](https://support.apple.com/en-us/149225), [iOS 26.7.2 and iPadOS 26.7.2](https://support.apple.com/en-us/149227), [iOS 27.2 and iPadOS 27.2](https://support.apple.com/en-us/149230), [macOS Golden Gate 27.2](https://support.apple.com/en-us/149521), [macOS Sequoia 15.8.2](https://support.apple.com/en-us/149523), [macOS Tahoe 26.7.2](https://support.apple.com/en-us/149522)
  - Marker: `keybay-platform-apple-2026-10-26-c0acde70aefe`

- **Apple platform advisory triage: 2026-11-09**
  - Subjects: `iOS 18.7.12 and iPadOS 18.7.12`, `iOS 26.7.3 and iPadOS 26.7.3`, `iOS 27.2.1 and iPadOS 27.2.1`, `macOS Golden Gate 27.2.1`, `macOS Sequoia 15.8.3`, `macOS Tahoe 26.7.3`
  - References: [iOS 18.7.12 and iPadOS 18.7.12](https://support.apple.com/en-us/149717), [iOS 26.7.3 and iPadOS 26.7.3](https://support.apple.com/en-us/149716), [iOS 27.2.1 and iPadOS 27.2.1](https://support.apple.com/en-us/149715), [macOS Golden Gate 27.2.1](https://support.apple.com/en-us/149718), [macOS Sequoia 15.8.3](https://support.apple.com/en-us/149720), [macOS Tahoe 26.7.3](https://support.apple.com/en-us/149719)
  - Marker: `keybay-platform-apple-2026-11-09-e00651e9d810`

- **Linux credential-platform advisory triage: CVE-2026-120749**
  - Subjects: `Debian/dbus`, `Ubuntu/dbus`
  - References: [DEBIAN-CVE-2026-120749](https://osv.dev/vulnerability/DEBIAN-CVE-2026-120749), [UBUNTU-CVE-2026-120749](https://osv.dev/vulnerability/UBUNTU-CVE-2026-120749)
  - Marker: `keybay-platform-linux-CVE-2026-120749`

- **Linux credential-platform advisory triage: CVE-2026-128885**
  - Subjects: `Debian/dbus`
  - References: [DEBIAN-CVE-2026-128885](https://osv.dev/vulnerability/DEBIAN-CVE-2026-128885)
  - Marker: `keybay-platform-linux-CVE-2026-128885`

- **Linux credential-platform advisory triage: CVE-2026-128886**
  - Subjects: `Debian/dbus`, `Ubuntu/dbus`
  - References: [DEBIAN-CVE-2026-128886](https://osv.dev/vulnerability/DEBIAN-CVE-2026-128886), [UBUNTU-CVE-2026-128886](https://osv.dev/vulnerability/UBUNTU-CVE-2026-128886)
  - Marker: `keybay-platform-linux-CVE-2026-128886`

- **Linux credential-platform advisory triage: CVE-2026-128987**
  - Subjects: `Debian/dbus`, `Ubuntu/dbus`
  - References: [DEBIAN-CVE-2026-128987](https://osv.dev/vulnerability/DEBIAN-CVE-2026-128987), [UBUNTU-CVE-2026-128987](https://osv.dev/vulnerability/UBUNTU-CVE-2026-128987)
  - Marker: `keybay-platform-linux-CVE-2026-128987`

## Peers

Sources: OSV advisories and recent GitHub issues, pull requests, and releases for the defined peer set.

Status: **findings**

- **Peer issue: Android: biometric key permanently invalidated after enrollment change cannot be recovered or deleted when requireBiometricsPerOperation is true**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [issue 1285](https://github.com/juliansteenbakker/flutter_secure_storage/issues/1285)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-issue-1285-1796548607000`

- **Peer issue: feat(android): an option to commit `delete` and `deleteAll` before they return**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [issue 1318](https://github.com/juliansteenbakker/flutter_secure_storage/issues/1318)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-issue-1318-1796422035000`

- **Peer pull-request: chore(deps): bump the example-android group across 1 directory with 3 updates**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1295](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1295)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1295-1796203461000`

- **Peer pull-request: chore(deps): bump the github-actions group across 1 directory with 2 updates**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1310](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1310)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1310-1796203408000`

- **Peer pull-request: deps: bump gradle-wrapper from 9.7.1 to 9.9.1 in /flutter\_secure\_storage/android**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1311](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1311)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1311-1796203370000`

- **Peer pull-request: deps: bump gradle-wrapper from 9.7.1 to 9.9.2 in /flutter\_secure\_storage/android**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1317](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1317)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1317-1796203361000`

- **Peer issue: Log error on app open: Rejecting re-init on previously-failed class com.it\_nomads.fluttersecurestorage.FlutterSecureStorage**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [issue 1276](https://github.com/juliansteenbakker/flutter_secure_storage/issues/1276)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-issue-1276-1796147668000`

- **Peer pull-request: fix(windows): do not treat read failures as an empty store in load**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1316](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1316)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1316-1796058412000`

- **Peer issue: \[Windows\] A failed read during write() saves a map with only the new key, erasing every other value**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [issue 1315](https://github.com/juliansteenbakker/flutter_secure_storage/issues/1315)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-issue-1315-1796057677000`

- **Peer pull-request: fix(linux): verify keyring stores and surface rejected libsecret calls**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1290](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1290)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1290-1795896513000`

- **Peer pull-request: chore(develop): release flutter\_secure\_storage 11.2.1**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1304](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1304)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1304-1795881712000`

- **Peer pull-request: deps: bump com.google.crypto.tink:tink-android from 1.23.0 to 1.24.0 in /flutter\_secure\_storage/android**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1301](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1301)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1301-1795870758000`

- **Peer issue: requireBiometricsPerOperation: true  is ignored after a cipher migration —  storageCipher  stays cached for the process**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [issue 1303](https://github.com/juliansteenbakker/flutter_secure_storage/issues/1303)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-issue-1303-1795691067000`

- **Peer pull-request: deps: bump org.robolectric:robolectric from 4.17 to 4.18.1 in /flutter\_secure\_storage/android**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1314](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1314)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1314-1795598557000`

- **Peer pull-request: Implement get\_credential for the macOS Keychain**
  - Subjects: `jaraco/keyring`
  - References: [pull-request 789](https://github.com/jaraco/keyring/pull/789)
  - Marker: `keybay-peer-github-jaraco/keyring-pull-request-789-1796408490000`

- **Peer pull-request: Document how to re-enable keyring**
  - Subjects: `jaraco/keyring`
  - References: [pull-request 790](https://github.com/jaraco/keyring/pull/790)
  - Marker: `keybay-peer-github-jaraco/keyring-pull-request-790-1796378937000`

- **Peer pull-request: Add XDG Desktop Portal Secret backend for sandboxed Linux environments (Flatpak/Snap)**
  - Subjects: `jaraco/keyring`
  - References: [pull-request 776](https://github.com/jaraco/keyring/pull/776)
  - Marker: `keybay-peer-github-jaraco/keyring-pull-request-776-1796350097000`

- **Peer pull-request: fix: compare EnvironCredential only with credentials**
  - Subjects: `jaraco/keyring`
  - References: [pull-request 788](https://github.com/jaraco/keyring/pull/788)
  - Marker: `keybay-peer-github-jaraco/keyring-pull-request-788-1795742517000`

- **Peer pull-request: Document options for using keyring under WSL.**
  - Subjects: `jaraco/keyring`
  - References: [pull-request 787](https://github.com/jaraco/keyring/pull/787)
  - Marker: `keybay-peer-github-jaraco/keyring-pull-request-787-1795471935000`

- **Peer pull-request: Document keyring-pybridge as a third-party backend for WSL.**
  - Subjects: `jaraco/keyring`
  - References: [pull-request 786](https://github.com/jaraco/keyring/pull/786)
  - Marker: `keybay-peer-github-jaraco/keyring-pull-request-786-1795471927000`

- **Peer pull-request: fix(android): preserve Keystore keys on failed credential access**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 837](https://github.com/oblador/react-native-keychain/pull/837)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-837-1796560485000`

- **Peer pull-request: docs: link to nitro-keychain for NitroUI apps**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 839](https://github.com/oblador/react-native-keychain/pull/839)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-839-1796558618000`

- **Peer pull-request: fix(docs): align the header and share the package branding with the README**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 838](https://github.com/oblador/react-native-keychain/pull/838)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-838-1796557949000`

- **Peer pull-request: fix(android): Use CryptoObject to prevent UserNotAuthenticatedException**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 788](https://github.com/oblador/react-native-keychain/pull/788)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-788-1795795390000`

- **Peer pull-request: feat: add authenticationFreshness option to force a fresh auth prompt on read**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 798](https://github.com/oblador/react-native-keychain/pull/798)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-798-1795683065000`

- **Peer pull-request: fix(windows): decode UTF-16 secrets written by cmdkey and other tools**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 165](https://github.com/zalando/go-keyring/pull/165)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-165-1796573321000`

- **Peer pull-request: build(deps): bump github.com/godbus/dbus/v5 from 5.2.2 to 5.2.4 in the all-go-mod-patch-and-minor group across 1 directory**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 160](https://github.com/zalando/go-keyring/pull/160)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-160-1796344934000`

- **Peer issue: Secret Service: handlePrompt never removes its signal channel, and takes the first signal of any kind**
  - Subjects: `zalando/go-keyring`
  - References: [issue 168](https://github.com/zalando/go-keyring/issues/168)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-168-1796261846000`

- **Peer pull-request: keyring: propagate Unix user-enumeration errors**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 167](https://github.com/zalando/go-keyring/pull/167)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-167-1796159021000`

- **Peer pull-request: build(deps): bump actions/setup-go from 7.0.0 to 7.1.0**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 166](https://github.com/zalando/go-keyring/pull/166)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-166-1796158527000`

- **Peer issue: Secret Service: dismissed prompts are not treated as errors**
  - Subjects: `zalando/go-keyring`
  - References: [issue 161](https://github.com/zalando/go-keyring/issues/161)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-161-1795773445000`

- **Peer issue: probably a bug and should be a `name` instead**
  - Subjects: `zalando/go-keyring`
  - References: [issue 164](https://github.com/zalando/go-keyring/issues/164)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-164-1795650087000`

- **Peer pull-request: ci: pin vmactions/freebsd-vm to a commit SHA**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 163](https://github.com/zalando/go-keyring/pull/163)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-163-1795558240000`

- **Peer pull-request: Bump the github-actions group with 2 updates**
  - Subjects: `open-source-cooperative/keyring-rs`
  - References: [pull-request 385](https://github.com/open-source-cooperative/keyring-rs/pull/385)
  - Marker: `keybay-peer-github-open-source-cooperative/keyring-rs-pull-request-385-1796342119000`

- **Peer issue: Move all keystore implementations to features**
  - Subjects: `open-source-cooperative/keyring-rs`
  - References: [issue 322](https://github.com/open-source-cooperative/keyring-rs/issues/322)
  - Marker: `keybay-peer-github-open-source-cooperative/keyring-rs-issue-322-1796078701000`

- **Peer pull-request: Begin prep of v5**
  - Subjects: `open-source-cooperative/keyring-rs`
  - References: [pull-request 384](https://github.com/open-source-cooperative/keyring-rs/pull/384)
  - Marker: `keybay-peer-github-open-source-cooperative/keyring-rs-pull-request-384-1796072166000`

- **Peer pull-request: Bump taiki-e/install-action from 2.90.3 to 2.90.6 in the github-actions group**
  - Subjects: `open-source-cooperative/keyring-rs`
  - References: [pull-request 383](https://github.com/open-source-cooperative/keyring-rs/pull/383)
  - Marker: `keybay-peer-github-open-source-cooperative/keyring-rs-pull-request-383-1796070206000`

- **Peer pull-request: Feature gate the db-sqlite keystore**
  - Subjects: `open-source-cooperative/keyring-rs`
  - References: [pull-request 362](https://github.com/open-source-cooperative/keyring-rs/pull/362)
  - Marker: `keybay-peer-github-open-source-cooperative/keyring-rs-pull-request-362-1795460105000`
