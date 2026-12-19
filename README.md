<div align="center">

# LarpKernel

GKI kernels with KernelSU-Next and SUSFS for OPlus phones.<br>
The build scripts pin every input and check the result against the stock vendor modules.

[![Latest release](https://img.shields.io/github/v/release/mansur54321/LarpKernel?style=flat-square&label=release&color=1f6feb)](https://github.com/mansur54321/LarpKernel/releases)
[![Downloads](https://img.shields.io/github/downloads/mansur54321/LarpKernel/total?style=flat-square&color=1f6feb)](https://github.com/mansur54321/LarpKernel/releases)
[![License](https://img.shields.io/github/license/mansur54321/LarpKernel?style=flat-square&color=1f6feb)](./LICENSE)

![Linux GKI 2.0](https://img.shields.io/badge/Linux-GKI_2.0-24292f?style=flat-square&logo=linux&logoColor=white)
![Android 15 and 17](https://img.shields.io/badge/Android-15_and_17-24292f?style=flat-square&logo=android&logoColor=3DDC84)
![KernelSU-Next uapi 7](https://img.shields.io/badge/KernelSU--Next-uapi_7-24292f?style=flat-square)
![SUSFS v2.4.0](https://img.shields.io/badge/SUSFS-v2.4.0-24292f?style=flat-square)

</div>

## Devices

| | Device | SoC | Firmware | Kernel | Build |
| --- | --- | --- | --- | --- | --- |
| ![OnePlus](https://img.shields.io/badge/OnePlus-F5010C?style=flat-square&logo=oneplus&logoColor=white) | OnePlus 12 `CPH2581` | ![Qualcomm](https://img.shields.io/badge/SM8650-3253DC?style=flat-square&logo=qualcomm&logoColor=white) Snapdragon 8 Gen 3 | ColorOS 17, `CPH2581_17.0.0.100(EX01)` | `6.1.157-android14-11` | [`op12-6.1.157`](./op12-6.1.157) |
| ![realme](https://img.shields.io/badge/realme-FFC915?style=flat-square&logoColor=black) | realme 11 Pro `RMX3770` | ![MediaTek](https://img.shields.io/badge/MT6877-EC9430?style=flat-square&logo=mediatek&logoColor=white) Dimensity 7050 | realme UI 6, `RMX3770_11.F.44` | `6.6.118-android15-8` | [`rmx3770-6.6.118`](./rmx3770-6.6.118) |

These two have their own folder with an audit against the stock vendor modules.

### OnePlusOSS lineup

[`oplus/`](./oplus) builds the same kind of kernel from one script for 59 OnePlus phone and tablet models. There are 171 device files, one per model, Android version (14 to 16, and 17 for the OnePlus 12) and kernel sublevel, so a phone has a build for its firmware both before and after an OTA. [The lineup page](./oplus/README.md#devices) has the table and says how to pick a file. The [Build kernels](./.github/workflows/build.yml) workflow compiles them on GitHub Actions.

Status on 2026-12-19: all 171 device files compile on GitHub Actions. The 171 zips of that run were downloaded and read back: every checksum matches, every kernel reports the version and KMI generation of its file, and every embedded config has KernelSU, SUSFS, Baseband-guard and NTSync on. The script stops a build whose final config has lost `CONFIG_KSU` or `CONFIG_KSU_SUSFS`. `OP12-A17` built from the same commit on a GitHub runner and on an Arch-based machine gives the same image except for 1165 of 38357504 bytes: two build IDs, the module signing certificate and the `kallsyms` offsets behind it.

No lineup kernel has been booted, and none was checked against the vendor modules of a stock firmware the way the two devices above were. The device table comes from the [WildKernels OnePlus project](https://github.com/WildKernels/OnePlus_KernelSU_SUSFS) and was not verified on phones. Keep the stock `boot` image of your firmware at hand before you flash one.

## What the kernels contain

| | OnePlus 12 | realme 11 Pro |
| --- | --- | --- |
| Base source | [OnePlusOSS](https://github.com/OnePlusOSS/android_kernel_common_oneplus_sm8650) `sm8650` | AOSP `android15-6.6-2026-01` |
| KernelSU-Next | `33764`, upstream `dev` | `33762`, pershoot `dev-susfs` |
| SUSFS | `v2.4.0` | `v2.4.0` |
| Baseband-guard | `48d9fdea` | `48d9fdea` |
| Networking | BBRv3, `fq_codel`, `cake`, `ip_set`, IPv6 NAT, TTL/HL targets | the same, plus CIFS |
| NTSync | yes | yes |
| `uname -r` | same string as stock | same string as stock when built from this source (see the note below) |
| `/proc/config.gz` | the build's own config, or the stock one if you supply it | the stock config |
| DroidSpaces options | no | yes, `DROIDSPACES=0` builds without them |
| Vendor module blacklist | yes | no |
| AVB-signed `boot.img` | not needed | yes, MediaTek LK refuses a boot image without a hash footer |

The published realme release `rmx3770-a15-6.6.118-ksun33762` predates the stock `uname` change and still reports `6.6.118-android15-8-WILD-4k`.

## Download and flash

Prebuilt archives are on the [Releases](https://github.com/mansur54321/LarpKernel/releases) page, each with a `SHA256SUMS` file.

1. Update KernelSU-Next Manager and `ksud` to a `uapi: 7` build (`33762` or newer). Older managers do not talk to these kernels.
2. Back up the `boot` partition of the active slot.
3. Flash the AnyKernel3 zip with Kernel Flasher. On the realme 11 Pro you can instead flash `boot_*_avb.img` with `fastboot flash boot`. Never flash an unsigned boot image there: see the [LK note](./rmx3770-6.6.118/README.md#mediatek-lk-and-avb).

Device pages hold the details: [OnePlus 12](./op12-6.1.157/README.md), [realme 11 Pro](./rmx3770-6.6.118/README.md).

## Build

```bash
cd op12-6.1.157        # or rmx3770-6.6.118
./build.sh --fresh

./oplus/build.sh OP13-A16  # any file from oplus/devices
```

The script downloads what it needs into `cache/`, patches a clean tree in `work/`, compiles with the AOSP prebuilt clang and ThinLTO, and writes the archives to `dist/`. `--patch-only` and `--compile-only` run the two halves separately.

Host tools: `bash`, `git`, `curl`, `tar`, `gzip`, `zip`, `patch`, `make`, `bc`, `bison`, `flex`, `perl`, `python3`, OpenSSL and libelf with headers. The realme build also needs `bpftool`, `mkbootimg`, and stock files from the phone in `stock/` ([which ones](./rmx3770-6.6.118/README.md#stock-files)). Tested on an Arch-based host with glibc 2.44 and OpenSSL 4; the patches in `lib/host-fixes/` exist for exactly that combination.

### Inputs are pinned

- Git inputs (kernel source, KernelSU-Next, SUSFS, WildKernels patches, Baseband-guard, the AOSP toolchain for the realme build) are fetched by full commit SHA.
- Downloaded files (toolchain archives for the OnePlus build, AnyKernel3, single patches and scripts) are checked against a SHA-256 written in `build.sh`.
- No remote script is piped into a shell.
- Build user, host and timestamp are fixed.

Two clean builds are still not bit-identical, because the kernel generates a new module signing key each time. On 2026-12-19 two clean OnePlus 12 builds from the same pins differed in 1351 of 38357504 bytes: the signing certificate, its two size fields, two `kallsyms` offsets behind it and the build ID.

Compared with the published OnePlus 12 release, a rebuild has the same embedded BTF, byte for byte, and the same config except `CONFIG_CC_CAN_LINK_STATIC`, which the host decides. The code is not identical. The release was built before the inputs were pinned, and the cause was not traced.

## Audits

A GKI kernel must keep the kernel module interface of the stock one, or the vendor modules in `vendor_boot` and `vendor_dlkm` stop loading and the phone does not boot. Each device folder has a script that checks this before anything is flashed:

- Every symbol a stock `.ko` imports is looked up in the new `Module.symvers`, and its CRC32 is compared.
- The size of `task_struct` and the offsets of its vendor and OEM fields are read from BTF and compared with stock.
- The config embedded in the image, which the phone shows as `/proc/config.gz`, is scanned for root and SUSFS options.

Results for each device are on its page.

## Repository layout

```
lib/common.sh            pinned fetch helpers shared by the builders
lib/host-fixes/          host build fixes for glibc 2.44 and OpenSSL 4
op12-6.1.157/
  build.sh               pins, patch list, compile, AnyKernel3 zip
  audit_image.py         CRC, task_struct and config audit
rmx3770-6.6.118/
  build.sh               the same, plus the audit and the AVB-signed boot.img
  audit_rmx3770.py       CRC, task_struct and config audit
  scripts/               stock image fetcher
oplus/
  build.sh               one builder for the OnePlusOSS lineup
  devices/               one file per device and firmware: source pins, compiler, options
  pins.conf              KernelSU-Next, SUSFS, patch set and toolchain pins
  toolchains.sha256      checksums of the compiler archives
  update-pins.sh         moves the source pins to the current branch heads
.github/workflows/
  build.yml              builds the lineup on GitHub Actions
```

`cache/`, `work/`, `dist/`, `stock/` and `keys/` are created next to `build.sh` and are not committed.

## Adding a device

A device with a OnePlusOSS source branch is one file in `oplus/devices/`: see [the lineup page](./oplus/README.md#adding-a-device). A device that needs its own patch list or an audit gets a folder:

1. Copy the closest device folder: `op12-6.1.157` for a vendor source tree, `rmx3770-6.6.118` for a plain AOSP GKI branch.
2. Set the pins at the top of `build.sh` and the stock `uname` suffix.
3. Collect the stock modules and BTF from the phone into `stock/` and adjust the audit to the vendor fields that device depends on.
4. Build, pass the audit, then flash.

## Credits

LarpKernel is build and audit tooling. The kernel features come from these projects:

| Project | Authors | Used for |
| --- | --- | --- |
| [KernelSU](https://github.com/tiann/KernelSU), [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next) | tiann, rifsxd and contributors | root |
| [KernelSU-Next `dev-susfs`](https://github.com/pershoot/KernelSU-Next) | pershoot | KernelSU-Next with SUSFS built in, realme build |
| [susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu) | simonpunk | hiding root from userspace |
| [kernel_patches](https://github.com/WildKernels/kernel_patches), [OnePlus_KernelSU_SUSFS](https://github.com/WildKernels/OnePlus_KernelSU_SUSFS), [GKI_KernelSU_SUSFS](https://github.com/WildKernels/GKI_KernelSU_SUSFS) | WildKernels (TheWildJames and contributors) | SUSFS fix patches, BBRv3 and NTSync backports, optimisation patches, the SUSFS source-compat scripts, the toolchain cache, the device table of the OnePlusOSS lineup |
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
