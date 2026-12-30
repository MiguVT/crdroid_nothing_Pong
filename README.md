# crDroid 13.2 for Nothing Phone (2) / Pong

> All changes was made by me, README and some changes was reviewed by AI using DeepSeek V4.1 Flash 1214 (My native language is spanish, if I was going to write in english, this will be just 5 lines saying "soo I mean...", thats the reason)

Build setup for **crDroid 13.2 (Android 17 / LineageOS 24.0)** on Nothing Phone (2)
(`Pong`, `A065`, SM8475).

Maintained by [@miguvt](https://github.com/MiguVT).

## What is here

- `local_manifests/pong.xml`: crDroid `17.0` overlay with the Pong-Development
  device tree, vendor blobs, kernel/modules/devicetrees, display HAL,
  ParanoidGlyph, GlyphAdapter and hardware/dolby. Matches Pong-Development's
  setup script without destructive cloning.
  - Overrides `build/make` with `MiguVT/android_build` (`17.0-pong`) and
    `hardware/lineage/compat` with `MiguVT/android_hardware_lineage_compat`
    (`lineage-24.0-pong`).
- `patches/`: the same two fixes as git format-patch commits, for upstream
  submission or syncing against stock crDroid repos.
  - `hardware/lineage/compat`: `libwfdservice_shim: Link against libaudiobase`
    (fixes undefined `AudioSystem::setDeviceConnectionState`).
  - `build/make`: `releasetools: support ZipFile in PartitionMapFromTargetFiles`
    (fixes a signing crash when partition props come from a target files zip).
- `scripts/`: `apply-patches.sh`, `build.sh`, `sign-release.sh`,
  `generate-release-keys.sh` and `android-shell.nix` for NixOS.

## Requirements

- Linux host with Android build dependencies, enough RAM and disk.
- On NixOS: run `nix-build -o .tools/fhs scripts/android-shell.nix` in the ROM
  tree. `build.sh` and `sign-release.sh` use `.tools/fhs/bin/android-fhs` if it
  exists.
- Nothing OS 4.x firmware matching the blobs (`SKQ1.250415.00x`) and unlocked
  bootloader.

## Build

```bash
# Sync crDroid 17.0
repo init -u https://github.com/crdroidandroid/android.git -b 17.0 --git-lfs --no-clone-bundle
mkdir -p .repo/local_manifests
cp local_manifests/pong.xml .repo/local_manifests/pong.xml
repo sync -c --no-tags --no-clone-bundle -j16

# Build (lineage_Pong, cp2a, userdebug)
ROM_DIR=$PWD scripts/build.sh
```

The manifest already points `build/make` and `hardware/lineage/compat` at the
forks, so no post-sync patching is needed. If you sync against stock crDroid
repos instead, drop those two override blocks and run
`ROM_DIR=$PWD scripts/apply-patches.sh` before building.

Unsigned OTA output:
`out/target/product/Pong/crDroidAndroid-17.0-<date>-Pong-v13.2.zip`.

## Sign

Never commit private keys. Generate the key set once and keep a backup:

```bash
KEYS_DIR=$HOME/.android-certs ROM_DIR=$PWD scripts/generate-release-keys.sh
```

This creates RSA-2048 app/OTA keys (`releasekey`, `platform`, `shared`,
`media`, `networkstack`, `bluetooth`, `sdk_sandbox`, `nfc`) and AVB keys
(`avb_rsa4096.pem` for recovery/vbmeta, `avb_rsa2048.pem` for
vbmeta_system/vbmeta_vendor).

To build the signed A/B OTA:

```bash
# Inside the build environment after lunch lineage_Pong cp2a userdebug
m -j16 target-files-package
ROM_DIR=$PWD KEYS_DIR=$HOME/.android-certs scripts/sign-release.sh
```

Output:
`out/target/product/Pong/crDroidAndroid-17.0-<date>-Pong-v13.2-signed.zip`
plus `.sha256sum`. The script re-signs APKs/APEX/AVB and signs the OTA with
`releasekey`.

## Install

- Use [OrangeFox R12.0_3](https://github.com/MiguVT/ofox_device_nothing_Pong/releases/tag/R12.0_3-Stable-Pong)
  or newer for A/B OTA sideload. Older OrangeFox builds fail with `ERROR: 1`
  because their recovery VINTF manifest lacks the boot HAL.
- Flash with `adb sideload` or fastboot images. Clean flash (format data) is
  only needed when signing keys differ.
- The ROM ships the Pong-Development branch `17` kernel. Flash a custom kernel
  such as NP2 Kernel AnyKernel3 after the ROM if you use one.

## Releases

- `crDroidAndroid-17.0-20261230-Pong-v13.2-signed.zip`
  - Changes since 20261229: SystemUI icon packs applied to QS tiles and
    status bar icons, removed unused 144 Hz early/late SurfaceFlinger props.
  - SHA-256: `d59df1cdc30001f0c349c57c5f5b2461b9afabc3987aea77863b73ba88e25e70`
  - https://github.com/MiguVT/crdroid_nothing_Pong/releases/tag/crdroid-13.2-20261230
- `crDroidAndroid-17.0-20261229-Pong-v13.2-signed.zip`
  - Changes since 20261226: Pong touch HAL with High touch polling rate
    setting, vibrator composition primitives, touch gestures only active
    while their sensor is in use, FOD HBM resets, BLE GATT connections up
    to 10, Dolby boost stacking and DMS profile ID fixes, AOSPA Face
    Unlock with no bouncer delay, QS icon packs and Wi-Fi styles, Dynamic
    Bar Now Playing split, Bluetooth audio cutout and LHDCv5 fixes,
    waipio skin thermal limits relaxed, RKP/KeyMint and Trickystore
    RKP-only fixes, data SIM persistence and telephony state fixes.
  - SHA-256: `468356ab28c2c47b2284646f581f892b111a7f012ec627c5d1cf6c3d115d7bb2`
  - https://github.com/MiguVT/crdroid_nothing_Pong/releases/tag/crdroid-13.2-20261229
- `crDroidAndroid-17.0-20261226-Pong-v13.2-signed.zip`
  - Changes since 20261225: Face Unlock swipe-up on lockscreen with hint,
    SystemUI mixed screen recording crash fix, DisplayPolicy gesture lock
    observer fix, MusicRecognition missing service handling, vendor addons
    music recognition and association rules.
  - SHA-256: `e68f05eb5fe8162533f90539646cab90c911e5fbeacf5e251c16c273310b76bb`
  - https://github.com/MiguVT/crdroid_nothing_Pong/releases/tag/crdroid-13.2-20261226
- `crDroidAndroid-17.0-20261225-Pong-v13.2-signed.zip`
  - Changes since 20261224: frameworks/base stability/camera/SystemUI/font/PCC
    fixes, Settings font config strings, ParanoidGlyph preferences back to
    system plus M3E polish, crDroidSettings swipe-up Face Unlock.
  - SHA-256: `238b5d489e54d2a00d2de6ff226e0059ee89b2121ccf6991a1ddbe2b3e2732b2`
  - https://github.com/MiguVT/crdroid_nothing_Pong/releases/tag/crdroid-13.2-20261225
- `crDroidAndroid-17.0-20261224-Pong-v13.2-signed.zip`
  - Changes since 20261223: PIF/TrickyStore/keystore2 attestation fixes,
    ParanoidGlyph M3E redesign, Pong device tree fixes (SF idle timer, Wi-Fi TX
    levels, CPU runtime variant), Dolby fixes, SystemUI/ThemeStore clock fonts.
  - SHA-256: `1c33586664b4d07402671762e78b23316e50d21d74b29315bb6e3be9ef2f2534`
  - https://github.com/MiguVT/crdroid_nothing_Pong/releases/tag/crdroid-13.2-20261224
- `crDroidAndroid-17.0-20261223-Pong-v13.2-signed.zip`
  - SHA-256: `81fe731a4ac4a2cf0574e17bae6b275737059e783a4cf367e319561e2e3a8a76`

All builds: Android 17 / crDroid 13.2, security patch 2026-12-01, SDK 37,
userdebug, signed with personal release keys (OTA `releasekey`, AVB RSA4096/2048).

## Credits

- [crDroid Android](https://github.com/crdroidandroid), [LineageOS](https://lineageos.org)
- [Pong-Development](https://github.com/Pong-Development) device/vendor/kernel trees
- `Lunaris-Stagging/hardware_lineage_compat` for the WFD link fix
