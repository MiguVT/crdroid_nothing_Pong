#!/usr/bin/env bash
# Re-sign a crDroid target_files package with personal release keys and build the signed OTA.
# Run after `m target-files-package` (the build/make patch must be applied).
# Env: ROM_DIR, KEYS_DIR, TARGET_FILES_ZIP, SIGNED_TARGET_FILES, OUTPUT_ZIP.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROM_DIR="${ROM_DIR:-$(pwd)}"
KEYS_DIR="${KEYS_DIR:-${HOME}/.android-certs}"
PRODUCT="Pong"
OUT_DIR="${ROM_DIR}/out/target/product/${PRODUCT}"

# Re-exec inside the FHS build environment if relevant tools are not on PATH.
if ! command -v sign_target_files_apks >/dev/null 2>&1; then
  if [ -x "${ROM_DIR}/.tools/fhs/bin/android-fhs" ]; then
    export ROM_DIR KEYS_DIR
    exec "${ROM_DIR}/.tools/fhs/bin/android-fhs" -c \
      "cd '${ROM_DIR}' && source build/envsetup.sh >/dev/null 2>&1 && lunch lineage_${PRODUCT} cp2a userdebug >/dev/null 2>&1 && exec '${SCRIPT_DIR}/sign-release.sh'"
  fi
  echo "ERROR: sign_target_files_apks not on PATH; run inside the build environment" >&2
  exit 1
fi

die() { echo "ERROR: $*" >&2; exit 1; }

for name in releasekey platform shared media networkstack bluetooth sdk_sandbox nfc; do
  for ext in pk8 x509.pem; do
    [ -s "${KEYS_DIR}/${name}.${ext}" ] || die "missing key file: ${KEYS_DIR}/${name}.${ext}"
  done
done
for key in avb_rsa4096.pem avb_rsa2048.pem; do
  [ -s "${KEYS_DIR}/${key}" ] || die "missing AVB key file: ${KEYS_DIR}/${key}"
done

TARGET_FILES="${TARGET_FILES_ZIP:-}"
if [ -z "${TARGET_FILES}" ]; then
  TARGET_FILES="$(ls -t "${OUT_DIR}/obj/PACKAGING/target_files_intermediates/"*target_files*.zip 2>/dev/null | head -n 1 || true)"
fi
[ -n "${TARGET_FILES}" ] && [ -s "${TARGET_FILES}" ] || die "target_files zip not found; run 'm target-files-package' first"

SIGNED_TARGET_FILES="${SIGNED_TARGET_FILES:-${OUT_DIR}/obj/PACKAGING/signed-target_files.zip}"
OUTPUT_ZIP="${OUTPUT_ZIP:-${OUT_DIR}/crDroidAndroid-17.0-$(date +%Y%m%d)-${PRODUCT}-v13.2-signed.zip}"
mkdir -p "$(dirname "${SIGNED_TARGET_FILES}")" "$(dirname "${OUTPUT_ZIP}")"
rm -f "${SIGNED_TARGET_FILES}" "${OUTPUT_ZIP}" "${OUTPUT_ZIP}.sha256sum"

echo "==> Signing APKs/APEX/AVB in target_files"
echo "    input:  ${TARGET_FILES}"
echo "    output: ${SIGNED_TARGET_FILES}"
sign_target_files_apks -o -d "${KEYS_DIR}" \
  -k "build/make/target/product/security/nfc=${KEYS_DIR}/nfc" \
  -k "vendor/lineage/build/target/product/security/lineage=${KEYS_DIR}/releasekey" \
  --avb_recovery_key "${KEYS_DIR}/avb_rsa4096.pem" \
  --avb_recovery_algorithm SHA256_RSA4096 \
  --avb_vbmeta_key "${KEYS_DIR}/avb_rsa4096.pem" \
  --avb_vbmeta_algorithm SHA256_RSA4096 \
  --avb_vbmeta_system_key "${KEYS_DIR}/avb_rsa2048.pem" \
  --avb_vbmeta_system_algorithm SHA256_RSA2048 \
  --avb_vbmeta_vendor_key "${KEYS_DIR}/avb_rsa2048.pem" \
  --avb_vbmeta_vendor_algorithm SHA256_RSA2048 \
  "${TARGET_FILES}" "${SIGNED_TARGET_FILES}"

echo "==> Generating signed OTA package"
echo "    output: ${OUTPUT_ZIP}"
ota_from_target_files -k "${KEYS_DIR}/releasekey" \
  "${SIGNED_TARGET_FILES}" "${OUTPUT_ZIP}"

(cd "$(dirname "${OUTPUT_ZIP}")" && sha256sum "$(basename "${OUTPUT_ZIP}")" > "$(basename "${OUTPUT_ZIP}").sha256sum")
echo "==> Done"
ls -lh "${OUTPUT_ZIP}" "${OUTPUT_ZIP}.sha256sum"
cat "${OUTPUT_ZIP}.sha256sum"
