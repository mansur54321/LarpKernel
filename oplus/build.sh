#!/usr/bin/env bash
set -euo pipefail

# LarpKernel builder for GKI kernels: a device file in devices/ names a kernel
# source (a OnePlusOSS repository, or the Android common kernel when COMMON_URL
# says so), the compiler and the options. The inputs shared by all files are in
# pins.conf.
#
#   ./build.sh <DEVICE> [--fresh] [--patch-only] [--compile-only]
#
# Environment switches:
#   DROIDSPACES=0     build without the Droidspaces options (SYSVIPC, PID_NS, USER_NS, ...)
#   ADIOS=1           add the ADIOS I/O scheduler (built in, not the default one)
#   UNAME_SUFFIX=...  what follows "-<android release>-" in `uname -r`

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$ROOT_DIR")"

# shellcheck source=../lib/common.sh
source "$REPO_DIR/lib/common.sh"
# shellcheck source=pins.conf
source "$ROOT_DIR/pins.conf"

DEFAULT_BLACKLIST="kernelsu,oplus_security_guard,oplus_qr_scan,oplus_score,oplus_vip_task,oplus_dns_cache,oplus_network_linkpower_module,oplus_data_module,oplus_secure_harden,oplus_security_keventupload,oplus_secure_guard_new,oplus_secure_guard,coresight_tpda,coresight_tgu,coresight_trace_noc,coresight_cti,coresight_qmi,coresight_dummy,coresight_remote_etm,coresight_tpdm,coresight_uetm,coresight_stm,coresight_tmc_sec,f_fs_ipc_log,qcom_iommu_debug,qti_battery_debug,rdbg,stm_heartbeat,stm_p_ost,stm_core,stm_ftrace,stm_console,spmi_pmic_arb_debug"

usage() {
  echo "Usage: $0 <DEVICE> [--fresh] [--patch-only] [--compile-only]" >&2
  echo "Devices: $(cd "$ROOT_DIR/devices" && ls ./*.conf | sed 's#^\./##; s#\.conf$##' | tr '\n' ' ')" >&2
  exit 1
}

[ $# -ge 1 ] || usage
DEVICE="$1"
DEVICE_CONF="$ROOT_DIR/devices/$DEVICE.conf"
[ -f "$DEVICE_CONF" ] || { echo "Unknown device: $DEVICE" >&2; usage; }
shift

PATCH_ONLY=false
COMPILE_ONLY=false
FRESH_TREE=false
for arg in "$@"; do
  case "$arg" in
    --patch-only) PATCH_ONLY=true ;;
    --compile-only) COMPILE_ONLY=true ;;
    --fresh) FRESH_TREE=true ;;
    *) echo "Unknown arg: $arg" >&2; usage ;;
  esac
done

# Device defaults; devices/<DEVICE>.conf overrides them, the environment overrides both switches.
ENV_DROIDSPACES="${DROIDSPACES:-}"
ENV_ADIOS="${ADIOS:-}"
ENV_UNAME_SUFFIX="${UNAME_SUFFIX:-}"
LTO="thin"
HMBIRD=0
HMBIRD_DIR=""
NTSYNC_COMPAT=""
COMMON_URL=""
MODULES_REPO=""
MODULES_COMMIT=""
PATCH_OS=""
BBR3=1
DROIDSPACES=1
RUST=""
CLANG_TOOLS=""
KCFLAGS_EXTRA=""
CONFIG_DISABLE=""
UNAME_SUFFIX=""
BLACKLIST_MODULES="$DEFAULT_BLACKLIST"
# shellcheck source=/dev/null
source "$DEVICE_CONF"
DROIDSPACES="${ENV_DROIDSPACES:-$DROIDSPACES}"
ADIOS="${ENV_ADIOS:-0}"
UNAME_SUFFIX="${ENV_UNAME_SUFFIX:-$UNAME_SUFFIX}"
COMMON_URL="${COMMON_URL:-https://github.com/OnePlusOSS/$COMMON_REPO}"
# kernel_patches names some patches after the Android version they were written for.
PATCH_OS="${PATCH_OS:-$OS_VERSION}"

CACHE_DIR="$ROOT_DIR/cache"
WORK_DIR="$ROOT_DIR/work/$DEVICE"
OUT_DIR="$ROOT_DIR/dist"
TOOLCHAIN_DIR="$CACHE_DIR/toolchains"
KERNEL_PLATFORM_DIR="$WORK_DIR/kernel_platform"
COMMON_DIR="$WORK_DIR/$COMMON_PATH"
AK3_DIR="$WORK_DIR/AnyKernel3"
KSUN_DIR="$KERNEL_PLATFORM_DIR/KernelSU-Next"
KERNEL_PATCHES_DIR="$CACHE_DIR/kernel_patches"
SUSFS_DIR="$CACHE_DIR/susfs4ksu"
NMS_PATCHES_DIR="$CACHE_DIR/nms_patches"
COMPAT_PY="$CACHE_DIR/apply_kernel_compat-${COMPAT_COMMIT:0:12}.py"
META_FILE="$WORK_DIR/${MODEL}${OS_VERSION:+_$OS_VERSION}.txt"
GKI_DEFCONFIG="$COMMON_DIR/arch/arm64/configs/gki_defconfig"

# cache/ and work/ hold several gigabytes of data that this script can fetch again.
mkdir -p "$CACHE_DIR" "$ROOT_DIR/work" "$OUT_DIR"
touch "$CACHE_DIR/.nobackup" "$ROOT_DIR/work/.nobackup"

SUSFS_COMMIT_VAR="SUSFS_COMMIT_${KMI//[-.]/_}"
SUSFS_COMMIT="${!SUSFS_COMMIT_VAR:-}"
[ -n "$SUSFS_COMMIT" ] || die "pins.conf has no SUSFS commit for $KMI ($SUSFS_COMMIT_VAR)"

# version_lt <a> <b>: true when kernel version a is older than b.
version_lt() {
  [ "$1" != "$2" ] && [ "$(printf '%s\n' "$1" "$2" | sort -V | head -n1)" = "$1" ]
}

# ensure_toolchain <archive.tar.gz> [member pattern]
# Downloads the archive (or its parts) once, checks each file against
# toolchains.sha256 and unpacks it into cache/toolchains/<archive>/.
# With a pattern only the matching members are unpacked.
ensure_toolchain() {
  local name="$1" pattern="${2:-}" dir="$TOOLCHAIN_DIR/${1%.tar.gz}"
  local stamp="$dir/.unpacked${pattern:+-${pattern//[^A-Za-z0-9._-]/_}}"
  [ -f "$stamp" ] && return 0
  local sha file files=()
  while read -r sha file; do
    case "$file" in
      "$name"|"$name".part*)
        fetch_verified "$TOOLCHAIN_URL/$file" "$CACHE_DIR/dl/$file" "$sha"
        files+=("$CACHE_DIR/dl/$file")
        ;;
    esac
  done < <(grep -v '^#' "$ROOT_DIR/toolchains.sha256" | sort -k2)
  [ "${#files[@]}" -gt 0 ] || die "toolchains.sha256 has no entry for $name"
  echo "[*] Unpacking $name${pattern:+ ($pattern)}..."
  mkdir -p "$dir"
  if [ -n "$pattern" ]; then
    cat "${files[@]}" | tar -xz -C "$dir" --strip-components=1 --no-same-owner --wildcards "$pattern"
  else
    cat "${files[@]}" | tar -xz -C "$dir" --strip-components=1 --no-same-owner
  fi
  touch "$stamp"
  # A hosted CI runner is thrown away after the job and is short on disk.
  [ -z "${CI:-}" ] || rm -f "${files[@]}"
}

ensure_toolchains() {
  ensure_toolchain "build-tools-$BUILD_TOOLS.tar.gz"
  KBT_BIN="$TOOLCHAIN_DIR/build-tools-$BUILD_TOOLS/linux-x86/bin"
  if [ "$CLANG" = "zyc" ]; then
    local dir="$TOOLCHAIN_DIR/zyc-clang-${ZYC_CLANG_SHA256:0:12}"
    if [ ! -f "$dir/.unpacked" ]; then
      fetch_verified "$ZYC_CLANG_URL" "$CACHE_DIR/dl/$(basename "$ZYC_CLANG_URL")" "$ZYC_CLANG_SHA256"
      echo "[*] Unpacking $(basename "$ZYC_CLANG_URL")..."
      mkdir -p "$dir"
      tar -xzf "$CACHE_DIR/dl/$(basename "$ZYC_CLANG_URL")" -C "$dir" --no-same-owner
      touch "$dir/.unpacked"
      [ -z "${CI:-}" ] || rm -f "$CACHE_DIR/dl/$(basename "$ZYC_CLANG_URL")"
    fi
    CLANG_BIN="$dir/bin"
  else
    local rev="${CLANG%%/*}" ver="${CLANG#*/}"
    ensure_toolchain "clang-$rev.tar.gz" "*/$ver/*"
    CLANG_BIN="$TOOLCHAIN_DIR/clang-$rev/$ver/bin"
  fi
  [ -x "$CLANG_BIN/clang" ] || die "no clang at $CLANG_BIN"
  [ -x "$KBT_BIN/pahole" ] || die "no pahole at $KBT_BIN"
  RUST_BIN=""
  BINDGEN_BIN=""
  if [ -n "$RUST" ]; then
    ensure_toolchain "rust-${RUST%%/*}.tar.gz"
    ensure_toolchain "clang-tools-$CLANG_TOOLS.tar.gz"
    RUST_BIN="$TOOLCHAIN_DIR/rust-${RUST%%/*}/${RUST#*/}/bin"
    BINDGEN_BIN="$TOOLCHAIN_DIR/clang-tools-$CLANG_TOOLS/linux-x86/bin"
    [ -x "$RUST_BIN/rustc" ] || die "no rustc at $RUST_BIN"
    [ -x "$BINDGEN_BIN/bindgen" ] || die "no bindgen at $BINDGEN_BIN"
  fi
}

ensure_sources() {
  require_tools git curl tar gzip patch python3 zip sha256sum make bc sed awk strings cpio

  ensure_toolchains
  fetch_verified "$TOOLCHAIN_URL/AnyKernel3-$AK3_REV.tar.gz" "$CACHE_DIR/dl/AnyKernel3-$AK3_REV.tar.gz" \
    "$(awk -v f="AnyKernel3-$AK3_REV.tar.gz" '$2 == f {print $1}' "$ROOT_DIR/toolchains.sha256")"
  fetch_verified "https://raw.githubusercontent.com/WildKernels/OnePlus_KernelSU_SUSFS/$COMPAT_COMMIT/scripts/kernel_fix_patches/apply_kernel_compat.py" "$COMPAT_PY" "$COMPAT_SHA256"

  git_fetch_pin "$COMMON_URL" "$CACHE_DIR/src/$COMMON_REPO" "$COMMON_COMMIT" --depth=1
  [ -z "$MODULES_REPO" ] || git_fetch_pin "https://github.com/OnePlusOSS/$MODULES_REPO" "$CACHE_DIR/src/$MODULES_REPO" "$MODULES_COMMIT" --depth=1
  git_pin https://github.com/WildKernels/kernel_patches "$KERNEL_PATCHES_DIR" "$KERNEL_PATCHES_COMMIT" --depth=1
  git_pin https://gitlab.com/simonpunk/susfs4ksu.git "$SUSFS_DIR" "$SUSFS_COMMIT" --depth=1
  git_pin_sparse https://github.com/Bouteillepleine/kernel_patches "$NMS_PATCHES_DIR" "$NMS_PATCHES_COMMIT" common/cve experimental
  git_clone_pin https://github.com/KernelSU-Next/KernelSU-Next "$CACHE_DIR/KernelSU-Next" "$KSUN_COMMIT"
  git_clone_pin https://github.com/vc-teahouse/Baseband-guard "$CACHE_DIR/Baseband-guard" "$BBG_COMMIT"

  if [ "$FRESH_TREE" = true ] || [ ! -f "$COMMON_DIR/Makefile" ]; then
    echo "[*] Unpacking a clean source tree for $DEVICE..."
    rm -rf "$WORK_DIR"
    mkdir -p "$WORK_DIR" "$AK3_DIR"
    [ -z "$MODULES_REPO" ] || git_export "$CACHE_DIR/src/$MODULES_REPO" "$MODULES_COMMIT" "$WORK_DIR"
    git_export "$CACHE_DIR/src/$COMMON_REPO" "$COMMON_COMMIT" "$COMMON_DIR"
    if [ "$COMMON_PATH" != "kernel_platform/common" ]; then
      mkdir -p "$KERNEL_PLATFORM_DIR"
      ln -sfn "../$COMMON_PATH" "$KERNEL_PLATFORM_DIR/common"
    fi
    tar -xzf "$CACHE_DIR/dl/AnyKernel3-$AK3_REV.tar.gz" -C "$AK3_DIR" --strip-components=1 --no-same-owner
  fi
}

# Reads the kernel release out of the tree: ANDROID_VER, KERNEL_VER, SUBLEVEL, KMI_GEN, ...
read_kernel_version() {
  cd "$COMMON_DIR"
  local f line=""
  for f in build.config.common build.config.constants; do
    [ -f "$f" ] || continue
    line="$(grep '^[[:space:]]*BRANCH=' "$f" || true)"
    [ -z "$line" ] || break
  done
  [ -n "$line" ] || die "no BRANCH= in build.config.common or build.config.constants"
  line="${line#*=}"
  ANDROID_VER="${line%-*}"
  KMI_GEN="$(grep -h '^[[:space:]]*KMI_GENERATION=' build.config.common build.config.constants 2>/dev/null | head -n1 | cut -d= -f2 || true)"
  local version patchlevel
  version="$(grep '^VERSION *=' Makefile | awk '{print $3}')"
  patchlevel="$(grep '^PATCHLEVEL *=' Makefile | awk '{print $3}')"
  SUBLEVEL="$(grep '^SUBLEVEL *=' Makefile | awk '{print $3}')"
  KERNEL_VER="$version.$patchlevel"
  KERNEL_FULL_VER="${ANDROID_VER}-${KERNEL_VER}.${SUBLEVEL}"
  [ "${ANDROID_VER}-${KERNEL_VER}" = "$KMI" ] || die "$DEVICE_CONF says KMI=$KMI, the source tree is ${ANDROID_VER}-${KERNEL_VER}"
}

# apply <patch file> [patch options]: stops the build when a hunk is rejected.
apply() {
  local file="$1"
  shift
  [ -f "$file" ] || die "patch not found: $file"
  echo "  -> ${file#"$CACHE_DIR"/}"
  patch -p1 --forward "$@" < "$file"
}

add_config() {
  cat >> "$GKI_DEFCONFIG"
}

host_fixes() {
  # Only matter on a host with glibc >= 2.38 or OpenSSL 4; they do not change the kernel image.
  cd "$COMMON_DIR"
  if grep -q '\$(Q)\$(MAKE) -C \$(SUBCMD_SRC) OUTPUT=\$(abspath \$(dir \$@))\/ \$(abspath \$@)' tools/bpf/resolve_btfids/Makefile 2>/dev/null; then
    sed -i '/\$(Q)\$(MAKE) -C \$(SUBCMD_SRC) OUTPUT=\$(abspath \$(dir \$@))\/ \$(abspath \$@)/s//$(Q)$(MAKE) -C $(SUBCMD_SRC) EXTRA_CFLAGS="$(CFLAGS)" OUTPUT=$(abspath $(dir $@))\/ $(abspath $@)/' tools/bpf/resolve_btfids/Makefile
  fi
  # host-subcmd-c89-loop: the line above hands -std=gnu89 to libsubcmd, and 5.15.94 to 5.15.104
  # declare a loop variable there in the C99 way.
  local fix
  for fix in host-libbpf-const.patch host-openssl4-no-engine.patch host-subcmd-c89-loop.patch; do
    if patch -p1 --forward --dry-run < "$REPO_DIR/lib/host-fixes/$fix" >/dev/null 2>&1; then
      patch -p1 --forward < "$REPO_DIR/lib/host-fixes/$fix" >/dev/null
      echo "  -> host fix $fix"
    else
      echo "  -> host fix $fix does not apply to this tree, skipped"
    fi
  done
}

# Security fixes from mainline for this kernel line, applied before anything else touches the tree.
# A fix is applied when the tree lacks it and one of its variants fits without fuzz: a variant that
# needs fuzz was written for another tree. One that neither applies nor reverses is looked up in
# the markers file of the set: the sublevel a fix starts to matter at, or a line only a fixed tree has.
apply_cves() {
  local dir="$NMS_PATCHES_DIR/common/cve/$KERNEL_VER" id f state mid mfile mkind mvalue
  local applied=0 present=0 older=0 nofit=""
  if [ ! -d "$dir" ]; then
    echo "none for $KERNEL_VER" > "$WORK_DIR/cve.txt"
    return 0
  fi
  echo "[*] Applying CVE backports @ ${NMS_PATCHES_COMMIT:0:12}..."
  cd "$COMMON_DIR"
  for id in $(find "$dir" -maxdepth 1 -name '*-CVE-*.patch' -printf '%f\n' | sed 's/\(\.v[0-9]*\)\{0,1\}\.patch$//' | sort -u); do
    case " $CVE_SKIP " in *" ${id#*-} "*) continue ;; esac
    state=""
    for f in "$dir/$id".patch "$dir/$id".v*.patch; do
      [ -f "$f" ] || continue
      # A fix written with the guard helpers does not compile on a tree that has no cleanup.h.
      if [ ! -f include/linux/cleanup.h ] && grep -qE '^\+.*\b(scoped_)?guard\(' "$f"; then continue; fi
      if patch -p1 --forward --dry-run -s -F0 < "$f" >/dev/null 2>&1; then
        patch -p1 --forward -s -F0 --no-backup-if-mismatch < "$f" >/dev/null
        state=applied
        break
      fi
    done
    if [ -z "$state" ]; then
      for f in "$dir/$id".patch "$dir/$id".v*.patch; do
        if [ -f "$f" ] && patch -p1 --reverse --dry-run -s -F0 < "$f" >/dev/null 2>&1; then
          state=present
          break
        fi
      done
    fi
    if [ -z "$state" ] && [ -f "$dir/markers" ]; then
      while IFS='|' read -r mid mfile mkind mvalue; do
        [ "$mid" = "$id" ] || continue
        case "$mkind" in
          minsub) [ "$SUBLEVEL" -ge "$mvalue" ] || state=older ;;
          fixed) ! grep -qP -- "$mvalue" "$mfile" 2>/dev/null || state=present ;;
        esac
      done < <(grep -v '^#' "$dir/markers")
    fi
    case "$state" in
      applied) applied=$((applied + 1)) ;;
      present) present=$((present + 1)) ;;
      older) older=$((older + 1)) ;;
      *) nofit="$nofit ${id#*-}" ;;
    esac
    echo "  -> ${id#*-}: ${state:-does not fit this tree}"
  done
  echo "$applied applied, $present already in the source, $older not for this sublevel${nofit:+, no fit:$nofit}" > "$WORK_DIR/cve.txt"
  echo "  -> $(cat "$WORK_DIR/cve.txt")"
}

apply_patches() {
  read_kernel_version
  echo "[*] $DEVICE ($PLATFORM, $SOC): $KERNEL_FULL_VER${OS_VERSION:+, $OS_VERSION}"
  apply_cves

  echo "[1/11] Cleaning ABI protected exports..."
  cd "$KERNEL_PLATFORM_DIR"
  rm -f common/android/abi_gki_protected_exports_*
  [ ! -f common/modules.bzl ] || sed -i 's/protected_modules = \[.*\]/protected_modules = []/' common/modules.bzl

  echo "[2/11] Integrating KernelSU-Next @ ${KSUN_COMMIT:0:12}..."
  rm -rf "$KSUN_DIR"
  cp -a "$CACHE_DIR/KernelSU-Next" "$KSUN_DIR"
  git -C "$KSUN_DIR" checkout -q -f --detach "$KSUN_COMMIT"
  git -C "$KSUN_DIR" clean -fdq
  git -C "$KSUN_DIR" submodule update --init --recursive
  # The same wiring KernelSU-Next's setup.sh does, without piping a remote script into a shell.
  cd "$COMMON_DIR/drivers"
  ln -sfn "$(realpath --relative-to="$COMMON_DIR/drivers" "$KSUN_DIR/kernel")" kernelsu
  # The leading newline matters: drivers/Makefile of the mt6835 tree does not end with one.
  grep -q "kernelsu" Makefile || printf '\nobj-$(CONFIG_KSU) += kernelsu/\n' >> Makefile
  grep -q 'drivers/kernelsu/Kconfig' Kconfig || sed -i '/endmenu/i source "drivers/kernelsu/Kconfig"' Kconfig
  cd "$KSUN_DIR/kernel"
  local commits base=30000
  commits="$(git rev-list --count HEAD)"
  [ "$commits" -ge 2684 ] || base=10200
  KSUVER=$((commits + base))
  sed -i "s/DKSU_VERSION=11998/DKSU_VERSION=${KSUVER}/" Makefile
  if [ -f ksu.c ]; then
    sed -i 's/#if defined(CONFIG_STACKPROTECTOR) && (defined(CONFIG_ARM64) && !defined(CONFIG_STACKPROTECTOR_PER_TASK))/#if 0/' ksu.c
  fi
  if [ "$KSUVER" -gt 33095 ] && [ "$KERNEL_VER" = "6.12" ]; then
    sed -i 's|ccflags-y += -I$(KSU_KERNEL_DIR) -I$(KSU_KERNEL_DIR)/include|ccflags-y += -I$(KSU_KERNEL_DIR) -I$(KSU_KERNEL_DIR)/include -I$(KSU_KERNEL_DIR)/include/uapi|' Kbuild
    sed -i 's|$(src)|$(abspath $(src))|' Kbuild
    sed -i 's|$(srctree)/$(src)|$(abspath $(srctree)/$(src))|' Kbuild
  fi
  add_config <<EOF
CONFIG_KSU=y
CONFIG_KSU_KPROBES_HOOK=n
EOF
  echo "  -> KernelSU-Next version: $KSUVER"

  echo "[3/11] Applying SUSFS @ ${SUSFS_COMMIT:0:12}..."
  cp "$SUSFS_DIR/kernel_patches/fs/"* "$COMMON_DIR/fs/"
  cp "$SUSFS_DIR/kernel_patches/include/linux/"* "$COMMON_DIR/include/linux/"
  SUSVER="$(grep '#define SUSFS_VERSION' "$COMMON_DIR/include/linux/susfs.h" | awk -F'"' '{print $2}')"
  case "$SUSVER" in
    v2.2.0|v2.3.0|v2.4.0) ;;
    *) die "SUSFS $SUSVER: this script knows the v2.2.0 to v2.4.0 integration only" ;;
  esac
  echo "  -> SUSFS version: $SUSVER"
  local fixes="$KERNEL_PATCHES_DIR/next/susfs_fix_patches/$SUSVER"

  cd "$KSUN_DIR"
  patch -p1 --forward < "$SUSFS_DIR/kernel_patches/KernelSU/10_enable_susfs_for_ksu.patch" || true
  local rej name
  while IFS= read -r rej; do
    [ -n "$rej" ] || continue
    name="$(basename "$rej" .rej)"
    echo "  -> rejected hunks in $name, resolving with fix_${name}.patch"
    apply "$fixes/fix_${name}.patch"
    rm -f "$rej"
  done < <(find ./kernel -maxdepth 4 -name "*.rej" | sort)
  find ./kernel -maxdepth 4 -name "*.orig" -delete
  apply "$fixes/overwrite_hook_mode.patch"
  apply "$fixes/ksu_toolkit.patch"

  cd "$COMMON_DIR"
  local state="$WORK_DIR/susfs-compat-state.json"
  rm -f "$state"
  python3 "$COMPAT_PY" --stage 1 --root "$COMMON_DIR" --kmi "$KMI" --sublevel "$SUBLEVEL" --soc "$SOC" --state "$state"
  if [ "$KMI" = "android15-6.6" ] && ! grep -qxF 'extern void __fold_filemap_fixup_entry(struct vma_iterator *iter, unsigned long *end);' include/linux/page_size_compat.h; then
    apply "$KERNEL_PATCHES_DIR/common/backports/fold_fixup_entries.patch" --batch --fuzz=0
  fi
  find . \( -name "*.rej" -o -name "*.orig" \) -delete
  local main_patch="$SUSFS_DIR/kernel_patches/50_add_susfs_in_gki-${KMI}.patch"
  if patch -p1 --forward --batch --dry-run < "$main_patch" >/dev/null 2>&1; then
    apply "$main_patch" --batch --no-backup-if-mismatch
  else
    # The tree differs from plain GKI here; kernel_patches carries the hunks that then fail.
    local fix="$fixes/fix_50_add_susfs_in_gki-${KMI}.patch" fixed target
    [ -f "$fix" ] || die "$(basename "$main_patch") does not apply to this tree and kernel_patches has no fix_ patch for it"
    echo "  -> $(basename "$main_patch") with $(basename "$fix") for the rejected hunks"
    patch -p1 --forward --batch --no-backup-if-mismatch < "$main_patch" || true
    local main_rejects
    main_rejects="$(find . -name "*.rej" -print -delete)"
    if ! patch -p1 --forward --batch --no-backup-if-mismatch < "$fix"; then
      # The fix patch was written for trees where more of the main patch fails. A fix hunk
      # may be rejected only when the file already holds what the hunk would leave there:
      # the added lines together with the context on one side of them.
      while IFS= read -r rej; do
        [ -n "$rej" ] || continue
        python3 - "$rej" "${rej%.rej}" <<'PY' || die "$(basename "$fix") does not apply to ${rej%.rej}"
import re, sys
rej, target = sys.argv[1:3]
text = open(target, errors="surrogateescape").read()
for hunk in re.split(r"(?m)^@@ .*\n", open(rej, errors="surrogateescape").read())[1:]:
    after = [line for line in hunk.split("\n") if line[:1] in (" ", "+")]
    added = [i for i, line in enumerate(after) if line[0] == "+"]
    if not added:
        sys.exit(1)
    sides = (after[:added[-1] + 1], after[added[0]:])
    if not any("".join(line[1:] + "\n" for line in side) in text for side in sides):
        sys.exit(1)
PY
        echo "  -> ${rej%.rej}: the rejected fix hunks are already applied"
        rm -f "$rej"
      done < <(find . -name "*.rej")
    fi
    fixed="$(grep -E '^\+\+\+ ' "$fix" | awk '{print $2}' | sed -E 's#^[ab]/##')"
    while IFS= read -r rej; do
      [ -n "$rej" ] || continue
      target="${rej#./}"
      target="${target%.rej}"
      grep -Fxq "$target" <<<"$fixed" || die "rejected hunks in $target are not covered by $(basename "$fix")"
    done <<<"$main_rejects"
  fi
  python3 "$COMPAT_PY" --stage 2 --root "$COMMON_DIR" --kmi "$KMI" --sublevel "$SUBLEVEL" --soc "$SOC" --state "$state"
  apply "$KERNEL_PATCHES_DIR/common/hide_adb_jdwp_sockets.patch"
  add_config <<EOF
CONFIG_KSU_SUSFS=y
CONFIG_KSU_SUSFS_HAS_MAGIC_MOUNT=y
CONFIG_KSU_SUSFS_SUS_PATH=y
CONFIG_KSU_SUSFS_SUS_MOUNT=y
CONFIG_KSU_SUSFS_AUTO_ADD_SUS_KSU_DEFAULT_MOUNT=y
CONFIG_KSU_SUSFS_AUTO_ADD_SUS_BIND_MOUNT=y
CONFIG_KSU_SUSFS_SUS_KSTAT=y
CONFIG_KSU_SUSFS_SUS_OVERLAYFS=n
CONFIG_KSU_SUSFS_TRY_UMOUNT=y
CONFIG_KSU_SUSFS_AUTO_ADD_TRY_UMOUNT_FOR_BIND_MOUNT=y
CONFIG_KSU_SUSFS_SPOOF_UNAME=y
CONFIG_KSU_SUSFS_ENABLE_LOG=y
CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y
CONFIG_KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG=y
CONFIG_KSU_SUSFS_OPEN_REDIRECT=y
CONFIG_KSU_SUSFS_SUS_MAP=y
CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER=y
CONFIG_KSU_SUSFS_SUS_SU=n
EOF

  echo "[4/11] Adding Baseband-guard @ ${BBG_COMMIT:0:12}..."
  rm -rf "$KERNEL_PLATFORM_DIR/Baseband-guard"
  cp -a "$CACHE_DIR/Baseband-guard" "$KERNEL_PLATFORM_DIR/Baseband-guard"
  git -C "$KERNEL_PLATFORM_DIR/Baseband-guard" checkout -q -f --detach "$BBG_COMMIT"
  integrate_bbg "$KERNEL_PLATFORM_DIR/Baseband-guard" "$COMMON_DIR"
  echo "CONFIG_BBG=y" | add_config
  case "$PLATFORM" in
    sm8850|sm8845)
      # These phones are unlocked through the efisp partition; BBG must let abl and efisp be written.
      cd "$KERNEL_PLATFORM_DIR"
      apply "$KERNEL_PATCHES_DIR/common/bbg/0001-Enable-abl-and-efisp-flashing-for-efisp-exploit-devices.patch"
      ;;
  esac

  echo "[5/11] Applying ptrace fix, HMBIRD, module overlay, SDP 900 mA..."
  cd "$COMMON_DIR"
  if version_lt "$KERNEL_VER" 5.16; then
    apply "$KERNEL_PATCHES_DIR/gki_ptrace.patch" -F3
  fi
  if [ "$HMBIRD" = 1 ]; then
    local p
    # HMBIRD_DIR: the fengchi patch for an older sublevel sits in a subfolder of kernel_patches.
    for p in "${HMBIRD_DIR:+$HMBIRD_DIR/}fengchi_${MODEL}_${PATCH_OS}.patch" overwriter.patch hmbird_config.patch; do
      [ -f "$KERNEL_PATCHES_DIR/oneplus/hmbird/$p" ] || die "patch not found: oneplus/hmbird/$p"
      echo "  -> oneplus/hmbird/$p"
      sed 's/\r$//' "$KERNEL_PATCHES_DIR/oneplus/hmbird/$p" | patch -p1 --forward -F3
    done
    chmod +x drivers/of/overwriter/overwrite_configs/convert_configs.sh
  fi
  apply "$KERNEL_PATCHES_DIR/oneplus/module_overlay/0001-module-Add-module-intercept-and-overlay-mechanism-${KMI}.patch"
  local overlay
  for overlay in kernel/module/module_overlay kernel/module_overlay; do
    [ ! -f "$overlay/convert_overlay.sh" ] || chmod +x "$overlay/convert_overlay.sh"
  done
  apply "$KERNEL_PATCHES_DIR/oneplus/0001-misc-oplus-sdp-900ma.patch"

  echo "[6/11] Applying optimisation patches..."
  local common="$KERNEL_PATCHES_DIR/common"
  for p in optimized_mem_operations file_struct_8bytes_align reduce_cache_pressure mem_opt_prefetch; do
    apply "$common/$p.patch"
  done
  if ! version_lt "$KERNEL_VER" 5.16; then
    apply "$common/optimise_memcmp.patch"
  elif ! version_lt "$KERNEL_VER" 5.11; then
    echo "  -> kernel_patches/common/optimise_memcmp.patch (5.15 symbol names)"
    sed -e 's/SYM_FUNC_START(__pi_memcmp)/SYM_FUNC_START_WEAK_PI(memcmp)/' \
      -e 's/SYM_FUNC_END(__pi_memcmp)/SYM_FUNC_END_PI(memcmp)/' \
      -e 's/SYM_FUNC_ALIAS_WEAK(memcmp, __pi_memcmp)/EXPORT_SYMBOL_NOKASAN(memcmp)/' \
      "$common/optimise_memcmp.patch" | patch -p1 --forward
  fi
  for p in minimise_wakeup_time int_sqrt reduce_gc_thread_sleep_time add_timeout_wakelocks_globally f2fs_reduce_congestion reduce_freeze_timeout; do
    apply "$common/$p.patch"
  done
  if version_lt "$KERNEL_VER" 5.16; then
    apply "$common/clear_page_16bytes_align.patch"
  else
    echo "  -> kernel_patches/common/clear_page_16bytes_align.patch (__pi_ symbol name)"
    sed -e 's/SYM_FUNC_START_PI(clear_page)/SYM_FUNC_START_PI(__pi_clear_page)/' \
      "$common/clear_page_16bytes_align.patch" | patch -p1 -F3 --forward
  fi
  for p in add_limitation_scaling_min_freq re_write_limitation_scaling_min_freq adjust_cpu_scan_order \
    avoid_extra_s2idle_wake_attempts disable_cache_hot_buddy f2fs_enlarge_min_fsync_blocks \
    increase_ext4_default_commit_age increase_sk_mem_packets reduce_pci_pme_wakeups \
    silence_irq_cpu_logspam silence_system_logspam use_unlikely_wrap_cpufreq; do
    apply "$common/$p.patch"
  done

  echo "[7/11] Applying NTSync and the Unicode fix..."
  local ntsync="$common/ntsync/ntsync_compat_${NTSYNC_COMPAT:-${KMI}_${PATCH_OS}}.patch"
  [ -f "$ntsync" ] || ntsync="$common/ntsync/ntsync_compat_${KMI}.patch"
  if [ "$KMI" = "android16-6.12" ]; then
    rm -f include/uapi/linux/ntsync.h drivers/misc/ntsync.c
  fi
  apply "$ntsync"
  apply "$common/ntsync/ntsync_base.patch"
  echo "CONFIG_NTSYNC=y" | add_config
  if version_lt "$KERNEL_VER" 5.16; then
    apply "$common/unicode_bypass_fix_6.1-.patch"
  else
    apply "$common/unicode_bypass_fix_6.1+.patch"
  fi

  echo "[8/11] Adding TMPFS, BBR, qdisc, TTL, IP_SET and IPv6 NAT..."
  add_config <<EOF
CONFIG_TMPFS_XATTR=y
CONFIG_TMPFS_POSIX_ACL=y
CONFIG_TCP_CONG_ADVANCED=y
CONFIG_TCP_CONG_BBR=y
EOF
  if [ "$BBR3" = 1 ]; then
    apply "$common/bbrv3/0001-net-tcp-backport-BBRv3-to-${KMI}.patch"
    if [ "$KMI" = "android12-5.10" ] && ! grep -qF 'int proc_dou8vec_minmax(' include/linux/sysctl.h; then
      apply "$common/bbrv3/sysctl_add_proc_dou8vec_minmax.patch"
      apply "$common/bbrv3/sysctl_fix_data-races_in_proc_dou8vec_minmax.patch"
    fi
    echo "CONFIG_TCP_CONG_BBR3=y" | add_config
  fi
  add_config <<EOF
CONFIG_NET_SCH_FQ=y
CONFIG_NET_SCH_FQ_CODEL=y
CONFIG_NET_SCH_CAKE=y
CONFIG_NET_SCH_PIE=y
CONFIG_NET_SCH_FQ_PIE=y
CONFIG_IP_NF_TARGET_TTL=y
CONFIG_IP6_NF_TARGET_HL=y
CONFIG_IP6_NF_MATCH_HL=y
EOF
  # No CONFIG_BPF_STREAM_PARSER: it adds members to struct sk_psock, which changes the CRC of
  # sk_filter_trim_cap and four more KMI symbols, and the stock bluetooth.ko then does not load.
  add_config <<EOF
CONFIG_IP_SET=y
CONFIG_IP_SET_MAX=65534
CONFIG_IP_SET_BITMAP_IP=y
CONFIG_IP_SET_BITMAP_IPMAC=y
CONFIG_IP_SET_BITMAP_PORT=y
CONFIG_IP_SET_HASH_IP=y
CONFIG_IP_SET_HASH_IPMARK=y
CONFIG_IP_SET_HASH_IPPORT=y
CONFIG_IP_SET_HASH_IPPORTIP=y
CONFIG_IP_SET_HASH_IPPORTNET=y
CONFIG_IP_SET_HASH_IPMAC=y
CONFIG_IP_SET_HASH_MAC=y
CONFIG_IP_SET_HASH_NETPORTNET=y
CONFIG_IP_SET_HASH_NET=y
CONFIG_IP_SET_HASH_NETNET=y
CONFIG_IP_SET_HASH_NETPORT=y
CONFIG_IP_SET_HASH_NETIFACE=y
CONFIG_IP_SET_LIST_SET=y
CONFIG_NETFILTER_XT_MATCH_ADDRTYPE=y
CONFIG_NETFILTER_XT_SET=y
CONFIG_IP6_NF_NAT=y
CONFIG_IP6_NF_TARGET_MASQUERADE=y
CONFIG_IP_NF_TARGET_REJECT=y
CONFIG_IP6_NF_TARGET_REJECT=y
CONFIG_NETFILTER_XT_TARGET_LOG=y
CONFIG_NETFILTER_XT_MATCH_RECENT=y
EOF

  if [ "$DROIDSPACES" = 1 ]; then
    echo "[9/11] Adding Droidspaces support (SysV IPC without a KMI break, namespaces)..."
    local ds="$common/droidspaces"
    # 6.12 makes the symbol CRCs with gendwarfksyms, and only the variant written for it keeps them:
    # with the 6_7_8 one, every symbol whose types reach task_struct gets another CRC.
    case "$KMI:$PLATFORM" in
      android16-6.12:*)
        apply "$ds/fix_sysvipc_kabi_a16-6.12.patch" ;;
      *:sm8550|*:sm7550)
        apply "$ds/fix_sysvipc_kabi_1_2_3.patch" ;;
      *:sm8450|*:sm8475|*:mt6895|*:mt6983|*:mt6789)
        if [ "$KMI" = "android12-5.10" ]; then
          apply "$ds/fix_sysvipc_kabi_bypass_a16-6.12_below.patch"
          apply "$ds/fix_abi_padding_for_posix_mqueue.patch"
        else
          apply "$ds/fix_sysvipc_kabi_6_7_8.patch"
        fi ;;
      *)
        apply "$ds/fix_sysvipc_kabi_6_7_8.patch" ;;
    esac
    apply "$ds/0001-Return-ghost-task-if-task-is-null-and-is-requested-b.patch"
    add_config <<EOF
CONFIG_SYSVIPC=y
CONFIG_DEVTMPFS=y
CONFIG_PID_NS=y
CONFIG_POSIX_MQUEUE=y
CONFIG_USER_NS=y
CONFIG_MACVLAN=y
EOF
    if [ -n "$RUST" ]; then
      # The Rust binder module needs these two symbols once IPC namespaces exist.
      grep -q 'EXPORT_SYMBOL.*put_ipc_ns' ipc/namespace.c || printf '\nEXPORT_SYMBOL_GPL(put_ipc_ns);\n' >> ipc/namespace.c
      grep -q 'EXPORT_SYMBOL.*init_ipc_ns' ipc/msgutil.c || printf '\nEXPORT_SYMBOL_GPL(init_ipc_ns);\n' >> ipc/msgutil.c
    fi
  else
    echo "[9/11] DROIDSPACES=0: SYSVIPC, DEVTMPFS, PID_NS, USER_NS stay as in the stock config"
  fi

  echo "[10/11] Compiler options, fake config, module blacklist..."
  add_config <<EOF
CONFIG_CC_OPTIMIZE_FOR_PERFORMANCE=y
CONFIG_CC_OPTIMIZE_FOR_PERFORMANCE_O3=n
CONFIG_OPTIMIZE_INLINING=y
CONFIG_FRAME_WARN=0
CONFIG_TRACEPOINTS=y
EOF
  if [ -n "$RUST" ]; then
    add_config <<EOF
CONFIG_ANDROID_BINDER_IPC_RUST=m
CONFIG_RUST=y
EOF
  fi
  if [ "$KERNEL_VER" = "5.10" ] && [[ "$PLATFORM" == mt* ]]; then
    sed -i '/obj-y.*gpueb/d' drivers/gpu/mediatek/Makefile
  fi
  # MediaTek trees take cpio and tar for the kheaders archive from tools/build/,
  # where only their own build system puts them.
  sed -i -E 's#^(cpio|tar)=\$(abs_)?srctree/tools/build/(cpio|tar)$#\1=\3#' kernel/gen_kheaders.sh
  # CC_CAN_LINK and CC_CAN_LINK_STATIC ask whether this host can link arm64 user programs.
  # An Image build links none; a fixed answer keeps the config the same on every host.
  printf '#!/bin/sh\nexit 1\n' > scripts/cc-can-link.sh
  apply "$common/fake_config.patch"
  echo "CONFIG_DEBLOAT_VENDOR_MODULES=\"${BLACKLIST_MODULES},oplus_network_tuning,oplus_networks_tuning\"" | add_config
  if version_lt "$KERNEL_VER" 5.16; then
    apply "$common/vendor_modules/0001-Support-conditional-vendor-modules-blacklisting-5.15-and-below.patch"
  else
    apply "$common/vendor_modules/0001-Support-conditional-vendor-modules-blacklisting-6.1-and-above.patch"
  fi
  host_fixes

  cat > "$META_FILE" <<EOF
${KERNEL_FULL_VER}
${OS_VERSION}
KSUN
${KSUVER}
${SUSVER}
EOF

  # A tree this old turns __counted_by on for every compiler that knows the attribute. The stock
  # compiler does not know it, the ZyC one does, and genksyms hashes it into the CRC of each symbol
  # that takes a struct icc_path. Mainline later turned it off for clang below 19.1.3.
  if [ "$CLANG" = zyc ] && grep -q '^#if __has_attribute(__counted_by__)$' "$COMMON_DIR/include/linux/compiler_attributes.h"; then
    sed -i 's|^#if __has_attribute(__counted_by__)$|#if 0 /* __counted_by is off: see oplus/build.sh */|' "$COMMON_DIR/include/linux/compiler_attributes.h"
    echo "  -> __counted_by turned off for the ZyC compiler"
  fi

  # Off by default. The patch is applied the way its author applies it; it adds block/adios.c and
  # registers it, and the scheduler a block device uses stays the one the firmware selects.
  if [ "$ADIOS" = 1 ]; then
    echo "[*] ADIOS=1: adding the ADIOS I/O scheduler..."
    cd "$COMMON_DIR"
    apply "$NMS_PATCHES_DIR/experimental/adios_ioscheduler_${KERNEL_VER}.patch" --ignore-whitespace -F3 --no-backup-if-mismatch
    echo "CONFIG_MQ_IOSCHED_ADIOS=y" | add_config
  fi

  local rejects
  rejects="$(find "$COMMON_DIR/" "$KSUN_DIR" -name "*.rej")"
  [ -z "$rejects" ] || die "unresolved rejects:"$'\n'"$rejects"
  echo "[11/11] All patches applied with no rejects: $KERNEL_FULL_VER, KSUN $KSUVER, SUSFS $SUSVER"
}

build_kernel() {
  ensure_toolchains
  read_kernel_version
  [ -f "$META_FILE" ] || die "$META_FILE is missing, run without --compile-only first"
  KSUVER="$(sed -n '4p' "$META_FILE")"
  SUSVER="$(sed -n '5p' "$META_FILE")"

  cd "$COMMON_DIR"
  : > .scmversion

  export PATH="$CLANG_BIN:$KBT_BIN:$PATH"
  export LLVM=1 LLVM_IAS=1
  export ARCH=arm64 SUBARCH=arm64
  export CROSS_COMPILE=aarch64-linux-gnu-
  export LD=ld.lld HOSTLD=ld.lld AR=llvm-ar NM=llvm-nm
  export OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip
  export CC=clang CXX=clang++ HOSTCC=clang HOSTCXX=clang++
  export PYTHONWARNINGS="ignore:invalid escape sequence"
  if [ -n "$RUST_BIN" ]; then
    export PATH="$RUST_BIN:$BINDGEN_BIN:$PATH"
    export RUSTC="$RUST_BIN/rustc" BINDGEN="$BINDGEN_BIN/bindgen" LIBCLANG_PATH="$CLANG_BIN/../lib"
  fi

  # The date of the pinned source commit, so that two builds of the same pins report the same `uname -v`.
  local commit_ts
  commit_ts="$(git -C "$CACHE_DIR/src/$COMMON_REPO" log -1 --format=%ct "$COMMON_COMMIT")"
  export SOURCE_DATE_EPOCH="$commit_ts"
  export KBUILD_BUILD_TIMESTAMP="${KBUILD_BUILD_TIMESTAMP:-$(LC_ALL=C date -u -d "@$commit_ts" '+%a %b %e %H:%M:%S UTC %Y')}"
  export KBUILD_BUILD_USER="build-user"
  export KBUILD_BUILD_HOST="build-host"
  export KBUILD_BUILD_VERSION=1
  # The vendor build (Kleaf) sets this. On 6.12 the symbol CRCs come from gendwarfksyms, and without
  # the variable it hashes the reserved KABI fields as written: about two thirds of the CRCs then
  # differ from the stock kernel. Older trees do not read it.
  export KBUILD_GENDWARFKSYMS_STABLE=1

  cat > "$COMMON_DIR/ld-wrapper" <<'WRAP'
#!/bin/bash
exec ld.lld "$@" --thinlto-jobs=$(nproc --all)
WRAP
  chmod +x "$COMMON_DIR/ld-wrapper"

  local map="-fdebug-prefix-map=${WORK_DIR}=." mpmap="-fmacro-prefix-map=${WORK_DIR}=." fpmap="-ffile-prefix-map=${WORK_DIR}=."
  local kcflags=""
  # MLGO register allocation advisor, where this clang has it.
  if printf 'int g(int a){return a+1;} int f(int a){return g(a)*2;}\n' \
    | clang --target=aarch64-linux-gnu -O2 -mllvm -regalloc-enable-advisor=release -x c - -c -o /dev/null 2>/dev/null; then
    kcflags="-mllvm -regalloc-enable-advisor=release"
  fi
  # clang turns outline atomics on by itself when the host has an arm64 GCC installed.
  # The kernel does not use them, but the attribute changes every ThinLTO module hash.
  kcflags="$kcflags -mno-outline-atomics"
  export KCFLAGS="${kcflags} $map $mpmap $fpmap -no-canonical-prefixes -fdiagnostics-color=never -Qunused-arguments -Wno-unused-command-line-argument -D__ANDROID_COMMON_KERNEL__ -Wno-error -pipe ${KCFLAGS_EXTRA} -O2"
  export KCPPFLAGS="$map $mpmap $fpmap -DCONFIG_OPTIMIZE_INLINING"
  local fake_disable="CONFIG_TCP_CONG_ADVANCED CONFIG_IP6_NF_NAT"
  local out="out"
  local mk=(make LD="$COMMON_DIR/ld-wrapper" HOSTLD="$COMMON_DIR/ld-wrapper" O="$out")

  if [ -n "$RUST_BIN" ]; then
    make rustavailable
  fi

  "${mk[@]}" gki_defconfig

  # Stock-shaped release string: <version>-<android release>-<KMI generation>-o-g<source commit>.
  local suffix="$UNAME_SUFFIX"
  if [ -z "$suffix" ]; then
    suffix="${KMI_GEN:+${KMI_GEN}-}o-g${COMMON_COMMIT:0:12}"
    version_lt "$KERNEL_VER" 6.6 || suffix="${suffix}-4k"
  fi
  scripts/config --file "$out/.config" --set-str LOCALVERSION "-${ANDROID_VER}-${suffix}"
  scripts/config --file "$out/.config" -d LOCALVERSION_AUTO
  sed -i 's/scm_version="$(scm_version --short)"/scm_version=""/' scripts/setlocalversion

  scripts/config --file "$out/.config" -e CC_OPTIMIZE_FOR_PERFORMANCE -d CC_OPTIMIZE_FOR_PERFORMANCE_O3
  scripts/config --file "$out/.config" -e LTO_CLANG -d LTO_CLANG_NONE -d LTO_CLANG_THIN -d LTO_CLANG_FULL
  case "$LTO" in
    none) scripts/config --file "$out/.config" -e LTO_CLANG_NONE ;;
    thin) scripts/config --file "$out/.config" -e LTO_CLANG_THIN ;;
    full) scripts/config --file "$out/.config" -e LTO_CLANG_FULL ;;
    *) die "LTO=$LTO: expected none, thin or full" ;;
  esac
  local opt
  for opt in $CONFIG_DISABLE; do
    scripts/config --file "$out/.config" -d "$opt"
  done

  "${mk[@]}" olddefconfig
  # Kconfig drops an option whose dependencies are not met without saying so.
  # RUST: a file that names a Rust toolchain builds a tree whose config asks for Rust.
  local want="KSU KSU_SUSFS ${RUST:+RUST}"
  [ "$ADIOS" != 1 ] || want="$want MQ_IOSCHED_ADIOS"
  for opt in $want; do
    grep -q "^CONFIG_$opt=y" "$out/.config" || die "CONFIG_$opt is not set in the final config"
  done

  echo "[*] Compiling $DEVICE on $(nproc --all) threads (LTO $LTO, $(clang --version | head -n1))..."
  local start_ts end_ts
  start_ts="$(date +%s)"
  "${mk[@]}" -j"$(nproc --all)" KCFLAGS="$KCFLAGS" KCPPFLAGS="$KCPPFLAGS" CONFIG_FAKE_DISABLE="$fake_disable" Image 2>&1 | tee "$WORK_DIR/build.log"
  end_ts="$(date +%s)"
  echo "[*] Compiled in $((end_ts - start_ts)) s"

  local img="$COMMON_DIR/$out/arch/arm64/boot/Image"
  [ -f "$img" ] || die "the build finished without $img"
  [ "$(stat -c %s "$img")" -ge 6102400 ] || die "$img is too small to be a kernel"

  # Symbol versions against the ABI reference of the tree, see kmi-check.py.
  local abi="" symvers="$COMMON_DIR/$out/vmlinux.symvers" kmi_line
  local f
  for f in gki/aarch64/abi.stg android/abi_gki_aarch64.stg android/abi_gki_aarch64.xml; do
    if [ -f "$COMMON_DIR/$f" ]; then abi="$COMMON_DIR/$f"; break; fi
  done
  [ -f "$symvers" ] || symvers="$COMMON_DIR/$out/Module.symvers"
  [ -n "$abi" ] || die "the tree has no ABI reference (gki/aarch64/abi.stg, android/abi_gki_aarch64.stg or .xml)"
  [ -f "$symvers" ] || die "the build left no vmlinux.symvers"
  echo "[*] Checking symbol versions against ${abi#"$COMMON_DIR"/}..."
  if ! python3 "$ROOT_DIR/kmi-check.py" "$abi" "$symvers" --allow "$ROOT_DIR/kmi-allow.tsv" --device "$DEVICE" | tee "$WORK_DIR/kmi.log"; then
    die "KMI check failed: a stock module that imports one of these symbols would not load"
  fi
  kmi_line="$(head -n1 "$WORK_DIR/kmi.log" | sed 's/^kmi-check: //')"

  echo "[*] Packaging the AnyKernel3 zip..."
  cp "$img" "$AK3_DIR/Image"
  cp "$META_FILE" "$AK3_DIR/"
  cd "$AK3_DIR"
  sed -i 's/do.check_boot_version=.*/do.check_boot_version=1/' anykernel.sh
  case "$PLATFORM" in
    sm8850|sm8845)
      # The installer asks with the volume keys whether BBG should let abl and efisp be written.
      if ! grep -q "efisp" anykernel.sh; then
        patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/bbg/0001-Enable-volume-input-to-enable-bbg-efisp-patch.patch"
      fi ;;
  esac
  local extra=""
  [ "$ADIOS" != 1 ] || extra="_ADIOS"
  local zip_name="AK3_${MODEL}${OS_VERSION:+_$OS_VERSION}_${KERNEL_FULL_VER}_KSUN_${KSUVER}_SuSFS_${SUSVER}${extra}.zip"
  rm -f "$OUT_DIR/$zip_name"
  zip -r9 "$OUT_DIR/$zip_name" ./* -x "*.git*" -x "README.md" >/dev/null

  local uname_line zip_sha img_sha
  uname_line="$(strings "$img" | grep -E '^Linux version .*#' | head -n1)"
  zip_sha="$(sha256sum "$OUT_DIR/$zip_name" | awk '{print $1}')"
  img_sha="$(sha256sum "$img" | awk '{print $1}')"
  cat > "$OUT_DIR/$DEVICE.info" <<EOF
device=$DEVICE
model=$MODEL
platform=$PLATFORM
os=$OS_VERSION
kernel=$KERNEL_FULL_VER
ksun=$KSUVER
susfs=$SUSVER
droidspaces=$DROIDSPACES
adios=$ADIOS
source=$COMMON_REPO@$COMMON_COMMIT
zip=$zip_name
zip_sha256=$zip_sha
image_sha256=$img_sha
uname=$uname_line
kmi=$kmi_line
cve=$(cat "$WORK_DIR/cve.txt" 2>/dev/null || true)
EOF
  echo "============================================"
  echo "BUILD COMPLETE: $DEVICE"
  echo "  ZIP:          $OUT_DIR/$zip_name"
  echo "  ZIP SHA256:   $zip_sha"
  echo "  Image SHA256: $img_sha"
  echo "  Uname:        $uname_line"
  echo "  KMI:          $kmi_line"
  echo "============================================"
}

if [ "$COMPILE_ONLY" = false ]; then
  ensure_sources
  apply_patches
fi
if [ "$PATCH_ONLY" = false ]; then
  build_kernel
fi
