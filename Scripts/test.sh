#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=.build/Trial.app
mkdir -p "$app/Contents/MacOS"
cp Tests/Fixture/Info.plist "$app/Contents/"
swiftc Tests/Fixture/Trial.swift -o "$app/Contents/MacOS/Trial"
swift test
