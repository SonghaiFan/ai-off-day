#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
app=dist/PromptOffday.app
mkdir -p "$app/Contents/MacOS"
cp .build/release/PromptOffday "$app/Contents/MacOS/"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>site.songhai.promptoffday</string>
<key>CFBundleName</key><string>PromptOffday</string>
<key>CFBundleExecutable</key><string>PromptOffday</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$app"
codesign --verify --strict "$app"
