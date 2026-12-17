#!/bin/bash
# Familiar checks. Touches nothing outside a temp folder (Hammerspoon and your real files are left alone).
#   bash tests/run.sh            run everything
#   SHOTS=dir bash tests/run.sh  also save rendered panel HTML + screenshots (needs Google Chrome) into dir
set -uo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  ✓ $*"; }
bad() { FAIL=$((FAIL + 1)); echo "  ✗ $*"; }
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$d"; else bad "$d"; fi; }
PY=/usr/bin/python3
TASKS="$HERE/core/tasks.py"

echo "Syntax"
check "familiar.lua compiles" luac -p "$HERE/core/familiar.lua"
check "familiar_tasks.lua compiles" luac -p "$HERE/core/familiar_tasks.lua"
check "status.py compiles" $PY -c "import ast,sys; ast.parse(open(sys.argv[1]).read())" "$HERE/core/status.py"
check "tasks.py compiles" $PY -c "import ast,sys; ast.parse(open(sys.argv[1]).read())" "$HERE/core/tasks.py"
check "install.sh / uninstall.sh parse" bash -n "$HERE/install.sh" "$HERE/uninstall.sh"
for p in "$HERE"/personas/*/persona.json; do check "$(basename "$(dirname "$p")")/persona.json is valid JSON" $PY -c "import json,sys; json.load(open(sys.argv[1]))" "$p"; done
check "medusa tasks.file is empty in the repo (generic)" $PY -c "import json,sys; assert json.load(open(sys.argv[1]))['tasks']['file']==''" "$HERE/personas/medusa/persona.json"
check "no persona names hard-coded in core" bash -c "! grep -niE 'medusa|tablet' '$HERE/core/familiar.lua' '$HERE/core/familiar_tasks.lua' '$HERE/core/status.py' '$HERE/core/tasks.py'"

echo "Lua helpers (plain lua, no Hammerspoon)"
check "lines.txt groups parse" lua -e "
  package.path='$HERE/core/?.lua;'..package.path
  local M=require('familiar'); local L=M.readLines('$HERE/personas/medusa/lines.txt')
  assert(#L.idle>5 and L.kinds['needs you'] and #L.kinds['needs you']>0)"
check "tasks path: empty -> ~/.familiar/<id>/tasks.json, ~ expands, absolute kept" lua -e "
  package.path='$HERE/core/?.lua;'..package.path
  local T=require('familiar_tasks'); local h=os.getenv('HOME')
  assert(T.resolvePath({file=''},'pip')==h..'/.familiar/pip/tasks.json')
  assert(T.resolvePath({file='~/x/t.json'},'pip')==h..'/x/t.json')
  assert(T.resolvePath({file='/a/b.json'},'pip')=='/a/b.json')
  assert(T.resolvePath(nil,'pip')==h..'/.familiar/pip/tasks.json')"

echo "Launcher support in core (no Hammerspoon Console on open, hammerspoon://familiar-show)"
check "start() turns off the console-on-Dock-click" grep -q 'hs.openConsoleOnDockClick(false)' "$HERE/core/familiar.lua"
check "start() binds the familiar-show URL event" grep -q 'hs.urlevent.bind(M.URL_EVENT' "$HERE/core/familiar.lua"
check "showFromURL shows every familiar, or only ?id=" lua -e "
  package.path='$HERE/core/?.lua;'..package.path
  local M=require('familiar'); assert(M.URL_EVENT=='familiar-show')
  local n={}; local function inst(id) return {show=function() n[id]=(n[id] or 0)+1 end} end
  M.instances={a=inst('a'), b=inst('b')}
  M.showFromURL({}); assert(n.a==1 and n.b==1)
  M.showFromURL({id='b'}); assert(n.a==1 and n.b==2)
  M.showFromURL(nil); assert(n.a==2 and n.b==3)"

echo "Bubble groups and phrases (every pop-up the engine can say)"
GROUPS_PY='
import re, sys
def groups(p):
    g = []
    for l in open(p, encoding="utf-8"):
        l = l.strip()
        if re.match(r"^\[.*\]$", l): g.append(l[1:-1].strip().lower())
    return g
def lines(p):
    out, cur = {}, "idle"
    for l in open(p, encoding="utf-8"):
        l = l.strip()
        if not l or l.startswith("#"): continue
        if re.match(r"^\[.*\]$", l): cur = l[1:-1].strip().lower(); out.setdefault(cur, []); continue
        out.setdefault(cur, []).append(l)
    return out
'
CORE_GROUPS="idle|needs you|new result|done|task done|hello"
check "template lines.txt has every group with a note above it" $PY -c "$GROUPS_PY
src=open(sys.argv[1]).read().splitlines()
need='$CORE_GROUPS'.split('|')
assert groups(sys.argv[1])[:len(need)]==need, groups(sys.argv[1])
for i,l in enumerate(src):
    if l.strip().strip('[]').lower() in need and l.startswith('['): assert src[i-1].startswith('#'), l
assert '# [title:' in open(sys.argv[1]).read() and '# [at ' in open(sys.argv[1]).read()" "$HERE/personas/_template/lines.txt"
check "medusa has [task done] and [hello] lines" $PY -c "$GROUPS_PY
L=lines(sys.argv[1]); assert len(L.get('task done',[]))>=4 and len(L.get('hello',[]))>=4" "$HERE/personas/medusa/lines.txt"
for ex in cozy calm playful; do
  check "examples/lines/$ex.txt fills every group, a title and timed lines, all under 60 chars" $PY -c "$GROUPS_PY
L=lines(sys.argv[1])
for g in '$CORE_GROUPS'.split('|'): assert len(L.get(g,[]))>=5, g
assert any(k.startswith('title:') and L[k] for k in L) and sum(1 for k in L if k.startswith('at ') and L[k])>=4
long=[l for v in L.values() for l in v if len(l)>60]; assert not long, long
assert not any('CHANGE ME' in l for v in L.values() for l in v)" "$HERE/examples/lines/$ex.txt"
  check "examples/lines/$ex.txt parses in the engine" lua -e "
    package.path='$HERE/core/?.lua;'..package.path
    local L=require('familiar').readLines('$HERE/examples/lines/$ex.txt')
    assert(#L.idle>=10 and #L.kinds['task done']>=5 and #L.kinds['hello']>=5 and #L.timed>=4 and #L.titles>=1)"
done
check "examples are not sarcastic Medusa copies (no snakes, no stone)" bash -c "! grep -qiE 'snake|stone|medusa|mortal' '$HERE'/examples/lines/*.txt"
# every phrase key the engine reads, from the code itself
PH_KEYS="$(grep -ohE "phrase\(['\"][a-z_]+['\"]|PH\.get\(['\"][a-z_]+['\"]" "$HERE"/core/*.lua "$HERE"/core/*.py | sed -E "s/.*\(['\"]//; s/['\"]$//" | sort -u | tr '\n' ' ')"
check "engine reads at least 16 phrase keys (found: $PH_KEYS)" test "$(echo $PH_KEYS | wc -w | tr -d ' ')" -ge 16
for p in _template medusa; do
  check "$p/persona.json has every phrase the engine reads, each with a _note" $PY -c "
import json,sys; ph=json.load(open(sys.argv[1]))['phrases']
for k in sys.argv[2].split():
    assert ph.get(k), 'missing '+k
    assert ph.get('_'+k), 'no note for '+k" "$HERE/personas/$p/persona.json" "$PH_KEYS"
done
check "examples/lines/README.md phrase sets cover every key" $PY -c "
import json,re,sys
blocks=re.findall(r'\`\`\`json\n(.*?)\`\`\`', open(sys.argv[1]).read(), re.S); assert len(blocks)==3
for b in blocks:
    ph=json.loads('{'+b+'}')['phrases']
    for k in sys.argv[2].split(): assert ph.get(k), k" "$HERE/examples/lines/README.md" "$PH_KEYS"
check "README interview asks for every phrase key and every group" $PY -c "
import sys; s=open(sys.argv[1]).read(); a=s.index('### (a) Personality'); b=s.index('### (b) Look'); s=s[a:b]
for k in sys.argv[2].split(): assert '\"'+k+'\"' in s, k
for g in ['[idle]','[needs you]','[new result]','[done]','[task done]','[hello]','[title:','[at ']: assert g in s, g
assert 'never default to sarcasm' in s and 'Cozy and encouraging' in s and 'like Medusa' in s" "$HERE/README.md" "$PH_KEYS"

echo "[task done] and [hello] in the engine"
check "throttle: once per 2 minutes" lua -e "
  package.path='$HERE/core/?.lua;'..package.path
  local M=require('familiar'); assert(M.TASK_DONE_GAP==120)
  local g=M.throttle(M.TASK_DONE_GAP)
  assert(g(1000)==true and g(1050)==false and g(1119)==false and g(1120)==true and g(1121)==false)"
check "ticking a task (done=true) calls onTaskDone; un-ticking doesn't" grep -q 'apply(b, (b.done and ctx.onTaskDone) and ctx.onTaskDone or nil)' "$HERE/core/familiar_tasks.lua"
check "familiar.lua passes onTaskDone and gates it (quiet, hidden, busy, quiet apps)" bash -c "grep -q 'onTaskDone = taskDone' '$HERE/core/familiar.lua' && grep -q 'taskDoneGate(hs.timer.secondsSinceEpoch())' '$HERE/core/familiar.lua' && grep -q 'not quiet and not appQuiet()' '$HERE/core/familiar.lua'"
check "launcher URL and hide/show hotkey both say [hello]" bash -c "grep -q 'I.show = function() showAll(); hello() end' '$HERE/core/familiar.lua' && grep -q 'if icon:isShowing() then hideAll() else I.show() end' '$HERE/core/familiar.lua'"

echo "status.py with a stubbed orca"
cat > "$TMP/orca" <<'EOF'
#!/bin/bash
now=$(($(date +%s) * 1000))
case "$1 $2" in
  "bot list") echo '{"result":{"bots":[{"name":"Medusa"}]}}' ;;
  "bot chats") echo "{\"result\":{\"chats\":[{\"id\":\"c1\",\"home\":true,\"title\":\"Home\",\"lastActivityAt\":$now,\"lastSaid\":\"It's done </script><b>x</b>\"},{\"id\":\"c2\",\"title\":\"Quinn's report run 3\",\"lastActivityAt\":$now,\"lastSaid\":\"Found 3 things\"}]}}" ;;
  "bot item") echo '{"result":{"items":[{"title":"Approve O'"'"'Brien'"'"'s plan </script>","status":"needs_you","ask":"Yes or no?"}]}}' ;;
  "worktree ps") echo '{"result":{"worktrees":[]}}' ;;
  *) echo '{"result":{}}' ;;
esac
EOF
chmod +x "$TMP/orca"
ICON="$($PY "$HERE/core/status.py" "$HERE/personas/medusa" "$TMP/orca" icon 0)"
check "icon mode: needs_n=1, state alert" $PY -c "import json,sys; d=json.loads(sys.argv[1]); assert d['needs_n']==1 and d['state']=='alert' and d['ok']" "$ICON"
$PY "$HERE/core/status.py" "$HERE/personas/medusa" "$TMP/orca" open 0 '[{"title":"It'"'"'s </script> done","bot":"Medusa","chat":"c2"}]' > "$TMP/drop.html"
check "dropdown: only one </script> (titles escaped)" test "$(grep -o '</script>' "$TMP/drop.html" | wc -l | tr -d ' ')" = 1
check "dropdown: apostrophes escaped in HTML" grep -q "O&#x27;Brien&#x27;s" "$TMP/drop.html"
check "dropdown: tasks button names the tablet in its tooltip" grep -q "Open Medusa&#x27;s tablet" "$TMP/drop.html"

echo "One indicator: no task badge on the avatar, the count lives on the dropdown button"
check "familiar.lua draws no task badge" bash -c "! grep -qiE 'tasksBadge|tasks_badge|onBadge' '$HERE/core/familiar.lua' '$HERE/core/familiar_tasks.lua'"
check "persona.json files have no badge or url settings for tasks" bash -c "! grep -qE 'tasks_badge|\"url\"' '$HERE'/personas/*/persona.json"
if git -C "$HERE" cat-file -e c56b9bd 2>/dev/null; then
  dot() { awk '/local needsN = info.needs_n/{p=1} p{print} /icon:replaceElements\(els\)/{if(p)exit}'; }
  check "status dot code is exactly as it was before the tasks panel (c56b9bd)" \
    test "$(git -C "$HERE" show c56b9bd:core/familiar.lua | dot)" = "$(dot < "$HERE/core/familiar.lua")"
fi
mkdir -p "$TMP/pc"; cp -R "$HERE/personas/medusa/." "$TMP/pc/"
$PY -c "import json,sys; p=sys.argv[1]; d=json.load(open(p)); d['tasks']['file']=sys.argv[2]; json.dump(d,open(p,'w'))" "$TMP/pc/persona.json" "$TMP/btn-tasks.json"
TODAY="$(date +%Y-%m-%d)"; RECENT="$(date -v-1d +%Y-%m-%dT10:00:00)"
sed -e "s/TODAY/$TODAY/" -e "s/RECENT/$RECENT/" "$HERE/tests/sample_tasks.json" > "$TMP/btn-tasks.json"
$PY "$HERE/core/status.py" "$TMP/pc" "$TMP/orca" open 0 > "$TMP/drop-count.html"
check "dropdown button shows the count: ☑ My tasks · 2 today · 1 overdue" grep -q ">☑ My tasks · 2 today · 1 overdue</button>" "$TMP/drop-count.html"
rm "$TMP/btn-tasks.json"
$PY "$HERE/core/status.py" "$TMP/pc" "$TMP/orca" open 0 > "$TMP/drop-none.html"
check "dropdown button with no tasks file: plain ☑ My tasks, file not created" bash -c "grep -q '>☑ My tasks</button>' '$TMP/drop-none.html' && ! test -e '$TMP/btn-tasks.json'"

echo "tasks.py: data"
TODAY="$(date +%Y-%m-%d)"
RECENT="$(date -v-1d +%Y-%m-%dT10:00:00)"
sed -e "s/TODAY/$TODAY/" -e "s/RECENT/$RECENT/" "$HERE/tests/sample_tasks.json" > "$TMP/sample.json"
cp "$TMP/sample.json" "$TMP/t.json"
OUT="$($PY "$TASKS" load "$TMP/t.json")"
check "load: ok, badge = 2 today + 1 overdue = 3" $PY -c "import json,sys; d=json.loads(sys.argv[1]); assert d['ok'] and d['badge']==3 and d['overdue']==1, d['badge']" "$OUT"
check "load: morning names up to 3 Today tasks in order" $PY -c "import json,sys; d=json.loads(sys.argv[1]); m=d['morning']; assert len(m)==2 and m[0].startswith('Read Riley') and m[1].startswith('Book'), m" "$OUT"
check "load: output has no raw < (safe for evaluateJavaScript)" bash -c "! printf '%s' '$(printf '%s' "$OUT" | tr -d "'")' | grep -q '<'"
check "load: unknown group goes to later, missing id gets a #key" $PY -c "import json,sys; d=json.loads(sys.argv[1]); t=d['tasks'][-1]; assert t['group']=='later' and t['key']=='#7'" "$OUT"

$PY "$TASKS" apply "$TMP/t.json" '{"type":"toggle","key":"m-20261217-01","done":true}' >/dev/null
$PY "$TASKS" apply "$TMP/t.json" '{"type":"add","title":"Call Sam'"'"'s office </script> \"now\""}' >/dev/null
$PY "$TASKS" apply "$TMP/t.json" '{"type":"update","key":"m-20261217-03","fields":{"notes":"my \"notes\" & O'"'"'Hara","due":"2026-12-22","group":"week","createdBy":"hack","id":"hack"}}' >/dev/null
$PY "$TASKS" apply "$TMP/t.json" '{"type":"update","key":"#7","title_check":"No id task","fields":{"notes":"n"}}' >/dev/null
GONE="$($PY "$TASKS" apply "$TMP/t.json" '{"type":"toggle","key":"m-nope","done":true}')"
check "apply: unknown id is reported, nothing else changes" $PY -c "import json,sys; d=json.loads(sys.argv[1]); assert 'flash' in d" "$GONE"
check "apply: keeps unknown fields and key order, updates the file" $PY - "$TMP/sample.json" "$TMP/t.json" <<'EOF'
import json, sys
a = json.load(open(sys.argv[1])); b = json.load(open(sys.argv[2]))
assert list(a) == list(b) and b["extra_top"] == {"keep": True} and b["updated"] != a["updated"]
for x, y in zip(a["tasks"], b["tasks"]):
    assert list(y)[:len(x)] == list(x), (list(x), list(y))
t1, t3, t8, new = b["tasks"][0], b["tasks"][2], b["tasks"][7], b["tasks"][8]
assert t1["done"] is True and t1["doneAt"] and t1["zzz_unknown"] == [1, 2]
assert t3["notes"] == 'my "notes" & O\'Hara' and t3["due"] == "2026-12-22" and t3["dueLabel"] == "" and t3["group"] == "week"
assert t3["createdBy"] == "medusa" and t3["id"] == "m-20261217-03"   # not editable
assert t8["notes"] == "n"
assert new["title"] == 'Call Sam\'s office </script> "now"' and new["group"] == "today" and new["createdBy"] == "owner"
assert new["id"].startswith("u-") and new["id"] != "u-20261217-01" and new["order"] == 30
assert list(new) == ["id","title","group","due","dueLabel","why","who","source","notes","done","doneAt","createdBy","order"]
EOF
echo "tasks.py: delete (tombstone) and undo"
cp "$TMP/sample.json" "$TMP/d.json"
OUT="$($PY "$TASKS" apply "$TMP/d.json" '{"type":"delete","key":"u-20261217-01"}')"
check "delete: hidden from the list, today count drops 2 -> 1, badge 3 -> 2" $PY -c "import json,sys; d=json.loads(sys.argv[1]); assert all(t['key']!='u-20261217-01' for t in d['tasks']) and d['badge']==2" "$OUT"
check "delete: not in the morning bubble" $PY -c "import json,sys; d=json.loads(sys.argv[1]); assert not any(m.startswith('Book a desk') for m in d['morning']), d['morning']" "$OUT"
check "delete: stays in the file with deleted:true and deletedAt, other fields kept" $PY -c "
import json,sys; d=json.load(open(sys.argv[1])); t=[x for x in d['tasks'] if x.get('id')=='u-20261217-01'][0]
assert t['deleted'] is True and t['deletedAt'][:4].isdigit() and t['title']=='Book a desk for Thursday' and list(t)[-2:]==['deleted','deletedAt']
assert len(d['tasks'])==8" "$TMP/d.json"
OUT="$($PY "$TASKS" apply "$TMP/d.json" '{"type":"delete","key":"m-20261217-02"}')"
check "delete a bot task that's overdue: overdue count 1 -> 0" $PY -c "import json,sys; d=json.loads(sys.argv[1]); assert d['overdue']==0 and d['badge']==1" "$OUT"
$PY "$TASKS" apply "$TMP/d.json" '{"type":"delete","key":"#7","title_check":"No id task"}' >/dev/null
check "delete an id-less task by its #key" $PY -c "import json,sys; d=json.load(open(sys.argv[1])); assert d['tasks'][7].get('deleted') is True" "$TMP/d.json"
mkdir -p "$TMP/pd"; cp -R "$HERE/personas/medusa/." "$TMP/pd/"
$PY -c "import json,sys; p=sys.argv[1]; d=json.load(open(p)); d['tasks']['file']=sys.argv[2]; json.dump(d,open(p,'w'))" "$TMP/pd/persona.json" "$TMP/d.json"
check "delete: dropdown count excludes deleted tasks (· 1 today, no overdue)" bash -c "$PY '$HERE/core/status.py' '$TMP/pd' '$TMP/orca' open 0 | grep -q '>☑ My tasks · 1 today</button>'"
OUT="$($PY "$TASKS" apply "$TMP/d.json" '{"type":"undelete","key":"u-20261217-01"}')"
check "undo: the task is back and counted again" $PY -c "import json,sys; d=json.loads(sys.argv[1]); assert any(t['key']=='u-20261217-01' for t in d['tasks']) and d['badge']==2" "$OUT"
check "undo: deleted/deletedAt removed, key order as before" $PY -c "
import json,sys; a=json.load(open(sys.argv[1])); b=json.load(open(sys.argv[2]))
x=[t for t in a['tasks'] if t.get('id')=='u-20261217-01'][0]; y=[t for t in b['tasks'] if t.get('id')=='u-20261217-01'][0]
assert x==y and list(x)==list(y)" "$TMP/sample.json" "$TMP/d.json"
check "apply: no temp files left behind" bash -c "! ls -A '$TMP' | grep -q '^\.tasks-'"

echo "tasks.py: missing and broken files"
OUT="$($PY "$TASKS" load "$TMP/new/dir/tasks.json")"
check "missing file: created with an empty list" $PY -c "import json,sys; d=json.load(open(sys.argv[1])); assert d['version']==1 and d['tasks']==[]" "$TMP/new/dir/tasks.json"
check "missing file: readable by others like a normal file (0644)" test "$(stat -f %Lp "$TMP/new/dir/tasks.json")" = "$(printf '%o' $((0666 & ~$(umask))))"
printf '{"version":1,"tasks":[{"id":"m-1","title":"half' > "$TMP/broken.json"
SUM_BEFORE="$(shasum "$TMP/broken.json")"
OUT="$($PY "$TASKS" load "$TMP/broken.json")"
check "broken JSON: load reports an error" $PY -c "import json,sys; d=json.loads(sys.argv[1]); assert not d['ok'] and 'valid JSON' in d['error'] and d['badge']==0" "$OUT"
$PY "$TASKS" apply "$TMP/broken.json" '{"type":"add","title":"x"}' >/dev/null
$PY "$TASKS" apply "$TMP/broken.json" '{"type":"toggle","key":"m-1","done":true}' >/dev/null
check "broken JSON: never overwritten" test "$SUM_BEFORE" = "$(shasum "$TMP/broken.json")"
echo '[1,2]' > "$TMP/wrong.json"
OUT="$($PY "$TASKS" load "$TMP/wrong.json")"
check "wrong shape: error reported" $PY -c "import json,sys; d=json.loads(sys.argv[1]); assert not d['ok']" "$OUT"
check "wrong shape: file kept" test "$(cat "$TMP/wrong.json")" = "[1,2]"

echo "tasks.py: panel page"
for m in compact big; do
  $PY "$TASKS" page "$HERE/personas/medusa" "$TMP/t.json" $m > "$TMP/$m.html"
  check "$m page: exactly one </script> (titles can't break out)" test "$(grep -o '</script>' "$TMP/$m.html" | wc -l | tr -d ' ')" = 1
  check "$m page: Medusa's colors and title" bash -c "grep -q -- '--bg:#1f2126' '$TMP/$m.html' && grep -q \"Medusa\\\\\\\\u0027s tablet\\|Medusa's tablet\" '$TMP/$m.html'"
done
$PY "$TASKS" page "$HERE/personas/medusa" "$TMP/broken.json" compact > "$TMP/broken.html"
check "broken page: shows the error row, add box disabled" grep -q "valid JSON" "$TMP/broken.html"
node -e "
const fs=require('fs');
for (const f of process.argv.slice(1)) {
  const h=fs.readFileSync(f,'utf8'); const s=h.slice(h.indexOf('<script>')+8, h.lastIndexOf('</script>'));
  new Function(s);  // syntax check of the panel script
}" "$TMP/compact.html" "$TMP/big.html" "$TMP/broken.html" && ok "panel scripts parse (node)" || bad "panel scripts parse (node)"

CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
if [ -x "$CHROME" ]; then
  render() { # file w h out.png extra_js
    local src="$1" w="$2" h="$3" png="$4" extra="${5:-}"
    local f="$TMP/r-$(basename "$png" .png).html"
    $PY - "$src" "$f" "$extra" "$w" "$h" <<'EOF'
import sys
h = open(sys.argv[1], encoding="utf-8").read()
# headless Chrome won't make a window narrower than 500px, so pin the page to the panel's real size
w, hh = int(sys.argv[4]), int(sys.argv[5])
inject = f"<style>body{{position:relative;width:{w}px;height:{hh}px;margin-left:{max(0, (500 - w) // 2)}px}}</style>" + "<script>window.__errs=[];window.onerror=(m)=>{document.title='JSERR '+m};window.alert=()=>{document.title='ALERT'};" + sys.argv[3] + "</script>"
i = h.rfind("</body>")
open(sys.argv[2], "w", encoding="utf-8").write(h[:i] + inject + h[i:])
EOF
    "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=2 --window-size="$(( w < 500 ? 500 : w )),$h" \
      --screenshot="$png" "file://$f" >/dev/null 2>&1
    [ "$w" -lt 500 ] && sips -c $((h * 2)) $((w * 2)) "$png" >/dev/null 2>&1   # centered crop back to the panel
    "$CHROME" --headless=new --disable-gpu --dump-dom "file://$f" 2>/dev/null
  }
  SH="${SHOTS:-$TMP/shots}"; mkdir -p "$SH"
  DOM="$(render "$TMP/compact.html" 340 500 "$SH/tasks-compact.png" "const r=document.querySelector('[data-k=\"m-20261217-03\"] .tt'); r&&r.click();")"
  check "compact render: no JS error, no injected alert" bash -c "! printf '%s' \"\$1\" | grep -q '<title>JSERR\|<title>ALERT'" _ "$DOM"
  check "compact render: groups and rows drawn" bash -c "printf '%s' \"\$1\" | grep -q 'Waiting on others' && printf '%s' \"\$1\" | grep -q 'Call Sam'" _ "$DOM"
  check "compact render: expanded row shows why/who/source" bash -c "printf '%s' \"\$1\" | grep -q 'class=\"det\"' && printf '%s' \"\$1\" | grep -q 'Blocks the guide'" _ "$DOM"
  check "compact render: overdue chip" bash -c "printf '%s' \"\$1\" | grep -q 'chip late'" _ "$DOM"
  DOM="$(render "$TMP/big.html" 760 600 "$SH/tasks-big.png" "window.select('m-20261217-03');")"
  check "big render: detail pane with editable notes" bash -c "printf '%s' \"\$1\" | grep -q 'textarea id=\"en\"' && printf '%s' \"\$1\" | grep -q 'O.#39;Hara\|O&#x27;Hara\|O.Hara'" _ "$DOM"
  check "big render: no JS error" bash -c "! printf '%s' \"\$1\" | grep -q '<title>JSERR\|<title>ALERT'" _ "$DOM"
  DOM="$(render "$TMP/compact.html" 340 500 "$TMP/msgs.png" "window.__m=[];window.webkit={messageHandlers:{familiartasks:{postMessage:m=>window.__m.push(m)}}};
    document.querySelector('[data-k=\"u-20261217-01\"] [data-cb]').click();
    document.getElementById('addq').value='Ask O\\'Neil <\\/script>';document.getElementById('addf').requestSubmit();
    document.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape'}));
    const pre=document.createElement('pre');pre.id='msgs';pre.textContent=JSON.stringify(window.__m);document.body.appendChild(pre);")"
  MSGS="$(printf '%s' "$DOM" | $PY -c "import sys,re,html; m=re.search(r'<pre id=\"msgs\">(.*?)</pre>', sys.stdin.read(), re.S); print(html.unescape(m.group(1)) if m else '')")"
  check "panel messages: tick, add and Esc post the right messages (no nulls)" $PY - "$MSGS" <<'EOF'
import json, sys
m = json.loads(sys.argv[1])
assert m[0] == {"type": "toggle", "done": True, "key": "u-20261217-01"}, m[0]
assert m[1] == {"type": "add", "title": "Ask O'Neil </script>"}, m[1]
assert m[2] == {"type": "close"}, m[2]
EOF
  check "big page: close ✕, collapse ⤡ and the what-is-this line in the header" bash -c "grep -q 'id=\"x\"' '$TMP/big.html' && grep -q 'id=\"shrink\"' '$TMP/big.html' && grep -q 'Everything carved so far' '$TMP/big.html'"
  DOM="$(render "$TMP/big.html" 760 600 "$SH/tasks-big-header.png" "window.__m=[];window.webkit={messageHandlers:{familiartasks:{postMessage:m=>window.__m.push(m)}}};
    window.select('m-20261217-03');
    document.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape'}));
    document.getElementById('x').click(); document.getElementById('shrink').click();
    const pre=document.createElement('pre');pre.id='msgs';pre.style.display='none';pre.textContent=JSON.stringify(window.__m);document.body.appendChild(pre);")"
  MSGS="$(printf '%s' "$DOM" | $PY -c "import sys,re,html; m=re.search(r'<pre id=\"msgs\"[^>]*>(.*?)</pre>', sys.stdin.read(), re.S); print(html.unescape(m.group(1)) if m else '')")"
  check "big view: Esc and ✕ close it, ⤡ goes back to the small panel" $PY - "$MSGS" <<'EOF'
import json, sys
m = json.loads(sys.argv[1])
assert [x["type"] for x in m] == ["closebig", "closebig", "collapse"], m
assert m[0]["key"] == "m-20261217-03"
EOF
  check "big view header is visible in the render" bash -c "printf '%s' \"\$1\" | grep -q 'class=\"about\" id=\"about\">Everything carved so far'" _ "$DOM"
  render "$TMP/drop-count.html" 320 460 "$SH/dropdown-button.png" "" >/dev/null
  if [ -n "${SHOTS:-}" ]; then cp "$TMP/drop-count.html" "$SH/dropdown.html"; fi
  DOM="$(render "$TMP/compact.html" 340 500 "$SH/tasks-delete-undo.png" "window.__m=[];window.webkit={messageHandlers:{familiartasks:{postMessage:m=>window.__m.push(m)}}};
    document.querySelector('[data-k=\"u-20261217-01\"]').dispatchEvent(new MouseEvent('mouseover',{bubbles:true}));
    document.querySelector('[data-k=\"u-20261217-01\"] [data-del]').click();
    window.__gone=!document.querySelector('[data-k=\"u-20261217-01\"]');
    window.__toast=getComputedStyle(document.getElementById('toast')).display;
    const pre=document.createElement('pre');pre.id='msgs';pre.style.display='none';pre.textContent=JSON.stringify({m:window.__m,gone:window.__gone,toast:window.__toast,txt:document.getElementById('toastt').textContent});document.body.appendChild(pre);
    setTimeout(()=>{},0);")"
  MSGS="$(printf '%s' "$DOM" | $PY -c "import sys,re,html; m=re.search(r'<pre id=\"msgs\"[^>]*>(.*?)</pre>', sys.stdin.read(), re.S); print(html.unescape(m.group(1)) if m else '')")"
  check "compact trash icon: posts delete, hides the row, shows the Undo toast" $PY - "$MSGS" <<'EOF'
import json, sys
r = json.loads(sys.argv[1])
assert r["m"] == [{"type": "delete", "key": "u-20261217-01"}], r["m"]
assert r["gone"] is True and r["toast"] == "flex" and "Book a desk" in r["txt"], r
EOF
  DOM="$(render "$TMP/big.html" 760 600 "$TMP/del-big.png" "window.__m=[];window.webkit={messageHandlers:{familiartasks:{postMessage:m=>window.__m.push(m)}}};
    window.select('m-20261217-03'); document.getElementById('edel').click(); document.getElementById('undo').click();
    const pre=document.createElement('pre');pre.id='msgs';pre.style.display='none';pre.textContent=JSON.stringify({m:window.__m,toast:getComputedStyle(document.getElementById('toast')).display});document.body.appendChild(pre);")"
  MSGS="$(printf '%s' "$DOM" | $PY -c "import sys,re,html; m=re.search(r'<pre id=\"msgs\"[^>]*>(.*?)</pre>', sys.stdin.read(), re.S); print(html.unescape(m.group(1)) if m else '')")"
  check "big view Delete button, then Undo: posts delete then undelete, toast hides" $PY - "$MSGS" <<'EOF'
import json, sys
r = json.loads(sys.argv[1])
assert [x["type"] for x in r["m"]] == ["delete", "undelete"] and all(x["key"] == "m-20261217-03" for x in r["m"]), r
assert r["toast"] == "none", r
EOF
  DOM="$(render "$TMP/broken.html" 340 500 "$SH/tasks-broken.png" "")"
  check "broken render: error row, add box disabled" bash -c "printf '%s' \"\$1\" | grep -q 'class=\"err\"' && printf '%s' \"\$1\" | grep -q 'id=\"addq\" autocomplete=\"off\" disabled'" _ "$DOM"
  if [ -n "${SHOTS:-}" ]; then cp "$TMP/compact.html" "$SH/tasks-compact.html"; cp "$TMP/big.html" "$SH/tasks-big.html"; cp "$TMP/broken.html" "$SH/tasks-broken.html"; fi
else
  echo "  (Google Chrome not found: skipped render checks)"
fi

echo "install.sh / uninstall.sh into a temp target"
T="$TMP/hs"; mkdir -p "$T/medusa_widget"
printf -- '-- my old widget\nrequire("hs.ipc")\n' > "$T/init.lua"; echo "old" > "$T/medusa_widget/status.py"
OLD_SUM="$(shasum "$T/init.lua" | cut -d' ' -f1)"; W_SUM="$(find "$T/medusa_widget" -type f -exec shasum {} \; | sort)"
bash "$HERE/install.sh" "$HERE/personas/medusa" --bot "Medusa" --tasks-file "~/somewhere/tasks.json" --target "$T" --force > "$TMP/install.log" 2>&1
check "install: succeeded" grep -q "Test install done" "$TMP/install.log"
check "install: backed up the old init.lua" bash -c "ls '$T'/init.lua.familiar-backup-* >/dev/null"
check "install: medusa_widget untouched" test "$W_SUM" = "$(find "$T/medusa_widget" -type f -exec shasum {} \; | sort)"
check "install: tasks.file set in the installed persona only" $PY -c "import json,sys,os; d=json.load(open(sys.argv[1])); assert d['tasks']['file']==os.path.expanduser('~/somewhere/tasks.json'), d['tasks']" "$T/familiar/personas/medusa/persona.json"
check "install: repo persona unchanged" $PY -c "import json,sys; assert json.load(open(sys.argv[1]))['tasks']['file']==''" "$HERE/personas/medusa/persona.json"
check "install: all core files copied" bash -c "for f in familiar.lua familiar_tasks.lua status.py tasks.py; do test -f '$T/familiar/core/'\$f || exit 1; done"
check "install: new init.lua compiles" luac -p "$T/init.lua"
bash "$HERE/install.sh" "$HERE/personas/medusa" --target "$T" --force > /dev/null 2>&1
check "reinstall: no second backup" test "$(ls "$T"/init.lua.familiar-backup-* | wc -l | tr -d ' ')" = 1
echo "launcher app"
A="$T/Applications"; LB="$T/familiar-launcher-backups"
check "install: launcher Medusa.app made" test -x "$A/Medusa.app/Contents/MacOS/applet"
check "install: launcher is marked as Familiar's" /usr/libexec/PlistBuddy -c "Print :FamiliarLauncher" "$A/Medusa.app/Contents/Info.plist"
check "install: launcher opens hammerspoon://familiar-show in the background" bash -c "osadecompile '$A/Medusa.app/Contents/Resources/Scripts/main.scpt' | grep -qF 'open -g \\\"hammerspoon://familiar-show\\\"'"
check "install: launcher uses the avatar as its icon" bash -c "test -s '$A/Medusa.app/Contents/Resources/applet.icns' && ! test -e '$A/Medusa.app/Contents/Resources/Assets.car' && ! /usr/libexec/PlistBuddy -c 'Print :CFBundleIconName' '$A/Medusa.app/Contents/Info.plist' 2>/dev/null"
check "install: launcher signature is valid" codesign --verify "$A/Medusa.app"
check "install: no launcher backup when nothing was there" bash -c "! ls '$LB'/*.app >/dev/null 2>&1"
bash "$HERE/uninstall.sh" --target "$T" > /dev/null 2>&1
check "uninstall: launcher removed" bash -c "! test -e '$A/Medusa.app'"
bash "$HERE/install.sh" "$HERE/personas/medusa" --target "$T" --force > /dev/null 2>&1
rm -rf "$A/Medusa.app"; osacompile -o "$A/Medusa.app" -e 'tell application "Hammerspoon" to launch' >/dev/null 2>&1
echo mine > "$A/Medusa.app/Contents/Resources/mine.txt"
MINE_SUM="$(find "$A/Medusa.app" -type f -exec shasum {} \; | sort)"
bash "$HERE/install.sh" "$HERE/personas/medusa" --target "$T" --force > "$TMP/install2.log" 2>&1
check "install over someone else's Medusa.app: it's moved to the backups folder" test "$MINE_SUM" = "$(cd "$LB" && find "Medusa.app" -type f -exec shasum {} \; | sed "s|  Medusa.app|  $A/Medusa.app|" | sort)"
check "install over someone else's Medusa.app: the launcher replaces it" /usr/libexec/PlistBuddy -c "Print :FamiliarLauncher" "$A/Medusa.app/Contents/Info.plist"
bash "$HERE/install.sh" "$HERE/personas/medusa" --target "$T" --force > /dev/null 2>&1
check "reinstall: launcher replaced in place, still one backup" test "$(ls -d "$LB"/* | wc -l | tr -d ' ')" = 1
bash "$HERE/install.sh" "$HERE/personas/medusa" --target "$T" --force --no-launcher > /dev/null 2>&1
check "--no-launcher: leaves the launcher alone" test -d "$A/Medusa.app"
bash "$HERE/uninstall.sh" --target "$T" > /dev/null 2>&1
check "uninstall: your old Medusa.app is back, byte for byte" test "$MINE_SUM" = "$(find "$A/Medusa.app" -type f -exec shasum {} \; | sort)"
check "uninstall: backups folder cleaned up" bash -c "! test -e '$LB'"
check "uninstall: old init.lua restored byte for byte" test "$OLD_SUM" = "$(shasum "$T/init.lua" | cut -d' ' -f1)"
check "uninstall: familiar folder removed, medusa_widget still there" bash -c "! test -e '$T/familiar' && test '$W_SUM' = \"\$(find '$T/medusa_widget' -type f -exec shasum {} \; | sort)\""

echo
echo "$PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
