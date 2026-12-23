#!/bin/bash
set -eu
cd "$(dirname "$0")"/..
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_DATA_HOME="$tmp"
godot --headless --path game --import
for check in plane input verify_book; do
  godot --headless --path game -s "res://tests/$check.gd"
done
if [ "${1:-}" = "--search" ]; then
  WITNESS="$tmp/solutions.json" godot --headless --path game -s res://tests/replay.gd
fi
