# realme 11 Pro (`RMX3770`) — `android15-6.6.118`

Local GKI 2.0 kernel builder and KMI/AVB tooling for **realme 11 Pro (`RMX3770` / `RE5869` / MediaTek `MT6877`)** running **realme UI 6 / Android 15 (`RMX3770_11.F.44` / `15.0.0.1910(CN01)`)**.

## Stack

- **Base kernel:** AOSP `android15-6.6-2026-01` (`6.6.118`, `clang-r510928`)
- **KernelSU-Next:** `v33762` (`uapi: 7`)
- **SUSFS:** `v2.4.0`
- **Extras:** Baseband-guard, BBRv3, NTSync, Unicode fix, stock `/proc/config.gz` spoof, `hide_adb_jdwp_sockets`, ThinLTO
- **AVB Signing:** `build.sh` automatically signs `boot_*.img` with `avbtool add_hash_footer` (`41943040` B, `SHA256_RSA2048`) using a local RSA-2048 key in `keys/rmx3770_avb_rsa2048.pem` (auto-generated on first build; never committed).

## Critical MediaTek LK Boot Note (`MT6877`)

`vbmeta` on `RMX3770` defines a `Chain Partition: boot` descriptor. Even with an unlocked bootloader, MediaTek LK crashes with `LK_CRASH` (`ASSERT: g_boot_info.hdr_loaded`) if the `boot` partition lacks a structurally valid AVB hash footer.

- For `fastboot flash boot`, always flash **`boot_RMX3770_A15_android15-6.6.118_KSUN_33762_SuSFS_v2.4.0_avb.img`** (40 MiB, AVB-signed).
- Alternatively, flash `AK3_RMX3770_A15_android15-6.6.118_KSUN_33762_SuSFS_v2.4.0.zip` via AnyKernel3 / Kernel Flasher.
- Keep stock `init_boot` unmodified when using GKI KernelSU-Next.

## Build & Audit

Place the prebuilt archives (`clang-r510928.tar.gz`, `common-android15-6.6-2026-01.tar.gz`, `AnyKernel3.tar.gz`, `build-tools.tar.gz`) in `./cache/` and stock BTF/modules in `./stock/` (for `audit_rmx3770.py`), then run:

```bash
./build.sh --fresh
```

To pull verified stock F.44 recovery images (`boot`, `init_boot`, `vbmeta`) via OTA range requests:

```bash
ADB_SERIAL=<your_device_serial> python3 scripts/fetch_factory_f44.py
```
