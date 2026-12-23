#!/usr/bin/env bash
# Build crDroid 13.2 for Nothing Phone (2) / Pong (unsigned OTA; sign with sign-release.sh).
# Usage: ROM_DIR=/path/to/crdroid scripts/build.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROM_DIR="${ROM_DIR:-$(pwd)}"

if [ ! -f "${ROM_DIR}/build/envsetup.sh" ]; then
  echo "ERROR: set ROM_DIR to a synced crDroid 17.0 tree" >&2
  exit 1
fi

# Optional NixOS FHS wrapper (built from scripts/android-shell.nix into .tools/fhs):
if [ -z "${IN_FHS:-}" ] && [ -x "${ROM_DIR}/.tools/fhs/bin/android-fhs" ]; then
  export IN_FHS=1 ROM_DIR
  exec "${ROM_DIR}/.tools/fhs/bin/android-fhs" -c \
    "cd '${ROM_DIR}' && source build/envsetup.sh >/dev/null 2>&1 && lunch lineage_Pong cp2a userdebug >/dev/null 2>&1 && m -j16 bacon"
fi

cd "${ROM_DIR}"
source build/envsetup.sh >/dev/null 2>&1
lunch lineage_Pong cp2a userdebug >/dev/null 2>&1
m -j16 bacon
