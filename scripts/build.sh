#!/usr/bin/env bash
# Build crDroid 13.2 for Pong. Output is unsigned; sign with sign-release.sh.
# Usage: ROM_DIR=/path/to/crdroid scripts/build.sh
# Env: JOBS, BUILD_CPUS (taskset list), BUILD_NICE, BUILD_AFFINITY=0 to disable pinning.
# Set TARGET=target-files-package for signing input; default is bacon.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROM_DIR="${ROM_DIR:-$(pwd)}"
TARGET="${TARGET:-bacon}"

if [ ! -f "${ROM_DIR}/build/envsetup.sh" ]; then
  echo "ERROR: set ROM_DIR to a synced crDroid 17.0 tree" >&2
  exit 1
fi

total_cpus="$(nproc)"
JOBS="${JOBS:-$(( total_cpus / 4 ))}"
[ "${JOBS}" -ge 1 ] || JOBS=1
BUILD_NICE="${BUILD_NICE:-19}"

# Keep the first quarter of physical cores free for the desktop. With SMT,
# exclude every thread of those cores, not just their low-numbered siblings.
BUILD_CPUS="${BUILD_CPUS:-}"
if [ -z "${BUILD_CPUS}" ] && [ "${BUILD_AFFINITY:-1}" != 0 ] && command -v lscpu >/dev/null 2>&1; then
  mapfile -t topology < <(lscpu -p=CPU,CORE 2>/dev/null | grep -v '^#')
  if [ "${#topology[@]}" -gt 0 ]; then
    mapfile -t cores < <(printf '%s\n' "${topology[@]}" | cut -d, -f2 | sort -n -u)
    reserve=$(( ${#cores[@]} / 4 ))
    if [ "${reserve}" -gt 0 ]; then
      declare -A reserved=()
      for ((i = 0; i < reserve; i++)); do
        reserved["${cores[i]}"]=1
      done
      cpus=()
      while IFS=, read -r cpu core; do
        [ -n "${reserved[$core]:-}" ] || cpus+=("${cpu}")
      done < <(printf '%s\n' "${topology[@]}" | sort -t, -k1,1n)
      if [ "${#cpus[@]}" -gt 0 ]; then
        BUILD_CPUS="$(IFS=,; echo "${cpus[*]}")"
      fi
    fi
  fi
fi

priority=()
if command -v ionice >/dev/null 2>&1; then
  priority+=(ionice -c 3)
fi
priority+=(nice -n "${BUILD_NICE}")
if [ -n "${BUILD_CPUS}" ] && command -v taskset >/dev/null 2>&1; then
  priority+=(taskset -c "${BUILD_CPUS}")
fi

echo "Build jobs: ${JOBS}; affinity: ${BUILD_CPUS:-all CPUs}; priority: nice ${BUILD_NICE}, idle I/O" >&2

# Optional NixOS FHS wrapper (built from scripts/android-shell.nix into .tools/fhs).
# The wrapper runs under the same low-priority settings, so children inherit them.
if [ -z "${IN_FHS:-}" ] && [ -x "${ROM_DIR}/.tools/fhs/bin/android-fhs" ]; then
  export IN_FHS=1 ROM_DIR JOBS
  exec "${priority[@]}" "${ROM_DIR}/.tools/fhs/bin/android-fhs" -c \
    "cd '${ROM_DIR}' && source build/envsetup.sh >/dev/null 2>&1 && lunch lineage_Pong cp2a userdebug >/dev/null 2>&1 && m -j${JOBS} ${TARGET}"
fi

cd "${ROM_DIR}"
source build/envsetup.sh >/dev/null 2>&1
lunch lineage_Pong cp2a userdebug >/dev/null 2>&1
if [ -n "${IN_FHS:-}" ]; then
  m -j"${JOBS}" "${TARGET}"
else
  "${priority[@]}" m -j"${JOBS}" "${TARGET}"
fi
