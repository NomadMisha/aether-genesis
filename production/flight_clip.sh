#!/bin/bash
set -eu
cd "$(dirname "$0")"/..
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_DATA_HOME="$tmp"
mkdir -p deliver
godot --path game --resolution 1440x648 --fixed-fps 30 --write-movie "$tmp/flight.avi" -s res://tests/flight_film.gd -- --flight
ffmpeg -v error -y -i "$tmp/flight.avi" -c:v libx264 -preset fast -crf 15 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart deliver/AETHER-Flight.mp4
