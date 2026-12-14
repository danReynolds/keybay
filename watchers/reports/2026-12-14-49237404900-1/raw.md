<!-- keybay-watcher-report: {"schema":1,"report_id":"github-49237404900-1","run_id":"49237404900","attempt":"1","event":"schedule","commit":"8f5ae1a4ea3ad5aece5f89908f98b07153ca2ae7","run_url":"https://github.com/danReynolds/keybay/actions/runs/49237404900","started_at":"2026-12-14T07:43:06.000Z","statuses":{"dependencies":"findings","platforms":"findings","peers":"findings"}} -->

# Raw security watcher report

This is immutable discovery output. A finding means “review this,” not “Keybay is vulnerable.”

- Report: [`github-49237404900-1`](https://github.com/danReynolds/keybay/actions/runs/49237404900) (attempt `1`)
- Started: `2026-12-14T07:43:06.000Z`
- Source commit: `8f5ae1a4ea3ad5aece5f89908f98b07153ca2ae7`
- GitHub event: `schedule`

## Dependencies

Sources: OSV against every committed lockfile, plus new releases of specifically reviewed dependencies.

Status: **findings**

- **Resolved dependency advisory: GO-2026-5932**
  - Subjects: `Committed resolved dependency graph`
  - References: [GO-2026-5932](https://osv.dev/vulnerability/GO-2026-5932)
  - Marker: `keybay-dependency-osv-GO-2026-5932`

- **Reviewed dependency release: dbus 0.8.1**
  - Subjects: `Pub/dbus: reviewed 0.7.15; published 0.8.1`
  - References: [Pub/dbus](https://pub.dev/packages/dbus)
  - Marker: `keybay-dependency-release-pub-dbus-0.8.1`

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

- **Android platform advisory triage: 2026-12-01**
  - Subjects: `Android Security Bulletin 2026-12-01`
  - References: [Android Security Bulletin 2026-12-01](https://source.android.com/docs/security/bulletin/2026/2026-12-01)
  - Marker: `keybay-platform-android-2026-12-01`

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

- **Linux credential-platform advisory triage: CVE-2023-34969**
  - Subjects: `Ubuntu/dbus`
  - References: [USN-9549-1](https://osv.dev/vulnerability/USN-9549-1), [USN-9728-2](https://osv.dev/vulnerability/USN-9728-2)
  - Marker: `keybay-platform-linux-CVE-2023-34969`

- **Linux credential-platform advisory triage: CVE-2024-2511**
  - Subjects: `Ubuntu/openssl`
  - References: [USN-8678-2](https://osv.dev/vulnerability/USN-8678-2)
  - Marker: `keybay-platform-linux-CVE-2024-2511`

- **Linux credential-platform advisory triage: CVE-2026-107493**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-107493](https://osv.dev/vulnerability/DEBIAN-CVE-2026-107493), [DSA-6682-1](https://osv.dev/vulnerability/DSA-6682-1), [UBUNTU-CVE-2026-107493](https://osv.dev/vulnerability/UBUNTU-CVE-2026-107493), [USN-9466-1](https://osv.dev/vulnerability/USN-9466-1)
  - Marker: `keybay-platform-linux-CVE-2026-107493`

- **Linux credential-platform advisory triage: CVE-2026-107494**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-107494](https://osv.dev/vulnerability/DEBIAN-CVE-2026-107494), [UBUNTU-CVE-2026-107494](https://osv.dev/vulnerability/UBUNTU-CVE-2026-107494)
  - Marker: `keybay-platform-linux-CVE-2026-107494`

- **Linux credential-platform advisory triage: CVE-2026-107496**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-107496](https://osv.dev/vulnerability/DEBIAN-CVE-2026-107496), [UBUNTU-CVE-2026-107496](https://osv.dev/vulnerability/UBUNTU-CVE-2026-107496)
  - Marker: `keybay-platform-linux-CVE-2026-107496`

- **Linux credential-platform advisory triage: CVE-2026-120665**
  - Subjects: `Ubuntu/openssl`
  - References: [UBUNTU-CVE-2026-120665](https://osv.dev/vulnerability/UBUNTU-CVE-2026-120665)
  - Marker: `keybay-platform-linux-CVE-2026-120665`

- **Linux credential-platform advisory triage: CVE-2026-120666**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-120666](https://osv.dev/vulnerability/DEBIAN-CVE-2026-120666), [UBUNTU-CVE-2026-120666](https://osv.dev/vulnerability/UBUNTU-CVE-2026-120666)
  - Marker: `keybay-platform-linux-CVE-2026-120666`

- **Linux credential-platform advisory triage: CVE-2026-120667**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-120667](https://osv.dev/vulnerability/DEBIAN-CVE-2026-120667), [UBUNTU-CVE-2026-120667](https://osv.dev/vulnerability/UBUNTU-CVE-2026-120667)
  - Marker: `keybay-platform-linux-CVE-2026-120667`

- **Linux credential-platform advisory triage: CVE-2026-120749**
  - Subjects: `Debian/dbus`, `Ubuntu/dbus`
  - References: [DEBIAN-CVE-2026-120749](https://osv.dev/vulnerability/DEBIAN-CVE-2026-120749), [DLA-4972-1](https://osv.dev/vulnerability/DLA-4972-1), [DSA-6692-1](https://osv.dev/vulnerability/DSA-6692-1), [UBUNTU-CVE-2026-120749](https://osv.dev/vulnerability/UBUNTU-CVE-2026-120749), [USN-9728-1](https://osv.dev/vulnerability/USN-9728-1)
  - Marker: `keybay-platform-linux-CVE-2026-120749`

- **Linux credential-platform advisory triage: CVE-2026-121481**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-121481](https://osv.dev/vulnerability/DEBIAN-CVE-2026-121481), [UBUNTU-CVE-2026-121481](https://osv.dev/vulnerability/UBUNTU-CVE-2026-121481)
  - Marker: `keybay-platform-linux-CVE-2026-121481`

- **Linux credential-platform advisory triage: CVE-2026-121482**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-121482](https://osv.dev/vulnerability/DEBIAN-CVE-2026-121482), [UBUNTU-CVE-2026-121482](https://osv.dev/vulnerability/UBUNTU-CVE-2026-121482)
  - Marker: `keybay-platform-linux-CVE-2026-121482`

- **Linux credential-platform advisory triage: CVE-2026-123780**
  - Subjects: `Ubuntu/openssl`
  - References: [UBUNTU-CVE-2026-123780](https://osv.dev/vulnerability/UBUNTU-CVE-2026-123780)
  - Marker: `keybay-platform-linux-CVE-2026-123780`

- **Linux credential-platform advisory triage: CVE-2026-124709**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-124709](https://osv.dev/vulnerability/DEBIAN-CVE-2026-124709), [UBUNTU-CVE-2026-124709](https://osv.dev/vulnerability/UBUNTU-CVE-2026-124709)
  - Marker: `keybay-platform-linux-CVE-2026-124709`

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

- **Linux credential-platform advisory triage: CVE-2026-133842**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-133842](https://osv.dev/vulnerability/DEBIAN-CVE-2026-133842), [DSA-6655-1](https://osv.dev/vulnerability/DSA-6655-1), [UBUNTU-CVE-2026-133842](https://osv.dev/vulnerability/UBUNTU-CVE-2026-133842)
  - Marker: `keybay-platform-linux-CVE-2026-133842`

- **Linux credential-platform advisory triage: CVE-2026-133845**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-133845](https://osv.dev/vulnerability/DEBIAN-CVE-2026-133845), [UBUNTU-CVE-2026-133845](https://osv.dev/vulnerability/UBUNTU-CVE-2026-133845)
  - Marker: `keybay-platform-linux-CVE-2026-133845`

- **Linux credential-platform advisory triage: CVE-2026-143951**
  - Subjects: `Debian/dbus`, `Ubuntu/dbus`
  - References: [DEBIAN-CVE-2026-143951](https://osv.dev/vulnerability/DEBIAN-CVE-2026-143951), [UBUNTU-CVE-2026-143951](https://osv.dev/vulnerability/UBUNTU-CVE-2026-143951)
  - Marker: `keybay-platform-linux-CVE-2026-143951`

- **Linux credential-platform advisory triage: CVE-2026-143952**
  - Subjects: `Debian/dbus`, `Ubuntu/dbus`
  - References: [DEBIAN-CVE-2026-143952](https://osv.dev/vulnerability/DEBIAN-CVE-2026-143952), [UBUNTU-CVE-2026-143952](https://osv.dev/vulnerability/UBUNTU-CVE-2026-143952)
  - Marker: `keybay-platform-linux-CVE-2026-143952`

- **Linux credential-platform advisory triage: CVE-2026-14456**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DSA-6465-1](https://osv.dev/vulnerability/DSA-6465-1), [USN-8678-1](https://osv.dev/vulnerability/USN-8678-1)
  - Marker: `keybay-platform-linux-CVE-2026-14456`

- **Linux credential-platform advisory triage: CVE-2026-14457**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-14457](https://osv.dev/vulnerability/DEBIAN-CVE-2026-14457), [UBUNTU-CVE-2026-14457](https://osv.dev/vulnerability/UBUNTU-CVE-2026-14457)
  - Marker: `keybay-platform-linux-CVE-2026-14457`

- **Linux credential-platform advisory triage: CVE-2026-18798**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-18798](https://osv.dev/vulnerability/DEBIAN-CVE-2026-18798), [UBUNTU-CVE-2026-18798](https://osv.dev/vulnerability/UBUNTU-CVE-2026-18798)
  - Marker: `keybay-platform-linux-CVE-2026-18798`

- **Linux credential-platform advisory triage: CVE-2026-34078**
  - Subjects: `Ubuntu/flatpak`
  - References: [USN-8741-1](https://osv.dev/vulnerability/USN-8741-1)
  - Marker: `keybay-platform-linux-CVE-2026-34078`

- **Linux credential-platform advisory triage: CVE-2026-35189**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-35189](https://osv.dev/vulnerability/DEBIAN-CVE-2026-35189), [DLA-4859-1](https://osv.dev/vulnerability/DLA-4859-1), [DSA-6531-1](https://osv.dev/vulnerability/DSA-6531-1), [UBUNTU-CVE-2026-35189](https://osv.dev/vulnerability/UBUNTU-CVE-2026-35189), [USN-8847-1](https://osv.dev/vulnerability/USN-8847-1), [USN-8847-2](https://osv.dev/vulnerability/USN-8847-2)
  - Marker: `keybay-platform-linux-CVE-2026-35189`

- **Linux credential-platform advisory triage: CVE-2026-35190**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-35190](https://osv.dev/vulnerability/DEBIAN-CVE-2026-35190), [UBUNTU-CVE-2026-35190](https://osv.dev/vulnerability/UBUNTU-CVE-2026-35190)
  - Marker: `keybay-platform-linux-CVE-2026-35190`

- **Linux credential-platform advisory triage: CVE-2026-35191**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-35191](https://osv.dev/vulnerability/DEBIAN-CVE-2026-35191), [UBUNTU-CVE-2026-35191](https://osv.dev/vulnerability/UBUNTU-CVE-2026-35191)
  - Marker: `keybay-platform-linux-CVE-2026-35191`

- **Linux credential-platform advisory triage: CVE-2026-42767**
  - Subjects: `Debian/openssl`
  - References: [DLA-4795-1](https://osv.dev/vulnerability/DLA-4795-1)
  - Marker: `keybay-platform-linux-CVE-2026-42767`

- **Linux credential-platform advisory triage: CVE-2026-42772**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-42772](https://osv.dev/vulnerability/DEBIAN-CVE-2026-42772), [UBUNTU-CVE-2026-42772](https://osv.dev/vulnerability/UBUNTU-CVE-2026-42772), [USN-8861-1](https://osv.dev/vulnerability/USN-8861-1)
  - Marker: `keybay-platform-linux-CVE-2026-42772`

- **Linux credential-platform advisory triage: CVE-2026-54872**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-54872](https://osv.dev/vulnerability/DEBIAN-CVE-2026-54872), [UBUNTU-CVE-2026-54872](https://osv.dev/vulnerability/UBUNTU-CVE-2026-54872)
  - Marker: `keybay-platform-linux-CVE-2026-54872`

- **Linux credential-platform advisory triage: CVE-2026-54873**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-54873](https://osv.dev/vulnerability/DEBIAN-CVE-2026-54873), [UBUNTU-CVE-2026-54873](https://osv.dev/vulnerability/UBUNTU-CVE-2026-54873)
  - Marker: `keybay-platform-linux-CVE-2026-54873`

- **Linux credential-platform advisory triage: CVE-2026-54874**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-54874](https://osv.dev/vulnerability/DEBIAN-CVE-2026-54874), [UBUNTU-CVE-2026-54874](https://osv.dev/vulnerability/UBUNTU-CVE-2026-54874)
  - Marker: `keybay-platform-linux-CVE-2026-54874`

- **Linux credential-platform advisory triage: CVE-2026-54875**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-54875](https://osv.dev/vulnerability/DEBIAN-CVE-2026-54875), [UBUNTU-CVE-2026-54875](https://osv.dev/vulnerability/UBUNTU-CVE-2026-54875)
  - Marker: `keybay-platform-linux-CVE-2026-54875`

- **Linux credential-platform advisory triage: CVE-2026-55888**
  - Subjects: `Debian/xdg-desktop-portal`, `Ubuntu/xdg-desktop-portal`
  - References: [DEBIAN-CVE-2026-55888](https://osv.dev/vulnerability/DEBIAN-CVE-2026-55888), [UBUNTU-CVE-2026-55888](https://osv.dev/vulnerability/UBUNTU-CVE-2026-55888)
  - Marker: `keybay-platform-linux-CVE-2026-55888`

- **Linux credential-platform advisory triage: CVE-2026-55889**
  - Subjects: `Debian/xdg-desktop-portal`, `Ubuntu/xdg-desktop-portal`
  - References: [DEBIAN-CVE-2026-55889](https://osv.dev/vulnerability/DEBIAN-CVE-2026-55889), [UBUNTU-CVE-2026-55889](https://osv.dev/vulnerability/UBUNTU-CVE-2026-55889)
  - Marker: `keybay-platform-linux-CVE-2026-55889`

- **Linux credential-platform advisory triage: CVE-2026-63072**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-63072](https://osv.dev/vulnerability/DEBIAN-CVE-2026-63072), [UBUNTU-CVE-2026-63072](https://osv.dev/vulnerability/UBUNTU-CVE-2026-63072)
  - Marker: `keybay-platform-linux-CVE-2026-63072`

- **Linux credential-platform advisory triage: CVE-2026-63073**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-63073](https://osv.dev/vulnerability/DEBIAN-CVE-2026-63073), [UBUNTU-CVE-2026-63073](https://osv.dev/vulnerability/UBUNTU-CVE-2026-63073)
  - Marker: `keybay-platform-linux-CVE-2026-63073`

- **Linux credential-platform advisory triage: CVE-2026-63074**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-63074](https://osv.dev/vulnerability/DEBIAN-CVE-2026-63074), [UBUNTU-CVE-2026-63074](https://osv.dev/vulnerability/UBUNTU-CVE-2026-63074)
  - Marker: `keybay-platform-linux-CVE-2026-63074`

- **Linux credential-platform advisory triage: CVE-2026-63075**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-63075](https://osv.dev/vulnerability/DEBIAN-CVE-2026-63075), [UBUNTU-CVE-2026-63075](https://osv.dev/vulnerability/UBUNTU-CVE-2026-63075)
  - Marker: `keybay-platform-linux-CVE-2026-63075`

- **Linux credential-platform advisory triage: CVE-2026-63076**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-63076](https://osv.dev/vulnerability/DEBIAN-CVE-2026-63076), [UBUNTU-CVE-2026-63076](https://osv.dev/vulnerability/UBUNTU-CVE-2026-63076)
  - Marker: `keybay-platform-linux-CVE-2026-63076`

- **Linux credential-platform advisory triage: CVE-2026-72897**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-72897](https://osv.dev/vulnerability/DEBIAN-CVE-2026-72897), [UBUNTU-CVE-2026-72897](https://osv.dev/vulnerability/UBUNTU-CVE-2026-72897)
  - Marker: `keybay-platform-linux-CVE-2026-72897`

- **Linux credential-platform advisory triage: CVE-2026-75803**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-75803](https://osv.dev/vulnerability/DEBIAN-CVE-2026-75803), [UBUNTU-CVE-2026-75803](https://osv.dev/vulnerability/UBUNTU-CVE-2026-75803), [USN-8678-3](https://osv.dev/vulnerability/USN-8678-3)
  - Marker: `keybay-platform-linux-CVE-2026-75803`

- **Linux credential-platform advisory triage: CVE-2026-75804**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-75804](https://osv.dev/vulnerability/DEBIAN-CVE-2026-75804), [UBUNTU-CVE-2026-75804](https://osv.dev/vulnerability/UBUNTU-CVE-2026-75804)
  - Marker: `keybay-platform-linux-CVE-2026-75804`

- **Linux credential-platform advisory triage: CVE-2026-75805**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-75805](https://osv.dev/vulnerability/DEBIAN-CVE-2026-75805), [UBUNTU-CVE-2026-75805](https://osv.dev/vulnerability/UBUNTU-CVE-2026-75805)
  - Marker: `keybay-platform-linux-CVE-2026-75805`

- **Linux credential-platform advisory triage: CVE-2026-75806**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-75806](https://osv.dev/vulnerability/DEBIAN-CVE-2026-75806), [UBUNTU-CVE-2026-75806](https://osv.dev/vulnerability/UBUNTU-CVE-2026-75806)
  - Marker: `keybay-platform-linux-CVE-2026-75806`

- **Linux credential-platform advisory triage: CVE-2026-76925**
  - Subjects: `Ubuntu/flatpak`
  - References: [UBUNTU-CVE-2026-76925](https://osv.dev/vulnerability/UBUNTU-CVE-2026-76925)
  - Marker: `keybay-platform-linux-CVE-2026-76925`

- **Linux credential-platform advisory triage: CVE-2026-77696**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-77696](https://osv.dev/vulnerability/DEBIAN-CVE-2026-77696), [UBUNTU-CVE-2026-77696](https://osv.dev/vulnerability/UBUNTU-CVE-2026-77696)
  - Marker: `keybay-platform-linux-CVE-2026-77696`

- **Linux credential-platform advisory triage: CVE-2026-84782**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-84782](https://osv.dev/vulnerability/DEBIAN-CVE-2026-84782), [UBUNTU-CVE-2026-84782](https://osv.dev/vulnerability/UBUNTU-CVE-2026-84782)
  - Marker: `keybay-platform-linux-CVE-2026-84782`

- **Linux credential-platform advisory triage: CVE-2026-84784**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-84784](https://osv.dev/vulnerability/DEBIAN-CVE-2026-84784), [UBUNTU-CVE-2026-84784](https://osv.dev/vulnerability/UBUNTU-CVE-2026-84784)
  - Marker: `keybay-platform-linux-CVE-2026-84784`

- **Linux credential-platform advisory triage: CVE-2026-84785**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-84785](https://osv.dev/vulnerability/DEBIAN-CVE-2026-84785), [UBUNTU-CVE-2026-84785](https://osv.dev/vulnerability/UBUNTU-CVE-2026-84785)
  - Marker: `keybay-platform-linux-CVE-2026-84785`

- **Linux credential-platform advisory triage: CVE-2026-84786**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-84786](https://osv.dev/vulnerability/DEBIAN-CVE-2026-84786), [UBUNTU-CVE-2026-84786](https://osv.dev/vulnerability/UBUNTU-CVE-2026-84786)
  - Marker: `keybay-platform-linux-CVE-2026-84786`

- **Linux credential-platform advisory triage: CVE-2026-88822**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-88822](https://osv.dev/vulnerability/DEBIAN-CVE-2026-88822), [UBUNTU-CVE-2026-88822](https://osv.dev/vulnerability/UBUNTU-CVE-2026-88822)
  - Marker: `keybay-platform-linux-CVE-2026-88822`

- **Linux credential-platform advisory triage: CVE-2026-88823**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-88823](https://osv.dev/vulnerability/DEBIAN-CVE-2026-88823), [UBUNTU-CVE-2026-88823](https://osv.dev/vulnerability/UBUNTU-CVE-2026-88823)
  - Marker: `keybay-platform-linux-CVE-2026-88823`

- **Linux credential-platform advisory triage: CVE-2026-90616**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-90616](https://osv.dev/vulnerability/DEBIAN-CVE-2026-90616), [DSA-6524-1](https://osv.dev/vulnerability/DSA-6524-1), [UBUNTU-CVE-2026-90616](https://osv.dev/vulnerability/UBUNTU-CVE-2026-90616)
  - Marker: `keybay-platform-linux-CVE-2026-90616`

- **Linux credential-platform advisory triage: CVE-2026-92162**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-92162](https://osv.dev/vulnerability/DEBIAN-CVE-2026-92162), [UBUNTU-CVE-2026-92162](https://osv.dev/vulnerability/UBUNTU-CVE-2026-92162)
  - Marker: `keybay-platform-linux-CVE-2026-92162`

- **Linux credential-platform advisory triage: CVE-2026-95690**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-95690](https://osv.dev/vulnerability/DEBIAN-CVE-2026-95690), [UBUNTU-CVE-2026-95690](https://osv.dev/vulnerability/UBUNTU-CVE-2026-95690)
  - Marker: `keybay-platform-linux-CVE-2026-95690`

- **Linux credential-platform advisory triage: CVE-2026-95691**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-95691](https://osv.dev/vulnerability/DEBIAN-CVE-2026-95691), [UBUNTU-CVE-2026-95691](https://osv.dev/vulnerability/UBUNTU-CVE-2026-95691)
  - Marker: `keybay-platform-linux-CVE-2026-95691`

- **Linux credential-platform advisory triage: CVE-2026-95692**
  - Subjects: `Debian/openssl`, `Ubuntu/openssl`
  - References: [DEBIAN-CVE-2026-95692](https://osv.dev/vulnerability/DEBIAN-CVE-2026-95692), [UBUNTU-CVE-2026-95692](https://osv.dev/vulnerability/UBUNTU-CVE-2026-95692)
  - Marker: `keybay-platform-linux-CVE-2026-95692`

- **Linux credential-platform advisory triage: CVE-2026-96275**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-96275](https://osv.dev/vulnerability/DEBIAN-CVE-2026-96275), [UBUNTU-CVE-2026-96275](https://osv.dev/vulnerability/UBUNTU-CVE-2026-96275)
  - Marker: `keybay-platform-linux-CVE-2026-96275`

- **Linux credential-platform advisory triage: CVE-2026-96276**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-96276](https://osv.dev/vulnerability/DEBIAN-CVE-2026-96276), [UBUNTU-CVE-2026-96276](https://osv.dev/vulnerability/UBUNTU-CVE-2026-96276)
  - Marker: `keybay-platform-linux-CVE-2026-96276`

- **Linux credential-platform advisory triage: CVE-2026-96279**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-96279](https://osv.dev/vulnerability/DEBIAN-CVE-2026-96279), [UBUNTU-CVE-2026-96279](https://osv.dev/vulnerability/UBUNTU-CVE-2026-96279)
  - Marker: `keybay-platform-linux-CVE-2026-96279`

- **Linux credential-platform advisory triage: CVE-2026-96280**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-96280](https://osv.dev/vulnerability/DEBIAN-CVE-2026-96280), [UBUNTU-CVE-2026-96280](https://osv.dev/vulnerability/UBUNTU-CVE-2026-96280)
  - Marker: `keybay-platform-linux-CVE-2026-96280`

- **Linux credential-platform advisory triage: CVE-2026-96281**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-96281](https://osv.dev/vulnerability/DEBIAN-CVE-2026-96281), [UBUNTU-CVE-2026-96281](https://osv.dev/vulnerability/UBUNTU-CVE-2026-96281)
  - Marker: `keybay-platform-linux-CVE-2026-96281`

- **Linux credential-platform advisory triage: CVE-2026-96282**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-96282](https://osv.dev/vulnerability/DEBIAN-CVE-2026-96282), [UBUNTU-CVE-2026-96282](https://osv.dev/vulnerability/UBUNTU-CVE-2026-96282)
  - Marker: `keybay-platform-linux-CVE-2026-96282`

- **Linux credential-platform advisory triage: CVE-2026-96283**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-96283](https://osv.dev/vulnerability/DEBIAN-CVE-2026-96283), [UBUNTU-CVE-2026-96283](https://osv.dev/vulnerability/UBUNTU-CVE-2026-96283)
  - Marker: `keybay-platform-linux-CVE-2026-96283`

- **Linux credential-platform advisory triage: CVE-2026-96284**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-96284](https://osv.dev/vulnerability/DEBIAN-CVE-2026-96284), [UBUNTU-CVE-2026-96284](https://osv.dev/vulnerability/UBUNTU-CVE-2026-96284)
  - Marker: `keybay-platform-linux-CVE-2026-96284`

- **Linux credential-platform advisory triage: CVE-2026-96807**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-96807](https://osv.dev/vulnerability/DEBIAN-CVE-2026-96807), [UBUNTU-CVE-2026-96807](https://osv.dev/vulnerability/UBUNTU-CVE-2026-96807)
  - Marker: `keybay-platform-linux-CVE-2026-96807`

- **Linux credential-platform advisory triage: CVE-2026-96808**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-96808](https://osv.dev/vulnerability/DEBIAN-CVE-2026-96808), [UBUNTU-CVE-2026-96808](https://osv.dev/vulnerability/UBUNTU-CVE-2026-96808)
  - Marker: `keybay-platform-linux-CVE-2026-96808`

- **Linux credential-platform advisory triage: CVE-2026-97023**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-97023](https://osv.dev/vulnerability/DEBIAN-CVE-2026-97023), [UBUNTU-CVE-2026-97023](https://osv.dev/vulnerability/UBUNTU-CVE-2026-97023)
  - Marker: `keybay-platform-linux-CVE-2026-97023`

- **Linux credential-platform advisory triage: CVE-2026-97024**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-97024](https://osv.dev/vulnerability/DEBIAN-CVE-2026-97024), [UBUNTU-CVE-2026-97024](https://osv.dev/vulnerability/UBUNTU-CVE-2026-97024)
  - Marker: `keybay-platform-linux-CVE-2026-97024`

- **Linux credential-platform advisory triage: CVE-2026-97025**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-97025](https://osv.dev/vulnerability/DEBIAN-CVE-2026-97025), [UBUNTU-CVE-2026-97025](https://osv.dev/vulnerability/UBUNTU-CVE-2026-97025)
  - Marker: `keybay-platform-linux-CVE-2026-97025`

- **Linux credential-platform advisory triage: CVE-2026-97026**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-97026](https://osv.dev/vulnerability/DEBIAN-CVE-2026-97026), [UBUNTU-CVE-2026-97026](https://osv.dev/vulnerability/UBUNTU-CVE-2026-97026)
  - Marker: `keybay-platform-linux-CVE-2026-97026`

- **Linux credential-platform advisory triage: CVE-2026-97027**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-97027](https://osv.dev/vulnerability/DEBIAN-CVE-2026-97027), [UBUNTU-CVE-2026-97027](https://osv.dev/vulnerability/UBUNTU-CVE-2026-97027)
  - Marker: `keybay-platform-linux-CVE-2026-97027`

- **Linux credential-platform advisory triage: CVE-2026-97029**
  - Subjects: `Debian/flatpak`, `Ubuntu/flatpak`
  - References: [DEBIAN-CVE-2026-97029](https://osv.dev/vulnerability/DEBIAN-CVE-2026-97029), [UBUNTU-CVE-2026-97029](https://osv.dev/vulnerability/UBUNTU-CVE-2026-97029)
  - Marker: `keybay-platform-linux-CVE-2026-97029`

- **Linux credential-platform advisory triage: USN-8287-2**
  - Subjects: `Ubuntu/xdg-desktop-portal`
  - References: [USN-8287-2](https://osv.dev/vulnerability/USN-8287-2)
  - Marker: `keybay-platform-linux-USN-8287-2`

## Peers

Sources: OSV advisories and recent GitHub issues, pull requests, and releases for the defined peer set.

Status: **findings**

- **Peer issue: MissingPluginException IOS 27**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [issue 1283](https://github.com/juliansteenbakker/flutter_secure_storage/issues/1283)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-issue-1283-1797008220000`

- **Peer pull-request: feat(darwin): move items to the requested accessibility level on read**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1320](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1320)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1320-1796894720000`

- **Peer pull-request: chore(deps): bump the example-android group across 1 directory with 3 updates**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1295](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1295)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1295-1796808279000`

- **Peer pull-request: chore(deps): bump the github-actions group across 1 directory with 2 updates**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1310](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1310)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1310-1796808158000`

- **Peer pull-request: deps: bump gradle-wrapper from 9.7.1 to 9.9.2 in /flutter\_secure\_storage/android**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1317](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1317)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1317-1796808127000`

- **Peer pull-request: deps: bump gradle-wrapper from 9.7.1 to 9.9.3 in /flutter\_secure\_storage/android**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1319](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1319)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1319-1796808122000`

- **Peer issue: Android: biometric key permanently invalidated after enrollment change cannot be recovered or deleted when requireBiometricsPerOperation is true**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [issue 1285](https://github.com/juliansteenbakker/flutter_secure_storage/issues/1285)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-issue-1285-1796548607000`

- **Peer issue: feat(android): an option to commit `delete` and `deleteAll` before they return**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [issue 1318](https://github.com/juliansteenbakker/flutter_secure_storage/issues/1318)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-issue-1318-1796422035000`

- **Peer pull-request: deps: bump gradle-wrapper from 9.7.1 to 9.9.1 in /flutter\_secure\_storage/android**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1311](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1311)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1311-1796203370000`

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

- **Peer pull-request: Avoid duplicate Windows credentials for the same user**
  - Subjects: `jaraco/keyring`
  - References: [pull-request 791](https://github.com/jaraco/keyring/pull/791)
  - Marker: `keybay-peer-github-jaraco/keyring-pull-request-791-1797219826000`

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

- **Peer pull-request: fix(android): avoid null pointer exceptions when logging credential failures**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 843](https://github.com/oblador/react-native-keychain/pull/843)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-843-1797231706000`

- **Peer issue: Android: IOException cleanup can delete a committed key; has\* run unguarded**
  - Subjects: `oblador/react-native-keychain`
  - References: [issue 842](https://github.com/oblador/react-native-keychain/issues/842)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-issue-842-1797091423000`

- **Peer issue: Android: Keystore keys are orphaned when cleanup fails**
  - Subjects: `oblador/react-native-keychain`
  - References: [issue 841](https://github.com/oblador/react-native-keychain/issues/841)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-issue-841-1797091422000`

- **Peer issue: Android: a transient lookup error on save replaces a healthy key**
  - Subjects: `oblador/react-native-keychain`
  - References: [issue 840](https://github.com/oblador/react-native-keychain/issues/840)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-issue-840-1797091421000`

- **Peer pull-request: fix(android): preserve Keystore keys on failed credential access**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 837](https://github.com/oblador/react-native-keychain/pull/837)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-837-1797091037000`

- **Peer pull-request: fix: update iOS keychain items in place instead of deleting first**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 821](https://github.com/oblador/react-native-keychain/pull/821)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-821-1796656657000`

- **Peer pull-request: docs: link to nitro-keychain for NitroUI apps**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 839](https://github.com/oblador/react-native-keychain/pull/839)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-839-1796558618000`

- **Peer pull-request: fix(docs): align the header and share the package branding with the README**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 838](https://github.com/oblador/react-native-keychain/pull/838)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-838-1796557949000`

- **Peer issue: \[Windows\] naive (incorrect) conversion of byte slice to Go string**
  - Subjects: `zalando/go-keyring`
  - References: [issue 101](https://github.com/zalando/go-keyring/issues/101)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-101-1797077077000`

- **Peer pull-request: fix(windows): decode UTF-16 secrets written by cmdkey and other tools**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 165](https://github.com/zalando/go-keyring/pull/165)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-165-1797077076000`

- **Peer issue: macOS: values over ~3 KB cannot be stored; use the Security framework instead of security -i**
  - Subjects: `zalando/go-keyring`
  - References: [issue 169](https://github.com/zalando/go-keyring/issues/169)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-169-1797076901000`

- **Peer pull-request: build(deps): bump github.com/godbus/dbus/v5 from 5.2.2 to 5.2.4 in the all-go-mod-patch-and-minor group across 1 directory**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 160](https://github.com/zalando/go-keyring/pull/160)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-160-1796949756000`

- **Peer issue: Feature Request: List User Names by Service**
  - Subjects: `zalando/go-keyring`
  - References: [issue 133](https://github.com/zalando/go-keyring/issues/133)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-133-1796907585000`

- **Peer issue: Secret Service: handlePrompt never removes its signal channel, and takes the first signal of any kind**
  - Subjects: `zalando/go-keyring`
  - References: [issue 168](https://github.com/zalando/go-keyring/issues/168)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-168-1796261846000`

- **Peer pull-request: keyring: propagate Unix user-enumeration errors**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 167](https://github.com/zalando/go-keyring/pull/167)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-167-1796159021000`

- **Peer pull-request: Bump the github-actions group across 1 directory with 3 updates**
  - Subjects: `open-source-cooperative/keyring-rs`
  - References: [pull-request 386](https://github.com/open-source-cooperative/keyring-rs/pull/386)
  - Marker: `keybay-peer-github-open-source-cooperative/keyring-rs-pull-request-386-1796941433000`

- **Peer pull-request: Bump the github-actions group with 2 updates**
  - Subjects: `open-source-cooperative/keyring-rs`
  - References: [pull-request 385](https://github.com/open-source-cooperative/keyring-rs/pull/385)
  - Marker: `keybay-peer-github-open-source-cooperative/keyring-rs-pull-request-385-1796941322000`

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
