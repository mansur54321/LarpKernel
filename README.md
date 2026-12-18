# oplus-wildkernels

Local reproducible GKI 2.0 kernel builders and KMI/BTF/CRC32 audit tools for OPlus devices with **KernelSU-Next (`uapi: 7`)** and **SUSFS v2.4.0**.

## Devices

| Directory | Device | SoC | Target Firmware | Kernel | Root / Hiding | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| [`op12-wildkernel-6.1.157`](./op12-wildkernel-6.1.157) | OnePlus 12 (`CPH2581EEA` / `OP595DL1`) | Snapdragon 8 Gen 3 (`SM8650` / `pineapple`) | ColorOS 17 (`CPH2581_17.0.0.100(EX01)`, Android 17) | `6.1.157-android14-11-o-g3d5d51510424` | KernelSU-Next `33764` (`uapi: 7`) + SUSFS `v2.4.0` (`fda3dab`) | Native stock `uname`, no `CONFIG_DEVTMPFS`, BBRv3, BBG, NTSync |
| [`rmx3770-wildkernel-6.6.118`](./rmx3770-wildkernel-6.6.118) | realme 11 Pro (`RMX3770` / `RE5869`) | Dimensity 7050 (`MT6877`) | realme UI 6 (`RMX3770_11.F.44` / `15.0.0.1910(CN01)`, Android 15) | `6.6.118-android15-8-WILD-4k` | KernelSU-Next `33762` (`uapi: 7`) + SUSFS `v2.4.0` | Auto AVB hash-footer signing (`41943040` B, `SHA256_RSA2048`) for MediaTek LK |

## Prebuilt Releases

Ready-to-flash AnyKernel3 archives and direct-flash boot images are published under [GitHub Releases](https://github.com/mansur54321/oplus-wildkernels/releases):

- **OnePlus 12 (`op12-a17-6.1.157-ksun33764`):** `AK3_OP12_A17_android14-6.1.157_KSUN_33764_SuSFS_v2.4.0.zip`
- **realme 11 Pro (`rmx3770-a15-6.6.118-ksun33762`):** `AK3_RMX3770_A15_android15-6.6.118_KSUN_33762_SuSFS_v2.4.0.zip` and `boot_RMX3770_A15_android15-6.6.118_KSUN_33762_SuSFS_v2.4.0_avb.img`

## Important Notes

- **KernelSU-Next `uapi: 7`:** Both builds use `uapi: 7`. Make sure `ksud` and KernelSU-Next Manager are updated to `33762+` (`uapi: 7`) before or together with flashing.
- **KMI Safety Audits:** Both directories include Python audit scripts (`audit_image.py`, `audit_rmx3770.py`) that validate `task_struct` BTF offsets and CRC32 `modversions` against stock vendor modules before flashing.
- **No private keys or stock dumps in git:** `stock/`, `keys/`, `cache/`, `work/`, and `dist/` are excluded via `.gitignore`.
