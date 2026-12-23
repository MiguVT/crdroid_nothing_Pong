#!/usr/bin/env bash
# Generate a fresh Android release signing key set for Nothing Phone (2) / crDroid 13.x.
# Private keys are written to KEYS_DIR with mode 0600 (dir 0700). Never overwrite existing keys.
# Usage: KEYS_DIR=~/.android-certs ROM_DIR=/path/to/crdroid scripts/generate-release-keys.sh
set -euo pipefail

ROM_DIR="${ROM_DIR:-$(pwd)}"
KEYS_DIR="${KEYS_DIR:-${HOME}/.android-certs}"
MAKE_KEY="${ROM_DIR}/development/tools/make_key"
SUBJECT_PREFIX="/C=US/ST=California/L=Mountain View/O=Android/OU=Android/CN="
SUBJECT_SUFFIX="/emailAddress=android@android.com"

APP_KEYS=(releasekey platform shared media networkstack bluetooth sdk_sandbox nfc)

[ -x "${MAKE_KEY}" ] || { echo "ERROR: ${MAKE_KEY} not found; set ROM_DIR" >&2; exit 1; }

umask 077
mkdir -p "${KEYS_DIR}"
chmod 700 "${KEYS_DIR}"

for name in "${APP_KEYS[@]}"; do
  for ext in pk8 x509.pem; do
    if [ -e "${KEYS_DIR}/${name}.${ext}" ]; then
      echo "ERROR: ${KEYS_DIR}/${name}.${ext} already exists; refusing to overwrite" >&2
      exit 1
    fi
  done
done
for name in avb_rsa4096.pem avb_rsa2048.pem; do
  if [ -e "${KEYS_DIR}/${name}" ]; then
    echo "ERROR: ${KEYS_DIR}/${name} already exists; refusing to overwrite" >&2
    exit 1
  fi
done

cd "${KEYS_DIR}"
for name in "${APP_KEYS[@]}"; do
  # Blank password: OTA/APK signing tools run unattended; keys are protected by FS perms.
  # AOSP make_key's EXIT trap returns 1 even on success, so verify the outputs instead.
  printf '\n' | "${MAKE_KEY}" "${name}" "${SUBJECT_PREFIX}${name}${SUBJECT_SUFFIX}" rsa >/dev/null || true
  if [ ! -s "${name}.pk8" ] || [ ! -s "${name}.x509.pem" ]; then
    echo "ERROR: make_key failed to generate ${name}" >&2
    exit 1
  fi
  chmod 600 "${name}.pk8" "${name}.x509.pem"
  echo "Generated ${name} (app/OTA certificate)"
done

openssl genrsa -out avb_rsa4096.pem 4096 2>/dev/null
openssl genrsa -out avb_rsa2048.pem 2048 2>/dev/null
chmod 600 avb_rsa4096.pem avb_rsa2048.pem
echo "Generated avb_rsa4096.pem and avb_rsa2048.pem (AVB keys)"

chmod 700 "${KEYS_DIR}"
echo "Key set ready in ${KEYS_DIR}"
