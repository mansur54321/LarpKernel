# OnePlusOSS lineup

One build script for every phone and tablet whose kernel source OnePlus publishes at [github.com/OnePlusOSS](https://github.com/OnePlusOSS). A file in [`devices/`](./devices) describes one device, [`pins.conf`](./pins.conf) holds the inputs they share, and the [Build kernels](../.github/workflows/build.yml) workflow runs the script for all of them on GitHub Actions.

The result for each device is an AnyKernel3 zip with a GKI `Image`: KernelSU-Next, SUSFS v2.4.0 and the same additions as the [OnePlus 12 build](../op12-6.1.157).

## Devices

52 device files, all on the Android 16 branches that OnePlus has published. OnePlus has not published an Android 17 branch for any device; `OP12-A17` is the one exception and builds from the OnePlus 13R branch, which has the 6.1.157 sublevel that firmware 17.0.0.100 runs.

| KMI | Devices |
| --- | --- |
| android12-5.10 | `OP10pro` `OP11r` `OP-ACE-2` `OP-ACE-2V` `OP-NORD-3` `OP-PAD-MT6983` |
| android13-5.15 | `OP11` `OP12r` `OP-ACE-2-PRO` `OP-ACE-3` `OP-N6` `OP-N6X` `OP-NORD-4-CE` `OP-OPEN` |
| android14-6.1 | `OP12` `OP12-A17` `OP13r` `OP-ACE-3-PRO` `OP-ACE-3V` `OP-ACE-5` `OP-ACE-5-RACE` `OP-NORD-4` `OP-NORD-5` `OP-NORD-CE4-LITE` `OP-NORD-CE-5` `OP-NORD-CE6` `OP-NORD-CE6-LITE` `OP-PAD-2-SM8650` `OP-PAD-3-MT6897` `OP-PAD-GO-2` `OP-PAD-PRO` `OP-TURBO-6V` `OP-TURBO-6X` |
| android15-6.6 | `OP13` `OP13S` `OP13T` `OP-ACE-5-PRO` `OP-ACE-5-ULTRA` `OP-ACE-6` `OP-NORD-6` `OP-PAD-2-MT6991` `OP-PAD-2-PRO` `OP-PAD-3-SM8750` `OP-TURBO-6` |
| android16-6.12 | `OP15` `OP15r` `OP15T` `OP-ACE-6T` `OP-ACE-6-ULTRA` `OP-PAD-3-PRO` `OP-PAD-4` `OP-PAD-LITE` |

The names are the ones the [WildKernels OnePlus project](https://github.com/WildKernels/OnePlus_KernelSU_SUSFS) uses, and the device table (source repository, branch, compiler, per-platform switches) was taken from its Android 16 configuration on 2026-12-19. An OPPO or realme phone on the same platform and firmware generation runs the same GKI kernel; which OnePlus build fits which phone is not tracked here.

## Build on GitHub Actions

Actions, then **Build kernels**, then **Run workflow**. Or from a terminal:

```bash
gh workflow run build.yml -f devices=all
gh workflow run build.yml -f devices="OP13 OP13r OP-ACE-5*" -f release=true
```

| Input | Default | Meaning |
| --- | --- | --- |
| `devices` | `all` | Device names separated by spaces; shell globs work |
| `droidspaces` | on | Add the Droidspaces options, see below |
| `patch_only` | off | Stop once the patches are applied: a check of the pins that takes a few minutes per device |
| `release` | off | Put the zips and a `SHA256SUMS` file into a draft release |

Each device is its own job on a standard `ubuntu-24.04` runner; on 2026-12-19 a job took 11 to 28 minutes. The zip and a `.info` file with its hashes are kept as the artifact `kernel-<DEVICE>`. A draft release is visible only to the repository owner until it is published by hand.

## Build locally

```bash
./build.sh OP13                  # fetch, patch, compile, package
./build.sh OP13 --fresh          # the same from a clean source tree
./build.sh OP13 --patch-only     # stop before the compiler
./build.sh OP13 --compile-only   # compile the tree that is already patched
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
4. HMBIRD scheduler patches on the 11 devices that have them, the module overlay mechanism, 900 mA for USB data ports.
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

`./update-pins.sh` moves `COMMON_COMMIT` and `MODULES_COMMIT` of every device to the current head of its branch and prints what changed; a file with `FROZEN=1` is skipped. Review `git diff`, run the workflow, commit.

## Adding a device

Copy the file of a device on the same platform, set `MODEL`, `BRANCH` and the two repositories, and run `./update-pins.sh <DEVICE>`. For a new platform take the compiler and build-tools revisions from the device's manifest in [OnePlusOSS/kernel_manifest](https://github.com/OnePlusOSS/kernel_manifest) and add the SHA-256 of the archives to `toolchains.sha256`.

| Field | Meaning |
| --- | --- |
| `MODEL`, `OS_VERSION` | Go into the zip name and select the HMBIRD patch |
| `SOC`, `PLATFORM` | Select the per-platform fixes |
| `KMI` | Selects the SUSFS commit; the script stops if the source tree says otherwise |
| `COMMON_PATH` | Where the kernel tree sits: `kernel_platform/common` on Qualcomm, `kernel-<version>` on MediaTek |
| `CLANG` | `<prebuilts revision>/<clang version>`, or `zyc` |
| `RUST`, `CLANG_TOOLS` | Rust and bindgen for 6.12 |
| `LTO`, `HMBIRD`, `BBR3`, `KCFLAGS_EXTRA`, `CONFIG_DISABLE`, `BLACKLIST_MODULES` | Per-device build options |

## Status

See the table in the [main README](../README.md#devices) for what has been compiled and what has been booted.
