#!/bin/bash
# Test the compiled game and assets in the APK with a desktop Godot 4.8 binary.
# This does not start Android or exercise device drivers.
set -eu
apk="$(realpath "${1:?Supply the path to the signed APK}")"
cd "$(dirname "$0")"/..
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
unzip -qo "$apk" 'assets/*' -d "$tmp"
test -f "$tmp/assets/scripts/board.gdc"
test ! -e "$tmp/assets/scripts/board.gd"
cp -R game/tests "$tmp/assets/tests"
mkdir "$tmp/qa"
cp qa/solutions.json "$tmp/qa/"
export XDG_DATA_HOME="$tmp/testdata"
for check in plane input verify_book; do
  godot --headless --path "$tmp/assets" -s "res://tests/$check.gd"
done
