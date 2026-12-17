#!/bin/bash
# Familiar uninstaller: puts your old Hammerspoon init.lua back, removes Familiar's files and the
# ~/Applications/<Name>.app launcher, and puts back any app the launcher replaced.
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

# launcher apps (marked with FamiliarLauncher in Info.plist) and what they replaced
if [ "$TESTING" = 1 ]; then APPS="$TARGET/Applications"; LBACK="$TARGET/familiar-launcher-backups"
else APPS="$HOME/Applications"; LBACK="$HOME/.familiar/launcher-backups"; fi
is_launcher() { /usr/libexec/PlistBuddy -c "Print :FamiliarLauncher" "$1/Contents/Info.plist" >/dev/null 2>&1; }
for app in "$APPS"/*.app; do
  [ -d "$app" ] && is_launcher "$app" || continue
  rm -rf "$app"
  echo "✓ Removed the launcher $(basename "$app")"
done
for b in "$LBACK"/*.app; do
  [ -d "$b" ] || continue
  dest="$APPS/$(basename "$b")"
  if [ -e "$dest" ]; then
    echo "! $(basename "$b") is already in $APPS, so your backup stays in $LBACK"
  else
    mkdir -p "$APPS"; mv "$b" "$dest"
    echo "✓ Put back your old $(basename "$b")"
  fi
done
rmdir "$LBACK" 2>/dev/null || true

if [ "$TESTING" = 0 ]; then
  echo "Now click the Hammerspoon icon in the menu bar → Reload Config (or quit Hammerspoon)."
fi
