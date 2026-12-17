#!/bin/bash
# Familiar uninstaller: puts your old Hammerspoon init.lua back and removes Familiar's files.
#   ./uninstall.sh                  uninstall from ~/.hammerspoon
#   ./uninstall.sh --target DIR     uninstall from DIR (matches install.sh --target)
#   ./uninstall.sh --keep-files     restore init.lua but leave the familiar/ folder
set -euo pipefail

MARKER="-- Familiar: written by install.sh"
TARGET="$HOME/.hammerspoon"; TESTING=0; KEEP=0
while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="$2"; TESTING=1; shift 2 ;;
    --keep-files) KEEP=1; shift ;;
    -h|--help) echo "Usage: ./uninstall.sh [--target <dir>] [--keep-files]"; exit 0 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done
INIT="$TARGET/init.lua"

if [ -f "$INIT" ] && ! grep -qF -- "$MARKER" "$INIT"; then
  echo "✗ $INIT wasn't written by Familiar, so I'm leaving it alone."
  exit 1
fi

LATEST="$(ls -1 "$INIT".familiar-backup-* 2>/dev/null | sort | tail -1 || true)"
if [ -n "$LATEST" ]; then
  mv "$LATEST" "$INIT"
  echo "✓ Restored your old init.lua (from $(basename "$LATEST"))"
elif [ -f "$INIT" ]; then
  rm "$INIT"
  echo "✓ Removed Familiar's init.lua (you didn't have one before)"
fi

if [ "$KEEP" = 0 ] && [ -d "$TARGET/familiar" ]; then
  rm -rf "$TARGET/familiar"
  echo "✓ Removed $TARGET/familiar"
fi

if [ "$TESTING" = 0 ]; then
  echo "Now click the Hammerspoon icon in the menu bar → Reload Config (or quit Hammerspoon)."
fi
