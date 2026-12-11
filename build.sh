#!/bin/bash
# Build SimpleKey.app into ./build (needs only Command Line Tools).
set -euo pipefail
cd "$(dirname "$0")"

APP=build/SimpleKey.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "• tests"
swiftc -swift-version 5 Sources/TelexEngine.swift Tests/main.swift -o build/tests
build/tests

echo "• compile"
cp Resources/Info.plist "$APP/Contents/"
swift Scripts/make_icon.swift "$APP/Contents/Resources/icon.tiff"
swiftc -O -swift-version 5 -target "$(uname -m)-apple-macos13.0" \
    Sources/*.swift -o "$APP/Contents/MacOS/SimpleKey"

codesign --force --sign - "$APP"
echo "• built $APP"
