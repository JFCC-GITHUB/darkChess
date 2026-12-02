#!/usr/bin/env bash
# Regenerates every icon from the piece drawing below. Needs ImageMagick (magick).
set -euo pipefail
cd "$(dirname "$0")"
FONT=../fonts/fusion-pixel-12px-proportional-zh_tw.ttf
magick -size 1024x1024 xc:'#F4E4C4' \
  -fill '#3A2E22' -draw 'circle 512,512 512,64' \
  -fill '#F7F3EA' -draw 'circle 512,512 512,96' \
  -fill none -stroke '#C4232A' -strokewidth 28 -draw 'circle 512,512 512,168' \
  -stroke none -fill '#C4232A' -font "$FONT" -pointsize 480 -gravity center -annotate +0+0 '帥' \
  master.png
for s in 16 32 48 64 128 144 180 256 512; do
  magick master.png -filter point -resize ${s}x${s} icon_$s.png
done
cp icon_256.png icon.png
cp icon_64.png favicon.png
magick icon_16.png icon_32.png icon_48.png icon_64.png icon_128.png icon_256.png icon.ico
