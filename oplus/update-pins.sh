#!/usr/bin/env bash
set -euo pipefail

# Moves the kernel source pins in devices/*.conf to the current head of each
# device's OnePlusOSS branch. Run it, look at `git diff`, build, commit.
#
#   ./update-pins.sh [DEVICE...]    default: every device
#
# A device file with FROZEN=1 is left alone.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "$ROOT_DIR/../lib/common.sh"
require_tools git sed awk

if [ $# -gt 0 ]; then
  confs=()
  for device in "$@"; do
    [ -f "$ROOT_DIR/devices/$device.conf" ] || die "unknown device: $device"
    confs+=("$ROOT_DIR/devices/$device.conf")
  done
else
  confs=("$ROOT_DIR"/devices/*.conf)
fi

declare -A heads
# head_of <repo> <branch>: the commit the branch points at, fetched once per repository.
head_of() {
  local repo="$1" branch="$2"
  if [ -z "${heads[$repo]+set}" ]; then
    heads[$repo]="$(git ls-remote --heads "https://github.com/OnePlusOSS/$repo")"
  fi
  awk -v ref="refs/heads/$branch" '$2 == ref {print $1}' <<<"${heads[$repo]}"
}

moved=0
for conf in "${confs[@]}"; do
  device="$(basename "$conf" .conf)"
  # shellcheck source=/dev/null
  read -r frozen branch common_repo modules_repo common_old modules_old < <(
    FROZEN=0 BRANCH=- MODULES_REPO=- MODULES_COMMIT=-
    source "$conf"
    echo "$FROZEN $BRANCH $COMMON_REPO $MODULES_REPO $COMMON_COMMIT $MODULES_COMMIT"
  )
  if [ "$frozen" = 1 ]; then
    echo "$device: frozen, skipped"
    continue
  fi
  common_new="$(head_of "$common_repo" "$branch")"
  modules_new="$(head_of "$modules_repo" "$branch")"
  [ -n "$common_new" ] || die "$device: $common_repo has no branch $branch"
  [ -n "$modules_new" ] || die "$device: $modules_repo has no branch $branch"
  if [ "$common_new" != "$common_old" ] || [ "$modules_new" != "$modules_old" ]; then
    sed -i -e "s/^COMMON_COMMIT=.*/COMMON_COMMIT=\"$common_new\"/" \
      -e "s/^MODULES_COMMIT=.*/MODULES_COMMIT=\"$modules_new\"/" "$conf"
    # UNAME_SUFFIX names the commit of one firmware build. It does not describe the new pin.
    [ "$common_new" = "$common_old" ] || sed -i -e '/^# The release string of /d' -e '/^UNAME_SUFFIX=/d' "$conf"
    echo "$device: common ${common_old:0:12} -> ${common_new:0:12}, modules ${modules_old:0:12} -> ${modules_new:0:12}"
    moved=$((moved + 1))
  fi
done
echo "$moved of ${#confs[@]} device files changed"
