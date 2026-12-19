# OnePlus 12 `CPH2581`, `android14-6.1.157`

GKI 2.0 kernel build and audit for the OnePlus 12 (`SM8650`, `pineapple`) on ColorOS 17 (Android 17), firmware `CPH2581_17.0.0.100(EX01)`, model `CPH2581EEA`.

[Back to the overview](../README.md)

## Inputs

All of them are pinned at the top of [`build.sh`](./build.sh).

| Input | Source | Pin |
| --- | --- | --- |
| Kernel | [OnePlusOSS/android_kernel_common_oneplus_sm8650](https://github.com/OnePlusOSS/android_kernel_common_oneplus_sm8650) | `7a7ae28e849b` |
| Vendor modules and devicetree | [OnePlusOSS/android_kernel_modules_and_devicetree_oneplus_sm8650](https://github.com/OnePlusOSS/android_kernel_modules_and_devicetree_oneplus_sm8650) | `dda73f720550` |
| KernelSU-Next | [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next), branch `dev` | `8d5f83e6ec4e`, version `33764`, `uapi: 7` |
| SUSFS | [susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu), branch `gki-android14-6.1` | `fda3dab6d5a6`, `v2.4.0` |
| Patches | [WildKernels/kernel_patches](https://github.com/WildKernels/kernel_patches) | `14baf6a7b405` |
| Baseband-guard | [vc-teahouse/Baseband-guard](https://github.com/vc-teahouse/Baseband-guard) | `48d9fdea643b` |
| Compiler | AOSP `clang-r487747c` (17.0.2) from the WildKernels toolchain cache | SHA-256 |
| Build tools, AnyKernel3 | WildKernels toolchain cache | SHA-256 |
| SUSFS source-compat script | [WildKernels/OnePlus_KernelSU_SUSFS](https://github.com/WildKernels/OnePlus_KernelSU_SUSFS) | `1376511c6e02` and SHA-256 |

A pin can be replaced for one run: `KSUN_COMMIT=<full sha> ./build.sh --fresh`.

## What the kernel contains

- KernelSU-Next with SUSFS `v2.4.0` built in.
- Baseband-guard (`CONFIG_BBG=y`).
- BBR and BBRv3 (`cubic` stays the default), `fq_codel`, `cake`, IP sets, IPv6 NAT, TTL and HL targets.
- NTSync and the Unicode bypass fix.
- OPlus SDP 900 mA (`CONFIG_OPLUS_SDP_900MA=y`).
- The WildKernels optimisation patches, ThinLTO, `-O2`.
- A vendor module blacklist (`CONFIG_DEBLOAT_VENDOR_MODULES`). The modules named in `BLACKLIST_MODULES` in `build.sh` are not loaded: OPlus security and telemetry modules, CoreSight and other debug drivers.

## What stays as in stock

- `uname -r` is `6.1.157-android14-11-o-g3d5d51510424` and the build user is `build-user@build-host`, the same strings the stock kernel reports. No `susfs set_uname` at runtime.
- `CONFIG_DEVTMPFS`, `CONFIG_SYSVIPC`, `CONFIG_PID_NS` and `CONFIG_USER_NS` stay off. No DroidSpaces options are added, so `/proc/filesystems` gains no entries.
- `CONFIG_SLIM_SCHED` and `CONFIG_SCHED_CLASS_EXT` stay off. `task_struct+0xe20` is then the zeroed `android_kabi_reserved3`, which `oplus_bsp_sched_assist.ko` tests before it dereferences the field.

### `/proc/config.gz`

By default the kernel embeds its own config. `CONFIG_TCP_CONG_ADVANCED` and `CONFIG_IP6_NF_NAT` are shown there as not set, but the `CONFIG_KSU*`, `CONFIG_BBG` and `CONFIG_NTSYNC` lines are readable by any app that opens `/proc/config.gz`. The audit reports them as leaks.

To embed the stock config instead, save it before building:

```bash
adb exec-out cat /proc/config.gz > stock/config.gz
```

Take it while the phone runs the stock kernel. Under a custom kernel the file holds whatever that kernel embedded.

## Build

```bash
./build.sh --fresh
```

`--fresh` unpacks a clean tree. The two halves can run separately:

```bash
./build.sh --fresh --patch-only
./build.sh --compile-only
```

The result is `dist/AK3_OP12_A17_android14-6.1.157_KSUN_33764_SuSFS_v2.4.0.zip`.

Host tools: `bash`, `git`, `curl`, `tar`, `gzip`, `zip`, `patch`, `make`, `bc`, `bison`, `flex`, `perl`, `python3`, OpenSSL and libelf with headers. `../lib/host-fixes/host-libbpf-const.patch` and `host-openssl4-no-engine.patch` let the kernel's host tools compile against glibc 2.44 and OpenSSL 4.

`uname -v` carries a fixed date, `Thu Dec 17 22:15:18 UTC 2026`. Set `KBUILD_BUILD_TIMESTAMP` to change it.

## Audit

The audit needs the stock modules, which come from the phone (root required):

```bash
slot=$(adb shell getprop ro.boot.slot_suffix)
mkdir -p stock/{vendor_boot,vendor_dlkm,system_dlkm} stock/raw/vb/rd

# first-stage modules from the vendor_boot ramdisk
adb exec-out "su -c 'dd if=/dev/block/by-name/vendor_boot$slot bs=4M 2>/dev/null'" > stock/raw/vendor_boot.img
unpack_bootimg --boot_img stock/raw/vendor_boot.img --out stock/raw/vb
lz4 -dc stock/raw/vb/vendor_ramdisk00 | (cd stock/raw/vb/rd && cpio -id --no-absolute-filenames --quiet)
find stock/raw/vb/rd -name '*.ko' -exec cp -t stock/vendor_boot {} +
cp "$(find stock/raw/vb/rd -name modules.load | head -1)" stock/vendor_boot/

# the rest
adb exec-out "su -c 'tar -C /vendor_dlkm/lib/modules -chf - .'" | tar -x -C stock/vendor_dlkm --no-same-owner
adb exec-out "su -c 'tar -C /system_dlkm/lib/modules -chf - .'" | tar -x -C stock/system_dlkm --no-same-owner
```

`unpack_bootimg` is part of the Android platform tools (`android-tools` on Arch).

```bash
O=work/kernel_platform/common/out
python3 audit_image.py --config "$O/.config" \
  "$O/arch/arm64/boot/Image" "$O/vmlinux.symvers" \
  stock/vendor_boot <stock Image> stock/vendor_dlkm stock/system_dlkm
```

`<stock Image>` is the `kernel` file from the unpacked stock `boot.img`. The script exits with status 2 when a first-stage symbol is missing, when any CRC differs, when the `task_struct` layout differs, or when an expected feature is absent from the config.

### Result

A rebuild from the pins above on 2026-12-19, checked against the modules of a phone on `CPH2581_17.0.0.100(EX01)`:

| Check | Result |
| --- | --- |
| First-stage modules (143 in the `vendor_boot` `modules.load`) | no missing symbols, no CRC mismatch |
| `vendor_boot` and `vendor_dlkm`, 582 unique modules | no CRC mismatch |
| The same plus `system_dlkm`, 642 unique modules | one CRC mismatch: `bluetooth.ko`, symbol `sk_filter_trim_cap` |
| Symbols the kernel does not export | 28, in three modules (see below) |
| `task_struct` | size `0x12c0`; `android_vendor_data1` `0xbd8`, `android_oem_data1` `0xdd8`, `saved_state` `0xe10`, `dmabuf_info` `0xe18`, `android_kabi_reserved3` `0xe20`, `thread` `0xe50` |

The `task_struct` reference in this run was the published release image, which boots this firmware. No stock `boot.img` was at hand on that day. The offsets are the same ones recorded earlier against the stock `CPH2581_17.0.0.100_EU` boot image.

Two clean builds from the pins differ in 1351 of 38357504 bytes: the module signing certificate, which the kernel generates anew each time, its two size fields, two `kallsyms` offsets behind it and the build ID.

Compared with the published release, the rebuild has the same embedded BTF, byte for byte, and the same config except `CONFIG_CC_CAN_LINK_STATIC`, which the host decides. The code is not identical. The release was built before the inputs were pinned, and the cause was not traced.

### Known limitations

Both were observed on a phone that runs the published release.

- `bluetooth.ko` from `system_dlkm` wants `sk_filter_trim_cap` with CRC `0xf5845708`, the published release exports `0x43b2b8f0`. The module is not loaded, and neither are `rfcomm`, `hidp`, `btqca`, `hci_uart`, `btbcm` and `btsdio`, which depend on it. Bluetooth was switched on on that phone and the Qualcomm `btpower` driver was loaded. What depends on the in-kernel Bluetooth stack was not tested.

  The cause was found on 2026-12-20: `CONFIG_BPF_STREAM_PARSER=y` adds members to `struct sk_psock`, and the CRC of every symbol whose signature reaches that struct changes with it. `build.sh` no longer sets the option. The kernel that [`oplus/build.sh OP12-A17`](../oplus/README.md) builds from the same pins was put through the audit on that day: no CRC mismatch in any of the 642 modules, `bluetooth.ko` included. That kernel was not flashed, and the published release is the older build.
- `oplus_bsp_game_opt.ko`, `oplus_bsp_mm_ermreclaimd.ko` and `oplus_bsp_sched_ext.ko` import vendor hooks this kernel does not export (`android_vh_scx_*`, `android_vh_lru_gen_*`, `android_vh_mglru_*` and others). They are not loaded.

## Flash

1. Update KernelSU-Next Manager and `/data/adb/ksud` to a `uapi: 7` build (`33762` or newer).
2. Back up the `boot` partition of the active slot.
3. Flash the zip with Kernel Flasher, or repack the stock `boot.img` with `magiskboot` and flash it to the active slot.
