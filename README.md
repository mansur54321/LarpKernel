<div align="center">

# LarpKernel

GKI kernels with KernelSU-Next and SUSFS for OnePlus, realme and OPPO phones.<br>
One build script, one small file per kernel, every input pinned.

[![Latest release](https://img.shields.io/github/v/release/mansur54321/LarpKernel?style=flat-square&label=release&color=1f6feb)](https://github.com/mansur54321/LarpKernel/releases)
[![Downloads](https://img.shields.io/github/downloads/mansur54321/LarpKernel/total?style=flat-square&color=1f6feb)](https://github.com/mansur54321/LarpKernel/releases)
[![License](https://img.shields.io/github/license/mansur54321/LarpKernel?style=flat-square&color=1f6feb)](./LICENSE)

![Linux GKI 2.0](https://img.shields.io/badge/Linux-GKI_2.0-24292f?style=flat-square&logo=linux&logoColor=white)
![Android 14 to 17](https://img.shields.io/badge/Android-14_to_17-24292f?style=flat-square&logo=android&logoColor=3DDC84)
![KernelSU-Next uapi 7](https://img.shields.io/badge/KernelSU--Next-uapi_7-24292f?style=flat-square)
![SUSFS v2.4.0](https://img.shields.io/badge/SUSFS-v2.4.0-24292f?style=flat-square)

[Find your kernel](#find-your-kernel) · [Install](#install) · [Downloads](https://github.com/mansur54321/LarpKernel/releases) · [Build](#build) · [Credits](#credits)

</div>

> [!WARNING]
> Compiled is not booted. Outside the two [device folders](#what-is-here), no kernel here has run on a phone, and none was compared with the vendor modules of a stock firmware. Keep the stock `boot` image of your firmware at hand before you flash one.

## Find your kernel

A kernel fits a phone when it has the version the firmware runs.

**1. Read the version on the phone.**

```console
$ adb shell uname -r
6.6.89-android15-8-o-g…-4k
```

This phone runs version `6.6.89` of the kernel line `android15-6.6`.

**2. Pick the file of your brand.**

| Phone | File name | Example | Models |
| --- | --- | --- | --- |
| OnePlus | model, Android version, kernel version | `OP13-A16-6.6.89` | [OnePlus table](./oplus/README.md#devices) |
| realme | kernel line and version | `GKI-android15-6.6.89` | [realme table](./oplus/realme.md) |
| OPPO | kernel line and version | `GKI-android15-6.6.89` | [OPPO table](./oplus/oppo.md) |
| OnePlus 12 on ColorOS 17, realme 11 Pro | the audited build of the device folder | | [OnePlus 12](./op12-6.1.157), [realme 11 Pro](./rmx3770-6.6.118) |

The realme and OPPO tables also say what is known about unlocking each bootloader, which has to come first.

**3. Download the zip.** The notes of each [release](https://github.com/mansur54321/LarpKernel/releases) have a table with one link per model and version.

```mermaid
flowchart LR
    U["uname -r<br>6.6.89-android15-…"] --> B{Brand}
    B -->|OnePlus| M["model file<br>OP13-A16-6.6.89"]
    B -->|realme, OPPO| G["generic file<br>GKI-android15-6.6.89"]
    M --> Z["zip from Releases"]
    G --> Z
    Z --> F["Kernel Flasher"]
```

The installer in every zip reads the kernel in the `boot` partition. It stops when the `androidNN` part differs, or when the zip holds an older kernel than the phone runs, and lets a newer one through.

## What is here

| Kernels | Files | Download | How far they were checked |
| --- | --- | --- | --- |
| [OnePlus on Android 14 to 16](./oplus/README.md#devices) | 170, for 59 models | [`oplus-9`](https://github.com/mansur54321/LarpKernel/releases/tag/oplus-9) | Compiled, every zip read back |
| [OnePlus on Android 17](./oplus/README.md#android-17), which ships as ColorOS 17 | 34 | [`oplus-17`](https://github.com/mansur54321/LarpKernel/releases/tag/oplus-17) | Compiled, every zip read back: each kernel reports the stock release string of its firmware |
| [Generic GKI](./oplus/README.md#generic-gki-files) for realme and OPPO | 35, one per kernel version | [`oplus-17`](https://github.com/mansur54321/LarpKernel/releases/tag/oplus-17) | Compiled, every zip read back |
| [OnePlus 12 on ColorOS 17](./op12-6.1.157), [realme 11 Pro on realme UI 6](./rmx3770-6.6.118) | 2 folders, each with its own script | their own releases | Audited against the stock vendor modules of the phone. The device pages say what was booted |

Read back means that the zip was downloaded from the release, its checksum compared, and the release string and the config read from the kernel image inside.

The source is [OnePlusOSS](https://github.com/OnePlusOSS) for the OnePlus files, and the [Android common kernel](https://android.googlesource.com/kernel/common) for the generic files and for the Android 17 files whose kernel version OnePlus has not published.

## What a kernel contains

| Part | What it is |
| --- | --- |
| [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next) | Root, built into the kernel |
| [SUSFS](https://gitlab.com/simonpunk/susfs4ksu) v2.4.0 | Hides root from userspace |
| [Baseband-guard](https://github.com/vc-teahouse/Baseband-guard) | Write-protects the modem and bootloader partitions |
| BBR and BBRv3 | TCP congestion control. BBR only on 6.12 |
| CAKE and other qdiscs, IP sets, IPv6 NAT, TTL and HL targets | Traffic shaping and firewall options |
| NTSync | The Windows NT synchronisation driver that Wine uses |
| Also | The Unicode path fix and the WildKernels optimisation patch set |

<details>
<summary>Where the three sets of kernels differ</summary>

<br>

| | OnePlus model files | Generic files | Device folders |
| --- | --- | --- | --- |
| HMBIRD scheduler patches | 13 models | no | no |
| Droidspaces options (SysV IPC, PID and user namespaces) | on, except `OP12-A17` | off | off on the OnePlus 12, on for the realme 11 Pro |
| `uname -r` | Stock shape. The Android 17 files carry the stock string of their firmware | Stock shape. `UNAME_SUFFIX` sets the exact string | The stock string |
| Blacklist for OPlus security, telemetry and debug modules | yes | yes | OnePlus 12 |
| Audit against the stock vendor modules | no | no | yes |
| AVB-signed `boot.img` | no | no | realme 11 Pro |

</details>

Each page lists the details: [lineup](./oplus/README.md#what-a-build-contains), [OnePlus 12](./op12-6.1.157/README.md), [realme 11 Pro](./rmx3770-6.6.118/README.md).

## Install

1. Unlock the bootloader. Without that, no custom kernel boots.
2. Update KernelSU-Next Manager and `ksud` to a `uapi: 7` build (`33762` or newer). Older managers do not talk to these kernels.
3. Back up the `boot` partition of the active slot.
4. Download the zip and compare it with the `SHA256SUMS` file of its release.
5. Flash the AnyKernel3 zip with Kernel Flasher.

> [!CAUTION]
> On a MediaTek phone, do not flash a bare `boot.img` with `fastboot`. The MediaTek bootloader refuses a `boot` image without an AVB hash footer: see the [LK note](./rmx3770-6.6.118/README.md#mediatek-lk-and-avb). The realme 11 Pro build writes a signed `boot_*_avb.img` for that case.

A kernel that is in no release can be built with the workflow in a fork, or locally.

## Build

```bash
./oplus/build.sh OP13-A16                # any file from oplus/devices
./oplus/build.sh GKI-android15-6.6.89

cd op12-6.1.157 && ./build.sh --fresh    # or rmx3770-6.6.118
```

The script downloads what it needs into `cache/`, patches a clean tree in `work/`, compiles with the pinned clang, and writes the archives to `dist/`. `--patch-only` and `--compile-only` run the two halves separately.

The [Build kernels](./.github/workflows/build.yml) workflow runs `oplus/build.sh` on GitHub Actions for any set of files, one job per file:

```bash
gh workflow run build.yml -f devices="OP13-* GKI-android15-*" -f release=true
```

Host tools: `bash`, `git`, `curl`, `tar`, `gzip`, `zip`, `patch`, `make`, `bc`, `bison`, `flex`, `perl`, `python3`, OpenSSL and libelf with headers. The realme 11 Pro build also needs `bpftool`, `mkbootimg`, and stock files from the phone in `stock/` ([which ones](./rmx3770-6.6.118/README.md#stock-files)). Tested on an Arch-based host with glibc 2.44 and OpenSSL 4, and on the `ubuntu-24.04` runner of GitHub Actions; the patches in `lib/host-fixes/` are for host tools and do not reach the kernel image.

<details>
<summary>Inputs are pinned</summary>

<br>

- Git inputs (kernel source, KernelSU-Next, SUSFS, WildKernels patches, Baseband-guard, the AOSP toolchain for the realme 11 Pro build) are fetched by full commit SHA.
- Downloaded files (compiler archives, AnyKernel3, single patches and scripts) are checked against a SHA-256.
- No remote script is piped into a shell.
- Build user, host and timestamp are fixed.

Two clean builds are still not bit-identical, because the kernel generates a new module signing key each time. On 2026-12-19 two clean OnePlus 12 builds from the same pins differed in 1351 of 38357504 bytes: the signing certificate, its two size fields, two `kallsyms` offsets behind it and the build ID. `OP12-A17` built from the same commit on a GitHub runner and on an Arch-based machine differs in 1165 bytes of the same kinds.

Compared with the published OnePlus 12 release, a rebuild has the same embedded BTF, byte for byte, and the same config except `CONFIG_CC_CAN_LINK_STATIC`, which the host decides. The code is not identical. The release was built before the inputs were pinned, and the cause was not traced.

</details>

<details>
<summary>Audits</summary>

<br>

A GKI kernel must keep the kernel module interface of the stock one, or the vendor modules in `vendor_boot` and `vendor_dlkm` stop loading and the phone does not boot. Each of the two device folders has a script that checks this before anything is flashed:

- Every symbol a stock `.ko` imports is looked up in the new `Module.symvers`, and its CRC32 is compared.
- The size of `task_struct` and the offsets of its vendor and OEM fields are read from BTF and compared with stock.
- The config embedded in the image, which the phone shows as `/proc/config.gz`, is scanned for root and SUSFS options.

The results are on the device pages. The audit needs the modules and the BTF of a stock firmware, taken from the phone, so the lineup and the generic kernels have not been through it.

</details>

<details>
<summary>Repository layout</summary>

<br>

```
oplus/
  build.sh               one builder for every file in devices/
  devices/               one file per kernel: source pin, compiler, options
  pins.conf              KernelSU-Next, SUSFS, patch set and toolchain pins
  toolchains.sha256      checksums of the compiler archives
  update-pins.sh         moves the OnePlusOSS pins to the current branch heads
  README.md              OnePlus models, Android 17, generic files
  realme.md, oppo.md     realme and OPPO models, their kernel versions, bootloader unlock
  release-notes.py       writes the title and the notes of a release
op12-6.1.157/
  build.sh               pins, patch list, compile, AnyKernel3 zip
  audit_image.py         CRC, task_struct and config audit
rmx3770-6.6.118/
  build.sh               the same, plus the audit and the AVB-signed boot.img
  audit_rmx3770.py       CRC, task_struct and config audit
  scripts/               stock image fetcher
lib/common.sh            pinned fetch helpers shared by the builders
lib/host-fixes/          host tool fixes for new glibc, OpenSSL 4 and old trees
.github/workflows/
  build.yml              builds any set of oplus/devices files on GitHub Actions
```

`cache/`, `work/`, `dist/`, `stock/` and `keys/` are created next to `build.sh` and are not committed.

</details>

## Adding a kernel

- A OnePlus model with a published source branch is one file in `oplus/devices/`: see [the lineup page](./oplus/README.md#adding-a-device).
- A kernel version that has no generic file is a copy of the `GKI-` file of the same line with another commit: the same section says which.
- A phone that needs its own patch list or an audit gets a folder. Copy the closest one (`op12-6.1.157` for a vendor source tree, `rmx3770-6.6.118` for the common kernel), set the pins and the stock `uname` suffix at the top of `build.sh`, collect the stock modules and BTF from the phone into `stock/`, adjust the audit to the vendor fields that phone depends on, then build, pass the audit and flash.

## Credits

LarpKernel is build and audit tooling. The kernel features and the data come from these projects:

| Project | Authors | Used for |
| --- | --- | --- |
| [KernelSU](https://github.com/tiann/KernelSU), [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next) | tiann, rifsxd and contributors | root |
| [KernelSU-Next `dev-susfs`](https://github.com/pershoot/KernelSU-Next) | pershoot | KernelSU-Next with SUSFS built in, realme 11 Pro build |
| [susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu) | simonpunk | hiding root from userspace |
| [kernel_patches](https://github.com/WildKernels/kernel_patches), [OnePlus_KernelSU_SUSFS](https://github.com/WildKernels/OnePlus_KernelSU_SUSFS), [GKI_KernelSU_SUSFS](https://github.com/WildKernels/GKI_KernelSU_SUSFS) | WildKernels (TheWildJames and contributors) | SUSFS fix patches, BBRv3 and NTSync backports, optimisation patches, the SUSFS source-compat scripts, the toolchain cache, the device table of the OnePlus lineup for Android 14 to 16 |
| [oem-kernel-build-version](https://github.com/luigimak/oem-kernel-build-version) | luigimak | the kernel release strings of OnePlus, realme and OPPO firmware: which kernel each Android 17 build runs, and the lists of realme and OPPO models and versions |
| [OnePlus-KsuNext_NMS](https://github.com/Bouteillepleine/OnePlus-KsuNext_NMS) | Bouteillepleine | two choices of source tree for the Android 17 files, named on the lineup page |
| [Baseband-guard](https://github.com/vc-teahouse/Baseband-guard) | vc-teahouse | write protection for modem and bootloader partitions |
| [Droidspaces-OSS](https://github.com/ravindu644/Droidspaces-OSS) | ravindu644 | SysV IPC patch that keeps the `task_struct` ABI |
| [AnyKernel3](https://github.com/osm0sis/AnyKernel3) | osm0sis, WildKernels fork | flashable zip |
| [ZyC Clang](https://github.com/ZyCromerZ/Clang) | ZyCromerZ | compiler for the sm8750 builds |
| [Android common kernel](https://android.googlesource.com/kernel/common), [OnePlusOSS](https://github.com/OnePlusOSS) | Google, OnePlus | kernel source and prebuilt toolchains |

If something here is credited wrongly or is missing, open an issue.

## Author

Built and maintained by [@mansur54321](https://github.com/mansur54321).

## License

The scripts in this repository are under [GPL-3.0](./LICENSE). The patches in `lib/host-fixes/` change Linux kernel files and are GPL-2.0, like the kernel. Everything the build downloads keeps its own license.

## Disclaimer

A custom kernel can leave a phone unable to boot, and rooting can break banking and payment apps. Keep a backup of the stock `boot` image and know how to restore it before you flash. No warranty.
