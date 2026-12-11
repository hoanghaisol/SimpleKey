#!/bin/bash
# Build, copy to ~/Library/Input Methods and register.
set -euo pipefail
cd "$(dirname "$0")"

./build.sh

DEST="$HOME/Library/Input Methods/SimpleKey.app"
pkill -x SimpleKey 2>/dev/null || true
mkdir -p "$HOME/Library/Input Methods"
rm -rf "$DEST"
cp -R build/SimpleKey.app "$DEST"

swift Scripts/register.swift "$DEST" io.github.simplekey.inputmethod.SimpleKey
echo "• installed to $DEST"
