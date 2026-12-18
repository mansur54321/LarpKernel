# OnePlus 12 (`CPH2581EEA`) — `android14-6.1.157`

Local GKI 2.0 kernel builder for **OnePlus 12 (`SM8650` / `pineapple`)** running **ColorOS 17 / Android 17 (`CPH2581_17.0.0.100(EX01)`)**.

## Stack

- **Base kernel:** `OnePlusOSS/android_kernel_common_oneplus_sm8650` (`6.1.157`, commit `7a7ae28e84`)
- **KernelSU-Next:** `dev` @ `8d5f83e6` (`v33764`, `uapi: 7`)
- **SUSFS:** `v2.4.0` (`gki-android14-6.1` @ `fda3dab`, includes `susfs_selinux_inode_setxattr`)
- **Extras:** Baseband-guard (`CONFIG_BBG=y`), BBRv3 (`CONFIG_TCP_CONG_BBR3=y`) + `fq_codel`/`cake`, NTSync, Unicode bypass fix, OPlus SDP 900mA, vendor module blacklist, ThinLTO (`clang-r487747c`)
- **Play Integrity hygiene:**
  - Native stock `uname -r`: `6.1.157-android14-11-o-g3d5d51510424` (`build-user@build-host`) — no custom `-WILD` suffix and no runtime `susfs set_uname` needed.
  - Stock GKI `/proc/filesystems` parity: `CONFIG_DEVTMPFS`, `CONFIG_SYSVIPC`, `CONFIG_PID_NS`, and `CONFIG_USER_NS` are disabled to match stock `CPH2581_17.0.0.100_EU/boot.img`.
  - `CONFIG_SLIM_SCHED` and `CONFIG_SCHED_CLASS_EXT` kept disabled so `task_struct+0xe20` stays zeroed (`android_kabi_reserved3`) for `oplus_bsp_sched_assist.ko`.

## Verified Audit (`CPH2581_17.0.0.100_EU`)

- **BTF `task_struct`:** size `0x12c0 == 0x12c0`; `android_vendor_data1` (`0xbd8`), `android_oem_data1` (`0xdd8`), `saved_state` (`0xe10`), `dmabuf_info` (`0xe18`), `android_kabi_reserved3` (`0xe20`), `thread` (`0xe50`) match stock 1:1.
- **CRC32 modversions:** checked all **490** `.ko` modules from stock A17 `vendor_boot.img` → **`mismatch = 0`**.

## Build

All sources and prebuilt Clang/build-tools are downloaded automatically into `./cache/`:

```bash
./build.sh --fresh
```

Split stages:

```bash
./build.sh --fresh --patch-only
./build.sh --compile-only
```

Host patches in `scripts/` fix building `libbpf` and `extract-cert` on modern Linux hosts (glibc 2.44+ / OpenSSL 4).

## Flashing

1. Update KernelSU-Next Manager and `/data/adb/ksud` to a `uapi: 7` build (`33762+`).
2. Back up your current `boot` partition (`boot_a` / `boot_b`).
3. Flash `AK3_OP12_A17_android14-6.1.157_KSUN_33764_SuSFS_v2.4.0.zip` via Kernel Flasher (or repack `boot.img` with `magiskboot` and flash to active `boot` slot).
