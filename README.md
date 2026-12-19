<div align="center">

# LarpKernel

Kernels with root (KernelSU-Next) and root hiding (SUSFS) for OnePlus, realme and OPPO phones.

[![Latest release](https://img.shields.io/github/v/release/mansur54321/LarpKernel?style=flat-square&label=release&color=1f6feb)](https://github.com/mansur54321/LarpKernel/releases)
[![Downloads](https://img.shields.io/github/downloads/mansur54321/LarpKernel/total?style=flat-square&color=1f6feb)](https://github.com/mansur54321/LarpKernel/releases)
[![License](https://img.shields.io/github/license/mansur54321/LarpKernel?style=flat-square&color=1f6feb)](./LICENSE)

![Android 14 to 17](https://img.shields.io/badge/Android-14_to_17-24292f?style=flat-square&logo=android&logoColor=3DDC84)
![KernelSU-Next uapi 7](https://img.shields.io/badge/KernelSU--Next-uapi_7-24292f?style=flat-square)
![SUSFS v2.4.0](https://img.shields.io/badge/SUSFS-v2.4.0-24292f?style=flat-square)

[Supported phones](#supported-phones) · [Find your kernel](#find-your-kernel) · [Install](#install) · [Downloads](https://github.com/mansur54321/LarpKernel/releases)

</div>

> [!WARNING]
> These kernels are compiled, not booted. Outside the two device folders ([OnePlus 12](./op12-6.1.157), [realme 11 Pro](./rmx3770-6.6.118)), none has run on a phone. Keep the stock `boot` image of your firmware at hand before you flash.

## Supported phones

| Brand | Models | Android | Download | List of models |
| --- | --- | --- | --- | --- |
| OnePlus | 59 | 14 to 16 | [`oplus-9`](https://github.com/mansur54321/LarpKernel/releases/tag/oplus-9) | [OnePlus](./oplus/README.md#devices) |
| OnePlus | 34 | 17 | [`oplus-17`](https://github.com/mansur54321/LarpKernel/releases/tag/oplus-17) | [OnePlus](./oplus/README.md#devices) |
| realme | 90 | 14 to 17 | [`oplus-17`](https://github.com/mansur54321/LarpKernel/releases/tag/oplus-17) | [realme](./oplus/realme.md) |
| OPPO | 133 | 14 to 17 | [`oplus-17`](https://github.com/mansur54321/LarpKernel/releases/tag/oplus-17) | [OPPO](./oplus/oppo.md) |

## Find your kernel

1. Read the kernel version on the phone:

   ```console
   $ adb shell uname -r
   6.6.89-android15-8-o-g…-4k
   ```

   This phone runs version `6.6.89` of the kernel line `android15-6.6`.

2. Open the release and take the link with that version: in the row of your model for a OnePlus, in the row of your kernel line for a realme or an OPPO.

The installer in the zip checks the kernel in the `boot` partition. It stops when the `androidNN` part differs or when the zip holds an older kernel than the phone runs.

## Install

1. Unlock the bootloader. Without that, no custom kernel boots.
2. Update KernelSU-Next Manager to a `uapi: 7` build (`33762` or newer).
3. Back up the `boot` partition of the active slot.
4. Flash the zip with Kernel Flasher.

> [!CAUTION]
> On a MediaTek phone, do not flash a bare `boot.img` with `fastboot`: the bootloader refuses a `boot` image without an AVB hash footer. [Details](./rmx3770-6.6.118/README.md#mediatek-lk-and-avb)

## What is inside

| Part | What it is |
| --- | --- |
| [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next) | Root, built into the kernel |
| [SUSFS](https://gitlab.com/simonpunk/susfs4ksu) v2.4.0 | Hides root from apps |
| [Baseband-guard](https://github.com/vc-teahouse/Baseband-guard) | Write-protects the modem and bootloader partitions |
| CVE fixes | Security fixes from mainline that the kernel of a firmware does not have yet. [Details](./oplus/README.md#cve-fixes) |
| BBR and BBRv3 | TCP congestion control. BBR only on 6.12 |
| CAKE and other qdiscs, IP sets, IPv6 NAT, TTL and HL targets | Traffic shaping and firewall options |
| NTSync | The Windows NT synchronisation driver that Wine uses |

## Build

```bash
./oplus/build.sh OP13-A16                # any file from oplus/devices
./oplus/build.sh GKI-android15-6.6.89
```

Every input is pinned to a commit or a checksum. The [lineup page](./oplus/README.md) describes the build and the [Build kernels](./.github/workflows/build.yml) workflow, and the [reference page](./docs/reference.md) has the technical notes: pinned inputs, audits, repository layout.

## Credits

LarpKernel is build and audit tooling. The kernel features and the data come from these projects:

| Project | Authors | Used for |
| --- | --- | --- |
| [KernelSU](https://github.com/tiann/KernelSU), [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next) | tiann, rifsxd and contributors | root |
| [KernelSU-Next `dev-susfs`](https://github.com/pershoot/KernelSU-Next) | pershoot | KernelSU-Next with SUSFS built in, realme 11 Pro build |
| [susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu) | simonpunk | hiding root from userspace |
| [kernel_patches](https://github.com/WildKernels/kernel_patches), [OnePlus_KernelSU_SUSFS](https://github.com/WildKernels/OnePlus_KernelSU_SUSFS), [GKI_KernelSU_SUSFS](https://github.com/WildKernels/GKI_KernelSU_SUSFS) | WildKernels (TheWildJames and contributors) | SUSFS fix patches, BBRv3 and NTSync backports, optimisation patches, the SUSFS source-compat scripts, the toolchain cache, the device table of the OnePlus lineup for Android 14 to 16 |
| [oem-kernel-build-version](https://github.com/luigimak/oem-kernel-build-version) | luigimak | the kernel release strings of OnePlus, realme and OPPO firmware: which kernel each Android 17 build runs, and the lists of realme and OPPO models and versions |
| [OnePlus-KsuNext_NMS](https://github.com/Bouteillepleine/OnePlus-KsuNext_NMS) | Bouteillepleine | two choices of source tree for the Android 17 files, named on the lineup page; the idea of checking symbol CRCs against the ABI reference of the source tree |
| [kernel_patches](https://github.com/Bouteillepleine/kernel_patches) | Bouteillepleine | the CVE backports for each kernel line |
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
