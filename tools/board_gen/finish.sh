#!/bin/bash
# Finishes a Codex board: DIR/work/out/board.png -> DIR/board.jpg (1280x720) [+ board@2x.jpg when the source is
# 2560 wide or more], and DIR/board-vs-markup.png: the board with the owner's markup over it at 35 % and the markup's
# outlines in yellow. Usage: bash finish.sh DIR
D=$1; M=${MARKUP:-$(dirname "$0")/../../art/concepts/boards/markup-exact.png}; S=$D/work/out/board.png
magick "$S" -resize '1280x720!' -strip -quality 85 "$D/board.jpg"
[ "$(magick identify -format %w "$S")" -ge 2560 ] && magick "$S" -resize '2560x1440!' -strip -quality 85 "$D/board@2x.jpg"
F=$D/work/markup-flat.png; magick "$M" -background white -flatten -alpha off "$F"
magick "$D/board.jpg" \( "$F" -transparent white -alpha set -channel A -evaluate multiply 0.3 +channel \) -composite \
  \( "$F" -edge 1 -separate -evaluate-sequence max -threshold 1% -morphology dilate disk:1.5 -alpha copy \
     -fill yellow -colorize 100 \) -composite "$D/board-vs-markup.png"
