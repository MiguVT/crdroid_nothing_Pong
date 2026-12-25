# crDroid 13.2 for Nothing Phone (2) / Pong

> All changes was made by me, README and some changes was reviewed by AI using DeepSeek V4.1 Flash 1214 (My native language is spanish, if I was going to write in english, this will be just 5 lines saying "soo I mean...", thats the reason)

Build configuration, local manifest, patches and release-signing helpers for
**crDroid 13.2 (Android 17 / LineageOS 24.0 base)** on Nothing Phone (2)
(`Pong`, `A065`, SM8475).

Maintained by [@miguvt](https://github.com/MiguVT).

## What is here

- `local_manifests/pong.xml` — crDroid `17.0` manifest overlay:
  - Pong-Development device tree, vendor blobs, kernel + modules + devicetrees
    (branch `17`), display HAL fork (branch `17`), ParanoidGlyph (branch `17`),
    GlyphAdapter and hardware/dolby (branch `16`), matching Pong-Development's
    `setup_script` without destructive cloning.
  - `MiguVT/android_build` branch `17.0-pong` (override for `build/make`) and
    `MiguVT/android_hardware_lineage_compat` branch `lineage-24.0-pong`
    (override for `hardware/lineage/compat`), carrying the two Pong fixes as
    normal git commits.
- `patches/` — the same two fixes as `git format-patch` commits, kept for
  upstream submission and as a fallback when syncing against unmodified
  upstream repositories:
  1. `hardware/lineage/compat`: `libwfdservice_shim: Link against libaudiobase`
     (upstream `Lunaris-Stagging` commit, also applied by Pong-Development's
     setup script). Fixes the undefined `AudioSystem::setDeviceConnectionState`.
  2. `build/make`: `releasetools: support ZipFile in PartitionMapFromTargetFiles`.
     Fixes a crash when `sign_target_files_apks` loads partition build props
     from a target_files zip on this Android 17 snapshot.
- `scripts/`: `apply-patches.sh` (optional, for unmodified upstream repos),
  `build.sh`, `sign-release.sh`, `generate-release-keys.sh`, and the optional
  NixOS FHS definition (`android-shell.nix`).

## Requirements

- Linux host with the usual Android build dependencies; plenty of RAM/disk.
- On NixOS: `nix-build -o .tools/fhs scripts/android-shell.nix` inside the ROM
  tree. `build.sh` and `sign-release.sh` automatically use
  `<ROM_DIR>/.tools/fhs/bin/android-fhs` if present.
- Nothing OS firmware matching the blobs (`SKQ1.250415.00x`, Nothing OS 4.x),
  unlocked bootloader.

## Build

```bash
# 1. Sync crDroid 17.0
repo init -u https://github.com/crdroidandroid/android.git -b 17.0 --git-lfs --no-clone-bundle
mkdir -p .repo/local_manifests
cp local_manifests/pong.xml .repo/local_manifests/pong.xml
repo sync -c --no-tags --no-clone-bundle -j16

# 2. Build (lineage_Pong, cp2a release config, userdebug)
ROM_DIR=$PWD scripts/build.sh
```

The manifest already points `build/make` and `hardware/lineage/compat` at the
patched forks, so no post-sync patching is needed. If you prefer syncing
against the unmodified upstream repos, remove those two override blocks from
the manifest and run `ROM_DIR=$PWD scripts/apply-patches.sh` before building.

The unsigned OTA is produced at
`out/target/product/Pong/crDroidAndroid-17.0-<date>-Pong-v13.2.zip`.

## Sign with your own keys

Never commit private keys. Generate the key set once and keep it backed up:

```bash
KEYS_DIR=$HOME/.android-certs ROM_DIR=$PWD scripts/generate-release-keys.sh
```

This creates RSA-2048 app/OTA certs (`releasekey`, `platform`, `shared`,
`media`, `networkstack`, `bluetooth`, `sdk_sandbox`, `nfc`) plus AVB keys
(`avb_rsa4096.pem` for recovery/vbmeta, `avb_rsa2048.pem` for
vbmeta_system/vbmeta_vendor).

Then re-sign the target files and build a signed A/B OTA:

```bash
# inside the build environment after lunch lineage_Pong cp2a userdebug:
m -j16 target-files-package
ROM_DIR=$PWD KEYS_DIR=$HOME/.android-certs scripts/sign-release.sh
```

Output: `out/target/product/Pong/crDroidAndroid-17.0-<date>-Pong-v13.2-signed.zip`
plus `.sha256sum`. The script re-signs APKs/APEX/AVB with the keys above and
signs the OTA/payload with `releasekey`.

## Install

- Use [OrangeFox R12.0_3](https://github.com/MiguVT/ofox_device_nothing_Pong/releases/tag/R12.0_3-Stable-Pong)
  (or newer) for A/B OTA sideload; earlier OrangeFox builds fail with
  `ERROR: 1` because their recovery VINTF manifest lacked the boot HAL.
- Flash the signed OTA via `adb sideload` or `fastboot` images; clean flash
  required when migrating from a build with different signing keys.
- Boot image/kernel is the Pong-Development branch `17` kernel built with the
  ROM. Custom kernels (e.g. NP2 Kernel AnyKernel3) can be flashed afterwards.

## Release notes

- `crDroidAndroid-17.0-20261225-Pong-v13.2-signed.zip`
  - Android 17 / crDroid 13.2, security patch 2026-12-01, SDK 37.
  - Signed with the maintainer's personal release keys (OTA cert CN=releasekey;
    AVB SHA256_RSA4096 recovery/vbmeta and SHA256_RSA2048 vbmeta_system/vendor).
  - Changes since 20261224: frameworks/base stability/camera/SystemUI/font/PCC
    fixes, Settings font config strings, ParanoidGlyph preferences back to
    system + M3E polish, crDroidSettings swipe-up Face Unlock.
  - SHA-256: `238b5d489e54d2a00d2de6ff226e0059ee89b2121ccf6991a1ddbe2b3e2732b2`
  - Release: https://github.com/MiguVT/crdroid_nothing_Pong/releases/tag/crdroid-13.2-20261225
- `crDroidAndroid-17.0-20261224-Pong-v13.2-signed.zip`
  - Android 17 / crDroid 13.2, security patch 2026-12-01, SDK 37.
  - Signed with the maintainer's personal release keys (OTA cert CN=releasekey;
    AVB SHA256_RSA4096 recovery/vbmeta and SHA256_RSA2048 vbmeta_system/vendor).
  - Changes since 20261223: PIF/TrickyStore/keystore2 attestation fixes,
    ParanoidGlyph M3E redesign, Pong device tree fixes (SF idle timer, Wi-Fi TX
    levels, CPU runtime variant), Dolby fixes, SystemUI/ThemeStore clock fonts.
  - SHA-256: `1c33586664b4d07402671762e78b23316e50d21d74b29315bb6e3be9ef2f2534`
  - Release: https://github.com/MiguVT/crdroid_nothing_Pong/releases/tag/crdroid-13.2-20261224
- `crDroidAndroid-17.0-20261223-Pong-v13.2-signed.zip`
  - Android 17 / crDroid 13.2, security patch 2026-12-01, SDK 37.
  - Signed with the maintainer's personal release keys (OTA cert CN=releasekey;
    AVB SHA256_RSA4096 recovery/vbmeta and SHA256_RSA2048 vbmeta_system/vendor).
  - SHA-256: `81fe731a4ac4a2cf0574e17bae6b275737059e783a4cf367e319561e2e3a8a76`

## Credits

- [crDroid Android](https://github.com/crdroidandroid), [LineageOS](https://lineageos.org)
- [Pong-Development](https://github.com/Pong-Development) device/vendor/kernel trees
- `Lunaris-Stagging/hardware_lineage_compat` for the WFD link fix
