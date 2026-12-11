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
if [[ "${UNIVERSAL:-0}" == 1 ]]; then
    for arch in arm64 x86_64; do
        swiftc -O -swift-version 5 -target "$arch-apple-macos13.0" \
            Sources/*.swift -o "build/SimpleKey-$arch"
    done
    lipo -create build/SimpleKey-arm64 build/SimpleKey-x86_64 -output "$APP/Contents/MacOS/SimpleKey"
    rm build/SimpleKey-arm64 build/SimpleKey-x86_64
else
    swiftc -O -swift-version 5 -target "$(uname -m)-apple-macos13.0" \
        Sources/*.swift -o "$APP/Contents/MacOS/SimpleKey"
fi

codesign --force --sign - "$APP"
echo "• built $APP"
