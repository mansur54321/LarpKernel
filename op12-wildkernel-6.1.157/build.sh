#!/usr/bin/env bash
set -euo pipefail

# WildKernels-compatible local builder for OnePlus 12 (SM8650 / pineapple)
# Target: ColorOS 17 / A17 android14-6.1.157 (CPH2581_17.0.0.100(EX01))
# Source base: OnePlusOSS/android_kernel_common_oneplus_sm8650 (oneplus/sm8650_b_16.0.0_oneplus_13r @ 7a7ae28e84)
# Stack: KernelSU-Next (dev @ 8d5f83e6, v33764, uapi 7) + SUSFS v2.4.0 (fda3dab6) + WildKernels main patches
# Note: Droidspaces (CONFIG_DEVTMPFS/CONFIG_POSIX_MQUEUE) disabled for Play Integrity compatibility;
#       native stock LOCALVERSION (-android14-11-o-g3d5d51510424) baked in.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="$ROOT_DIR/work"
CACHE_DIR="$ROOT_DIR/cache"
OUT_DIR="$ROOT_DIR/dist"
KERNEL_PLATFORM_DIR="$WORK_DIR/kernel_platform"
COMMON_DIR="$KERNEL_PLATFORM_DIR/common"
AK3_DIR="$WORK_DIR/AnyKernel3"
KERNEL_PATCHES_DIR="$ROOT_DIR/kernel_patches"
SUSFS_DIR="$ROOT_DIR/susfs4ksu"
COMPAT_PY="$ROOT_DIR/scripts/apply_kernel_compat.py"

OP_MODEL="OP12"
OP_SOC="pineapple"
OP_OS_VERSION="A17"
OP_UNAME="11-o-g3d5d51510424"
OP_LTO="thin"
OPTIMIZE_LEVEL="O2"
MLGO="true"

KSUN_COMMIT="${KSUN_COMMIT:-8d5f83e6ec4edc1315d84340afe5c34d801cf0f6}"
SUSFS_COMMIT="${SUSFS_COMMIT:-fda3dab6d5a65fbd7e883760d49c311bdf8313d9}"
COMMON_COMMIT="${COMMON_COMMIT:-7a7ae28e84}"
MODULES_COMMIT="${MODULES_COMMIT:-dda73f7205501c09f7d0f48fd5f6d7f4b2220ca7}"

BLACKLIST_MODULES="kernelsu,oplus_security_guard,oplus_qr_scan,oplus_score,oplus_vip_task,oplus_dns_cache,oplus_network_linkpower_module,oplus_data_module,oplus_secure_harden,oplus_security_keventupload,oplus_secure_guard_new,oplus_secure_guard,coresight_tpda,coresight_tgu,coresight_trace_noc,coresight_cti,coresight_qmi,coresight_dummy,coresight_remote_etm,coresight_tpdm,coresight_uetm,coresight_stm,coresight_tmc_sec,f_fs_ipc_log,qcom_iommu_debug,qti_battery_debug,rdbg,stm_heartbeat,stm_p_ost,stm_core,stm_ftrace,stm_console,spmi_pmic_arb_debug,oplus_network_tuning,oplus_networks_tuning"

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

mkdir -p "$CACHE_DIR" "$OUT_DIR"

ensure_sources() {
  local tc_base="https://github.com/WildKernels/OnePlus_KernelSU_SUSFS/releases/download/toolchain-cache"
  [ -f "$CACHE_DIR/AnyKernel3.tar.gz" ] || curl -fL --retry 3 -o "$CACHE_DIR/AnyKernel3.tar.gz" "$tc_base/AnyKernel3-0b46673ae91aee8d60bd6ee257b4d56d3f6a0114.tar.gz"
  [ -f "$CACHE_DIR/build-tools.tar.gz" ] || curl -fL --retry 3 -o "$CACHE_DIR/build-tools.tar.gz" "$tc_base/build-tools-d153b7ab4a4956198957e258d4f370e875c53059.tar.gz"
  [ -f "$CACHE_DIR/clang.tar.gz" ] || curl -fL --retry 3 -o "$CACHE_DIR/clang.tar.gz" "$tc_base/clang-28b975ada54f8610ed531a6b57253aed10e7c87d.tar.gz"
  [ -f "$CACHE_DIR/common-6.1.157.tar.gz" ] || curl -fL --retry 3 -o "$CACHE_DIR/common-6.1.157.tar.gz" "https://github.com/OnePlusOSS/android_kernel_common_oneplus_sm8650/archive/${COMMON_COMMIT}.tar.gz"
  [ -f "$CACHE_DIR/modules-6.1.157.tar.gz" ] || curl -fL --retry 3 -o "$CACHE_DIR/modules-6.1.157.tar.gz" "https://github.com/OnePlusOSS/android_kernel_modules_and_devicetree_oneplus_sm8650/archive/${MODULES_COMMIT}.tar.gz"
  [ -d "$KERNEL_PATCHES_DIR/.git" ] || git clone --depth=1 --branch main https://github.com/WildKernels/kernel_patches.git "$KERNEL_PATCHES_DIR"
  if [ ! -d "$SUSFS_DIR/.git" ]; then
    git clone --depth=30 --branch gki-android14-6.1 https://gitlab.com/simonpunk/susfs4ksu.git "$SUSFS_DIR"
  fi
  git -C "$SUSFS_DIR" checkout -q "$SUSFS_COMMIT"

  if [ "$FRESH_TREE" = true ] || [ ! -f "$COMMON_DIR/Makefile" ]; then
    echo "[*] Extracting clean kernel common + modules/devicetree + AnyKernel3..."
    rm -rf "$COMMON_DIR" "$AK3_DIR" "$WORK_DIR/vendor" "$KERNEL_PLATFORM_DIR/KernelSU-Next" "$KERNEL_PLATFORM_DIR/Baseband-guard"
    mkdir -p "$COMMON_DIR" "$AK3_DIR"
    tar -xzf "$CACHE_DIR/common-6.1.157.tar.gz" -C "$COMMON_DIR" --strip-components=1 --no-same-owner
    tar -xzf "$CACHE_DIR/modules-6.1.157.tar.gz" -C "$WORK_DIR" --strip-components=1 --no-same-owner
    tar -xzf "$CACHE_DIR/AnyKernel3.tar.gz" -C "$AK3_DIR" --strip-components=1 --no-same-owner
  elif [ ! -d "$WORK_DIR/vendor/oplus" ]; then
    tar -xzf "$CACHE_DIR/modules-6.1.157.tar.gz" -C "$WORK_DIR" --strip-components=1 --no-same-owner
  fi

  if [ ! -x "$KERNEL_PLATFORM_DIR/prebuilts/clang/host/linux-x86/clang-r487747c/bin/clang" ]; then
    mkdir -p "$KERNEL_PLATFORM_DIR/prebuilts/clang/host/linux-x86"
    tar -xzf "$CACHE_DIR/clang.tar.gz" -C "$KERNEL_PLATFORM_DIR/prebuilts/clang/host/linux-x86" --strip-components=1 --no-same-owner
  fi

  if [ ! -x "$KERNEL_PLATFORM_DIR/prebuilts/kernel-build-tools/linux-x86/bin/pahole" ]; then
    mkdir -p "$KERNEL_PLATFORM_DIR/prebuilts/kernel-build-tools"
    tar -xzf "$CACHE_DIR/build-tools.tar.gz" -C "$KERNEL_PLATFORM_DIR/prebuilts/kernel-build-tools" --strip-components=1 --no-same-owner
  fi
}

apply_patches() {
  echo "[1/12] Cleaning ABI protected exports..."
  cd "$KERNEL_PLATFORM_DIR"
  rm -f common/android/abi_gki_protected_exports_* || true
  sed -i 's/protected_modules = \[.*\]/protected_modules = []/' common/modules.bzl || true

  echo "[2/12] Parsing kernel version..."
  cd "$COMMON_DIR"
  BRANCH_LINE="$(grep '^[[:space:]]*BRANCH=' build.config.constants)"
  BRANCH_VALUE="${BRANCH_LINE#*=}"
  ANDROID_VER="${BRANCH_VALUE%-*}"
  VERSION="$(grep '^VERSION *=' Makefile | awk '{print $3}')"
  PATCHLEVEL="$(grep '^PATCHLEVEL *=' Makefile | awk '{print $3}')"
  SUBLEVEL="$(grep '^SUBLEVEL *=' Makefile | awk '{print $3}')"
  KERNEL_VER="$VERSION.$PATCHLEVEL"
  TKERNEL_VER="$VERSION.$PATCHLEVEL.$SUBLEVEL"
  KERNEL_FULL_VER="${ANDROID_VER}-${TKERNEL_VER}"
  SUSFS_KERNEL_BRANCH="gki-${ANDROID_VER}-${KERNEL_VER}"
  echo "  -> Detected: $KERNEL_FULL_VER (SUSFS branch: $SUSFS_KERNEL_BRANCH)"

  echo "[3/12] Integrating KernelSU-Next @ $KSUN_COMMIT..."
  cd "$KERNEL_PLATFORM_DIR"
  if [ ! -d "$KERNEL_PLATFORM_DIR/KernelSU-Next/.git" ]; then
    git clone https://github.com/KernelSU-Next/KernelSU-Next.git "$KERNEL_PLATFORM_DIR/KernelSU-Next"
  fi
  git -C "$KERNEL_PLATFORM_DIR/KernelSU-Next" checkout -f "$KSUN_COMMIT"
  git -C "$KERNEL_PLATFORM_DIR/KernelSU-Next" clean -fd
  git -C "$KERNEL_PLATFORM_DIR/KernelSU-Next" submodule update --init --recursive

  # Setup symlink + Kconfig/Makefile (equivalent to KernelSU-Next setup.sh)
  cd "$COMMON_DIR/drivers"
  ln -sf "$(realpath --relative-to="$COMMON_DIR/drivers" "$KERNEL_PLATFORM_DIR/KernelSU-Next/kernel")" kernelsu
  grep -q "kernelsu" Makefile || echo 'obj-$(CONFIG_KSU) += kernelsu/' >> Makefile
  if ! grep -q 'drivers/kernelsu/Kconfig' Kconfig; then
    sed -i '/endmenu/i source "drivers/kernelsu/Kconfig"' Kconfig
  fi

  cd "$KERNEL_PLATFORM_DIR/KernelSU-Next/kernel"
  COMMITS_COUNT="$(git rev-list --count HEAD)"
  if [ "$COMMITS_COUNT" -lt 2684 ]; then
    BASE_VERSION=10200
  else
    BASE_VERSION=30000
  fi
  KSUVER=$((COMMITS_COUNT + BASE_VERSION))
  sed -i "s/DKSU_VERSION=11998/DKSU_VERSION=${KSUVER}/" Makefile
  if [ -f ksu.c ]; then
    sed -i 's/#if defined(CONFIG_STACKPROTECTOR) && (defined(CONFIG_ARM64) && !defined(CONFIG_STACKPROTECTOR_PER_TASK))/#if 0/' ksu.c
  fi
  cat >> "$COMMON_DIR/arch/arm64/configs/gki_defconfig" <<EOF
CONFIG_KSU=y
CONFIG_KSU_KPROBES_HOOK=n
EOF
  echo "  -> KernelSU-Next version: $KSUVER"

  echo "[4/12] Applying SUSFS v2.4.0 patches..."
  cp "$SUSFS_DIR/kernel_patches/fs/"* "$COMMON_DIR/fs/"
  cp "$SUSFS_DIR/kernel_patches/include/linux/"* "$COMMON_DIR/include/linux/"
  SUSVER="$(grep '#define SUSFS_VERSION' "$COMMON_DIR/include/linux/susfs.h" | awk -F'"' '{print $2}')"
  echo "  -> SUSFS version: $SUSVER"

  cd "$KERNEL_PLATFORM_DIR/KernelSU-Next"
  patch -p1 --forward < "$SUSFS_DIR/kernel_patches/KernelSU/10_enable_susfs_for_ksu.patch" || true
  while IFS= read -r rej; do
    [ -z "$rej" ] && continue
    fname="$(basename "$rej" .rej)"
    fixp="$KERNEL_PATCHES_DIR/next/susfs_fix_patches/$SUSVER/fix_${fname}.patch"
    echo "  -> Resolving reject in $fname using $(basename "$fixp")"
    patch -p1 --forward < "$fixp"
    rm -f "$rej"
  done < <(find ./kernel -maxdepth 4 -name "*.rej" | sort)
  find ./kernel -maxdepth 4 -name "*.orig" -delete
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/next/susfs_fix_patches/$SUSVER/overwrite_hook_mode.patch"
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/next/susfs_fix_patches/$SUSVER/ksu_toolkit.patch"

  cd "$COMMON_DIR"
  COMPAT_STATE="$WORK_DIR/susfs-compat-state-${ANDROID_VER}-${KERNEL_VER}.json"
  rm -f "$COMPAT_STATE"
  python3 "$COMPAT_PY" --stage 1 --root "$COMMON_DIR" --kmi "${ANDROID_VER}-${KERNEL_VER}" --sublevel "$SUBLEVEL" --soc "$OP_SOC" --state "$COMPAT_STATE"

  find . -name "*.rej" -o -name "*.orig" -delete
  MAIN_PATCH="$SUSFS_DIR/kernel_patches/50_add_susfs_in_${SUSFS_KERNEL_BRANCH}.patch"
  patch --forward --batch --no-backup-if-mismatch -p1 < "$MAIN_PATCH"

  python3 "$COMPAT_PY" --stage 2 --root "$COMMON_DIR" --kmi "${ANDROID_VER}-${KERNEL_VER}" --sublevel "$SUBLEVEL" --soc "$OP_SOC" --state "$COMPAT_STATE"

  echo "  -> Applying hide_adb_jdwp_sockets.patch..."
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/hide_adb_jdwp_sockets.patch"

  cat >> "$COMMON_DIR/arch/arm64/configs/gki_defconfig" <<EOF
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

  echo "[5/12] Adding Baseband-guard (BBG)..."
  cd "$KERNEL_PLATFORM_DIR"
  curl -fsSL https://github.com/vc-teahouse/Baseband-guard/raw/main/setup.sh | bash -s main
  echo "CONFIG_BBG=y" >> "$COMMON_DIR/arch/arm64/configs/gki_defconfig"
  sed -i '/^config LSM$/,/^help$/{ /^[[:space:]]*default/ { /baseband_guard/! s/selinux/selinux,baseband_guard/ } }' "$COMMON_DIR/security/Kconfig"

  echo "[6/12] Applying module_overlay + SDP 900mA..."
  cd "$COMMON_DIR"
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/oneplus/module_overlay/0001-module-Add-module-intercept-and-overlay-mechanism-${ANDROID_VER}-${KERNEL_VER}.patch"
  [ -d "$COMMON_DIR/kernel/module/module_overlay" ] && chmod +x "$COMMON_DIR/kernel/module/module_overlay/convert_overlay.sh" || true
  [ -d "$COMMON_DIR/kernel/module_overlay" ] && chmod +x "$COMMON_DIR/kernel/module_overlay/convert_overlay.sh" || true
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/oneplus/0001-misc-oplus-sdp-900ma.patch"

  echo "[7/12] Applying Optimisation patches..."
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
  for p in \
    add_limitation_scaling_min_freq.patch \
    re_write_limitation_scaling_min_freq.patch \
    adjust_cpu_scan_order.patch \
    avoid_extra_s2idle_wake_attempts.patch \
    disable_cache_hot_buddy.patch \
    f2fs_enlarge_min_fsync_blocks.patch \
    increase_ext4_default_commit_age.patch \
    increase_sk_mem_packets.patch \
    reduce_pci_pme_wakeups.patch \
    silence_irq_cpu_logspam.patch \
    silence_system_logspam.patch \
    use_unlikely_wrap_cpufreq.patch; do
    patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/$p"
  done

  echo "[8/12] Applying NTSync + Unicode Fix..."
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/ntsync/ntsync_compat_${ANDROID_VER}-${KERNEL_VER}.patch"
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/ntsync/ntsync_base.patch"
  echo "CONFIG_NTSYNC=y" >> "$COMMON_DIR/arch/arm64/configs/gki_defconfig"
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/unicode_bypass_fix_6.1+.patch"

  echo "[9/12] Adding TMPFS, BBR/BBRv3, qdisc, TTL, IP_SET/IPv6 NAT..."
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/bbrv3/0001-net-tcp-backport-BBRv3-to-${ANDROID_VER}-${KERNEL_VER}.patch"
  cat >> "$COMMON_DIR/arch/arm64/configs/gki_defconfig" <<EOF
CONFIG_TMPFS_XATTR=y
CONFIG_TMPFS_POSIX_ACL=y
CONFIG_TCP_CONG_ADVANCED=y
CONFIG_TCP_CONG_BBR=y
CONFIG_TCP_CONG_BBR3=y
CONFIG_NET_SCH_FQ=y
CONFIG_NET_SCH_FQ_CODEL=y
CONFIG_NET_SCH_CAKE=y
CONFIG_NET_SCH_PIE=y
CONFIG_NET_SCH_FQ_PIE=y
CONFIG_IP_NF_TARGET_TTL=y
CONFIG_IP6_NF_TARGET_HL=y
CONFIG_IP6_NF_MATCH_HL=y
CONFIG_BPF_STREAM_PARSER=y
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
EOF

  echo "[10/12] Configuring netfilter/compiler options (Droidspaces DEVTMPFS/POSIX_MQUEUE kept off for Play Integrity)..."
  cat >> "$COMMON_DIR/arch/arm64/configs/gki_defconfig" <<EOF
CONFIG_IP_NF_TARGET_REJECT=y
CONFIG_IP6_NF_TARGET_REJECT=y
CONFIG_NETFILTER_XT_TARGET_LOG=y
CONFIG_NETFILTER_XT_MATCH_RECENT=y
CONFIG_CC_OPTIMIZE_FOR_PERFORMANCE=y
CONFIG_CC_OPTIMIZE_FOR_PERFORMANCE_O3=n
CONFIG_OPTIMIZE_INLINING=y
CONFIG_FRAME_WARN=0
CONFIG_TRACEPOINTS=y
EOF

  echo "[11/12] Applying fake_config.patch + debloat blacklist + host glibc 2.44/OpenSSL 4 fixes..."
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/fake_config.patch"
  echo "CONFIG_DEBLOAT_VENDOR_MODULES=\"${BLACKLIST_MODULES}\"" >> "$COMMON_DIR/arch/arm64/configs/gki_defconfig"
  patch -p1 --forward < "$KERNEL_PATCHES_DIR/common/vendor_modules/0001-Support-conditional-vendor-modules-blacklisting-6.1-and-above.patch"
  patch -p1 --forward < "$ROOT_DIR/scripts/host-libbpf-const.patch"
  patch -p1 --forward < "$ROOT_DIR/scripts/host-openssl4-no-engine.patch"

  # Write metadata txt for AnyKernel3
  cat > "$WORK_DIR/${OP_MODEL}_${OP_OS_VERSION}.txt" <<EOF
${KERNEL_FULL_VER}
${OP_OS_VERSION}
KSUN
${KSUVER}
${SUSVER}
EOF

  # Verify zero .rej files anywhere!
  REJS="$(find "$COMMON_DIR" "$KERNEL_PLATFORM_DIR/KernelSU-Next" -name "*.rej")"
  if [ -n "$REJS" ]; then
    echo "ERROR: Unresolved .rej files found:" >&2
    echo "$REJS" >&2
    exit 1
  fi

  echo "[12/12] All patches applied cleanly with ZERO rejects!"
  echo "  -> Kernel: $KERNEL_FULL_VER | KSUN: $KSUVER | SUSFS: $SUSVER"
}

build_kernel() {
  cd "$COMMON_DIR"
  : > "$COMMON_DIR/.scmversion"

  local clang_bin="$KERNEL_PLATFORM_DIR/prebuilts/clang/host/linux-x86/clang-r487747c/bin"
  local kbt_bin="$KERNEL_PLATFORM_DIR/prebuilts/kernel-build-tools/linux-x86/bin"
  export PATH="$clang_bin:$kbt_bin:$PATH"

  export LLVM=1 LLVM_IAS=1
  export ARCH=arm64 SUBARCH=arm64
  export CROSS_COMPILE=aarch64-linux-gnu-
  export PAHOLE="$kbt_bin/pahole"
  export LD=ld.lld HOSTLD=ld.lld AR=llvm-ar NM=llvm-nm
  export OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip
  export CC=clang CXX=clang++ HOSTCC=clang HOSTCXX=clang++
  export KBUILD_BUILD_USER="build-user"
  export KBUILD_BUILD_HOST="build-host"
  export KBUILD_BUILD_VERSION=1
  export KBUILD_BUILD_TIMESTAMP="$(date -u)"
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
  if [ "$MLGO" = "true" ]; then
    if printf 'int g(int a){return a+1;} int f(int a){return g(a)*2;}\n' \
      | clang --target=aarch64-linux-gnu -O2 -mllvm -regalloc-enable-advisor=release -x c - -c -o /dev/null 2>/dev/null; then
      kcflags="-mllvm -regalloc-enable-advisor=release"
      echo "[*] MLGO register allocation advisor enabled"
    else
      echo "[*] MLGO advisor not supported by clang-r487747c, skipping (normal)"
    fi
  fi
  export KCFLAGS="${kcflags} $map $mpmap $fpmap -no-canonical-prefixes -fdiagnostics-color=never -Qunused-arguments -Wno-unused-command-line-argument -D__ANDROID_COMMON_KERNEL__ -Wno-error -pipe -O2"
  export KCPPFLAGS="$map $mpmap $fpmap -DCONFIG_OPTIMIZE_INLINING"
  local fake_disable="CONFIG_TCP_CONG_ADVANCED CONFIG_IP6_NF_NAT"

  local out="out"
  mkdir -p "$out"

  # Re-read metadata if running with --compile-only
  if [ -z "${ANDROID_VER:-}" ]; then
    local branch_line
    branch_line="$(grep '^[[:space:]]*BRANCH=' build.config.constants)"
    ANDROID_VER="${branch_line#*=}"
    ANDROID_VER="${ANDROID_VER%-*}"
    local v p s
    v="$(grep '^VERSION *=' Makefile | awk '{print $3}')"
    p="$(grep '^PATCHLEVEL *=' Makefile | awk '{print $3}')"
    s="$(grep '^SUBLEVEL *=' Makefile | awk '{print $3}')"
    KERNEL_FULL_VER="${ANDROID_VER}-${v}.${p}.${s}"
    KSUVER="$(sed -n '4p' "$WORK_DIR/${OP_MODEL}_${OP_OS_VERSION}.txt")"
    SUSVER="$(sed -n '5p' "$WORK_DIR/${OP_MODEL}_${OP_OS_VERSION}.txt")"
  fi

  make LD="$COMMON_DIR/ld-wrapper" HOSTLD="$COMMON_DIR/ld-wrapper" O="$out" gki_defconfig

  scripts/config --file "$out/.config" --set-str LOCALVERSION "-${ANDROID_VER}-${OP_UNAME}"
  scripts/config --file "$out/.config" -d LOCALVERSION_AUTO || true
  sed -i 's/scm_version="$(scm_version --short)"/scm_version=""/' scripts/setlocalversion

  scripts/config --file "$out/.config" -e CC_OPTIMIZE_FOR_PERFORMANCE -d CC_OPTIMIZE_FOR_PERFORMANCE_O3
  scripts/config --file "$out/.config" -e LTO_CLANG -d LTO_CLANG_NONE -d LTO_CLANG_THIN -d LTO_CLANG_FULL
  scripts/config --file "$out/.config" -e LTO_CLANG_THIN
  # Match stock CPH2581_16.0.10.601: keep task_struct+0xe20 (KABI slot 3) zeroed/NULL
  # so oplus_bsp_sched_assist.ko's cbz guards at [task, #0xe20] never dereference sched_prop.
  scripts/config --file "$out/.config" -d SLIM_SCHED -d SCHED_CLASS_EXT

  make LD="$COMMON_DIR/ld-wrapper" HOSTLD="$COMMON_DIR/ld-wrapper" O="$out" olddefconfig

  echo "[*] Starting kernel compilation on $(nproc --all) threads..."
  local start_ts
  start_ts="$(date +%s)"
  make LD="$COMMON_DIR/ld-wrapper" HOSTLD="$COMMON_DIR/ld-wrapper" -j"$(nproc --all)" O="$out" \
    KCFLAGS="$KCFLAGS" KCPPFLAGS="$KCPPFLAGS" CONFIG_FAKE_DISABLE="$fake_disable" Image 2>&1 | tee "$ROOT_DIR/build.log"
  local end_ts
  end_ts="$(date +%s)"
  echo "[*] Build finished in $((end_ts - start_ts))s"

  local img="$COMMON_DIR/$out/arch/arm64/boot/Image"
  [ -f "$img" ] || { echo "ERROR: Image missing!" >&2; exit 1; }

  echo "[*] Packaging AnyKernel3 zip..."
  cp "$img" "$AK3_DIR/Image"
  cp "$WORK_DIR/${OP_MODEL}_${OP_OS_VERSION}.txt" "$AK3_DIR/"
  cd "$AK3_DIR"
  sed -i 's/do.check_boot_version=.*/do.check_boot_version=1/' anykernel.sh

  local zip_name="AK3_${OP_MODEL}_${OP_OS_VERSION}_${KERNEL_FULL_VER}_KSUN_${KSUVER}_SuSFS_${SUSVER}.zip"
  rm -f "$OUT_DIR/$zip_name"
  zip -r9 "$OUT_DIR/$zip_name" ./* -x "*.git*" -x "README.md" >/dev/null

  echo "============================================"
  echo "✅ BUILD COMPLETE"
  echo "  ZIP:    $OUT_DIR/$zip_name"
  echo "  ZIP SHA256:   $(sha256sum "$OUT_DIR/$zip_name" | awk '{print $1}')"
  echo "  Image SHA256: $(sha256sum "$img" | awk '{print $1}')"
  echo "  Uname:  $(strings "$img" | grep -E '^Linux version .*#' | head -n1)"
  echo "============================================"
}

if [ "$COMPILE_ONLY" = false ]; then
  ensure_sources
  apply_patches
fi
if [ "$PATCH_ONLY" = false ]; then
  build_kernel
fi
