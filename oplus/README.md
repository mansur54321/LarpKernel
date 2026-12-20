# OPlus lineup

One build script for GKI kernels of OPlus phones and tablets. A file in [`devices/`](./devices) names one kernel: its source, its compiler and its options. [`pins.conf`](./pins.conf) holds the inputs all files share, and the [Build kernels](../.github/workflows/build.yml) workflow runs the script for any set of files on GitHub Actions.

There are three kinds of files:

- OnePlus models on Android 14 to 16, built from the source OnePlus publishes at [github.com/OnePlusOSS](https://github.com/OnePlusOSS).
- OnePlus models on Android 17, built from that source where it reaches the kernel version of the firmware, and from the Android common kernel where it does not.
- Generic files named after a kernel version, built from the Android common kernel. They are for realme and OPPO phones, whose source is not in OnePlusOSS.

The result of a build is an AnyKernel3 zip with a GKI `Image`: KernelSU-Next, SUSFS v2.4.0 and the additions listed under [What a build contains](#what-a-build-contains).

## Devices

204 device files for 59 OnePlus models: every Android version and kernel sublevel that the [WildKernels OnePlus project](https://github.com/WildKernels/OnePlus_KernelSU_SUSFS) builds for Android 14 to 16, and one file per model for [Android 17](#android-17). The 35 [generic files](#generic-gki-files) are listed further down.

A file is named `<MODEL>-<ANDROID>`, with `-<kernel version>` at the end when it is pinned to an older sublevel:

- `OP13-A16` follows the Android 16 branch of the OnePlus 13. `./update-pins.sh` moves it to the head of that branch, so its kernel version grows as OnePlus publishes source.
- `OP13-A16-6.6.89` stays on the commit where that branch was at 6.6.89. It has `FROZEN=1` and no `BRANCH`. It is for a phone whose firmware still runs 6.6.89, before the OTA that brings a later sublevel.
- `OP13-A17` is pinned too: there is no Android 17 branch to follow.

### Which file fits a phone

`adb shell uname -r` prints a string like `6.1.118-android14-11-o-g…`: kernel 6.1.118, KMI generation `android14`. Take the file of your model and Android version with the same kernel version.

The installer in the zip reads the kernel in the `boot` partition and stops when the `androidNN` part differs, or when the zip holds an older kernel than the phone runs. It lets a newer one through. The per-sublevel files are there so that the versions can be equal.

A model code is the name with `OP` for OnePlus: `OP13` is the OnePlus 13, `OP-ACE-5-PRO` the OnePlus Ace 5 Pro. Some codes end with a platform (`OP-PAD-3-SM8750`, `OP-PAD-3-MT6897`) or with the start of a model number (`OP13-CPH` for the OnePlus 13 sold outside China, `OP13-PJZ` for the one sold in China), which tells apart devices that share a name. A version in bold is the file that follows its branch.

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
| `OP-ACE-3` | sm8550 | 13-5.15 |  | 5.15.149 **5.15.167** | 5.15.167 **5.15.180** | 5.15.197 |
| `OP-N6` | mt6835 | 13-5.15 |  |  | 5.15.180 **5.15.197** |  |
| `OP-N6X` | mt6835 | 13-5.15 |  |  | **5.15.197** |  |
| `OP-NORD-4-CE` | sm7550 | 13-5.15 |  | 5.15.149 5.15.167 **5.15.180** | **5.15.180** |  |
| `OP-OPEN` | sm8550 | 13-5.15 |  | 5.15.149 **5.15.167** | 5.15.167 **5.15.180** | 5.15.197 |
| `OP11` | sm8550 | 13-5.15 | **5.15.123** | 5.15.149 **5.15.167** | 5.15.167 5.15.180 **5.15.197** | 5.15.197 |
| `OP12r` | sm8550 | 13-5.15 |  | 5.15.149 **5.15.167** | 5.15.167 5.15.180 **5.15.197** | 5.15.197 |
| `OP-ACE-3-PRO` | sm8650 | 14-6.1 | **6.1.75** | 6.1.75 **6.1.118** | 6.1.118 **6.1.141** | 6.1.157 |
| `OP-ACE-3V` | sm7675 | 14-6.1 |  | 6.1.75 **6.1.118** | 6.1.118 **6.1.141** | 6.1.157 |
| `OP-ACE-5` | sm8650 | 14-6.1 |  | 6.1.75 **6.1.118** | 6.1.118 **6.1.141** | 6.1.157 |
| `OP-ACE-5-RACE` | mt6989 | 14-6.1 |  | **6.1.115** | 6.1.134 **6.1.157** | 6.1.157 |
| `OP-NORD-4` | sm7675 | 14-6.1 |  | 6.1.75 **6.1.118** | 6.1.118 6.1.141 **6.1.157** |  |
| `OP-NORD-5` | sm8635 | 14-6.1 |  | **6.1.118** | 6.1.118 6.1.141 **6.1.157** | 6.1.157 |
| `OP-NORD-CE-5` | mt6897 | 14-6.1 |  | **6.1.115** | 6.1.134 **6.1.157** | 6.1.172 |
| `OP-NORD-CE4-LITE` | sm6375 | 14-6.1 |  | **6.1.75** | 6.1.118 **6.1.141** |  |
| `OP-NORD-CE6` | sm7635 | 14-6.1 |  |  | **6.1.141** | 6.1.157 |
| `OP-NORD-CE6-LITE` | mt6878 | 14-6.1 |  |  | **6.1.134** | 6.1.172 |
| `OP-PAD-2-SM8650` | sm8650 | 14-6.1 |  | 6.1.75 **6.1.118** | 6.1.118 **6.1.141** | 6.1.157 |
| `OP-PAD-3-MT6897` | mt6897 | 14-6.1 |  | 6.1.75 **6.1.128** | **6.1.134** |  |
| `OP-PAD-GO-2` | mt6878 | 14-6.1 |  |  | **6.1.134** |  |
| `OP-PAD-PRO` | sm8650 | 14-6.1 | **6.1.75** | 6.1.75 **6.1.118** | **6.1.118** | 6.1.157 |
| `OP-TURBO-6V` | sm7635 | 14-6.1 |  |  | 6.1.118 **6.1.141** | 6.1.157 |
| `OP-TURBO-6X` | mt6878 | 14-6.1 |  |  | 6.1.134 **6.1.157** |  |
| `OP12` | sm8650 | 14-6.1 | **6.1.57** | 6.1.75 **6.1.118** | 6.1.118 **6.1.141** | 6.1.157 |
| `OP13r` | sm8650 | 14-6.1 |  | 6.1.75 **6.1.118** | 6.1.118 6.1.141 **6.1.157** | 6.1.157 |
| `OP-ACE-5-PRO` | sm8750 | 15-6.6 |  | 6.6.30 **6.6.66** | 6.6.89 **6.6.118** | 6.6.118 |
| `OP-ACE-5-ULTRA` | mt6991 | 15-6.6 |  | 6.6.50 **6.6.89** | 6.6.89 **6.6.118** | 6.6.118 |
| `OP-ACE-6` | sm8750 | 15-6.6 |  |  | 6.6.89 **6.6.118** | 6.6.118 |
| `OP-NORD-6` | sm8735 | 15-6.6 |  |  | **6.6.89** | 6.6.118 |
| `OP-NORD-N30-SE` | mt6833 | 15-6.6 |  | **6.6.30** |  |  |
| `OP-PAD-2-MT6991` | mt6991 | 15-6.6 |  |  | **6.6.89** |  |
| `OP-PAD-2-PRO` | sm8750 | 15-6.6 |  | 6.6.30 **6.6.57** | 6.6.89 **6.6.118** | 6.6.118 |
| `OP-PAD-3-SM8750` | sm8750 | 15-6.6 |  | 6.6.30 **6.6.57** | 6.6.89 **6.6.118** | 6.6.118 |
| `OP-TURBO-6` | sm8735 | 15-6.6 |  |  | **6.6.89** | 6.6.118 |
| `OP13` | sm8750 | 15-6.6 |  | 6.6.30 | 6.6.89 **6.6.118** | 6.6.118 |
| `OP13-CPH` | sm8750 | 15-6.6 |  | 6.6.56 **6.6.89** |  |  |
| `OP13-PJZ` | sm8750 | 15-6.6 |  | **6.6.66** |  |  |
| `OP13S` | sm8750 | 15-6.6 |  | **6.6.56** | 6.6.89 **6.6.118** | 6.6.118 |
| `OP13T` | sm8750 | 15-6.6 |  | 6.6.56 **6.6.66** | 6.6.89 **6.6.118** | 6.6.118 |
| `OP-ACE-6-ULTRA` | mt6993 | 16-6.12 |  |  | **6.12.58** | 6.12.69 |
| `OP-ACE-6T` | sm8845 | 16-6.12 |  |  | **6.12.38** | 6.12.69 |
| `OP-PAD-3-PRO` | sm8850 | 16-6.12 |  |  | **6.12.58** | 6.12.69 |
| `OP-PAD-4` | sm8850 | 16-6.12 |  |  | **6.12.58** | 6.12.69 |
| `OP15` | sm8850 | 16-6.12 |  |  | 6.12.23 **6.12.58** | 6.12.69 |
| `OP15r` | sm8845 | 16-6.12 |  |  | **6.12.38** | 6.12.69 |
| `OP15T` | sm8850 | 16-6.12 |  |  | **6.12.38** | 6.12.69 |

The kernel versions are the ones the workflow read from each source tree on 2026-12-19. Bold is a file `<MODEL>-<ANDROID>` that follows a branch; plain is a file pinned to a commit: `<MODEL>-<ANDROID>-<version>`, and every file in the A17 column. KMI `14-6.1` stands for `android14-6.1`.

- The OnePlus 13 has two Android 15 branches, so it has two models there: `OP13-CPH` builds from `sm8750_v_15.0.0_oneplus_13_global` and `OP13-PJZ` from `sm8750_v_15.0.0_oneplus_13`. `OP13-A15-6.6.30` is the commit both branches grew from, and on Android 16 there is one branch again.
- `OP-PAD-LITE` has two KMIs because its Android 15 branch holds a 5.10 kernel and its Android 16 branch a 6.12 one.
- An OPPO or realme phone is not in this table. It takes a [generic file](#generic-gki-files) of its kernel version; [realme.md](./realme.md) lists the versions per realme model.

The model names, branches, commits of the pinned sublevels, compilers and per-platform switches were taken from the WildKernels configuration as it was on 2026-12-15 (commit `d86cbd6`).

### Android 17

Android 17 reaches these phones as ColorOS 17. OnePlus has not published kernel source for it: on 2026-12-19 none of the 88 kernel repositories of [OnePlusOSS](https://github.com/OnePlusOSS) had a branch newer than `_b_16.0.0`, and [kernel_manifest](https://github.com/OnePlusOSS/kernel_manifest) had no Android 17 manifest.

The firmware is out, and the kernels in it are known. [oem-kernel-build-version](https://github.com/luigimak/oem-kernel-build-version) reads the kernel release string out of OTA packages; on 2026-12-19 it listed Android 17 firmware for 38 OnePlus models, 34 of them in this lineup. Its row for `CPH2581_17.0.0.100(EX01)` is the string a OnePlus 12 on that firmware prints.

Each of the 34 models has one file `<MODEL>-A17`, at the kernel version its Android 17 firmware runs. `UNAME_SUFFIX` in the file is the release string of the newest build, and the comment at the top lists the strings of the other builds. The kernel source is the first of these that exists:

| Source | Files | Models |
| --- | --- | --- |
| The model's own Android 16 branch, which is at the version the Android 17 firmware runs | 13 | `OP-ACE-5-PRO`, `OP-ACE-5-RACE`, `OP-ACE-5-ULTRA`, `OP-ACE-6`, `OP-NORD-5`, `OP-PAD-2-PRO`, `OP-PAD-3-SM8750`, `OP11`, `OP12r`, `OP13`, `OP13S`, `OP13T`, `OP13r` |
| The Android 16 branch of another model that is at that version, where the model's own branch stopped earlier. The vendor tree stays the model's own | 10 | `OP-ACE-3`, `OP-ACE-3-PRO`, `OP-ACE-3V`, `OP-ACE-5`, `OP-NORD-CE6`, `OP-OPEN`, `OP-PAD-2-SM8650`, `OP-PAD-PRO`, `OP-TURBO-6V`, `OP12` |
| The Android common kernel, where OnePlus has published no tree of that platform at that version | 11 | `OP-ACE-6-ULTRA`, `OP-ACE-6T`, `OP-NORD-6`, `OP-NORD-CE-5`, `OP-NORD-CE6-LITE`, `OP-PAD-3-PRO`, `OP-PAD-4`, `OP-TURBO-6`, `OP15`, `OP15T`, `OP15r` |

A stock kernel that Google built says which commit it came from: `6.12.69-android16-6-g5fd39602326e-ab16372235-4k` is commit `5fd39602326e` of [`kernel/common`](https://android.googlesource.com/kernel/common). Each 6.12.69 and 6.6.118 file of the third row builds the commit that its newest firmware names. The 6.1.172 kernels of `OP-NORD-CE-5` and `OP-NORD-CE6-LITE` were built by OPlus from a tree that is not published; their files use a commit of `android14-6.1` at 6.1.172. A file built from the common kernel has no vendor tree and no HMBIRD patch.

Two choices follow the configuration of [OnePlus-KsuNext_NMS](https://github.com/Bouteillepleine/OnePlus-KsuNext_NMS), a project that builds for ColorOS 17: `OP-NORD-CE6` and `OP-TURBO-6V` take the kernel tree of the sm7675 repository, and the 6.1.172 files take the commit that project uses.

Two settings differ from the Android 16 file of the same model:

- `PATCH_OS="A16"` on the 8 files with HMBIRD: `kernel_patches` names that patch after the Android version it was written for, and there is none for Android 17.
- `CONFIG_DISABLE="SLIM_SCHED SCHED_CLASS_EXT"` on the 11 `android14-6.1` files that build from a OnePlus tree. The [OnePlus 12 audit](../op12-6.1.157/README.md) found that the ColorOS 17 vendor modules of that phone need both off. The other ten files carry the setting over; it was not checked against their firmware.

Four models with Android 17 firmware have no file. The OnePlus 16 runs 6.18.21 (`android17-6.18`), and SUSFS has no branch for 6.18. The Ace 7, Ace 7 Pro and Turbo 6X Pro are not in the lineup; the generic files `GKI-android16-6.12.69` and `GKI-android14-6.1.172` have their kernel versions.

## Generic GKI files

35 files `GKI-<KMI>.<sublevel>`, one for each kernel version that realme or OPPO firmware runs, with the two exceptions named at the end of this section: `GKI-android15-6.6.89` is the kernel for any phone whose `uname -r` starts with `6.6.89-android15`. The list of versions comes from the firmware builds with a GKI kernel in [oem-kernel-build-version](https://github.com/luigimak/oem-kernel-build-version): 1552 for realme and 2255 for OPPO. The model pages have the kernel versions of each phone: [realme.md](./realme.md) with 90 models, [oppo.md](./oppo.md) with 133.

| KMI | Sublevels | Compiler |
| --- | --- | --- |
| `android12-5.10` | 168, 198, 209, 226, 236, 246 | `clang-r416183c` |
| `android13-5.15` | 94, 104, 123, 149, 167, 170, 180, 197 | `clang-r450784e` |
| `android14-6.1` | 57, 75, 115, 118, 128, 134, 141, 157, 172 | `clang-r487747c` |
| `android15-6.6` | 30, 50, 57, 66, 82, 89, 118, 127 | `clang-r510928` |
| `android16-6.12` | 23, 38, 58, 69 | `clang-r536225`, Rust 1.82.0, no LTO |

The source is the Android common kernel, [`kernel/common`](https://android.googlesource.com/kernel/common). Google keeps one release branch per month, and a branch stays at the kernel version it was cut from: `android15-6.6-2025-06` is at 6.6.89. Each GKI release from a branch gets a tag, `android15-6.6-2025-06_r39` being the last one there. Each file pins the last release tag of the newest branch at its version. 6.1.141 has no such branch and uses the tag `android14-6.1.141_r00`. All 35 tags are at the version of their file. The rule holds for 6.6.127 too: the OPPO firmware at that version carries a kernel Google built from the first release of its branch, `android15-6.6-2026-04_r1`, and the file pins the last one, `_r39`.

The head of a branch is not a safe pin: old branches still receive commits after their last release, and on 2026-12-19 the head of `android12-5.10-2024-11` did not compile.

What a generic file leaves out, compared with a model file:

- No vendor tree and no model patch: no HMBIRD.
- `DROIDSPACES=0`. The Droidspaces patch that adds SysV IPC without breaking the KMI comes in several variants, and which one fits depends on the platform.
- No OS version in the zip name: `AK3_GKI_android15-6.6.89_KSUN_<version>_SuSFS_v2.4.0.zip`.
- `uname -r` has the shape of an OPlus kernel, `6.6.89-android15-8-o-g<commit>-4k`, with the pinned commit. To get the exact string of a firmware, build with `UNAME_SUFFIX="8-o-g125f9846e4d8-4k" ./build.sh GKI-android15-6.6.82`: everything after `android15-`.

The compiler is the one the common kernel names for that KMI. For 5.10 that is `clang-r416183b`; the files use `clang-r416183c`, the build the OnePlus 5.10 files use, because that is the archive in the toolchain cache.

The 6.12 files build without LTO. The stock 6.12 config has Rust support, and with BTF on, `CONFIG_RUST` depends on `!LTO`: a ThinLTO build loses Rust without a warning. `OP-PAD-LITE-A16` had that mistake until 2026-12-19. Its zip in release `oplus-9` was a kernel without Rust and was replaced on 2026-12-20.

Three limits to know before flashing one:

- OPlus builds most of its kernels from an internal tree: a stock release string with `-o-` in it marks one. That tree can differ from the common kernel in ways the vendor modules rely on. Only one phone was checked: the [realme 11 Pro folder](../rmx3770-6.6.118) audits a common kernel at 6.6.118 against that phone's stock modules. No generic file was put through such an audit, and none was booted.
- On a MediaTek phone, flash the zip with Kernel Flasher. Do not flash a bare `boot.img` with `fastboot`: the [LK note](../rmx3770-6.6.118/README.md#mediatek-lk-and-avb) says why.
- There is no file for 6.1.25, which only the launch firmware of the realme GT5 Pro runs: SUSFS v2.4.0 does not apply to the common kernel at that version. Phones on `android17-6.18` have none either, because SUSFS has no branch for that kernel line: in the database that is 6.18.21, on 13 OPPO models with Android 17 firmware.

## Build on GitHub Actions

Actions, then **Build kernels**, then **Run workflow**. Or from a terminal:

```bash
gh workflow run build.yml -f devices=all
gh workflow run build.yml -f devices="OP13-A16* OP12-*" -f release=true
gh workflow run build.yml -f devices="*-A15*" -f patch_only=true
gh workflow run build.yml -f devices="*-A17 GKI-*" -f release=true
```

| Input | Default | Meaning |
| --- | --- | --- |
| `devices` | `all` | Names of device files separated by spaces; shell globs work |
| `droidspaces` | on | Add the Droidspaces options, see below. A file that sets `DROIDSPACES` itself keeps its value |
| `adios` | off | Add the [ADIOS I/O scheduler](#adios-io-scheduler) |
| `patch_only` | off | Stop once the patches are applied: a check of the pins that takes a few minutes per device |
| `release` | off | Put the zips and a `SHA256SUMS` file into a draft release |

The draft gets its title and notes from [`release-notes.py`](./release-notes.py): a table with one download link per model and kernel version. The links start to work when the draft is published.

Each file is its own job on a standard `ubuntu-24.04` runner. On 2026-12-19 a job took 12 to 32 minutes, and a run of all 171 files took 1 hour 27 minutes with 40 jobs running at a time. The 67 Android 17 and generic files took 45 minutes. The zip and a `.info` file with its hashes are kept as the artifact `kernel-<DEVICE>`. A draft release is visible only to the repository owner until it is published by hand.

## Monitor

The workflow [Kernel monitor](../.github/workflows/monitor.yml) runs once a week and opens an issue, or updates the open one, when it finds any of these:

- a kernel version in realme or OPPO firmware that has no generic file;
- a OnePlus model with a kernel version, under some Android version, that [`monitor-seen.tsv`](./monitor-seen.tsv) does not list;
- a OnePlusOSS branch whose head moved away from the pin of a device file;
- a SUSFS branch for `android17-6.18`.

[`monitor.py`](./monitor.py) does the first two from a copy of [oem-kernel-build-version](https://github.com/luigimak/oem-kernel-build-version). Once the new kernels have their files, `python3 monitor.py <data dir> --accept` rewrites `monitor-seen.tsv`.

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
| `ADIOS=1` | `0` | Adds the [ADIOS I/O scheduler](#adios-io-scheduler) |
| `UNAME_SUFFIX=...` | see below | What follows `-<android release>-` in `uname -r` |

`uname -r` is the release string of a stock firmware build wherever the firmware database has a build of that model with the same Android version and kernel version: 172 of the 204 OnePlus files have it in `UNAME_SUFFIX`, with the firmware named in the comment above the line. The other 32 files, and the generic ones, get the shape of a stock string, `6.6.89-android15-8-o-g<commit>-4k`, with the KMI generation from the source tree and the first 12 digits of the pinned commit. `./update-pins.sh` removes `UNAME_SUFFIX` from a file whose kernel source it moves, because the string names the commit of one firmware build.

## What a build contains

The steps of `build.sh`, in order:

0. Security fixes from mainline for the kernel line, see [CVE fixes](#cve-fixes).
1. KernelSU-Next from a pinned commit, wired into `drivers/` the way its `setup.sh` does it.
2. SUSFS v2.4.0 for the KMI of the device, with the WildKernels fixes for KernelSU-Next and for the places where a OnePlus tree differs from plain GKI. On a tree where a fix hunk is rejected, the build goes on only if the file already holds what that hunk would leave there.
3. Baseband-guard LSM. On sm8850 and sm8845 it lets `abl` and `efisp` be written, and the installer asks about that with the volume keys.
4. HMBIRD scheduler patches on the 13 models that have them (not in a file built from the common kernel), the module overlay mechanism, 900 mA for USB data ports.
5. The WildKernels optimisation patch set, NTSync, the Unicode path fix.
6. BBR and BBRv3 (BBR only on 6.12), CAKE, PIE and FQ qdiscs, TTL targets, IP sets, IPv6 NAT.
7. Droidspaces options, unless `DROIDSPACES=0`, which `OP12-A17` and the generic files set.
8. A `/proc/config.gz` that does not list `TCP_CONG_ADVANCED` and `IP6_NF_NAT`, and the vendor module blacklist.

Kconfig drops an option whose dependencies are not met without saying so. The script stops a build whose final config has no `CONFIG_KSU` or `CONFIG_KSU_SUSFS`, or no `CONFIG_RUST` when the device file names a Rust toolchain.

### CVE fixes

A firmware kernel stays on its sublevel until the next OTA, and fixes that mainline already has can be missing from it. The build applies a set of backports for the kernel line before any other patch: 23 CVE fixes on the five lines together, 10 to 19 per line. The patches come from [Bouteillepleine/kernel_patches](https://github.com/Bouteillepleine/kernel_patches) at a pinned commit. Each one names the mainline commit it backports, and all of those commits were found on kernel.org on 2026-12-20. For 73 of the 87 patch files every added line is a line of the mainline commit; the rest differ where an older tree needs it, for example `del_timer_sync()` in place of `timer_delete_sync()`.

For each fix the build tries the patch and its variants without fuzz: the context has to match line for line. If a variant applies, the tree lacked the fix. If it reverses cleanly, or the tree holds a line that only fixed code has, the fix is already there. A fix can also be marked as not relevant below a given sublevel. Anything else is reported as `no fit` in the build log and in the `.info` file, and the build goes on without that fix. `no fit` leaves the question open: the tree may hold the fix in another form, or it may still lack it. In the build of all 239 files on 2026-12-20, 53 kernels had one to five fixes of this kind, none of them on the 6.12 line, and a kernel got 3 to 19 fixes applied.

Two fixes of the set are left out (`CVE_SKIP` in `pins.conf`): CVE-2026-99490 and CVE-2026-99491 for the Wacom tablet driver, which were rewritten by hand for the older lines.

### KMI check

A module of the stock firmware loads only when every kernel symbol it imports has the CRC the module was built with. A GKI source tree lists those symbols with their CRCs in `android/abi_gki_aarch64.stg` (`.xml` in older trees, `gki/aarch64/abi.stg` in 6.12). After the compile, [`kmi-check.py`](./kmi-check.py) compares that list with `vmlinux.symvers` of the build, and the build stops when a symbol has another CRC. An exception needs a line in [`kmi-allow.tsv`](./kmi-allow.tsv) with the reason. It has four lines, all for OnePlus trees whose published source itself gives a symbol another CRC than the reference in the same tree: `lru_gen_caps`, the exports of `fs/open.c` and of `block/blk-mq.c` in the MediaTek 5.15 tree of the Nord 6 and Nord 6X, and one vendor hook in the sm8750 tree at 6.6.30. Each reason was traced in the source. The CRCs of the stock kernels were not read from a phone. The check does not cover two things: the symbols that GKI modules export, because the build compiles no modules, and whatever a vendor added to its stock kernel beyond the published source.

The first runs of the check found four defects, all fixed in `build.sh` on 2026-12-20:

- `CONFIG_BPF_STREAM_PARSER=y`, taken over from the WildKernels build, adds members to `struct sk_psock`. That changed the CRC of `sk_filter_trim_cap` and of four more symbols, and the stock `bluetooth.ko` imports the first one. The option is no longer set. Every kernel below 6.12 had it, except the MediaTek files.
- On 6.12 the CRCs come from `gendwarfksyms`, and the vendor build runs it with `KBUILD_GENDWARFKSYMS_STABLE=1`. Without the variable, 6,476 of the 9,859 symbols of the 6.12.69 build had another CRC than the reference. The build now sets it.
- The three MediaTek files on 6.12 (`OP-PAD-LITE-A16`, `OP-ACE-6-ULTRA-A16`, `OP-ACE-6-ULTRA-A17`) got a Droidspaces patch written for older lines, which changed 5,810 CRCs on the Pad Lite. The 6.12 variant is now chosen by kernel line.
- The sm8750 files are compiled with ZyC clang 19.0.0git. Their trees at 6.6.30, 6.6.56 and 6.6.57 turn `__counted_by` on for every compiler that knows the attribute, the stock compiler does not know it, and genksyms hashes the attribute into the CRC. Seven `icc_*` symbols, which take a `struct icc_path`, came out with another CRC. The build turns the attribute off on such trees, as mainline later did for clang below 19.1.3.

The releases `oplus-9` and `oplus-17` were built before these fixes and were removed on 2026-12-20. `oplus-30` is the first release built with the check.

Two things the WildKernels builds do are left out: prebuilt `.ko` files are not embedded through the module overlay, and the USB-ADB gate is not applied.

### ADIOS I/O scheduler

`ADIOS=1`, or the input `adios` of the workflow, adds the ADIOS I/O scheduler from the `experimental` folder of [Bouteillepleine/kernel_patches](https://github.com/Bouteillepleine/kernel_patches), applied the way its author applies it. The switch is off by default, and the kernels in the releases do not carry the scheduler. A zip built with it has `_ADIOS` at the end of its name.

The scheduler is built in and nothing selects it. A block device keeps the scheduler the firmware gives it until root writes `adios` to `/sys/block/<device>/queue/scheduler`, and a reboot puts the stock one back.

On 2026-12-20, 10 of 11 sample files built with the switch and passed the KMI check: two per kernel line from 5.10 to 6.12, MediaTek and Qualcomm among them. `OP12-A15-6.1.75` did not: the 6.1 patch does not fit trees on 6.1.57 and 6.1.75, and the build stops there. No kernel with the scheduler was booted.

## Inputs are pinned

- The kernel source and the vendor tree of each device: `COMMON_COMMIT` and `MODULES_COMMIT` in its file. A file built from the common kernel has no vendor tree.
- KernelSU-Next, SUSFS (one commit per KMI), `kernel_patches`, Baseband-guard: full commit SHAs in `pins.conf`.
- Compilers, build tools, Rust, AnyKernel3: archives checked against [`toolchains.sha256`](./toolchains.sha256).
- The actions the workflow uses: full commit SHAs in the workflow file.

The build host does not reach the image either. Two of its properties used to, and the script now fixes both:

- clang turns on outline atomics by itself when the host has an arm64 GCC installed. The kernel does not use them, but the attribute changed the hash of every ThinLTO module, and with it the symbol names in `kallsyms`. The script passes `-mno-outline-atomics`.
- Kconfig records in `CC_CAN_LINK` and `CC_CAN_LINK_STATIC` whether the host can link arm64 user programs. `scripts/cc-can-link.sh` is replaced with one that answers no.

On 2026-12-19 `OP12-A17` was built from the same commit on a GitHub runner (Ubuntu 24.04) and on an Arch-based machine that has `aarch64-linux-gnu-gcc`. The images differ in 1165 of 38357504 bytes: two build IDs, the module signing certificate with its two size fields, and the `kallsyms` offsets behind it. The kernel generates a new signing key for every build, so those bytes differ between any two builds.

`./update-pins.sh` moves `COMMON_COMMIT` and `MODULES_COMMIT` of every file that follows a branch to the current head of that branch and prints what changed; a file with `FROZEN=1` is skipped. Review `git diff`, run the workflow, commit.

## Adding a device

For a OnePlus model with a published branch, copy the file of a device on the same platform, set `MODEL`, `OS_VERSION`, `BRANCH` and the two repositories, and run `./update-pins.sh <FILE>`. For a new platform take the compiler and build-tools revisions from the device's manifest in [OnePlusOSS/kernel_manifest](https://github.com/OnePlusOSS/kernel_manifest) and add the SHA-256 of the archives to `toolchains.sha256`.

| Field | Meaning |
| --- | --- |
| `MODEL`, `OS_VERSION` | Go into the zip name and select the HMBIRD patch. `OS_VERSION` may be empty |
| `PATCH_OS` | The Android version in the name of the HMBIRD patch, when it is not `OS_VERSION` |
| `SOC`, `PLATFORM` | Select the per-platform fixes |
| `KMI` | Selects the SUSFS commit; the script stops if the source tree says otherwise |
| `COMMON_REPO`, `COMMON_COMMIT` | The kernel repository at OnePlusOSS and the commit to build |
| `COMMON_URL` | Another place to fetch the kernel from: the files built from the common kernel set `https://android.googlesource.com/kernel/common` |
| `MODULES_REPO`, `MODULES_COMMIT` | The vendor tree; leave both out when there is none |
| `COMMON_PATH` | Where the kernel tree sits: `kernel_platform/common` on Qualcomm, `kernel-<version>` on MediaTek |
| `CLANG` | `<prebuilts revision>/<clang version>`, or `zyc` |
| `RUST`, `CLANG_TOOLS` | Rust and bindgen for 6.12 |
| `LTO`, `HMBIRD`, `BBR3`, `KCFLAGS_EXTRA`, `CONFIG_DISABLE`, `BLACKLIST_MODULES` | Per-device build options |
| `BRANCH` | The OnePlusOSS branch that `update-pins.sh` follows |
| `FROZEN=1` | `update-pins.sh` leaves the commits alone |
| `HMBIRD_DIR`, `NTSYNC_COMPAT` | An older sublevel needs the HMBIRD patch from a subfolder of `kernel_patches`, or the NTSync patch of another Android version |

To keep a sublevel after a branch has moved on, copy the file to `<MODEL>-<ANDROID>-<kernel version>.conf` before you run `update-pins.sh`, remove `BRANCH` and add `FROZEN=1`.

For a kernel version that has no generic file, copy the `GKI-` file of the same KMI and set `COMMON_COMMIT` to a commit of `kernel/common` at that version: the head of the release branch that stayed there, or the commit a Google-built stock kernel names.

## Status

Every file of the lineup has been compiled on GitHub Actions. None of the kernels has been booted on a phone.
