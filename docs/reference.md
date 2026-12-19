# Reference

[Back to the main page](../README.md)

Technical notes that the main page leaves out: how the sets of kernels differ, how a build is made repeatable, what the audits check, and where things are in the repository. The lineup has its own page, [oplus/README.md](../oplus/README.md).

## Where the three sets of kernels differ

| | OnePlus model files | Generic files | Device folders |
| --- | --- | --- | --- |
| HMBIRD scheduler patches | 13 models | no | no |
| Droidspaces options (SysV IPC, PID and user namespaces) | on, except `OP12-A17` | off | off on the OnePlus 12, on for the realme 11 Pro |
| `uname -r` | The string of a stock firmware build in 172 of 204 files, stock shape in the rest | Stock shape. `UNAME_SUFFIX` sets the exact string | The stock string |
| Blacklist for OPlus security, telemetry and debug modules | yes | yes | OnePlus 12 |
| Symbol CRCs checked against the ABI reference of the source tree | yes | yes | no |
| Audit against the stock vendor modules | no | no | yes |
| AVB-signed `boot.img` | no | no | realme 11 Pro |

Each page lists the details: [lineup](../oplus/README.md#what-a-build-contains), [OnePlus 12](../op12-6.1.157/README.md), [realme 11 Pro](../rmx3770-6.6.118/README.md).

## Host tools

Host tools: `bash`, `git`, `curl`, `tar`, `gzip`, `zip`, `patch`, `make`, `bc`, `bison`, `flex`, `perl`, `python3`, OpenSSL and libelf with headers. The realme 11 Pro build also needs `bpftool`, `mkbootimg`, and stock files from the phone in `stock/` ([which ones](../rmx3770-6.6.118/README.md#stock-files)). Tested on an Arch-based host with glibc 2.44 and OpenSSL 4, and on the `ubuntu-24.04` runner of GitHub Actions; the patches in `lib/host-fixes/` are for host tools and do not reach the kernel image.

## Inputs are pinned

- Git inputs (kernel source, KernelSU-Next, SUSFS, WildKernels patches, Baseband-guard, the AOSP toolchain for the realme 11 Pro build) are fetched by full commit SHA.
- Downloaded files (compiler archives, AnyKernel3, single patches and scripts) are checked against a SHA-256.
- No remote script is piped into a shell.
- Build user, host and timestamp are fixed.

Two clean builds are still not bit-identical, because the kernel generates a new module signing key each time. On 2026-12-19 two clean OnePlus 12 builds from the same pins differed in 1351 of 38357504 bytes: the signing certificate, its two size fields, two `kallsyms` offsets behind it and the build ID. `OP12-A17` built from the same commit on a GitHub runner and on an Arch-based machine differs in 1165 bytes of the same kinds.

Compared with the published OnePlus 12 release, a rebuild has the same embedded BTF, byte for byte, and the same config except `CONFIG_CC_CAN_LINK_STATIC`, which the host decides. The code is not identical. The release was built before the inputs were pinned, and the cause was not traced.

## Audits

A GKI kernel must keep the kernel module interface of the stock one, or the vendor modules in `vendor_boot` and `vendor_dlkm` stop loading and the phone does not boot. Each of the two device folders has a script that checks this before anything is flashed:

- Every symbol a stock `.ko` imports is looked up in the new `Module.symvers`, and its CRC32 is compared.
- The size of `task_struct` and the offsets of its vendor and OEM fields are read from BTF and compared with stock.
- The config embedded in the image, which the phone shows as `/proc/config.gz`, is scanned for root and SUSFS options.

The results are on the device pages. The audit needs the modules and the BTF of a stock firmware, taken from the phone, so the lineup and the generic kernels have not been through it.

The lineup and the generic kernels get a check that needs no phone: the build compares the CRC of every exported symbol with the ABI reference in the source tree and stops on a difference. The [lineup page](../oplus/README.md#kmi-check) says what it covers and what it does not.

## Repository layout

```
oplus/
  build.sh               one builder for every file in devices/
  devices/               one file per kernel: source pin, compiler, options
  pins.conf              KernelSU-Next, SUSFS, patch set and toolchain pins
  toolchains.sha256      checksums of the compiler archives
  update-pins.sh         moves the OnePlusOSS pins to the current branch heads
  README.md              OnePlus models, Android 17, generic files
  realme.md, oppo.md     realme and OPPO models and their kernel versions
  release-notes.py       writes the title and the notes of a release
  kmi-check.py           compares symbol CRCs of a build with the ABI reference of its tree
  kmi-allow.tsv          symbols that may differ, with reasons
  monitor.py             finds firmware kernels the repository does not cover
  monitor-seen.tsv       OnePlus firmware kernels already dealt with
op12-6.1.157/
  build.sh               pins, patch list, compile, AnyKernel3 zip
  audit_image.py         CRC, task_struct and config audit
rmx3770-6.6.118/
  build.sh               the same, plus the audit and the AVB-signed boot.img
  audit_rmx3770.py       CRC, task_struct and config audit
  scripts/               stock image fetcher
lib/common.sh            pinned fetch helpers shared by the builders
lib/host-fixes/          host tool fixes for new glibc, OpenSSL 4 and old trees
docs/reference.md        this page
.github/workflows/
  build.yml              builds any set of oplus/devices files on GitHub Actions
```

`cache/`, `work/`, `dist/`, `stock/` and `keys/` are created next to `build.sh` and are not committed.

## Adding a kernel

- A OnePlus model with a published source branch is one file in `oplus/devices/`: see [the lineup page](../oplus/README.md#adding-a-device).
- A kernel version that has no generic file is a copy of the `GKI-` file of the same line with another commit: the same section says which.
- A phone that needs its own patch list or an audit gets a folder. Copy the closest one (`op12-6.1.157` for a vendor source tree, `rmx3770-6.6.118` for the common kernel), set the pins and the stock `uname` suffix at the top of `build.sh`, collect the stock modules and BTF from the phone into `stock/`, adjust the audit to the vendor fields that phone depends on, then build, pass the audit and flash.
