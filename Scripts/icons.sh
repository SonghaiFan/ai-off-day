#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tool="$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
icons="$tmp/AppIcon.iconset"
mkdir -p "$icons"
"$tool" Resources/AppIcon.icon --export-image --platform macOS --rendition Default --width 512 --height 512 --scale 2 --output-file "$tmp/master.png"
cp -R Resources/AppIcon.icon "$tmp/Small.icon"
# Icon Composer uses a 1024 pt layer and supplies the blue background.
sed -E 's/width="256" height="256"/width="1024" height="1024"/;s/<rect[^>]*\/>//' assets/brand/small.svg > "$tmp/Small.icon/Assets/mark-light.svg"
"$tool" "$tmp/Small.icon" --export-image --platform macOS --rendition Default --width 64 --height 64 --scale 1 --output-file "$tmp/small.png"
for size in 16 32 128 256 512; do
  for scale in 1 2; do
    suffix=""
    if [[ $scale == 2 ]]; then suffix="@2x"; fi
    source_png="$tmp/master.png"
    if (( size <= 32 )); then source_png="$tmp/small.png"; fi
    sips -Z "$((size * scale))" "$source_png" --out "$icons/icon_${size}x${size}${suffix}.png" >/dev/null
  done
done
iconutil -c icns "$icons" -o Resources/AppIcon.icns
