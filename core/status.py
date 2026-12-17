#!/usr/bin/env python3
"""Familiar: reads what's going on in Orca (read only) and builds the dropdown.

argv: persona_dir orca_cli mode(icon|open) last_seen_ms [finished_json]
  icon -> prints JSON for the avatar (state, dot counts, new events)
  open -> prints the dropdown page (HTML)
Everything about the character comes from <persona_dir>/persona.json.
"""
import html
import json
import os
import subprocess
import sys
import time

PDIR = sys.argv[1] if len(sys.argv) > 1 else "."
O = sys.argv[2] if len(sys.argv) > 2 else "orca"
MODE = sys.argv[3] if len(sys.argv) > 3 else "icon"
SEEN = int(sys.argv[4]) if len(sys.argv) > 4 and sys.argv[4].isdigit() else 0
try:
    FINISHED = json.loads(sys.argv[5]) if len(sys.argv) > 5 else []
except Exception:
    FINISHED = []

try:
    with open(os.path.join(PDIR, "persona.json"), encoding="utf-8") as fh:
        P = json.load(fh)
except Exception:
    P = {}
NAME = P.get("name") or os.path.basename(os.path.abspath(PDIR))
BOT = P.get("orca_bot") or NAME
SHOW_OTHERS = P.get("show_other_bots", True)
C = P.get("colors") or {}
PH = P.get("phrases") or {}
TASKS = P.get("tasks") or {}
HK = P.get("hotkeys") or {}


def phrase(k, default):
    return PH.get(k) or default


NOW = time.time() * 1000
H = 3600 * 1000
# how long things stay on the list
UNREAD_RESULT, READ_RESULT, UPDATED_CHAT, RUNNING_IDLE = 48 * H, 8 * H, 24 * H, 6 * H
e = html.escape


def js(value):
    """Safe to drop inside <script>: JSON, with anything that could end the script escaped."""
    return (json.dumps(value).replace("<", "\\u003c").replace(">", "\\u003e")
            .replace("&", "\\u0026").replace("\u2028", "\\u2028").replace("\u2029", "\\u2029"))


def run(*args):
    try:
        out = subprocess.run([O, *args, "--json"], capture_output=True, text=True, timeout=20).stdout
        return json.loads(out).get("result", {})
    except Exception:
        return None


def ago(ms):
    s = max(0, (NOW - ms) / 1000)
    if s < 60: return "just now"
    if s < 3600: return f"{int(s // 60)}m ago"
    if s < 86400: return f"{int(s // 3600)}h ago"
    return f"{int(s // 86400)}d ago"


def clean(s, n):
    return (s or "").replace("#", "").replace("*", "")[:n].strip()


def hotkey_label(spec):
    if not spec: return ""
    sym = {"ctrl": "⌃", "control": "⌃", "alt": "⌥", "opt": "⌥", "option": "⌥", "cmd": "⌘", "command": "⌘", "shift": "⇧"}
    parts = [p for p in spec.lower().replace(" ", "").split("+") if p]
    if not parts: return ""
    key = parts.pop()
    return "".join(sym.get(p, p) for p in parts) + (key.upper() if len(key) == 1 else key.capitalize())


needs, results, running, errors, updated = [], [], [], [], []
HOME = None
if SHOW_OTHERS:
    bots = run("bot", "list")
    names = [b.get("name") for b in (bots.get("bots", []) if isinstance(bots, dict) else bots or [])] or [BOT]
    if BOT not in names: names.insert(0, BOT)
else:
    names = [BOT]
for name in names:
    mine = name == BOT
    chats = run("bot", "chats", "--bot", name)
    home = None
    if chats is None:
        errors.append(f"chats ({name})")
    else:
        for c in chats.get("chats", []):
            if c.get("home"):
                home = c.get("id")
                if mine: HOME = c
            t = c.get("title") or ""
            act = c.get("lastActivityAt") or 0
            if " run " in t + " " and NOW - act < (UNREAD_RESULT if act > SEEN else READ_RESULT):
                results.append(dict(ts=act, title=t.rsplit(" run", 1)[0],
                                    sub=(c.get("lastSaid") or "still running…"), bot=name, chat=c.get("id")))
            elif not (c.get("home") and mine) and SEEN and act > SEEN and NOW - act < UPDATED_CHAT:
                updated.append(dict(ts=act, title=("" if mine else f"{name} · ") + (t or "Untitled chat"),
                                    sub=(c.get("lastSaid") or c.get("lastAsked") or ""), bot=name, chat=c.get("id")))
    items = run("bot", "item", "list", "--bot", name)
    if items is None:
        errors.append(f"items ({name})")
    else:
        for it in items.get("items", []):
            if str(it.get("status", "")).replace("_", "-").lower() in ("needs-you", "needsyou"):
                needs.append(dict(title=it.get("title", "Untitled"), sub=it.get("ask") or "", bot=name, chat=home))

ps = run("worktree", "ps")
if ps is None:
    errors.append("workspaces")
else:
    for w in ps.get("worktrees", []):
        if not SHOW_OTHERS and w.get("bot") not in (None, BOT):
            continue
        for a in w.get("agents", []):
            if a.get("state") in ("working", "running", "busy", "waiting", "blocked") and \
               NOW - (a.get("updatedAt") or a.get("stateStartedAt") or NOW) < RUNNING_IDLE:
                running.append(dict(title=w.get("displayName") or w.get("repo") or "?", st=a.get("state"),
                                    sub=(a.get("prompt") or "")[:90], bot=w.get("bot"),
                                    chat=a.get("orcaSessionId"), wt=w.get("worktreeId")))
results.sort(key=lambda r: -r["ts"])
fresh = [r for r in results if r["ts"] > SEEN]
updated.sort(key=lambda r: -r["ts"])
badge = len(needs) + len(fresh) + len(updated)
state = "alert" if needs else ("busy" if running else "idle")
if needs: mood = phrase("mood_needs_you", "Something needs you.")
elif fresh or updated or FINISHED: mood = phrase("mood_new", "New results.")
elif running: mood = phrase("mood_running", "Work is running.")
else: mood = phrase("mood_idle", "All quiet.")

if MODE == "icon":
    events = [{"key": "need:" + n["title"], "kind": "Needs you", "title": n["title"], "text": n["sub"],
               "bot": n["bot"], "chat": n["chat"]} for n in needs]
    events += [{"key": f"res:{r['chat']}:{r['ts']}", "kind": "New result", "title": r["title"],
                "text": clean(r["sub"], 180), "bot": r["bot"], "chat": r["chat"]}
               for r in results if r["sub"] != "still running…"]
    sys.stdout.write(json.dumps({
        "events": events, "badge": badge, "state": state, "mood": mood,
        "needs_n": len(needs), "fresh_n": len(fresh) + len(updated), "ok": not errors,
        "running": [{"key": f"{r['chat']}", "title": r["title"], "sub": r["sub"], "bot": r["bot"], "chat": r["chat"]}
                    for r in running]}))
    sys.exit(0)


def row(r, cls="", extra=""):
    data = json.dumps({k: r.get(k) for k in ("bot", "chat", "wt")})
    return (f'<div class="row {cls}" data-open="{e(data)}"><div class="rt"><b>{e(r["title"])}</b>{extra}</div>'
            f'<div class="sub">{e(clean(r["sub"], 150))}</div></div>')


def section(title, rows, empty):
    body = "".join(rows) if rows else (f'<div class="empty">{e(empty)}</div>' if empty else "")
    return f'<h2>{e(title)} <span class="n">{len(rows)}</span></h2>{body}'


home_row = ""
if HOME:
    home_data = e(json.dumps({"bot": BOT, "chat": HOME.get("id"), "wt": None}))
    home_cls = "home chg" if SEEN and (HOME.get("lastActivityAt") or 0) > SEEN else "home"
    home_row = (f'<div class="row {home_cls}" data-open="{home_data}"><div class="rt"><b>Home chat</b>'
                f'<span class="t">{ago(HOME.get("lastActivityAt") or 0)}</span></div>'
                f'<div class="sub">{e(clean(HOME.get("lastSaid"), 160)) or "No reply yet."}</div></div>')

need_rows = [row(r, "need") for r in needs]
res_rows = [row(r, "new chg" if r["ts"] > SEEN else "", f'<span class="t">{ago(r["ts"])}</span>') for r in results[:6]]
upd_rows = [row(r, "chg", f'<span class="t">{ago(r["ts"])}</span>') for r in updated[:8]]
fin_rows = [row(dict(title=f.get("title") or "?", sub=f.get("sub") or "", bot=f.get("bot"), chat=f.get("chat"), wt=None),
                "chg", '<span class="t">finished</span>') for f in FINISHED]
run_rows = [row(r, "", f'<span class="t">{e(r["st"])}</span>') for r in running]
err = f'<div class="err">Couldn\'t read {e(", ".join(errors))}. Is Orca open?</div>' if errors else ""
# Phase 2 seam: the button shows when the persona has a tasks URL or a tasks panel.
tasks_btn = ""
if TASKS.get("panel", True) is not False:
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    try:
        import tasks as T
        cnt = T.count(T.resolve_path(TASKS, P.get("id") or os.path.basename(os.path.abspath(PDIR))))
    except Exception:
        cnt = {"ok": False, "today": 0, "overdue": 0}
    label = "My tasks"
    if cnt["today"]:
        label += f" · {cnt['today']} today"
    if cnt["overdue"]:
        label += f" · {cnt['overdue']} overdue"
    tasks_key = hotkey_label(HK.get("tasks") or "ctrl+alt+t")
    title = f"Open {TASKS.get('title') or 'your tasks'} (or right-click me, or press {tasks_key})"
    tasks_btn = f'<button id="tasks" title="{e(title)}">☑ {e(label)}</button>'
hide_key = hotkey_label(HK.get("hide_show"))
foot = f"updated {time.strftime('%-I:%M %p')} · click a row to open it" + (f" · {hide_key} hides me" if hide_key else "")
close_title = "Quit Hammerspoon" if P.get("close_button") == "quit" else f"Hide {NAME}"

panel = f"""<div class="panel"><div class="ph"><div><b>{e(NAME)}</b><div class="mood">{e(mood)}</div></div>
<button id="x" title="{e(close_title)}">✕</button></div><form id="ask"><input id="q" placeholder="{e(phrase('ask_placeholder', f'Ask {NAME}…'))}" autocomplete="off"><button title="Send to Home chat">↵</button></form>
<div id="sent" class="sent"></div>{tasks_btn}{home_row}<main>
{section('Needs you', need_rows, phrase('empty_needs_you', 'Nothing right now.'))}
{section('Just finished', fin_rows, '') if fin_rows else ''}
{section('New results', res_rows, 'No new results.')}
{section('Updated chats', upd_rows, '') if upd_rows else ''}
{section('Running now', run_rows, 'Nothing running.')}{err}</main>
<div class="foot">{e(foot)}</div></div>"""


def col(k, d):
    v = str(C.get(k) or d)
    return v if all(ch in "#0123456789abcdefABCDEF" for ch in v) else d


page = f"""<!doctype html><html><head><meta charset="utf-8"><style>
:root{{--bg:{col('bg', '#1f2126')};--fg:{col('fg', '#e4ebdf')};--mute:{col('muted', '#93a08c')};--line:{col('line', '#323836')};
--accent:{col('accent', '#a9c49a')};--accent-dark:{col('accent_dark', '#4c6b4e')};--surface:{col('surface', '#283029')};
--button:{col('button', '#2f3a31')};--input:{col('input', '#262c29')};--ring:{col('ring', '#34403a')};
--warn:{col('warn', '#e7b768')};--red:{col('red', '#e0645a')};--green:{col('green', '#6ab873')}}}
html,body{{margin:0;height:100%;background:transparent;overflow:hidden;font:12px/1.38 -apple-system,system-ui,sans-serif;-webkit-user-select:none;cursor:default;color:var(--fg)}}
.panel{{position:absolute;top:0;left:0;right:0;bottom:0;background:var(--bg);border:1px solid var(--ring);border-radius:14px;display:flex;flex-direction:column;overflow:hidden;box-shadow:0 10px 30px rgba(0,0,0,.5)}}
.ph{{display:flex;justify-content:space-between;align-items:flex-start;padding:10px 12px 6px;background:linear-gradient(180deg,var(--surface),var(--bg))}}
.ph b{{color:var(--accent);font-size:13px}} .mood{{color:var(--mute);font-size:11px}}
#tasks{{display:block;margin:2px 12px 6px;width:calc(100% - 24px);text-align:left;border:0;border-radius:9px;background:var(--button);color:var(--fg);font:600 12px -apple-system,system-ui,sans-serif;padding:7px 10px;cursor:pointer}} #tasks:hover{{filter:brightness(1.25)}}
#x{{border:0;background:var(--button);color:var(--mute);border-radius:7px;width:22px;height:22px;cursor:pointer;font-size:11px}} #x:hover{{background:var(--red);color:#fff}}
main{{padding:0 12px 8px;overflow-y:auto;flex:1}}
h2{{font-size:10.5px;text-transform:uppercase;letter-spacing:.07em;color:var(--mute);margin:10px 0 4px;font-weight:600}} .n{{color:var(--accent)}}
.row{{padding:6px 6px;margin:0 -6px;border-top:1px solid var(--line);border-radius:6px;cursor:pointer}} .row:hover{{background:var(--surface)}}
.rt{{display:flex;justify-content:space-between;gap:8px}} .need b{{color:var(--warn)}}
.chg{{background:color-mix(in srgb,var(--green) 10%,transparent);box-shadow:inset 3px 0 0 var(--green)}} .chg b::before{{content:"● ";color:var(--green);font-size:9px}}
.need{{background:color-mix(in srgb,var(--red) 10%,transparent);box-shadow:inset 3px 0 0 var(--red)}} .need b::before{{content:"● ";color:var(--red);font-size:9px}}
.sub{{color:var(--mute);font-size:11px;overflow:hidden;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical}}
.t{{color:var(--mute);font-size:10.5px;white-space:nowrap}} .empty{{color:var(--mute);font-style:italic;padding:2px 0}}
#ask{{display:flex;gap:6px;padding:6px 12px 4px}}
#q{{flex:1;background:var(--input);border:1px solid var(--line);border-radius:9px;color:var(--fg);padding:7px 9px;font:12px -apple-system;outline:none}}
#q:focus{{border-color:var(--accent)}} #q::placeholder{{color:var(--mute);opacity:.75}}
#ask button{{border:0;border-radius:9px;background:var(--accent-dark);color:#fff;width:30px;cursor:pointer}}
.sent{{color:var(--accent);font-size:11px;padding:0 12px;min-height:0}} .home{{margin:2px 6px 0;border-top:0;background:var(--surface)}}
.err{{color:var(--warn);margin-top:6px}} .foot{{color:var(--mute);opacity:.7;font-size:10px;padding:4px 12px 8px}}
</style></head><body class="{e(state)}">
{panel}
<script>
const TXT={js({"sent": phrase("ask_sent", "Sent to my Home chat. I'll answer there.")})};
const post=m=>{{try{{webkit.messageHandlers.familiar.postMessage(m)}}catch(e){{}}}};
document.querySelectorAll('[data-open]').forEach(el=>el.addEventListener('click',()=>post(Object.assign({{type:'open'}},JSON.parse(el.dataset.open)))));
const f=document.getElementById('ask');
if(f){{const q=document.getElementById('q');
 const typing=v=>post({{type:'typing',active:v}});
 q.addEventListener('focus',()=>typing(true));
 q.addEventListener('blur',()=>{{if(!q.value.trim())typing(false)}});
 f.addEventListener('submit',ev=>{{ev.preventDefault();const t=q.value.trim();if(!t)return;post({{type:'ask',text:t}});q.value='';q.blur();typing(false);
  document.getElementById('sent').textContent=TXT.sent}});}}
window.focusAsk=()=>{{const q=document.getElementById('q');if(q)q.focus()}};
// voice: after dictation stops adding words for 2.5s, send. Typing on the keyboard cancels auto-send.
let voice=false, vt=null;
window.voiceAsk=()=>{{const q=document.getElementById('q');if(!q)return;voice=true;q.focus();
  q.placeholder='Listening… speak, then pause';document.getElementById('sent').textContent='🎙 Listening. I send it when you stop talking.'}};
(()=>{{const q=document.getElementById('q'),f=document.getElementById('ask');if(!q)return;
  q.addEventListener('keydown',ev=>{{if(voice&&ev.key!=='Enter'){{voice=false;clearTimeout(vt);document.getElementById('sent').textContent='Typing: press Enter to send.'}}}});
  q.addEventListener('input',()=>{{if(!voice)return;clearTimeout(vt);
    vt=setTimeout(()=>{{if(voice&&q.value.trim()){{voice=false;f.requestSubmit()}}}},2500)}});
}})();
const x=document.getElementById('x'); if(x) x.addEventListener('click',()=>post({{type:'quit'}}));
const tk=document.getElementById('tasks'); if(tk) tk.addEventListener('click',()=>post({{type:'tasks'}}));
</script></body></html>"""
sys.stdout.write(page)
