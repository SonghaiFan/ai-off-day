#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tool="$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
icons="$tmp/AppIcon.iconset"
mkdir -p "$icons"
"$tool" Resources/AppIcon.icon --export-image --platform macOS --rendition Default --width 512 --height 512 --scale 2 --output-file "$tmp/master.png"
for size in 16 32 128 256 512; do
  for scale in 1 2; do
    suffix=""
    if [[ $scale == 2 ]]; then suffix="@2x"; fi
    sips -Z "$((size * scale))" "$tmp/master.png" --out "$icons/icon_${size}x${size}${suffix}.png" >/dev/null
  done
done
iconutil -c icns "$icons" -o Resources/AppIcon.icns
