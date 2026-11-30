#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_NAME="Alto Tools Hub.app"
SOURCE_APP="$SCRIPT_DIR/$APP_NAME"
MOUNTED_VOL=""

cleanup() {
  if [[ -n "$MOUNTED_VOL" && -d "$MOUNTED_VOL" ]]; then
    /usr/bin/hdiutil detach "$MOUNTED_VOL" -quiet || true
  fi
}
trap cleanup EXIT

if [[ ! -d "$SOURCE_APP" ]]; then
  DMG_FILE="$(ls -1 "$SCRIPT_DIR"/AltoToolsHub-*-macOS-*.dmg 2>/dev/null | head -n 1 || true)"
  if [[ -n "$DMG_FILE" && -f "$DMG_FILE" ]]; then
    echo "Mounting $(basename "$DMG_FILE")..."
    MOUNTED_VOL="$(/usr/bin/hdiutil attach "$DMG_FILE" -nobrowse -readonly | awk -F'\t' '/\/Volumes\// {print $NF; exit}')"
    SOURCE_APP="$MOUNTED_VOL/$APP_NAME"
  fi
fi

if [[ ! -d "$SOURCE_APP" ]]; then
  echo "Error: Could not find '$APP_NAME' beside this installer." >&2
  exit 1
fi

if [[ -w "/Applications" ]]; then
  DEST_DIR="/Applications"
else
  DEST_DIR="$HOME/Applications"
  mkdir -p "$DEST_DIR"
fi

TARGET_APP="$DEST_DIR/$APP_NAME"
echo "Stopping any running Alto Tools Hub processes..."
pkill -TERM -f "Alto Tools Hub.app/Contents/" 2>/dev/null || true
sleep 1

echo "Installing '$APP_NAME' to '$DEST_DIR'..."
rm -rf "$TARGET_APP"
/usr/bin/ditto "$SOURCE_APP" "$TARGET_APP"
/usr/bin/xattr -dr com.apple.quarantine "$TARGET_APP" 2>/dev/null || true
/usr/bin/codesign --verify --deep --strict "$TARGET_APP"

echo "Launching Alto Tools Hub..."
/usr/bin/open "$TARGET_APP"
echo "Alto Tools Hub installed successfully at: $TARGET_APP"
