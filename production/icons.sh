#!/bin/bash
set -e
cd "$(dirname "$0")"
target=../game/art
inkscape emblem.svg -o "$target/foreground.png"
inkscape instruments.svg -o "$target/tools.png"
magick -size 432x432 radial-gradient:'#354255-#0f121a' "$target/back.png"
magick "$target/back.png" "$target/foreground.png" -compose Over -composite -resize 192x192 "$target/icon.png"
magick -size 192x192 radial-gradient:'#000000f5-#00000000' -alpha on "$target/shade.png"
exe=$(mktemp)
trap 'rm -f "$exe"' EXIT
g++ -O3 dome.cpp -o "$exe"
"$exe" | magick ppm:- -quality 96 "$target/dome.jpg"
