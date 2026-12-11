#!/bin/bash
# Build a universal SimpleKey.app and package it as dist/SimpleKey.dmg
# (app + Install.command + prebuilt register tool). Needs only Command Line Tools.
set -euo pipefail
cd "$(dirname "$0")"

VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Resources/Info.plist)
STAGE=build/dmg
DMG=dist/SimpleKey.dmg   # fixed name → stable /releases/latest/download/SimpleKey.dmg link

UNIVERSAL=1 ./build.sh

echo "• stage"
rm -rf "$STAGE" && mkdir -p "$STAGE/.support" dist
cp -R build/SimpleKey.app "$STAGE/"
for arch in arm64 x86_64; do
    swiftc -O -swift-version 5 -target "$arch-apple-macos13.0" \
        Scripts/register.swift -o "build/register-$arch"
done
lipo -create build/register-arm64 build/register-x86_64 -output "$STAGE/.support/register"
rm build/register-arm64 build/register-x86_64
codesign --force --sign - "$STAGE/.support/register"
cp Scripts/Install.command "$STAGE/Install.command"
chmod +x "$STAGE/Install.command"

echo "• dmg"
# makehybrid + convert never mounts a temp volume, so it doesn't hit
# "hdiutil: create failed - Resource busy" when a scanner holds the mount.
rm -f "$DMG" build/raw.dmg
hdiutil makehybrid -quiet -hfs -hfs-volume-name "SimpleKey $VERSION" -o build/raw.dmg "$STAGE"
hdiutil convert -quiet build/raw.dmg -format UDZO -o "$DMG"
rm build/raw.dmg
echo "• built $DMG"
