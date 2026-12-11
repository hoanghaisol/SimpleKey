#!/bin/bash
# Double-click from the mounted DMG to install SimpleKey for the current user.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/Library/Input Methods/SimpleKey.app"

echo "Installing SimpleKey…"
pkill -x SimpleKey 2>/dev/null || true
mkdir -p "$HOME/Library/Input Methods"
rm -rf "$DEST"
cp -R "$HERE/SimpleKey.app" "$DEST"
xattr -dr com.apple.quarantine "$DEST" 2>/dev/null || true

TMP="$(mktemp -d)"
cp "$HERE/.support/register" "$TMP/register"
xattr -d com.apple.quarantine "$TMP/register" 2>/dev/null || true
"$TMP/register" "$DEST" io.github.simplekey.inputmethod.SimpleKey || true
rm -rf "$TMP"

echo
echo "Done. Open System Settings → Keyboard → Input Sources → Edit… → + → Vietnamese → SimpleKey"
echo "(If it is not listed yet, log out and back in once.)"
