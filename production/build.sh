#!/bin/bash
set -eu
cd "$(dirname "$0")"/..
: "${ANDROID_HOME:?Set ANDROID_HOME}"
: "${AETHER_KEYSTORE:?Set AETHER_KEYSTORE}"
: "${AETHER_KEY_ALIAS:?Set AETHER_KEY_ALIAS}"
: "${AETHER_KEY_PASSWORD:?Set AETHER_KEY_PASSWORD}"
export AETHER_KEY_PASSWORD
bt="$ANDROID_HOME/build-tools/${BUILD_TOOLS_VERSION:-36.1.0}"
mkdir -p deliver
dest="$PWD/deliver/AETHER-Genesis-0.3.0.apk"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
godot --headless --path game --import
godot --headless --path game --export-release Android "$tmp/unpacked.apk"
"$bt/zipalign" -P 16 -f 4 "$tmp/unpacked.apk" "$tmp/aligned.apk"
"$bt/apksigner" sign --v4-signing-enabled false --ks "$AETHER_KEYSTORE" --ks-key-alias "$AETHER_KEY_ALIAS" --ks-pass env:AETHER_KEY_PASSWORD --key-pass env:AETHER_KEY_PASSWORD --out "$dest" "$tmp/aligned.apk"
"$bt/apksigner" verify --verbose "$dest"
"$bt/zipalign" -c -P 16 4 "$dest"
"$bt/aapt" dump badging "$dest" | grep -E "package:|sdkVersion|targetSdkVersion|native-code|launchable-activity"
