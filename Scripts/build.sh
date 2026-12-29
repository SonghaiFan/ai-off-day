#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
args=(-c release)
if [[ ${UNIVERSAL:-0} == 1 ]]; then args+=(--arch arm64 --arch x86_64); fi
swift build "${args[@]}"
bin=$(swift build "${args[@]}" --show-bin-path)
app="${OUTPUT_DIR:-dist}/AI off day.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp .github/brand/icon.svg "$app/Contents/Resources/RoadSign.svg"
if [[ -x "$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool" ]]; then
  partial=$(mktemp)
  trap 'rm -f "$partial"' EXIT
  xcrun actool Resources/AppIcon.icon --compile "$app/Contents/Resources" \
    --platform macosx --minimum-deployment-target 14.0 --app-icon AppIcon \
    --output-partial-info-plist "$partial" --target-device mac
fi
# Preserve the simplified glyph in the legacy 16 and 32 px slots.
cp Resources/AppIcon.icns "$app/Contents/Resources/"
cp "$bin/AIOffDay" "$app/Contents/MacOS/AI off day"
strip -S "$app/Contents/MacOS/AI off day"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>site.songhai.ai-off-day</string>
<key>CFBundleDisplayName</key><string>AI off day</string>
<key>CFBundleName</key><string>AI off day</string>
<key>CFBundleExecutable</key><string>AI off day</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.3.1</string>
<key>CFBundleVersion</key><string>5</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>CFBundleIconName</key><string>AppIcon</string>
<key>CFBundleIconFile</key><string>AppIcon.icns</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --options runtime --sign - "$app"
codesign --verify --strict "$app"
