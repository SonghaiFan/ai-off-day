#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
args=(-c release)
if [[ ${UNIVERSAL:-0} == 1 ]]; then args+=(--arch arm64 --arch x86_64); fi
swift build "${args[@]}"
bin=$(swift build "${args[@]}" --show-bin-path)
app="${OUTPUT_DIR:-dist}/AI off day.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Resources/AppIcon.icns "$app/Contents/Resources/"
cp "$bin/PromptOffday" "$app/Contents/MacOS/AI off day"
strip -S "$app/Contents/MacOS/AI off day"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>site.songhai.promptoffday</string>
<key>CFBundleDisplayName</key><string>AI off day</string>
<key>CFBundleName</key><string>AI off day</string>
<key>CFBundleExecutable</key><string>AI off day</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.3.0</string>
<key>CFBundleVersion</key><string>4</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>CFBundleIconFile</key><string>AppIcon.icns</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --options runtime --sign - "$app"
codesign --verify --strict "$app"
