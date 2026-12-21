<!-- keybay-watcher-report: {"schema":1,"report_id":"github-50751737964-1","run_id":"50751737964","attempt":"1","event":"schedule","commit":"d4507b4b0234e0e2c6ee095f01753ad1502eb7e3","run_url":"https://github.com/danReynolds/keybay/actions/runs/50751737964","started_at":"2026-12-21T07:31:31.000Z","statuses":{"dependencies":"findings","platforms":"findings","peers":"findings"}} -->

# Raw security watcher report

This is immutable discovery output. A finding means “review this,” not “Keybay is vulnerable.”

- Report: [`github-50751737964-1`](https://github.com/danReynolds/keybay/actions/runs/50751737964) (attempt `1`)
- Started: `2026-12-21T07:31:31.000Z`
- Source commit: `d4507b4b0234e0e2c6ee095f01753ad1502eb7e3`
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

- **Apple platform advisory triage: 2026-12-14**
  - Subjects: `iOS 27.3 and iPadOS 27.3`, `iPadOS 26.7.4`, `macOS Golden Gate 27.3`, `macOS Sequoia 15.8.4`, `macOS Tahoe 26.7.4`
  - References: [iOS 27.3 and iPadOS 27.3](https://support.apple.com/en-us/150141), [iPadOS 26.7.4](https://support.apple.com/en-us/150142), [macOS Golden Gate 27.3](https://support.apple.com/en-us/150143), [macOS Sequoia 15.8.4](https://support.apple.com/en-us/150145), [macOS Tahoe 26.7.4](https://support.apple.com/en-us/150144)
  - Marker: `keybay-platform-apple-2026-12-14-2ddaa757a69f`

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
  - References: [DEBIAN-CVE-2026-133842](https://osv.dev/vulnerability/DEBIAN-CVE-2026-133842), [DLA-4999-1](https://osv.dev/vulnerability/DLA-4999-1), [DSA-6655-1](https://osv.dev/vulnerability/DSA-6655-1), [UBUNTU-CVE-2026-133842](https://osv.dev/vulnerability/UBUNTU-CVE-2026-133842)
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

- **Peer pull-request: fix(android): propagate decrypt errors during backup-protected migration**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1325](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1325)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1325-1797819104000`

- **Peer pull-request: fix(linux): prevent legacy migration from restoring deleted keys**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1324](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1324)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1324-1797769710000`

- **Peer issue: resetOnError recurses until the process dies when the fresh key also fails (Samsung, after biometric enrollment)**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [issue 1282](https://github.com/juliansteenbakker/flutter_secure_storage/issues/1282)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-issue-1282-1797749699000`

- **Peer pull-request: fix(darwin): update the keychain item in place on write instead of deleting and re-adding**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1323](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1323)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1323-1797614420000`

- **Peer issue: \[Web\] Concurrent writes on a fresh storage overwrite the encryption key, leaving values undecryptable (OperationError)**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [issue 1289](https://github.com/juliansteenbakker/flutter_secure_storage/issues/1289)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-issue-1289-1797577161000`

- **Peer issue: \[Linux\] write() stores an empty secret in GNOME Keyring: the value is lost after restart (3.0.3 and 4.0.0-beta.1)**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [issue 1322](https://github.com/juliansteenbakker/flutter_secure_storage/issues/1322)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-issue-1322-1797528053000`

- **Peer issue: Android: migrateWithBackup silently drops a 9.x entry that fails to decrypt, then reports success**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [issue 1321](https://github.com/juliansteenbakker/flutter_secure_storage/issues/1321)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-issue-1321-1797424827000`

- **Peer pull-request: chore(deps): bump the example-android group across 1 directory with 3 updates**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1295](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1295)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1295-1797413010000`

- **Peer pull-request: chore(deps): bump the github-actions group across 1 directory with 2 updates**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1310](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1310)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1310-1797412955000`

- **Peer issue: MissingPluginException IOS 27**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [issue 1283](https://github.com/juliansteenbakker/flutter_secure_storage/issues/1283)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-issue-1283-1797367500000`

- **Peer pull-request: feat(darwin): move items to the requested accessibility level on read**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1320](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1320)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1320-1796894720000`

- **Peer pull-request: deps: bump gradle-wrapper from 9.7.1 to 9.9.2 in /flutter\_secure\_storage/android**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1317](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1317)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1317-1796808127000`

- **Peer pull-request: deps: bump gradle-wrapper from 9.7.1 to 9.9.3 in /flutter\_secure\_storage/android**
  - Subjects: `juliansteenbakker/flutter_secure_storage`
  - References: [pull-request 1319](https://github.com/juliansteenbakker/flutter_secure_storage/pull/1319)
  - Marker: `keybay-peer-github-juliansteenbakker/flutter_secure_storage-pull-request-1319-1796808122000`

- **Peer pull-request: Remove unmaintained keyrings.osx\_keychain\_keys from README**
  - Subjects: `jaraco/keyring`
  - References: [pull-request 793](https://github.com/jaraco/keyring/pull/793)
  - Marker: `keybay-peer-github-jaraco/keyring-pull-request-793-1797418696000`

- **Peer pull-request: Default username to None in WinVaultKeyring.get\_credential**
  - Subjects: `jaraco/keyring`
  - References: [pull-request 792](https://github.com/jaraco/keyring/pull/792)
  - Marker: `keybay-peer-github-jaraco/keyring-pull-request-792-1797418690000`

- **Peer pull-request: Avoid duplicate Windows credentials for the same user**
  - Subjects: `jaraco/keyring`
  - References: [pull-request 791](https://github.com/jaraco/keyring/pull/791)
  - Marker: `keybay-peer-github-jaraco/keyring-pull-request-791-1797219826000`

- **Peer pull-request: fix(android): preserve credentials on Keystore and DataStore errors**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 844](https://github.com/oblador/react-native-keychain/pull/844)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-844-1797276101000`

- **Peer issue: Android: a transient lookup error on save replaces a healthy key**
  - Subjects: `oblador/react-native-keychain`
  - References: [issue 840](https://github.com/oblador/react-native-keychain/issues/840)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-issue-840-1797269102000`

- **Peer issue: Android: IOException cleanup can delete a committed key; has\* run unguarded**
  - Subjects: `oblador/react-native-keychain`
  - References: [issue 842](https://github.com/oblador/react-native-keychain/issues/842)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-issue-842-1797269102000`

- **Peer pull-request: fix(android): avoid null pointer exceptions when logging credential failures**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 843](https://github.com/oblador/react-native-keychain/pull/843)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-843-1797267851000`

- **Peer pull-request: fix: update iOS keychain items in place instead of deleting first**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 821](https://github.com/oblador/react-native-keychain/pull/821)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-821-1797267810000`

- **Peer issue: Android: Keystore keys are orphaned when cleanup fails**
  - Subjects: `oblador/react-native-keychain`
  - References: [issue 841](https://github.com/oblador/react-native-keychain/issues/841)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-issue-841-1797091422000`

- **Peer pull-request: fix(android): preserve Keystore keys on failed credential access**
  - Subjects: `oblador/react-native-keychain`
  - References: [pull-request 837](https://github.com/oblador/react-native-keychain/pull/837)
  - Marker: `keybay-peer-github-oblador/react-native-keychain-pull-request-837-1797091037000`

- **Peer pull-request: build(deps): bump vmactions/freebsd-vm from 1.6.0 to 1.6.1**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 177](https://github.com/zalando/go-keyring/pull/177)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-177-1797800890000`

- **Peer issue: Windows: Get() returns garbled text for UTF-16LE secrets that look like valid UTF-8 (e.g. cmdkey /pass:中)**
  - Subjects: `zalando/go-keyring`
  - References: [issue 178](https://github.com/zalando/go-keyring/issues/178)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-178-1797746330000`

- **Peer issue: Incompatible encoding on darwin**
  - Subjects: `zalando/go-keyring`
  - References: [issue 115](https://github.com/zalando/go-keyring/issues/115)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-115-1797586682000`

- **Peer issue: Enable compatibility with python's keyring**
  - Subjects: `zalando/go-keyring`
  - References: [issue 122](https://github.com/zalando/go-keyring/issues/122)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-122-1797586682000`

- **Peer issue: Support the XDG Secret portal for sandboxed apps on Linux**
  - Subjects: `zalando/go-keyring`
  - References: [issue 176](https://github.com/zalando/go-keyring/issues/176)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-176-1797515086000`

- **Peer pull-request: feature: add typed error ErrNoSecretService**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 172](https://github.com/zalando/go-keyring/pull/172)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-172-1797510473000`

- **Peer issue: Feature request: fail quickly without a prompt when run non-interactively**
  - Subjects: `zalando/go-keyring`
  - References: [issue 118](https://github.com/zalando/go-keyring/issues/118)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-118-1797510441000`

- **Peer pull-request: feat(darwin): add SetDetachWrites to run writes in a new process group**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 175](https://github.com/zalando/go-keyring/pull/175)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-175-1797422999000`

- **Peer issue: macOS: let keychain writes survive signals sent to the caller's process group**
  - Subjects: `zalando/go-keyring`
  - References: [issue 174](https://github.com/zalando/go-keyring/issues/174)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-174-1797422976000`

- **Peer pull-request: fix(darwin): list users with non-ASCII characters, backslashes or quotes**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 173](https://github.com/zalando/go-keyring/pull/173)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-173-1797409901000`

- **Peer issue: Feature Request: List User Names by Service**
  - Subjects: `zalando/go-keyring`
  - References: [issue 133](https://github.com/zalando/go-keyring/issues/133)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-133-1797283561000`

- **Peer pull-request: fix(secret\_service): wait for this prompt's Completed signal**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 171](https://github.com/zalando/go-keyring/pull/171)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-171-1797283233000`

- **Peer issue: Linux: return a typed error when no Secret Service is available**
  - Subjects: `zalando/go-keyring`
  - References: [issue 159](https://github.com/zalando/go-keyring/issues/159)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-159-1797282629000`

- **Peer pull-request: fix: windows size limit for username and service**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 170](https://github.com/zalando/go-keyring/pull/170)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-170-1797281013000`

- **Peer issue: probably a bug and should be a `name` instead**
  - Subjects: `zalando/go-keyring`
  - References: [issue 164](https://github.com/zalando/go-keyring/issues/164)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-164-1797250932000`

- **Peer pull-request: build(deps): bump github.com/godbus/dbus/v5 from 5.2.2 to 5.2.4 in the all-go-mod-patch-and-minor group across 1 directory**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 160](https://github.com/zalando/go-keyring/pull/160)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-160-1797250207000`

- **Peer pull-request: build(deps): bump actions/setup-go from 7.0.0 to 7.1.0**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 166](https://github.com/zalando/go-keyring/pull/166)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-166-1797250135000`

- **Peer issue: Secret Service: dismissed prompts are not treated as errors**
  - Subjects: `zalando/go-keyring`
  - References: [issue 161](https://github.com/zalando/go-keyring/issues/161)
  - Marker: `keybay-peer-github-zalando/go-keyring-issue-161-1797249783000`

- **Peer pull-request: secret\_service: return an error when a prompt is dismissed**
  - Subjects: `zalando/go-keyring`
  - References: [pull-request 162](https://github.com/zalando/go-keyring/pull/162)
  - Marker: `keybay-peer-github-zalando/go-keyring-pull-request-162-1797249782000`

- **Peer release: v0.2.9**
  - Subjects: `zalando/go-keyring`
  - References: [release v0.2.9](https://github.com/zalando/go-keyring/releases/tag/v0.2.9)
  - Marker: `keybay-peer-github-zalando/go-keyring-release-v0.2.9-1797248807000`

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

- **Peer pull-request: Bump the github-actions group across 1 directory with 3 updates**
  - Subjects: `open-source-cooperative/keyring-rs`
  - References: [pull-request 386](https://github.com/open-source-cooperative/keyring-rs/pull/386)
  - Marker: `keybay-peer-github-open-source-cooperative/keyring-rs-pull-request-386-1797546142000`

- **Peer pull-request: Bump the github-actions group with 2 updates**
  - Subjects: `open-source-cooperative/keyring-rs`
  - References: [pull-request 385](https://github.com/open-source-cooperative/keyring-rs/pull/385)
  - Marker: `keybay-peer-github-open-source-cooperative/keyring-rs-pull-request-385-1796941322000`
