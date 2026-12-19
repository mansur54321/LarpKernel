#!/usr/bin/env bash
#
# Shared helpers for the LarpKernel device builders. Sourced by <device>/build.sh.
#
# Every third-party input is taken in one of two ways:
#   - a git commit named by its full SHA (git checks each object against the hash);
#   - a single file or release asset whose SHA-256 is written in the build script.
# Nothing is fetched from a moving branch and no remote script is executed.

die() {
  echo "ERROR: $*" >&2
  exit 1
}

# require_tools <tool>...
# Stops before any download when a host tool is missing.
require_tools() {
  local tool missing=()
  for tool in "$@"; do
    command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
  done
  [ "${#missing[@]}" -eq 0 ] || die "missing host tools: ${missing[*]}"
}

# fetch_verified <url> <dest> <sha256>
# Downloads <dest> once and refuses it when the SHA-256 differs.
fetch_verified() {
  local url="$1" dest="$2" want="$3" got
  if [ ! -f "$dest" ]; then
    mkdir -p "$(dirname "$dest")"
    echo "[*] Downloading $(basename "$dest")..."
    curl -fL --retry 3 -o "$dest.part" "$url"
    mv "$dest.part" "$dest"
  fi
  got="$(sha256sum "$dest" | awk '{print $1}')"
  [ "$got" = "$want" ] || die "SHA-256 mismatch for $dest: expected $want, got $got (delete the file to download it again)"
}

_require_full_sha() {
  [[ "$1" =~ ^[0-9a-f]{40}$ ]] || die "a pin must be a full 40-character commit SHA, got '$1'"
}

_git_origin() {
  local url="$1" dir="$2"
  [ -d "$dir/.git" ] && return 0
  git init -q "$dir"
  git -C "$dir" remote add origin "$url"
}

_git_has_commit() {
  git -C "$1" cat-file -e "$2^{commit}" 2>/dev/null
}

# git_fetch_pin <url> <dir> <sha> [git-fetch options]
# Makes commit <sha> available in <dir> without checking it out.
# Pass --depth=1 when the history is not needed.
git_fetch_pin() {
  local url="$1" dir="$2" sha="$3"
  shift 3
  _require_full_sha "$sha"
  _git_origin "$url" "$dir"
  if ! _git_has_commit "$dir" "$sha"; then
    echo "[*] Fetching $url @ ${sha:0:12}..."
    git -C "$dir" fetch -q "$@" origin "$sha"
  fi
}

# git_pin <url> <dir> <sha> [git-fetch options]
# Leaves <dir> as a clean detached checkout of exactly <sha>.
git_pin() {
  git_fetch_pin "$@"
  git -C "$2" checkout -q -f --detach "$3"
  git -C "$2" clean -fdqx
}

# git_pin_sparse <url> <dir> <sha> <path>...
# Checks out only <path>s of <sha>. The fetch is blobless, so a prebuilts
# repository of several gigabytes costs only the directories that are used.
git_pin_sparse() {
  local url="$1" dir="$2" sha="$3"
  shift 3
  _require_full_sha "$sha"
  _git_origin "$url" "$dir"
  git -C "$dir" sparse-checkout set "$@"
  if ! _git_has_commit "$dir" "$sha"; then
    echo "[*] Fetching $url @ ${sha:0:12} ($*)..."
    git -C "$dir" fetch -q --depth=1 --filter=blob:none origin "$sha"
  fi
  git -C "$dir" checkout -q -f --detach "$sha"
}

# git_clone_pin <url> <dir> <sha>
# Full clone with branches and tags, plus the pinned commit when no branch
# contains it any more. KernelSU and Baseband-guard read their version from
# the git history at build time, so they cannot be shallow.
git_clone_pin() {
  local url="$1" dir="$2" sha="$3"
  _require_full_sha "$sha"
  if [ ! -d "$dir/.git" ]; then
    echo "[*] Cloning $url..."
    git clone -q "$url" "$dir"
  fi
  _git_has_commit "$dir" "$sha" || git -C "$dir" fetch -q origin "$sha"
}

# git_export <dir> <sha> <dest>
# Unpacks the tree of <sha> into <dest> without the .git directory.
git_export() {
  mkdir -p "$3"
  git -C "$1" archive "$2" | tar -x -C "$3" --no-same-owner
}

# integrate_bbg <bbg_dir> <kernel_common_dir>
# The same wiring Baseband-guard's setup.sh does on a GKI kernel (symlink,
# Makefile entry, Kconfig source, LSM list), done here so that the build does
# not pipe a remote script into a shell.
integrate_bbg() {
  local bbg="$1" sec="$2/security"
  ln -sfn "$(realpath --relative-to="$sec" "$bbg")" "$sec/baseband-guard"
  grep -q 'baseband-guard/' "$sec/Makefile" || printf '\nobj-$(CONFIG_BBG) += baseband-guard/\n' >> "$sec/Makefile"
  grep -q 'security/baseband-guard/Kconfig' "$sec/Kconfig" || sed -i '/^endmenu$/i source "security/baseband-guard/Kconfig"' "$sec/Kconfig"
  sed -i '/^config LSM$/,/^help$/{ /^[[:space:]]*default/ { /baseband_guard/! s/selinux/selinux,baseband_guard/ } }' "$sec/Kconfig"
}
