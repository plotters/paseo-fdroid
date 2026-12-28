#!/usr/bin/env bash
# Build GMS-free Paseo APKs (one per ABI) from a checkout of a getpaseo/paseo fork
# and drop them into this repo's fdroid/repo directory.
#
# Prerequisites: JDK 17+, Android SDK (platform + build-tools + NDK), Node.js 22+.
#
# Usage:
#   PASEO_SRC=/path/to/paseo-fork ./scripts/build-apks.sh
#   ABIS="x86_64" PASEO_SRC=... ./scripts/build-apks.sh     # emulator only
#   ABIS="arm64-v8a" PASEO_SRC=... ./scripts/build-apks.sh  # Jolla phone only
#
# Optional: set APK_KEYSTORE + APK_KEYSTORE_PASS + APK_KEY_ALIAS + APK_KEY_PASS to
# re-sign the APKs with your own release key (otherwise the Android debug key is
# used — fine for a personal repo, but keep the same signer for all updates).
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PASEO_SRC="${PASEO_SRC:?Set PASEO_SRC to your getpaseo/paseo fork checkout}"
ABIS="${ABIS:-x86_64 arm64-v8a}"

cd "$PASEO_SRC"
npm ci
npm run build:app-deps

cd packages/app
PASEO_FDROID_BUILD=1 APP_VARIANT=production npx expo prebuild --platform android --clean --non-interactive
cd android

AAPT2="$(ls -d "$ANDROID_HOME"/build-tools/*/aapt2 2>/dev/null | sort -V | tail -1)"
[ -n "$AAPT2" ] || { echo "aapt2 not found; set ANDROID_HOME" >&2; exit 1; }

for abi in $ABIS; do
  ./gradlew assembleRelease -PreactNativeArchitectures="$abi"
  apk="$(ls app/build/outputs/apk/release/app-"$abi"-release.apk 2>/dev/null || ls app/build/outputs/apk/release/app-release.apk)"
  version_code="$("$AAPT2" dump badging "$apk" | sed -n "s/.*versionCode='\([0-9]*\)'.*/\1/p")"
  dest="$REPO_DIR/fdroid/repo/sh.paseo_${version_code}_${abi}.apk"
  if [ -n "${APK_KEYSTORE:-}" ]; then
    "$ANDROID_HOME/build-tools/$(ls "$ANDROID_HOME"/build-tools | sort -V | tail -1)/apksigner" sign \
      --ks "$APK_KEYSTORE" --ks-pass "pass:$APK_KEYSTORE_PASS" --key-pass "pass:$APK_KEY_PASS" \
      --ks-key-alias "$APK_KEY_ALIAS" --out "$dest" "$apk"
  else
    cp "$apk" "$dest"
  fi
  echo "built $dest"
done
