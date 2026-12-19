# realme 11 Pro `RMX3770`, `android15-6.6.118`

GKI 2.0 kernel build, audit and AVB signing for the realme 11 Pro (`RMX3770`, `RE5869`, MediaTek `MT6877`) on realme UI 6 (Android 15), firmware `RMX3770_11.F.44`, `15.0.0.1910(CN01)`.

[Back to the overview](../README.md)

## Inputs

All of them are pinned at the top of [`build.sh`](./build.sh).

| Input | Source | Pin |
| --- | --- | --- |
| Kernel | AOSP [`kernel/common`](https://android.googlesource.com/kernel/common), branch `android15-6.6-2026-01` | `24d9792f8383` |
| Compiler | AOSP `clang-r510928` (18.0.0), `prebuilts/clang/host/linux-x86` | `62dc56301735` |
| Build tools, pahole 1.25 | AOSP `kernel/prebuilts/build-tools` | `b46264b70e3c` |
| KernelSU-Next | [pershoot/KernelSU-Next](https://github.com/pershoot/KernelSU-Next), branch `dev-susfs` | `1751afeabd88`, version `33762`, `uapi: 7` |
| SUSFS | [susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu), branch `gki-android15-6.6` | `d04eb3aea3af`, `v2.4.0` |
| Patches | [WildKernels/kernel_patches](https://github.com/WildKernels/kernel_patches) | `14baf6a7b405` |
| SUSFS source-compat scripts | [WildKernels/GKI_KernelSU_SUSFS](https://github.com/WildKernels/GKI_KernelSU_SUSFS) | `e09f64b32b5e` |
| Baseband-guard | [vc-teahouse/Baseband-guard](https://github.com/vc-teahouse/Baseband-guard) | `48d9fdea643b` |
| SysV IPC KABI patch | [ravindu644/Droidspaces-OSS](https://github.com/ravindu644/Droidspaces-OSS) | `4106757e0f72` and SHA-256 |
| AnyKernel3 | WildKernels toolchain cache | SHA-256 |

The kernel pin is the head of `android15-6.6-2026-01` on the day the published release was built. The exact snapshot behind the stock kernel is not known.

A pin can be replaced for one run: `KSUN_COMMIT=<full sha> ./build.sh --fresh`.

## What the kernel contains

- KernelSU-Next with SUSFS `v2.4.0` built in, and `hide_adb_jdwp_sockets`.
- Baseband-guard (`CONFIG_BBG=y`).
- BBR and BBRv3 (`bbr` is the default congestion control), `fq_codel`, `cake`, IP sets, IPv6 NAT, TTL and HL targets, CIFS.
- NTSync and the Unicode bypass fix.
- The WildKernels optimisation patches, ThinLTO, `-O2`.
- The stock config as `/proc/config.gz`.
- The DroidSpaces options, unless you turn them off (see below).

## Stock files

The build stops at the start if these are missing. They come from your phone and are not downloaded:

```
stock/config.gz              stock /proc/config.gz, embedded into the kernel
stock/btf_vmlinux            stock /sys/kernel/btf/vmlinux, reference for the task_struct check
stock/modules/vendor_boot/   *.ko from the vendor_boot ramdisk
stock/modules/vendor_dlkm/   *.ko from /vendor_dlkm/lib/modules
stock/modules/system_dlkm/   *.ko from /system_dlkm/lib/modules
```

Take `config.gz` and `btf_vmlinux` while the phone runs the stock kernel. Root from Magisk or from KernelSU in LKM mode is enough.

```bash
slot=$(adb shell getprop ro.boot.slot_suffix)
mkdir -p stock/modules/{vendor_boot,vendor_dlkm,system_dlkm} stock/raw/vb/rd

adb exec-out cat /proc/config.gz > stock/config.gz
adb exec-out "su -c 'cat /sys/kernel/btf/vmlinux'" > stock/btf_vmlinux

adb exec-out "su -c 'dd if=/dev/block/by-name/vendor_boot$slot bs=4M 2>/dev/null'" > stock/raw/vendor_boot.img
unpack_bootimg --boot_img stock/raw/vendor_boot.img --out stock/raw/vb
lz4 -dc stock/raw/vb/vendor_ramdisk00 | (cd stock/raw/vb/rd && cpio -id --no-absolute-filenames --quiet)
find stock/raw/vb/rd -name '*.ko' -exec cp -t stock/modules/vendor_boot {} +

adb exec-out "su -c 'tar -C /vendor_dlkm/lib/modules -chf - .'" | tar -x -C stock/modules/vendor_dlkm --no-same-owner
adb exec-out "su -c 'tar -C /system_dlkm/lib/modules -chf - .'" | tar -x -C stock/modules/system_dlkm --no-same-owner
```

These commands were run on the OnePlus 12, not on an `RMX3770`. If the `vendor_boot` ramdisk is not LZ4 on your firmware, use `gzip -dc` in its place.

`scripts/fetch_factory_f44.py` downloads the stock F.44 `boot`, `init_boot` and `vbmeta` images into `stock/`. It reads only the needed byte ranges of the 7 GB OTA archive and checks the payload signature against the OTA certificate of the connected phone. Keep them for restoring stock:

```bash
ADB_SERIAL=<serial> python3 scripts/fetch_factory_f44.py
```

It needs the Python `cryptography` package and a connected phone on that exact firmware.

## Build

```bash
./build.sh --fresh
```

`--fresh` unpacks a clean tree. `--patch-only` and `--compile-only` run the two halves separately. After the compile the script runs the audit and stops if it fails. Then it writes two files to `dist/`:

```
AK3_RMX3770_A15_android15-6.6.118_KSUN_33762_SuSFS_v2.4.0.zip        AnyKernel3 zip
boot_RMX3770_A15_android15-6.6.118_KSUN_33762_SuSFS_v2.4.0_avb.img   boot image with an AVB hash footer
```

Host tools: `bash`, `git`, `curl`, `tar`, `gzip`, `zip`, `patch`, `make`, `bc`, `bison`, `flex`, `perl`, `python3`, OpenSSL and libelf with headers, `bpftool`, and `mkbootimg` with `avbtool` (`android-tools` on Arch). `../lib/host-fixes/host-libbpf-const.patch` and `host-openssl4-no-engine.patch` let the kernel's host tools compile against glibc 2.44 and OpenSSL 4.

### `uname`

The kernel reports the stock release string, `6.6.118-android15-8-o-ga031df45165f-4k`. `UNAME_SUFFIX` replaces the `o-ga031df45165f` part.

The published release `rmx3770-a15-6.6.118-ksun33762` was built before this change and reports `6.6.118-android15-8-WILD-4k`.

### `DROIDSPACES`

`DROIDSPACES=1` is the default. It turns on `CONFIG_DEVTMPFS`, `CONFIG_SYSVIPC`, `CONFIG_POSIX_MQUEUE`, `CONFIG_PID_NS`, `CONFIG_USER_NS`, `CONFIG_IPC_NS` and `CONFIG_MACVLAN`, which [Droidspaces](https://github.com/ravindu644/Droidspaces-OSS) containers need. The SysV IPC fields go into three reserved `task_struct` slots (`android_kabi_reserved6` to `8`), so the size and every other offset stay as in stock.

The stock kernel has none of these options. An app can see the difference: `/proc/filesystems` lists `devtmpfs` and `mqueue`, and `/proc/self/ns` holds extra entries. Build without them when hiding matters more than containers:

```bash
DROIDSPACES=0 ./build.sh --fresh
```

## MediaTek LK and AVB

`vbmeta` on the `RMX3770` has a `Chain Partition: boot` descriptor. The MediaTek LK bootloader stops with `LK_CRASH` (`ASSERT: g_boot_info.hdr_loaded`) when `boot` has no structurally valid AVB hash footer. An unlocked bootloader does not change that.

- With `fastboot flash boot`, flash only `boot_*_avb.img`. `build.sh` signs it with `avbtool add_hash_footer` (partition size 41943040 bytes, `SHA256_RSA2048`).
- The AnyKernel3 zip replaces the kernel inside the `boot` image that is already on the phone. Flash it with Kernel Flasher.
- Keep the stock `init_boot`.

The signing key is `keys/rmx3770_avb_rsa2048.pem`. The script generates it on the first build, and `.gitignore` keeps it out of the repository.

## Audit

`build.sh` runs it after every compile. By hand:

```bash
O=work/common/out
python3 audit_rmx3770.py --symvers "$O/vmlinux.symvers" --vmlinux "$O/vmlinux" \
  --image "$O/arch/arm64/boot/Image" --stock-btf stock/btf_vmlinux --modules-root stock/modules
```

It fails on a missing symbol or a CRC mismatch in `vendor_boot`, on any CRC mismatch in `vendor_dlkm` and `system_dlkm`, and on a `task_struct` difference other than the three DroidSpaces slots. Root and SUSFS options visible in the embedded config are printed as leaks.

### Status

The published release was audited and runs on the author's phone.

The script in this folder has changed since that release: pinned inputs, the stock `uname`, pahole 1.25 from the AOSP build tools in place of the host one, and the `DROIDSPACES` switch. On 2026-12-19 this version compiled and produced a zip and a signed boot image whose hash footer passes `avbtool verify_image`. A `DROIDSPACES=0` build compiled as well and keeps the three reserved `task_struct` slots. No `RMX3770` and no stock module dump were available on that day, so neither build was checked against the stock modules or booted. Run the build with your own `stock/` files and read the audit output before you flash.

## Flash

1. Update KernelSU-Next Manager and `/data/adb/ksud` to a `uapi: 7` build (`33762` or newer).
2. Back up the `boot` partition of the active slot.
3. Flash the AnyKernel3 zip with Kernel Flasher, or `fastboot flash boot boot_*_avb.img`.
