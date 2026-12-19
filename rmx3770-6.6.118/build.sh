#!/usr/bin/env bash
set -euo pipefail

# LarpKernel local GKI 2.0 builder for realme 11 Pro (RMX3770 / RE5869 / mt6877)
# Target: RMX3770_15.0.0.1910(CN01) — stock 6.6.118-android15-8-o-ga031df45165f-4k
# Source base: AOSP kernel/common android15-6.6-2026-01 (6.6.118) + Clang 18.0.0 r510928
# Stack: KernelSU-Next (pershoot/dev-susfs) + SUSFS v2.4.0 + BBG + BBRv3 + NTSync
#        + DroidSpaces (KMI-safe, no CFS_BANDWIDTH; DROIDSPACES=0 leaves it out) + Unicode Fix + WildKernels Opts
#        + Stock /proc/config.gz spoof + hide_adb_jdwp_sockets

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="$ROOT_DIR/work"
CACHE_DIR="$ROOT_DIR/cache"
OUT_DIR="$ROOT_DIR/dist"
STOCK_DIR="$ROOT_DIR/stock"
COMMON_DIR="$WORK_DIR/common"
AK3_DIR="$WORK_DIR/AnyKernel3"
CLANG_DIR="$CACHE_DIR/clang/clang-r510928"
KBT_DIR="$CACHE_DIR/kernel-build-tools"
KERNEL_PATCHES_DIR="$CACHE_DIR/kernel_patches"
GKI_CI_DIR="$CACHE_DIR/gki-ci"
SUSFS_DIR="$CACHE_DIR/susfs4ksu"

# shellcheck source=../lib/common.sh
source "$ROOT_DIR/../lib/common.sh"

DEVICE_TAG="RMX3770"
OS_TAG="A15"

# Stock `uname -r` is 6.6.118-android15-8-o-ga031df45165f-4k; the build reports the same string.
UNAME_SUFFIX="${UNAME_SUFFIX:-o-ga031df45165f}"

# DroidSpaces needs DEVTMPFS, SYSVIPC and PID/USER/IPC namespaces, which the stock kernel
# does not have and which show up in /proc/filesystems. DROIDSPACES=0 builds without them.
DROIDSPACES="${DROIDSPACES:-1}"

# Pinned inputs. A git input is a full commit SHA, a downloaded file carries its SHA-256.
# To move to a newer upstream, change the pin here or pass it in the environment.
COMMON_COMMIT="${COMMON_COMMIT:-24d9792f8383eced99833d0808cadb4b48592201}"                 # AOSP kernel/common, android15-6.6-2026-01
CLANG_COMMIT="${CLANG_COMMIT:-62dc563017359bca29c4a08f5f27d8ecae763462}"                   # AOSP prebuilts/clang, main-kernel-build-2024
KBT_COMMIT="${KBT_COMMIT:-b46264b70e3cdf70d08c9ae2df6ea3002b242ebc}"                       # AOSP kernel/prebuilts/build-tools, main-kernel-build-2024
KSUN_COMMIT="${KSUN_COMMIT:-1751afeabd88ff811e0ab0f32e475e1dff342a82}"                     # pershoot/KernelSU-Next, dev-susfs
SUSFS_COMMIT="${SUSFS_COMMIT:-d04eb3aea3afe4e56863b5e6d4cdc25eca935e3e}"                   # susfs4ksu, gki-android15-6.6
KERNEL_PATCHES_COMMIT="${KERNEL_PATCHES_COMMIT:-14baf6a7b405cb60405cbbed4dfa6909003cca33}" # WildKernels/kernel_patches
GKI_CI_COMMIT="${GKI_CI_COMMIT:-e09f64b32b5e3cce57aa939e7c8c3b5583ed33dd}"                 # WildKernels/GKI_KernelSU_SUSFS
BBG_COMMIT="${BBG_COMMIT:-48d9fdea643bcb41d204541400e9d8656b97a54f}"                       # vc-teahouse/Baseband-guard

AK3_TAR="AnyKernel3-0b46673ae91aee8d60bd6ee257b4d56d3f6a0114.tar.gz"
AK3_URL="https://github.com/WildKernels/OnePlus_KernelSU_SUSFS/releases/download/toolchain-cache/$AK3_TAR"
AK3_SHA256="b8889b6391633ecbf873d560915c5c7f93a77ca6a3ce6743f4054e85f27bebd9"

DROIDSPACES_COMMIT="4106757e0f722fd9afa888808ec91f4ff855e515"
DROIDSPACES_PATCH_URL="https://raw.githubusercontent.com/ravindu644/Droidspaces-OSS/$DROIDSPACES_COMMIT/Documentation/resources/kernel-patches/GKI/below-kernel-6.12/001.GKI-below-6.12-fix_sysvipc_kabi_6_7_8.patch"
DROIDSPACES_PATCH_SHA256="47fc945b2d73d9737d56c0f1c3a74cda0a95c30f9dc1b1abe546fa48940c4460"
DROIDSPACES_PATCH="$CACHE_DIR/droidspaces-sysvipc-kabi-${DROIDSPACES_COMMIT:0:12}.patch"

PATCH_ONLY=false
COMPILE_ONLY=false
FRESH_TREE=false
for arg in "$@"; do
  case "$arg" in
    --patch-only) PATCH_ONLY=true ;;
    --compile-only) COMPILE_ONLY=true ;;
    --fresh) FRESH_TREE=true ;;
    *) echo "Unknown arg: $arg" >&2; exit 1 ;;
  esac
done

mkdir -p "$WORK_DIR" "$CACHE_DIR" "$OUT_DIR"

# The stock files come from the phone and cannot be downloaded. Asking for them
# here stops a build that would otherwise fail in the audit after the compile.
check_stock_files() {
  local sub missing=()
  [ -f "$STOCK_DIR/config.gz" ] || missing+=("stock/config.gz")
  [ -f "$STOCK_DIR/btf_vmlinux" ] || missing+=("stock/btf_vmlinux")
  for sub in vendor_boot vendor_dlkm system_dlkm; do
    [ -d "$STOCK_DIR/modules/$sub" ] || missing+=("stock/modules/$sub/")
  done
  [ "${#missing[@]}" -eq 0 ] || die "missing stock files: ${missing[*]} (see README.md, \"Stock files\")"
}

ensure_sources() {
  fetch_verified "$AK3_URL" "$CACHE_DIR/$AK3_TAR" "$AK3_SHA256"
  if [ "$DROIDSPACES" = 1 ]; then
    fetch_verified "$DROIDSPACES_PATCH_URL" "$DROIDSPACES_PATCH" "$DROIDSPACES_PATCH_SHA256"
  fi

  git_fetch_pin https://android.googlesource.com/kernel/common "$CACHE_DIR/kernel-common" "$COMMON_COMMIT" --depth=1
  git_pin_sparse https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86 "$CACHE_DIR/clang" "$CLANG_COMMIT" clang-r510928
  git_pin_sparse https://android.googlesource.com/kernel/prebuilts/build-tools "$KBT_DIR" "$KBT_COMMIT" linux-x86
  git_pin https://github.com/WildKernels/kernel_patches "$KERNEL_PATCHES_DIR" "$KERNEL_PATCHES_COMMIT" --depth=1
  git_pin https://github.com/WildKernels/GKI_KernelSU_SUSFS "$GKI_CI_DIR" "$GKI_CI_COMMIT" --depth=1
  git_pin https://gitlab.com/simonpunk/susfs4ksu.git "$SUSFS_DIR" "$SUSFS_COMMIT" --depth=1
  git_clone_pin https://github.com/pershoot/KernelSU-Next "$CACHE_DIR/KernelSU-Next" "$KSUN_COMMIT"
  git_clone_pin https://github.com/vc-teahouse/Baseband-guard.git "$CACHE_DIR/Baseband-guard" "$BBG_COMMIT"

  if [ "$FRESH_TREE" = true ] || [ ! -f "$COMMON_DIR/Makefile" ]; then
    echo "[*] Extracting clean AOSP android15-6.6-2026-01 kernel tree + AnyKernel3..."
    rm -rf "$COMMON_DIR" "$AK3_DIR" "$WORK_DIR/KernelSU-Next" "$WORK_DIR/Baseband-guard"
    mkdir -p "$COMMON_DIR" "$AK3_DIR"
    git_export "$CACHE_DIR/kernel-common" "$COMMON_COMMIT" "$COMMON_DIR"
    tar -xzf "$CACHE_DIR/$AK3_TAR" -C "$AK3_DIR" --strip-components=1 --no-same-owner
  fi
}

apply_patches() {
  echo "[1/11] Detecting kernel version & cleaning ABI protected exports..."
  cd "$COMMON_DIR"
  rm -f android/abi_gki_protected_exports_* || true
  sed -i 's/protected_modules = \[.*\]/protected_modules = []/' modules.bzl || true

  VERSION="$(grep '^VERSION *=' Makefile | awk '{print $3}')"
  PATCHLEVEL="$(grep '^PATCHLEVEL *=' Makefile | awk '{print $3}')"
  SUBLEVEL="$(grep '^SUBLEVEL *=' Makefile | awk '{print $3}')"
  KMI_GEN="$(grep -E '^[[:space:]]*KMI_GENERATION=' build.config.constants 2>/dev/null | cut -d= -f2 || echo 8)"
  ANDROID_VER="android15"
  KERNEL_VER="${VERSION}.${PATCHLEVEL}"
  TKERNEL_VER="${VERSION}.${PATCHLEVEL}.${SUBLEVEL}"
  KERNEL_FULL_VER="${ANDROID_VER}-${TKERNEL_VER}"
  echo "  -> Detected: ${TKERNEL_VER}-${ANDROID_VER}-${KMI_GEN}"

  echo "[2/11] Applying GLIBC >= 2.38 resolve_btfids & host OpenSSL 4 fixes..."
  if grep -q '\$(Q)\$(MAKE) -C \$(SUBCMD_SRC) OUTPUT=\$(abspath \$(dir \$@))\/ \$(abspath \$@)' tools/bpf/resolve_btfids/Makefile; then
    sed -i '/\$(Q)\$(MAKE) -C \$(SUBCMD_SRC) OUTPUT=\$(abspath \$(dir \$@))\/ \$(abspath \$@)/s//$(Q)$(MAKE) -C $(SUBCMD_SRC) EXTRA_CFLAGS="$(CFLAGS)" OUTPUT=$(abspath $(dir $@))\/ $(abspath $@)/' tools/bpf/resolve_btfids/Makefile
  fi
  if grep -q 'char \*next_path;' tools/lib/bpf/libbpf.c 2>/dev/null; then
    patch -p1 --forward < "$ROOT_DIR/../lib/host-fixes/host-libbpf-const.patch" || true
  fi
  if grep -q '#include <openssl/engine.h>' certs/extract-cert.c 2>/dev/null; then
    patch -p1 --forward < "$ROOT_DIR/../lib/host-fixes/host-openssl4-no-engine.patch" || true
  fi

  echo "[3/11] Integrating KernelSU-Next (pershoot/dev-susfs)..."
  rm -rf "$WORK_DIR/KernelSU-Next" "$COMMON_DIR/drivers/kernelsu"
  cp -a "$CACHE_DIR/KernelSU-Next" "$WORK_DIR/KernelSU-Next"
  cd "$WORK_DIR/KernelSU-Next"
  git checkout -q -f --detach "$KSUN_COMMIT"
  BASE_COMMIT="$(git merge-base HEAD refs/remotes/origin/dev 2>/dev/null || git rev-parse HEAD)"
  KSU_COUNT="$(git rev-list --count "$BASE_COMMIT")"
  KSU_TAG="$(git describe --tags --abbrev=0 "$BASE_COMMIT" 2>/dev/null || echo v3.x)"
  KSUVER=$((30000 + KSU_COUNT))
  echo "  -> KSUN HEAD=$(git rev-parse --short HEAD), base=${BASE_COMMIT:0:12}, KSU_VERSION=${KSUVER} (${KSU_TAG})"

  # Pin deterministic KSU_VERSION in kernel/Kbuild (same as WildKernels root-setup)
  if grep -q 'BASE_BRANCH' kernel/Kbuild && ! grep -q '^# CI: deterministic KSU_VERSION' kernel/Kbuild; then
    cat >> kernel/Kbuild <<EOF

# CI: deterministic KSU_VERSION
KSU_VERSION := ${KSUVER}
KSU_VERSION_TAG := "${KSU_TAG}"
EOF
  fi
  # Soften mrproper KPROBES/SUSFS guard
  if grep -q 'KernelSU requires either CONFIG_KPROBES' kernel/Kbuild; then
    sed -i 's/$(error "KernelSU requires either CONFIG_KPROBES=y or CONFIG_KSU_SUSFS=y")/$(warning "KernelSU requires either CONFIG_KPROBES=y or CONFIG_KSU_SUSFS=y")/' kernel/Kbuild
  fi

  cd "$COMMON_DIR/drivers"
  ln -sf "$(realpath --relative-to="$COMMON_DIR/drivers" "$WORK_DIR/KernelSU-Next/kernel")" kernelsu
  grep -q 'obj-$(CONFIG_KSU) += kernelsu/' Makefile || printf '\nobj-$(CONFIG_KSU) += kernelsu/\n' >> Makefile
  grep -q 'source "drivers/kernelsu/Kconfig"' Kconfig || sed -i '/endmenu/i source "drivers/kernelsu/Kconfig"' Kconfig

  echo "[4/11] Applying SUSFS v2.4.0 (gki-android15-6.6 + pershoot coexistence + 6.6 selinux_hide fix)..."
  cd "$COMMON_DIR"
  cp "$SUSFS_DIR/kernel_patches/fs/"* "$COMMON_DIR/fs/"
  cp "$SUSFS_DIR/kernel_patches/include/linux/"* "$COMMON_DIR/include/linux/"
  SUSVER="$(grep '#define SUSFS_VERSION' "$COMMON_DIR/include/linux/susfs.h" | awk -F'"' '{print $2}')"
  echo "  -> SUSFS version: $SUSVER"

  python3 "$GKI_CI_DIR/.github/scripts/susfs_guard_priority_helpers.py" fs/susfs.c
  cp "$SUSFS_DIR/kernel_patches/50_add_susfs_in_gki-${ANDROID_VER}-${KERNEL_VER}.patch" ./
  python3 "$GKI_CI_DIR/.github/scripts/susfs_restore_context.py" "50_add_susfs_in_gki-${ANDROID_VER}-${KERNEL_VER}.patch" "$PWD"
  patch -p1 < "50_add_susfs_in_gki-${ANDROID_VER}-${KERNEL_VER}.patch"
  rm -f "50_add_susfs_in_gki-${ANDROID_VER}-${KERNEL_VER}.patch"
  python3 "$GKI_CI_DIR/.github/scripts/susfs_fdinfo_fanotify_arity.py" "$PWD"

  # 6.6+ selinux_hide.c pointer-bool & static linkage fix (exact WildKernels action)
  while IFS= read -r -d '' f; do
    if grep -q "extern void security_dump_masked_av_fn" "$f"; then
      sed -i 's/if (security_dump_masked_av_fn)/if (\&security_dump_masked_av_fn)/g' "$f"
      sed -i 's/if (security_dump_masked_av_fn != NULL)/if (\&security_dump_masked_av_fn != NULL)/g' "$f"
      sed -i 's/if (context_struct_compute_av_fn)/if (\&context_struct_compute_av_fn)/g' "$f"
      sed -i 's/if (context_struct_compute_av_fn != NULL)/if (\&context_struct_compute_av_fn != NULL)/g' "$f"
    elif grep -q "if (security_dump_masked_av_fn" "$f"; then
      sed -i 's/if (security_dump_masked_av_fn)/if (security_dump_masked_av_fn != NULL)/g' "$f"
      sed -i 's/if (context_struct_compute_av_fn)/if (context_struct_compute_av_fn != NULL)/g' "$f"
    fi
    if grep -q "^static int security_context_to_sid_with_policy" "$f"; then
      sed -i 's/^static int security_context_to_sid_with_policy/int security_context_to_sid_with_policy/g' "$f"
      sed -i 's/^static int security_sid_to_context_with_policy/int security_sid_to_context_with_policy/g' "$f"
      sed -i 's/^static void security_compute_av_user_with_policy/void security_compute_av_user_with_policy/g' "$f"
      sed -i 's/^static void __nocfi security_compute_av_user_with_policy/void __nocfi security_compute_av_user_with_policy/g' "$f"
    fi
  done < <(find "$WORK_DIR/KernelSU-Next" -name selinux_hide.c -not -path '*/.git/*' -print0 2>/dev/null || true)

  echo "  -> Applying hide_adb_jdwp_sockets.patch..."
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/hide_adb_jdwp_sockets.patch"

  echo "[5/11] Integrating Baseband-guard (BBG)..."
  rm -rf "$WORK_DIR/Baseband-guard" "$COMMON_DIR/security/baseband-guard"
  cp -a "$CACHE_DIR/Baseband-guard" "$WORK_DIR/Baseband-guard"
  git -C "$WORK_DIR/Baseband-guard" checkout -q -f --detach "$BBG_COMMIT"
  integrate_bbg "$WORK_DIR/Baseband-guard" "$COMMON_DIR"

  echo "[6/11] Applying BBRv3 + NTSync + Unicode Fix..."
  cd "$COMMON_DIR"
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/bbrv3/0001-net-tcp-backport-BBRv3-to-android15-6.6.patch"
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/ntsync/ntsync_compat_android15-6.6.patch"
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/ntsync/ntsync_base.patch"
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/unicode_bypass_fix_6.1+.patch"

  if [ "$DROIDSPACES" = 1 ]; then
    echo "[7/11] Applying DroidSpaces SYSVIPC KABI patch (preserves task_struct ABI)..."
    patch -p1 --forward < "$DROIDSPACES_PATCH"
  else
    echo "[7/11] DROIDSPACES=0: skipping the DroidSpaces SYSVIPC KABI patch"
  fi

  echo "[8/11] Applying WildKernels performance & responsiveness patches..."
  for p in \
    optimized_mem_operations.patch \
    file_struct_8bytes_align.patch \
    reduce_cache_pressure.patch \
    mem_opt_prefetch.patch \
    optimise_memcmp.patch \
    minimise_wakeup_time.patch \
    int_sqrt.patch \
    reduce_gc_thread_sleep_time.patch \
    add_timeout_wakelocks_globally.patch \
    f2fs_reduce_congestion.patch \
    reduce_freeze_timeout.patch; do
    patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/$p"
  done
  sed -e 's/SYM_FUNC_START_PI(clear_page)/SYM_FUNC_START_PI(__pi_clear_page)/' \
    "$KERNEL_PATCHES_DIR/common/clear_page_16bytes_align.patch" | patch -p1 -F3 --forward

  if grep -q "^void pm_system_wakeup(void)" drivers/base/power/wakeup.c; then
    if sed -n '/^void pm_system_wakeup(void)/,/^}/p' drivers/base/power/wakeup.c | grep -q 'suspend_abort_fs_sync();'; then
      sed -i '/^void pm_system_wakeup(void)/,/^}/{ /suspend_abort_fs_sync();/d }' drivers/base/power/wakeup.c
    fi
  fi
  for p in \
    avoid_extra_s2idle_wake_attempts.patch \
    disable_cache_hot_buddy.patch \
    f2fs_enlarge_min_fsync_blocks.patch \
    increase_ext4_default_commit_age.patch \
    increase_sk_mem_packets.patch \
    reduce_pci_pme_wakeups.patch \
    silence_irq_cpu_logspam.patch \
    silence_system_logspam.patch; do
    patch -p1 -F3 --forward < "$KERNEL_PATCHES_DIR/common/$p"
  done

  echo "[9/11] Embedding REAL RMX3770 stock /proc/config.gz spoof..."
  gzip -dc "$STOCK_DIR/config.gz" > "$COMMON_DIR/arch/arm64/configs/stock_defconfig"
  sed -i 's|$(obj)/config_data: $(KCONFIG_CONFIG) FORCE|$(obj)/config_data: arch/arm64/configs/stock_defconfig FORCE|' "$COMMON_DIR/kernel/Makefile"
  grep -qF 'config_data: arch/arm64/configs/stock_defconfig FORCE' "$COMMON_DIR/kernel/Makefile"

  echo "[10/11] Appending WildKernels KMI-safe Kconfig options to gki_defconfig..."
  cat >> "$COMMON_DIR/arch/arm64/configs/gki_defconfig" <<'EOF'
# --- WildKernels RMX3770 (android15-6.6.118) ---
CONFIG_KSU=y
CONFIG_KSU_SUSFS=y
CONFIG_KSU_SUSFS_SUS_PATH=y
CONFIG_KSU_SUSFS_SUS_MOUNT=y
CONFIG_KSU_SUSFS_SUS_KSTAT=y
CONFIG_KSU_SUSFS_SPOOF_UNAME=y
CONFIG_KSU_SUSFS_ENABLE_LOG=y
CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y
CONFIG_KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG=y
CONFIG_KSU_SUSFS_SUS_MAP=y
CONFIG_KSU_SUSFS_OPEN_REDIRECT=y
CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER=y

CONFIG_BBG=y
CONFIG_NTSYNC=y

CONFIG_OVERLAY_FS=y
CONFIG_TMPFS_XATTR=y
CONFIG_TMPFS_POSIX_ACL=y
CONFIG_KALLSYMS=y
CONFIG_KALLSYMS_ALL=y

# Networking: BBR/BBRv3, qdisc, IP_SET, IPv6 NAT, TTL/HL, WireGuard, CIFS
CONFIG_TCP_CONG_ADVANCED=y
CONFIG_TCP_CONG_BBR=y
CONFIG_TCP_CONG_BBR3=y
CONFIG_TCP_CONG_CUBIC=y
CONFIG_TCP_CONG_BIC=y
CONFIG_TCP_CONG_WESTWOOD=y
CONFIG_TCP_CONG_HTCP=y
CONFIG_DEFAULT_BBR=y
CONFIG_DEFAULT_TCP_CONG="bbr"
CONFIG_NET_SCH_FQ=y
CONFIG_NET_SCH_FQ_CODEL=y
CONFIG_NET_SCH_CAKE=y
CONFIG_NET_ACT_CONNMARK=y
CONFIG_IP_NF_TARGET_TTL=y
CONFIG_IP6_NF_TARGET_HL=y
CONFIG_IP6_NF_MATCH_HL=y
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
CONFIG_NETFILTER_XT_TARGET_LOG=y
CONFIG_NETFILTER_XT_MATCH_RECENT=y
CONFIG_IP_NF_TARGET_REJECT=y
CONFIG_IP6_NF_TARGET_REJECT=y
CONFIG_IP6_NF_NAT=y
CONFIG_IP6_NF_TARGET_MASQUERADE=y
CONFIG_WIREGUARD=y
CONFIG_CIFS=y
CONFIG_NETWORK_FILESYSTEMS=y
CONFIG_NETFS_SUPPORT=y
CONFIG_KEYS=y
CONFIG_CIFS_XATTR=y
CONFIG_CIFS_POSIX=y

# BTF / eBPF (match stock /sys/kernel/btf/vmlinux)
CONFIG_DEBUG_INFO_BTF=y
CONFIG_BPF_EVENTS=y
CONFIG_KPROBE_EVENTS=y
CONFIG_UPROBES=y
CONFIG_UPROBE_EVENTS=y
CONFIG_FUSE_FS=y
CONFIG_BPF_SYSCALL=y

CONFIG_CC_OPTIMIZE_FOR_PERFORMANCE=y
CONFIG_FRAME_WARN=0
EOF
  if [ "$DROIDSPACES" = 1 ]; then
    cat >> "$COMMON_DIR/arch/arm64/configs/gki_defconfig" <<'EOF'

# DroidSpaces-OSS (KMI-safe: NO CONFIG_CFS_BANDWIDTH, NO CONFIG_FANOTIFY!)
CONFIG_PID_NS=y
CONFIG_USER_NS=y
CONFIG_DEVTMPFS=y
CONFIG_BINFMT_MISC=y
CONFIG_BINFMT_SCRIPT=y
CONFIG_BINFMT_ELF=y
CONFIG_MACVLAN=y
CONFIG_SYSVIPC=y
CONFIG_POSIX_MQUEUE=y
CONFIG_IPC_NS=y
EOF
  fi

  echo "[11/11] Verifying zero .rej files & saving build metadata..."
  REJS="$(find "$COMMON_DIR" "$WORK_DIR/KernelSU-Next" -name "*.rej")"
  if [ -n "$REJS" ]; then
    echo "ERROR: Unresolved .rej files found:" >&2
    echo "$REJS" >&2
    exit 1
  fi

  cat > "$WORK_DIR/${DEVICE_TAG}_${OS_TAG}.txt" <<EOF
${KERNEL_FULL_VER}
${OS_TAG}
KSUN
${KSUVER}
${SUSVER}
${KMI_GEN}
EOF

  echo "[+] Patch phase complete with ZERO rejects! (${TKERNEL_VER}-${ANDROID_VER}-${KMI_GEN} | KSUN=${KSUVER} | SUSFS=${SUSVER})"
}

build_kernel() {
  cd "$COMMON_DIR"
  : > "$COMMON_DIR/.scmversion"

  export PATH="$CLANG_DIR/bin:$PATH:$KBT_DIR/linux-x86/bin"
  export LLVM=1 LLVM_IAS=1
  export ARCH=arm64 SUBARCH=arm64
  export CROSS_COMPILE=aarch64-linux-gnu-
  # The kernel Makefile sets PAHOLE itself and ignores the environment, so it goes on
  # every make command line. This is pahole 1.25 from the pinned AOSP build tools,
  # the version the stock kernel was built with (CONFIG_PAHOLE_VERSION=125).
  local pahole="$KBT_DIR/linux-x86/bin/pahole"
  export LD=ld.lld HOSTLD=ld.lld AR=llvm-ar NM=llvm-nm
  export OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip
  export CC=clang CXX=clang++ HOSTCC=clang HOSTCXX=clang++
  export KBUILD_BUILD_USER="kleaf"
  export KBUILD_BUILD_HOST="build-host"
  export KBUILD_BUILD_VERSION=1
  export KBUILD_BUILD_TIMESTAMP="Sun Jun 14 22:10:39 UTC 2026"
  export PYTHONWARNINGS="ignore:invalid escape sequence"

  cat > "$COMMON_DIR/ld-wrapper" <<'WRAP'
#!/bin/bash
exec ld.lld "$@" --thinlto-jobs=$(nproc --all)
WRAP
  chmod +x "$COMMON_DIR/ld-wrapper"

  local map="-fdebug-prefix-map=${WORK_DIR}=."
  local mpmap="-fmacro-prefix-map=${WORK_DIR}=."
  local fpmap="-ffile-prefix-map=${WORK_DIR}=."
  local kcflags=""
  if printf 'int g(int a){return a+1;} int f(int a){return g(a)*2;}\n' \
    | clang --target=aarch64-linux-gnu -O2 -mllvm -regalloc-enable-advisor=release -x c - -c -o /dev/null 2>/dev/null; then
    kcflags="-mllvm -regalloc-enable-advisor=release"
    echo "[*] MLGO register allocation advisor enabled (clang r510928)"
  fi
  export KCFLAGS="${kcflags} $map $mpmap $fpmap -no-canonical-prefixes -fdiagnostics-color=never -Qunused-arguments -Wno-unused-command-line-argument -D__ANDROID_COMMON_KERNEL__ -Wno-error -pipe -O2"
  export KCPPFLAGS="$map $mpmap $fpmap"

  local out="out"
  mkdir -p "$out"

  KERNEL_FULL_VER="$(sed -n '1p' "$WORK_DIR/${DEVICE_TAG}_${OS_TAG}.txt")"
  KSUVER="$(sed -n '4p' "$WORK_DIR/${DEVICE_TAG}_${OS_TAG}.txt")"
  SUSVER="$(sed -n '5p' "$WORK_DIR/${DEVICE_TAG}_${OS_TAG}.txt")"
  KMI_GEN="$(sed -n '6p' "$WORK_DIR/${DEVICE_TAG}_${OS_TAG}.txt")"

  make LD="$COMMON_DIR/ld-wrapper" HOSTLD="$COMMON_DIR/ld-wrapper" PAHOLE="$pahole" O="$out" gki_defconfig

  # Same release string as stock: 6.6.118-android15-8-o-ga031df45165f-4k
  scripts/config --file "$out/.config" --set-str LOCALVERSION "-android15-${KMI_GEN}-${UNAME_SUFFIX}-4k"
  scripts/config --file "$out/.config" -d LOCALVERSION_AUTO || true
  sed -i 's/-dirty//' scripts/setlocalversion || true

  # ThinLTO + O2 + stock kCFI + MODVERSIONS + NO CFS_BANDWIDTH / NO FANOTIFY
  scripts/config --file "$out/.config" -e CC_OPTIMIZE_FOR_PERFORMANCE
  scripts/config --file "$out/.config" -e LTO_CLANG -d LTO_NONE -d LTO_CLANG_FULL -e LTO_CLANG_THIN
  scripts/config --file "$out/.config" -e CFI_CLANG -e MODVERSIONS -e DEBUG_INFO_BTF
  scripts/config --file "$out/.config" -d CFS_BANDWIDTH -d FANOTIFY -d FANOTIFY_ACCESS_PERMISSIONS

  make LD="$COMMON_DIR/ld-wrapper" HOSTLD="$COMMON_DIR/ld-wrapper" PAHOLE="$pahole" O="$out" olddefconfig

  echo "[*] Verifying key config symbols before build:"
  grep -E "^CONFIG_(KSU|KSU_SUSFS|BBG|NTSYNC|TCP_CONG_BBR3|LTO_CLANG_THIN|CFI_CLANG|MODVERSIONS|DEBUG_INFO_BTF|PAHOLE_VERSION|CFS_BANDWIDTH|FANOTIFY|LOCALVERSION)=" "$out/.config" || true

  echo "[*] Compiling Image + Image.gz + vmlinux + Module.symvers on $(nproc --all) threads..."
  local start_ts end_ts
  start_ts="$(date +%s)"
  make LD="$COMMON_DIR/ld-wrapper" HOSTLD="$COMMON_DIR/ld-wrapper" PAHOLE="$pahole" -j"$(nproc --all)" O="$out" \
    KCFLAGS="$KCFLAGS" KCPPFLAGS="$KCPPFLAGS" Image Image.gz 2>&1 | tee "$ROOT_DIR/build.log"
  end_ts="$(date +%s)"
  echo "[*] Build finished in $((end_ts - start_ts))s"

  local img="$COMMON_DIR/$out/arch/arm64/boot/Image"
  local imggz="$COMMON_DIR/$out/arch/arm64/boot/Image.gz"
  local vml="$COMMON_DIR/$out/vmlinux"
  local sym="$COMMON_DIR/$out/vmlinux.symvers"
  [ -f "$COMMON_DIR/$out/Module.symvers" ] && sym="$COMMON_DIR/$out/Module.symvers"
  [ -f "$img" ] && [ -f "$imggz" ] && [ -f "$vml" ] && [ -f "$sym" ] || { echo "ERROR: Build outputs missing!" >&2; exit 1; }

  echo "[*] Running 566-module CRC32 + BTF task_struct + IKCONFIG audit..."
  python3 "$ROOT_DIR/audit_rmx3770.py" \
    --symvers "$sym" \
    --vmlinux "$vml" \
    --image "$img" \
    --stock-btf "$STOCK_DIR/btf_vmlinux" \
    --modules-root "$STOCK_DIR/modules"

  echo "[*] Packaging AnyKernel3 zip (Image.gz) & direct-flash boot.img (header v4)..."
  rm -f "$AK3_DIR/Image" "$AK3_DIR/Image.gz" "$AK3_DIR/Image.lz4"
  cp "$imggz" "$AK3_DIR/Image.gz"
  cp "$WORK_DIR/${DEVICE_TAG}_${OS_TAG}.txt" "$AK3_DIR/"
  cd "$AK3_DIR"
  sed -i 's/do.check_boot_version=.*/do.check_boot_version=1/' anykernel.sh || true

  local base_name="${DEVICE_TAG}_${OS_TAG}_${KERNEL_FULL_VER}_KSUN_${KSUVER}_SuSFS_${SUSVER}"
  local zip_name="AK3_${base_name}.zip"
  local boot_name="boot_${base_name}_avb.img"

  rm -f "$OUT_DIR/$zip_name" "$OUT_DIR/$boot_name"
  zip -r9 "$OUT_DIR/$zip_name" ./* -x "*.git*" -x "README.md" >/dev/null

  mkbootimg \
    --header_version 4 \
    --os_version 15.0.0 \
    --os_patch_level 2026-06 \
    --kernel "$imggz" \
    --output "$OUT_DIR/$boot_name"

  # MediaTek LK on RMX3770 (mt6877) has Chain Partition descriptor for boot in vbmeta;
  # an unlocked boot without a valid AVB footer triggers LK_CRASH (g_boot_info.hdr_loaded ASSERT).
  local avb_key="$ROOT_DIR/keys/rmx3770_avb_rsa2048.pem"
  mkdir -p "$ROOT_DIR/keys"
  [ -f "$avb_key" ] || openssl genrsa -out "$avb_key" 2048 2>/dev/null
  avbtool add_hash_footer \
    --image "$OUT_DIR/$boot_name" \
    --partition_name boot \
    --partition_size 41943040 \
    --algorithm SHA256_RSA2048 \
    --key "$avb_key" \
    --prop com.android.build.boot.os_version:15 \
    --prop com.android.build.boot.fingerprint:alps/vnd_k6877v1_64/k6877v1_64:15/AP3A.240617.008/1781473668636:user/release-keys \
    --prop com.android.build.boot.security_patch:2026-06-01

  echo "============================================"
  echo "✅ BUILD & AUDIT COMPLETE"
  echo "  AK3 ZIP:      $OUT_DIR/$zip_name"
  echo "  AK3 SHA256:   $(sha256sum "$OUT_DIR/$zip_name" | awk '{print $1}')"
  echo "  BOOT IMG:     $OUT_DIR/$boot_name ($(du -h "$OUT_DIR/$boot_name" | cut -f1))"
  echo "  BOOT SHA256:  $(sha256sum "$OUT_DIR/$boot_name" | awk '{print $1}')"
  echo "  Image SHA256: $(sha256sum "$img" | awk '{print $1}')"
  echo "  Uname:        $(strings "$img" | grep -E '^Linux version .*#' | head -n1)"
  echo "============================================"
}

require_tools git curl tar gzip patch python3 zip sha256sum openssl bpftool mkbootimg
check_stock_files
if [ "$COMPILE_ONLY" = false ]; then
  ensure_sources
  apply_patches
fi
if [ "$PATCH_ONLY" = false ]; then
  build_kernel
fi
