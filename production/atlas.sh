#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p finished ../game/art
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
sprites=()
for name in Ignis Terra Aqua Solaris Aether Luna Obsidian; do
  file=masters/$name.png
  if command -v oidnDenoise >/dev/null; then
    magick "$file" -alpha off -endian LSB -depth 32 -define quantum:format=floating-point "$work/in.pfm"
    oidnDenoise -d cpu --ldr "$work/in.pfm" --srgb -o "$work/out.pfm" --threads 5
    magick "$work/out.pfm" -set colorspace sRGB \( "$file" -alpha extract \) -compose CopyOpacity -composite -unsharp 0x1.2+0.38+0.018 "PNG32:finished/$name.png"
  else
    cp "$file" finished/"$name".png
  fi
  sprites+=(finished/"$name".png)
done
magick montage "${sprites[@]}" -background none -tile 4x2 -geometry 192x192+0+0 -depth 8 PNG32:../game/art/cuts.png
