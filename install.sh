#!/bin/bash
# Familiar installer.
#   ./install.sh personas/medusa                 install into ~/.hammerspoon
#   ./install.sh personas/medusa --target DIR    install into DIR instead (for testing)
#   ./install.sh personas/medusa --bot "Name"    use your own Orca bot's name instead of the one in persona.json
#   ./install.sh personas/medusa --tasks-file ~/path/tasks.json   keep the task list in this file
#   ./install.sh personas/medusa --no-launcher   don't make the ~/Applications/<Name>.app launcher
#   ./install.sh personas/medusa --force         skip the Hammerspoon / Orca checks
set -euo pipefail

MARKER="-- Familiar: written by install.sh"
HERE="$(cd "$(dirname "$0")" && pwd)"
PERSONA=""; TARGET=""; FORCE=0; LAUNCHER=1; BOT_OVERRIDE=""; TASKS_FILE=""

usage() { echo "Usage: ./install.sh <persona-folder> [--bot \"Your Orca bot\"] [--tasks-file <path>] [--target <dir>] [--no-launcher] [--force]"; echo "Example: ./install.sh personas/medusa"; }
while [ $# -gt 0 ]; do
  case "$1" in
    --target) [ $# -ge 2 ] || { usage; exit 1; }; TARGET="$2"; shift 2 ;;
    --bot) [ $# -ge 2 ] || { usage; exit 1; }; BOT_OVERRIDE="$2"; shift 2 ;;
    --tasks-file) [ $# -ge 2 ] || { usage; exit 1; }; TASKS_FILE="$2"; shift 2 ;;
    --force) FORCE=1; shift ;;
    --no-launcher) LAUNCHER=0; shift ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "Unknown option: $1"; usage; exit 1 ;;
    *) PERSONA="$1"; shift ;;
  esac
done
[ -n "$PERSONA" ] || { usage; exit 1; }
[ -d "$PERSONA" ] || { echo "✗ No persona folder at: $PERSONA"; exit 1; }
PERSONA="$(cd "$PERSONA" && pwd)"
TESTING=0
if [ -n "$TARGET" ]; then TESTING=1; mkdir -p "$TARGET"; TARGET="$(cd "$TARGET" && pwd)"; else TARGET="$HOME/.hammerspoon"; fi

ok()   { echo "✓ $*"; }
fail() { echo "✗ $*"; }

# ---------------------------------------------------------------- checks
problems=0
if [ -d /Applications/Hammerspoon.app ] || [ -d "$HOME/Applications/Hammerspoon.app" ] || \
   [ -n "$(mdfind "kMDItemCFBundleIdentifier == 'org.hammerspoon.Hammerspoon'" 2>/dev/null | head -1)" ]; then
  ok "Hammerspoon is installed"
else
  fail "Hammerspoon isn't installed."
  echo "    Get it free from https://www.hammerspoon.org (Download, unzip, drag Hammerspoon to Applications),"
  echo "    or run: brew install --cask hammerspoon"
  problems=1
fi

ORCA=""
for c in "/Applications/Orca.app/Contents/Resources/bin/orca" "$HOME/Applications/Orca.app/Contents/Resources/bin/orca" "$(command -v orca 2>/dev/null || true)"; do
  if [ -n "$c" ] && [ -x "$c" ]; then ORCA="$c"; break; fi
done
if [ -n "$ORCA" ]; then
  ok "Orca is installed ($ORCA)"
else
  fail "Orca isn't installed (couldn't find the orca command)."
  echo "    Install the Orca app, put it in Applications, open it once and sign in. Then run this again."
  problems=1
fi

if [ "$problems" = 1 ] && [ "$FORCE" = 0 ]; then
  echo; echo "Fix the above, then run this again. (Or add --force to install anyway.)"; exit 1
fi

# ---------------------------------------------------------------- persona
for f in persona.json avatar.png lines.txt; do
  [ -f "$PERSONA/$f" ] || { fail "$PERSONA is missing $f. Start from a copy of personas/_template."; exit 1; }
done
read_json() { /usr/bin/python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get(sys.argv[2]) or "")' "$PERSONA/persona.json" "$1"; }
if ! /usr/bin/python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$PERSONA/persona.json" 2>/dev/null; then
  fail "persona.json has a typo (it isn't valid JSON). Check for a missing comma or quote:"
  /usr/bin/python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$PERSONA/persona.json" 2>&1 | tail -1 | sed 's/^/    /'
  exit 1
fi
ID="$(read_json id)"; [ -n "$ID" ] || ID="$(basename "$PERSONA")"
NAME="$(read_json name)"; BOT="$(read_json orca_bot)"
[ -n "$BOT_OVERRIDE" ] && BOT="$BOT_OVERRIDE"
if ! [[ "$ID" =~ ^[a-z0-9_-]+$ ]]; then fail "persona.json \"id\" must be lowercase letters, numbers, - or _ (got: $ID)"; exit 1; fi
if [[ "$NAME$BOT" == *"CHANGE ME"* ]] || [ -z "$BOT" ]; then
  fail "persona.json still has CHANGE ME in \"name\" or \"orca_bot\". Set them to your familiar's name and your Orca bot's exact name."
  exit 1
fi
ok "Persona: $NAME (id $ID), talks to the Orca bot \"$BOT\""

if [ -n "$ORCA" ] && [ "$TESTING" = 0 ]; then
  if "$ORCA" bot chats --bot "$BOT" --json >/dev/null 2>&1; then ok "Found the Orca bot \"$BOT\""
  else echo "! Couldn't reach the Orca bot \"$BOT\" right now. Make sure Orca is open and the name in persona.json matches exactly."; fi
fi

# ---------------------------------------------------------------- copy
DEST="$TARGET/familiar"
mkdir -p "$DEST/core" "$DEST/personas"
cp "$HERE/core/familiar.lua" "$HERE/core/familiar_tasks.lua" "$HERE/core/status.py" "$HERE/core/tasks.py" "$DEST/core/"
rm -rf "$DEST/personas/$ID"
mkdir -p "$DEST/personas/$ID"
cp -R "$PERSONA/." "$DEST/personas/$ID/"
if [ -n "$TASKS_FILE" ]; then
  case "$TASKS_FILE" in "~/"*) TASKS_FILE="$HOME/${TASKS_FILE#\~/}" ;; /*) ;; *) TASKS_FILE="$(pwd)/$TASKS_FILE" ;; esac
fi
if [ -n "$BOT_OVERRIDE" ] || [ -n "$TASKS_FILE" ]; then
  /usr/bin/python3 - "$DEST/personas/$ID/persona.json" "$BOT_OVERRIDE" "$TASKS_FILE" <<'PY'
import json, sys
p, bot, tasks_file = sys.argv[1], sys.argv[2], sys.argv[3]
d = json.load(open(p, encoding="utf-8"))
if bot:
    d["orca_bot"] = bot
if tasks_file:
    t = d.get("tasks")
    if not isinstance(t, dict):
        t = d["tasks"] = {}
    t["file"] = tasks_file
with open(p, "w", encoding="utf-8") as fh:
    json.dump(d, fh, indent=2, ensure_ascii=False)
    fh.write("\n")
PY
fi
ok "Copied Familiar to $DEST"
TASKS_SHOWN="$(/usr/bin/python3 -c 'import json,os,sys; d=json.load(open(sys.argv[1])); t=d.get("tasks") or {}; f=(t.get("file") or "").strip(); print("off" if t.get("panel") is False else (os.path.expanduser(f) if f.startswith("~/") or f.startswith("/") else os.path.join(os.path.expanduser("~/.familiar"), sys.argv[2], f or "tasks.json")))' "$DEST/personas/$ID/persona.json" "$ID")"
if [ "$TASKS_SHOWN" = off ]; then ok "Tasks panel is off (tasks.panel is false)"
else
  ok "Tasks file: $TASKS_SHOWN$([ -f "$TASKS_SHOWN" ] || echo " (will be created on first use)")"
fi

# ---------------------------------------------------------------- init.lua
INIT="$TARGET/init.lua"
if [ -f "$INIT" ]; then
  if grep -qF -- "$MARKER" "$INIT"; then
    ok "Replacing the init.lua an earlier Familiar install wrote"
  else
    BACKUP="$INIT.familiar-backup-$(date +%Y%m%d-%H%M%S)"
    cp "$INIT" "$BACKUP"
    ok "Backed up your existing init.lua to $(basename "$BACKUP")"
  fi
fi
lua_str() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
cat > "$INIT" <<EOF
$MARKER on $(date "+%Y-%m-%d %H:%M"). Run uninstall.sh to put your old init.lua back.
require("hs.ipc")
local root = "$(lua_str "$DEST")"
package.path = root .. "/core/?.lua;" .. package.path
familiar = require("familiar")
familiar.start({
  persona = root .. "/personas/$(lua_str "$ID")",
  core = root .. "/core",
  orca = "$(lua_str "$ORCA")",
})
EOF
ok "Wrote $INIT"

# ---------------------------------------------------------------- launcher app
# ~/Applications/<Name>.app: opening it shows the familiar (and starts Hammerspoon if needed)
# without popping up the Hammerspoon Console. A different app already there is backed up first;
# uninstall.sh puts it back.
if [ "$TESTING" = 1 ]; then APPS="$TARGET/Applications"; LBACK="$TARGET/familiar-launcher-backups"
else APPS="$HOME/Applications"; LBACK="$HOME/.familiar/launcher-backups"; fi
if [ "$LAUNCHER" = 1 ]; then
  APPNAME="$(printf '%s' "$NAME" | tr '/:' '--')"; [ -n "$APPNAME" ] || APPNAME="$ID"
  APP="$APPS/$APPNAME.app"
  mkdir -p "$APPS"
  if [ -e "$APP" ]; then
    if /usr/libexec/PlistBuddy -c "Print :FamiliarLauncher" "$APP/Contents/Info.plist" >/dev/null 2>&1; then
      rm -rf "$APP"
    else
      mkdir -p "$LBACK"
      LB="$LBACK/$APPNAME.app"
      [ -e "$LB" ] && LB="$LBACK/$APPNAME.app.$(date +%Y%m%d-%H%M%S)"   # never overwrite an older backup
      mv "$APP" "$LB"
      ok "Moved your existing $APPNAME.app to $LB (uninstall.sh puts it back)"
    fi
  fi
  WORK="$(mktemp -d)"
  if osacompile -o "$WORK/$APPNAME.app" -e 'do shell script "open -g \"hammerspoon://familiar-show\""' >/dev/null 2>&1; then
    PL="$WORK/$APPNAME.app/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Add :FamiliarLauncher bool true" "$PL"
    /usr/libexec/PlistBuddy -c "Add :LSUIElement bool true" "$PL" 2>/dev/null || true   # no Dock icon while it runs
    # the persona avatar as the icon (skipped quietly if sips / iconutil can't do it)
    SET="$WORK/icon.iconset"; mkdir -p "$SET"
    make_iconset() {
      local sz
      for sz in 16 32 128 256 512; do
        sips -z $sz $sz "$PERSONA/avatar.png" --out "$SET/icon_${sz}x${sz}.png" >/dev/null 2>&1 || return 1
        sips -z $((sz * 2)) $((sz * 2)) "$PERSONA/avatar.png" --out "$SET/icon_${sz}x${sz}@2x.png" >/dev/null 2>&1 || return 1
      done
    }
    if make_iconset && iconutil -c icns "$SET" -o "$WORK/$APPNAME.app/Contents/Resources/applet.icns" 2>/dev/null; then
      rm -f "$WORK/$APPNAME.app/Contents/Resources/Assets.car"   # else macOS shows the stock script icon
      /usr/libexec/PlistBuddy -c "Delete :CFBundleIconName" "$PL" 2>/dev/null || true
    fi
    codesign --force --sign - "$WORK/$APPNAME.app" >/dev/null 2>&1 || true
    mv "$WORK/$APPNAME.app" "$APP"
    touch "$APP"
    ok "Made $APP (opens $NAME without the Hammerspoon Console)"
  else
    echo "! Couldn't make the $APPNAME.app launcher (osacompile failed). Everything else is installed."
  fi
  rm -rf "$WORK"
fi

echo
if [ "$TESTING" = 1 ]; then
  echo "Test install done in $TARGET. Hammerspoon was not touched."
else
  if pgrep -xq Hammerspoon; then
    # re-opening a running Hammerspoon would pop up its Console until the new config is loaded
    echo "Done. Hammerspoon is already running: click the Hammerspoon icon in the menu bar → Reload Config."
  else
    open -g -a Hammerspoon 2>/dev/null || true
    echo "Done. Hammerspoon is opening."
  fi
  echo "First time? macOS will ask to let Hammerspoon use Accessibility. Say yes (see the README)."
  echo "$NAME should appear in the top-right corner of your screen."
fi
