# OnePlusOSS lineup

One build script for every phone and tablet whose kernel source OnePlus publishes at [github.com/OnePlusOSS](https://github.com/OnePlusOSS). A file in [`devices/`](./devices) describes one device on one Android version and kernel sublevel, [`pins.conf`](./pins.conf) holds the inputs they share, and the [Build kernels](../.github/workflows/build.yml) workflow runs the script for all of them on GitHub Actions.

The result for each device is an AnyKernel3 zip with a GKI `Image`: KernelSU-Next, SUSFS v2.4.0 and the same additions as the [OnePlus 12 build](../op12-6.1.157).

## Devices

171 device files for 59 models: every Android version and kernel sublevel that the [WildKernels OnePlus project](https://github.com/WildKernels/OnePlus_KernelSU_SUSFS) builds, and `OP12-A17`.

A file is named `<MODEL>-<ANDROID>`, with `-<kernel version>` at the end when it is pinned to an older sublevel:

- `OP13-A16` follows the Android 16 branch of the OnePlus 13. `./update-pins.sh` moves it to the head of that branch, so its kernel version grows as OnePlus publishes source.
- `OP13-A16-6.6.89` stays on the commit where that branch was at 6.6.89. It has `FROZEN=1` and no `BRANCH`. It is for a phone whose firmware still runs 6.6.89, before the OTA that brings a later sublevel.

### Which file fits a phone

`adb shell uname -r` prints a string like `6.1.118-android14-11-o-g…`: kernel 6.1.118, KMI generation `android14`. Take the file of your model and Android version with the same kernel version.

The installer in the zip reads the kernel in the `boot` partition and stops when the `androidNN` part differs, or when the zip holds an older kernel than the phone runs. It lets a newer one through. The per-sublevel files are there so that the versions can be equal.

| Model | Platform | KMI | A14 | A15 | A16 | A17 |
| --- | --- | --- | --- | --- | --- | --- |
| `OP-ACE` | mt6895 | 12-5.10 | **5.10.168** | 5.10.209 5.10.226 **5.10.236** |  |  |
| `OP-ACE-2` | sm8475 | 12-5.10 |  | 5.10.209 **5.10.226** | **5.10.236** |  |
| `OP-ACE-2V` | mt6983 | 12-5.10 | **5.10.168** | 5.10.209 **5.10.226** | **5.10.236** |  |
| `OP-ACE-RACE` | mt6895 | 12-5.10 | **5.10.168** | 5.10.209 5.10.226 **5.10.236** |  |  |
| `OP-NORD-3` | mt6983 | 12-5.10 | **5.10.198** | 5.10.209 **5.10.226** | **5.10.236** |  |
| `OP-PAD-GO` | mt6789 | 12-5.10 | **5.10.209** |  |  |  |
| `OP-PAD-LITE` | mt6789 | 12-5.10, 16-6.12 |  | **5.10.226** | **6.12.23** |  |
| `OP-PAD-MT6983` | mt6983 | 12-5.10 | **5.10.209** | 5.10.209 **5.10.226** | **5.10.236** |  |
| `OP10pro` | sm8450 | 12-5.10 | **5.10.209** | 5.10.209 **5.10.226** | **5.10.236** |  |
| `OP10r` | mt6895 | 12-5.10 | **5.10.168** | **5.10.209** |  |  |
| `OP10t` | sm8475 | 12-5.10 |  | 5.10.209 5.10.226 **5.10.236** |  |  |
| `OP11r` | sm8475 | 12-5.10 | **5.10.209** | 5.10.209 **5.10.226** | **5.10.236** |  |
| `OP-ACE-2-PRO` | sm8550 | 13-5.15 |  | 5.15.149 **5.15.167** | **5.15.180** |  |
| `OP-ACE-3` | sm8550 | 13-5.15 |  | 5.15.149 **5.15.167** | 5.15.167 **5.15.180** |  |
| `OP-N6` | mt6835 | 13-5.15 |  |  | 5.15.180 **5.15.197** |  |
| `OP-N6X` | mt6835 | 13-5.15 |  |  | **5.15.197** |  |
| `OP-NORD-4-CE` | sm7550 | 13-5.15 |  | 5.15.149 5.15.167 **5.15.180** | **5.15.180** |  |
| `OP-OPEN` | sm8550 | 13-5.15 |  | 5.15.149 **5.15.167** | 5.15.167 **5.15.180** |  |
| `OP11` | sm8550 | 13-5.15 | **5.15.123** | 5.15.149 **5.15.167** | 5.15.167 5.15.180 **5.15.197** |  |
| `OP12r` | sm8550 | 13-5.15 |  | 5.15.149 **5.15.167** | 5.15.167 5.15.180 **5.15.197** |  |
| `OP-ACE-3-PRO` | sm8650 | 14-6.1 | **6.1.75** | 6.1.75 **6.1.118** | 6.1.118 **6.1.141** |  |
| `OP-ACE-3V` | sm7675 | 14-6.1 |  | 6.1.75 **6.1.118** | 6.1.118 **6.1.141** |  |
| `OP-ACE-5` | sm8650 | 14-6.1 |  | 6.1.75 **6.1.118** | 6.1.118 **6.1.141** |  |
| `OP-ACE-5-RACE` | mt6989 | 14-6.1 |  | **6.1.115** | 6.1.134 **6.1.157** |  |
| `OP-NORD-4` | sm7675 | 14-6.1 |  | 6.1.75 **6.1.118** | 6.1.118 6.1.141 **6.1.157** |  |
| `OP-NORD-5` | sm8635 | 14-6.1 |  | **6.1.118** | 6.1.118 6.1.141 **6.1.157** |  |
| `OP-NORD-CE-5` | mt6897 | 14-6.1 |  | **6.1.115** | 6.1.134 **6.1.157** |  |
| `OP-NORD-CE4-LITE` | sm6375 | 14-6.1 |  | **6.1.75** | 6.1.118 **6.1.141** |  |
| `OP-NORD-CE6` | sm7635 | 14-6.1 |  |  | **6.1.141** |  |
| `OP-NORD-CE6-LITE` | mt6878 | 14-6.1 |  |  | **6.1.134** |  |
| `OP-PAD-2-SM8650` | sm8650 | 14-6.1 |  | 6.1.75 **6.1.118** | 6.1.118 **6.1.141** |  |
| `OP-PAD-3-MT6897` | mt6897 | 14-6.1 |  | 6.1.75 **6.1.128** | **6.1.134** |  |
| `OP-PAD-GO-2` | mt6878 | 14-6.1 |  |  | **6.1.134** |  |
| `OP-PAD-PRO` | sm8650 | 14-6.1 | **6.1.75** | 6.1.75 **6.1.118** | **6.1.118** |  |
| `OP-TURBO-6V` | sm7635 | 14-6.1 |  |  | 6.1.118 **6.1.141** |  |
| `OP-TURBO-6X` | mt6878 | 14-6.1 |  |  | 6.1.134 **6.1.157** |  |
| `OP12` | sm8650 | 14-6.1 | **6.1.57** | 6.1.75 **6.1.118** | 6.1.118 **6.1.141** | **6.1.157** |
| `OP13r` | sm8650 | 14-6.1 |  | 6.1.75 **6.1.118** | 6.1.118 6.1.141 **6.1.157** |  |
| `OP-ACE-5-PRO` | sm8750 | 15-6.6 |  | 6.6.30 **6.6.66** | 6.6.89 **6.6.118** |  |
| `OP-ACE-5-ULTRA` | mt6991 | 15-6.6 |  | 6.6.50 **6.6.89** | 6.6.89 **6.6.118** |  |
| `OP-ACE-6` | sm8750 | 15-6.6 |  |  | 6.6.89 **6.6.118** |  |
| `OP-NORD-6` | sm8735 | 15-6.6 |  |  | **6.6.89** |  |
| `OP-NORD-N30-SE` | mt6833 | 15-6.6 |  | **6.6.30** |  |  |
| `OP-PAD-2-MT6991` | mt6991 | 15-6.6 |  |  | **6.6.89** |  |
| `OP-PAD-2-PRO` | sm8750 | 15-6.6 |  | 6.6.30 **6.6.57** | 6.6.89 **6.6.118** |  |
| `OP-PAD-3-SM8750` | sm8750 | 15-6.6 |  | 6.6.30 **6.6.57** | 6.6.89 **6.6.118** |  |
| `OP-TURBO-6` | sm8735 | 15-6.6 |  |  | **6.6.89** |  |
| `OP13` | sm8750 | 15-6.6 |  | 6.6.30 | 6.6.89 **6.6.118** |  |
| `OP13-CPH` | sm8750 | 15-6.6 |  | 6.6.56 **6.6.89** |  |  |
| `OP13-PJZ` | sm8750 | 15-6.6 |  | **6.6.66** |  |  |
| `OP13S` | sm8750 | 15-6.6 |  | **6.6.56** | 6.6.89 **6.6.118** |  |
| `OP13T` | sm8750 | 15-6.6 |  | 6.6.56 **6.6.66** | 6.6.89 **6.6.118** |  |
| `OP-ACE-6-ULTRA` | mt6993 | 16-6.12 |  |  | **6.12.58** |  |
| `OP-ACE-6T` | sm8845 | 16-6.12 |  |  | **6.12.38** |  |
| `OP-PAD-3-PRO` | sm8850 | 16-6.12 |  |  | **6.12.58** |  |
| `OP-PAD-4` | sm8850 | 16-6.12 |  |  | **6.12.58** |  |
| `OP15` | sm8850 | 16-6.12 |  |  | 6.12.23 **6.12.58** |  |
| `OP15r` | sm8845 | 16-6.12 |  |  | **6.12.38** |  |
| `OP15T` | sm8850 | 16-6.12 |  |  | **6.12.38** |  |

The kernel versions are the ones the workflow read from each source tree on 2026-12-19. Bold is the file `<MODEL>-<ANDROID>`, which follows a branch; plain is a file `<MODEL>-<ANDROID>-<version>`, pinned to a commit. KMI `14-6.1` stands for `android14-6.1`.

- The OnePlus 13 has two Android 15 branches, so it has two models there: `OP13-CPH` builds from `sm8750_v_15.0.0_oneplus_13_global` and `OP13-PJZ` from `sm8750_v_15.0.0_oneplus_13`. `OP13-A15-6.6.30` is the commit both branches grew from, and on Android 16 there is one branch again.
- `OP-PAD-LITE` has two KMIs because its Android 15 branch holds a 5.10 kernel and its Android 16 branch a 6.12 one.
- An OPPO or realme phone on the same platform and firmware generation runs the same GKI kernel; which file fits which phone is not tracked here.

The model names, branches, commits of the pinned sublevels, compilers and per-platform switches were taken from the WildKernels configuration as it was on 2026-12-15 (commit `d86cbd6`).

### Android 17

OnePlus has not published Android 17 kernel source. On 2026-12-19 none of the 88 kernel repositories of [OnePlusOSS](https://github.com/OnePlusOSS) had a branch newer than `_b_16.0.0`, and [kernel_manifest](https://github.com/OnePlusOSS/kernel_manifest) had no Android 17 manifest.

`OP12-A17` exists because the Android 17 firmware of the OnePlus 12, 17.0.0.100, runs 6.1.157, and the Android 16 branch of the OnePlus 13R is the published tree of the same platform at that sublevel. The file builds from that branch and sets the release string of the stock kernel. It has `FROZEN=1`, so `update-pins.sh` does not move it past the sublevel of the firmware.

Another device can get a file the same way once its Android 17 firmware is on a phone: `uname -r` gives the sublevel and the release string, and a published branch of the same platform at that sublevel gives the source. There are no such files yet, because a file written without the string from a phone would be a guess.

## Build on GitHub Actions

Actions, then **Build kernels**, then **Run workflow**. Or from a terminal:

```bash
gh workflow run build.yml -f devices=all
gh workflow run build.yml -f devices="OP13-A16* OP12-*" -f release=true
gh workflow run build.yml -f devices="*-A15*" -f patch_only=true
```

| Input | Default | Meaning |
| --- | --- | --- |
| `devices` | `all` | Names of device files separated by spaces; shell globs work |
| `droidspaces` | on | Add the Droidspaces options, see below |
| `patch_only` | off | Stop once the patches are applied: a check of the pins that takes a few minutes per device |
| `release` | off | Put the zips and a `SHA256SUMS` file into a draft release |

Each file is its own job on a standard `ubuntu-24.04` runner. On 2026-12-19 a job took 12 to 32 minutes, and a run of all 171 files took 1 hour 27 minutes with 40 jobs running at a time. The zip and a `.info` file with its hashes are kept as the artifact `kernel-<DEVICE>`. A draft release is visible only to the repository owner until it is published by hand.

## Build locally

```bash
./build.sh OP13-A16                  # fetch, patch, compile, package
./build.sh OP13-A16 --fresh          # the same from a clean source tree
./build.sh OP13-A16 --patch-only     # stop before the compiler
./build.sh OP13-A16 --compile-only   # compile the tree that is already patched
```

The zip lands in `dist/`. `cache/` keeps the downloads (0.7 to 2.3 GB for a compiler, 1.2 to 1.8 GB more for Rust on 6.12) and `work/<DEVICE>/` the source tree: 5.5 GB after a build of a 6.1 device.

Host tools: the same as for the OnePlus 12 build, listed in the [main README](../README.md#build).

| Switch | Default | Effect |
| --- | --- | --- |
| `DROIDSPACES=0` | `1` | Leaves `SYSVIPC`, `DEVTMPFS`, `POSIX_MQUEUE`, `PID_NS`, `USER_NS` and `MACVLAN` as in the stock config. With them on, `/proc/filesystems` and `/proc/self/ns` differ from stock, which an app can read |
| `UNAME_SUFFIX=...` | see below | What follows `-<android release>-` in `uname -r` |

`uname -r` has the shape the stock kernels have, `6.6.89-android15-8-o-g<commit>-4k`: the KMI generation from the source tree and the first 12 digits of the pinned OnePlusOSS commit. The commit differs from the one in the stock firmware, because OnePlus builds from an internal tree. When you know the stock string of a firmware, set `UNAME_SUFFIX` in the device file, as `OP12-A17.conf` does.

## What a build contains

The steps of `build.sh`, in order:

1. KernelSU-Next from a pinned commit, wired into `drivers/` the way its `setup.sh` does it.
2. SUSFS v2.4.0 for the KMI of the device, with the WildKernels fixes for KernelSU-Next and for the places where a OnePlus tree differs from plain GKI.
3. Baseband-guard LSM. On sm8850 and sm8845 it lets `abl` and `efisp` be written, and the installer asks about that with the volume keys.
4. HMBIRD scheduler patches on the 13 models that have them, the module overlay mechanism, 900 mA for USB data ports.
5. The WildKernels optimisation patch set, NTSync, the Unicode path fix.
6. BBR and BBRv3 (BBR only on 6.12), CAKE, PIE and FQ qdiscs, TTL targets, IP sets, IPv6 NAT.
7. Droidspaces options, unless `DROIDSPACES=0`.
8. A `/proc/config.gz` that does not list `TCP_CONG_ADVANCED` and `IP6_NF_NAT`, and the vendor module blacklist.

Two things the WildKernels builds do are left out: prebuilt `.ko` files are not embedded through the module overlay, and the USB-ADB gate is not applied.

## Inputs are pinned

- The kernel source and the vendor tree of each device: `COMMON_COMMIT` and `MODULES_COMMIT` in its file.
- KernelSU-Next, SUSFS (one commit per KMI), `kernel_patches`, Baseband-guard: full commit SHAs in `pins.conf`.
- Compilers, build tools, Rust, AnyKernel3: archives checked against [`toolchains.sha256`](./toolchains.sha256).
- The actions the workflow uses: full commit SHAs in the workflow file.

The build host does not reach the image either. Two of its properties used to, and the script now fixes both:

- clang turns on outline atomics by itself when the host has an arm64 GCC installed. The kernel does not use them, but the attribute changed the hash of every ThinLTO module, and with it the symbol names in `kallsyms`. The script passes `-mno-outline-atomics`.
- Kconfig records in `CC_CAN_LINK` and `CC_CAN_LINK_STATIC` whether the host can link arm64 user programs. `scripts/cc-can-link.sh` is replaced with one that answers no.

On 2026-12-19 `OP12-A17` was built from the same commit on a GitHub runner (Ubuntu 24.04) and on an Arch-based machine that has `aarch64-linux-gnu-gcc`. The images differ in 1165 of 38357504 bytes: two build IDs, the module signing certificate with its two size fields, and the `kallsyms` offsets behind it. The kernel generates a new signing key for every build, so those bytes differ between any two builds.

`./update-pins.sh` moves `COMMON_COMMIT` and `MODULES_COMMIT` of every file that follows a branch to the current head of that branch and prints what changed; a file with `FROZEN=1` is skipped. Review `git diff`, run the workflow, commit.

## Adding a device

Copy the file of a device on the same platform, set `MODEL`, `OS_VERSION`, `BRANCH` and the two repositories, and run `./update-pins.sh <FILE>`. For a new platform take the compiler and build-tools revisions from the device's manifest in [OnePlusOSS/kernel_manifest](https://github.com/OnePlusOSS/kernel_manifest) and add the SHA-256 of the archives to `toolchains.sha256`.

| Field | Meaning |
| --- | --- |
| `MODEL`, `OS_VERSION` | Go into the zip name and select the HMBIRD patch |
| `SOC`, `PLATFORM` | Select the per-platform fixes |
| `KMI` | Selects the SUSFS commit; the script stops if the source tree says otherwise |
| `COMMON_PATH` | Where the kernel tree sits: `kernel_platform/common` on Qualcomm, `kernel-<version>` on MediaTek |
| `CLANG` | `<prebuilts revision>/<clang version>`, or `zyc` |
| `RUST`, `CLANG_TOOLS` | Rust and bindgen for 6.12 |
| `LTO`, `HMBIRD`, `BBR3`, `KCFLAGS_EXTRA`, `CONFIG_DISABLE`, `BLACKLIST_MODULES` | Per-device build options |
| `BRANCH` | The OnePlusOSS branch that `update-pins.sh` follows |
| `FROZEN=1` | `update-pins.sh` leaves the commits alone |
| `HMBIRD_DIR`, `NTSYNC_COMPAT` | An older sublevel needs the HMBIRD patch from a subfolder of `kernel_patches`, or the NTSync patch of another Android version |

To keep a sublevel after a branch has moved on, copy the file to `<MODEL>-<ANDROID>-<kernel version>.conf` before you run `update-pins.sh`, remove `BRANCH` and add `FROZEN=1`.

## Status

See the table in the [main README](../README.md#devices) for what has been compiled and what has been booted.
