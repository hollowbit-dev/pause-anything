#!/bin/bash
set -e; cd "$(dirname "$0")/.."; swift scripts/make-icon.swift assets/icon.png
I=assets/icon.iconset; mkdir -p $I
for s in 16 32 128 256 512; do d=$((s*2)); sips -z $s $s assets/icon.png --out $I/icon_${s}x$s.png >/dev/null; sips -z $d $d assets/icon.png --out $I/icon_${s}x$s@2x.png >/dev/null; done
iconutil -c icns $I -o assets/icon.icns; rm -r $I
