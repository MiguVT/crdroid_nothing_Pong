#!/usr/bin/env bash
# Apply the Pong-specific patches to a synced crDroid 17.0 source tree.
# Usage: apply-patches.sh [ROM_DIR]   (default: $ROM_DIR or current directory)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_DIR="$(cd "${SCRIPT_DIR}/../patches" && pwd)"
ROM_DIR="${1:-${ROM_DIR:-$(pwd)}}"

apply_patch() {
  local repo="$1" patch="$2"
  if [ ! -d "${ROM_DIR}/${repo}/.git" ]; then
    echo "ERROR: ${ROM_DIR}/${repo} is not a git repo" >&2
    exit 1
  fi
  if git -C "${ROM_DIR}/${repo}" apply --reverse --check "${patch}" >/dev/null 2>&1; then
    echo "already applied: ${patch##*/} (${repo})"
  else
    git -C "${ROM_DIR}/${repo}" am "${patch}"
    echo "applied: ${patch##*/} (${repo})"
  fi
}

apply_patch "hardware/lineage/compat" "${PATCH_DIR}/0001-libwfdservice_shim-link-libaudiobase.patch"
apply_patch "build/make" "${PATCH_DIR}/0001-releasetools-support-ZipFile-in-PartitionMapFromTargetFiles.patch"
