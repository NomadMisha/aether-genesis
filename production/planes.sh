#!/bin/bash
# Keep the ivory leading edge fixed and exchange only the coloured facets.
set -eu
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
k=0
for palette in 'ffd9cd fa626c c81137 790d34 ffac94' 'c5ffde 38eab0 008553 043c36 72ffc7' 'd0eaff 58bfff 1553d6 152f75 83dbff' 'ffebba ffb22a e67013 96400b ffda67' 'f2daff c485ff 8827cf 4c167a ddb7ff' 'ffffff d1e6ff 7d9bbf 414870 ccf5fb'; do
  set -- $palette
  sed "s/ffd9cd/$1/g;s/fa626c/$2/g;s/c81137/$3/g;s/790d34/$4/g;s/ffac94/$5/g" plane.svg > "$work/$k.svg"
  inkscape "$work/$k.svg" -o "$work/$k.png"
  k=$((k+1))
done
magick "$work/"*.png +append -strip PNG32:../game/art/planes.png
