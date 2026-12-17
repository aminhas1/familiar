#!/usr/bin/env python3
"""Familiar tasks: reads and writes the tasks file and builds the tasks panel page.

  tasks.py load  <tasks_file>                     -> JSON for the panel and the avatar badge
  tasks.py apply <tasks_file> <op_json>           -> applies one change, then prints the same JSON as load
  tasks.py page  <persona_dir> <tasks_file> <compact|big>   -> the panel page (HTML)

The file is UTF-8 JSON: {"version":1,"updated":"<ISO>","tasks":[{...}]}. Writes are atomic
(temp file + rename), keep fields this script doesn't know, and keep key order. A file that
isn't valid JSON is never overwritten. A missing file is created with an empty list.
"""
import datetime
import html
import json
import os
import sys
import tempfile

GROUPS = ("today", "week", "waiting", "later")


def js(value):
    """Safe inside <script> and inside evaluateJavaScript: JSON with anything that could end a script escaped."""
    return (json.dumps(value, ensure_ascii=False).replace("<", "\\u003c").replace(">", "\\u003e")
            .replace("&", "\\u0026").replace("\u2028", "\\u2028").replace("\u2029", "\\u2029"))


def now_iso():
    return datetime.datetime.now().astimezone().isoformat(timespec="seconds")


def today():
    return datetime.date.today().isoformat()


def empty_doc():
    return {"version": 1, "updated": now_iso(), "tasks": []}


def write_atomic(path, doc):
    d = os.path.dirname(os.path.abspath(path))
    os.makedirs(d, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix=".tasks-", suffix=".tmp", dir=d)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as fh:
            json.dump(doc, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
            fh.flush()
            os.fsync(fh.fileno())
        try:
            if os.path.exists(path):
                os.chmod(tmp, os.stat(path).st_mode & 0o777)
            else:
                mask = os.umask(0)
                os.umask(mask)
                os.chmod(tmp, 0o666 & ~mask)
        except OSError:
            pass
        os.replace(tmp, path)
    except BaseException:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def read(path):
    """-> (doc, mtime, error). Creates a missing file. Never touches a broken one."""
    if not os.path.exists(path):
        doc = empty_doc()
        try:
            write_atomic(path, doc)
        except OSError as ex:
            return None, None, f"Couldn't create {path}: {ex.strerror or ex}"
    try:
        st = os.stat(path)
        with open(path, encoding="utf-8") as fh:
            doc = json.load(fh)
    except json.JSONDecodeError as ex:
        return None, None, f"{os.path.basename(path)} isn't valid JSON (line {ex.lineno}, column {ex.colno}). Fix it and I'll pick it up; I won't overwrite it."
    except (OSError, UnicodeDecodeError) as ex:
        return None, None, f"Couldn't read {path}: {getattr(ex, 'strerror', None) or ex}"
    if not isinstance(doc, dict) or not isinstance(doc.get("tasks", []), list):
        return None, None, f"{os.path.basename(path)} should look like {{\"version\":1,\"tasks\":[...]}}. I won't overwrite it."
    doc.setdefault("tasks", [])
    return doc, st.st_mtime_ns, None


def s(v):
    return v if isinstance(v, str) else ("" if v is None else str(v))


def norm(t, i):
    """A clean copy of one task for the page. The file itself is never normalized."""
    src = t.get("source")
    if isinstance(src, str):
        src = {"label": src, "url": src if "://" in src else ""}
    elif not isinstance(src, dict):
        src = {}
    g = s(t.get("group")).lower()
    order = t.get("order")
    return {
        "key": s(t.get("id")) or f"#{i}",
        "id": s(t.get("id")),
        "title": s(t.get("title")) or "Untitled",
        "group": g if g in GROUPS else "later",
        "due": s(t.get("due"))[:10],
        "dueLabel": s(t.get("dueLabel")),
        "why": s(t.get("why")),
        "who": s(t.get("who")),
        "source": {"label": s(src.get("label")), "url": s(src.get("url"))},
        "notes": s(t.get("notes")),
        "done": bool(t.get("done")),
        "doneAt": s(t.get("doneAt")),
        "createdBy": s(t.get("createdBy")),
        "order": order if isinstance(order, (int, float)) and not isinstance(order, bool) else 1e9,
    }


def live(raw):
    """Tasks to show: deleted ones stay in the file as tombstones but never appear (lists, counts, morning bubble)."""
    return [norm(t, i) for i, t in enumerate(raw) if isinstance(t, dict) and not t.get("deleted")]


def summary(doc, err, path):
    tasks = live(doc["tasks"]) if doc else []
    tdy = today()
    open_today = [t for t in tasks if not t["done"] and t["group"] == "today"]
    overdue = [t for t in tasks if not t["done"] and t["due"] and t["due"] < tdy]
    badge = len({t["key"] for t in open_today + overdue})
    morning = [t["title"] for t in sorted(open_today, key=lambda t: (t["order"], t["title"].lower()))[:3]]
    return {"ok": err is None, "error": err or "", "file": path, "today": tdy, "tasks": tasks,
            "badge": badge, "overdue": len(overdue), "morning": morning}


def find(doc, key, title=None):
    for i, t in enumerate(doc["tasks"]):
        if not isinstance(t, dict):
            continue
        if key.startswith("#"):
            if f"#{i}" == key and not t.get("id") and (title is None or s(t.get("title")) == title):
                return t
        elif s(t.get("id")) == key:
            return t
    return None


def new_id(doc):
    stamp = datetime.date.today().strftime("%Y%m%d")
    used = {s(t.get("id")) for t in doc["tasks"] if isinstance(t, dict)}
    n = 1
    while f"u-{stamp}-{n:02d}" in used:
        n += 1
    return f"u-{stamp}-{n:02d}"


EDITABLE = {"notes", "due", "dueLabel", "group", "title"}


def apply_op(doc, op):
    kind = op.get("type")
    if kind == "add":
        title = s(op.get("title")).strip()
        if not title:
            return "Nothing to add."
        group = op.get("group") if op.get("group") in GROUPS else "today"
        orders = [t.get("order") for t in doc["tasks"] if isinstance(t, dict) and t.get("group") == group
                  and isinstance(t.get("order"), (int, float)) and not isinstance(t.get("order"), bool)]
        doc["tasks"].append({
            "id": new_id(doc), "title": title[:300], "group": group, "due": "", "dueLabel": "",
            "why": "", "who": "", "source": {"label": "", "url": ""}, "notes": "",
            "done": False, "doneAt": "", "createdBy": "owner", "order": (max(orders) if orders else 0) + 10,
        })
        return None
    t = find(doc, s(op.get("key") or op.get("id")), op.get("title_check"))
    if t is None:
        return "That task isn't in the file any more."
    if kind == "delete":
        # a tombstone, not a removal: review automations use it to avoid adding the same task again
        t["deleted"] = True
        t["deletedAt"] = now_iso()
        return None
    if kind == "undelete":
        t.pop("deleted", None)
        t.pop("deletedAt", None)
        return None
    if kind == "toggle":
        done = bool(op.get("done"))
        t["done"] = done
        t["doneAt"] = now_iso() if done else ""
        return None
    if kind == "update":
        fields = op.get("fields") or {}
        for k, v in fields.items():
            if k not in EDITABLE:
                continue
            v = s(v)
            if k == "group" and v not in GROUPS:
                continue
            if k == "title" and not v.strip():
                continue
            t[k] = v
        if "due" in fields and "dueLabel" not in fields:
            t["dueLabel"] = ""   # the old label ("Fri") would be wrong for a new date
        return None
    return f"Unknown change: {kind}"


def cmd_apply(path, op):
    for _ in range(3):
        doc, mtime, err = read(path)
        if err:
            return summary(None, err, path)
        problem = apply_op(doc, op)
        if problem:
            out = summary(doc, None, path)
            out["flash"] = problem
            return out
        doc["updated"] = now_iso()
        try:
            if os.stat(path).st_mtime_ns != mtime:
                continue   # someone (the bot) wrote in between: start again from their version
        except OSError:
            pass
        try:
            write_atomic(path, doc)
        except OSError as ex:
            out = summary(doc, None, path)
            out["flash"] = f"Couldn't save: {ex.strerror or ex}"
            return out
        return summary(doc, None, path)
    doc, _, err = read(path)
    out = summary(doc, err, path)
    out["flash"] = "The file kept changing. Try again."
    return out


# ---------------------------------------------------------------- page
def col(C, k, d):
    v = str(C.get(k) or d)
    return v if v.startswith("#") and all(ch in "#0123456789abcdefABCDEF" for ch in v) else d


def page(pdir, path, mode):
    try:
        with open(os.path.join(pdir, "persona.json"), encoding="utf-8") as fh:
            P = json.load(fh)
    except Exception:
        P = {}
    C = P.get("colors") or {}
    PH = P.get("phrases") or {}
    T = P.get("tasks") or {}
    name = P.get("name") or "Familiar"
    title = T.get("title") or f"{name}'s tasks"
    doc, _, err = read(path)
    data = summary(doc, err, path)
    txt = {
        "title": title,
        "empty": PH.get("tasks_empty") or "Nothing for today.",
        "add": PH.get("tasks_add_placeholder") or "Add a task for today…",
        "pick": PH.get("tasks_pick") or "Pick a task on the left to see what it's about.",
        "hint": PH.get("tasks_big_hint") or "Every task with its details. Change dates, move groups, take notes.",
    }
    e = html.escape
    return f"""<!doctype html><html><head><meta charset="utf-8"><title>{e(title)}</title><style>
:root{{--bg:{col(C, 'bg', '#1f2126')};--fg:{col(C, 'fg', '#e4ebdf')};--mute:{col(C, 'muted', '#93a08c')};--line:{col(C, 'line', '#323836')};
--accent:{col(C, 'accent', '#a9c49a')};--accent-dark:{col(C, 'accent_dark', '#4c6b4e')};--surface:{col(C, 'surface', '#283029')};
--button:{col(C, 'button', '#2f3a31')};--input:{col(C, 'input', '#262c29')};--ring:{col(C, 'ring', '#34403a')};
--warn:{col(C, 'warn', '#e7b768')};--red:{col(C, 'red', '#e0645a')};--green:{col(C, 'green', '#6ab873')}}}
*{{box-sizing:border-box}}
html,body{{margin:0;height:100%;background:transparent;overflow:hidden;font:12px/1.4 -apple-system,system-ui,sans-serif;color:var(--fg);-webkit-user-select:none;cursor:default}}
body.big{{background:var(--bg)}}
.panel{{position:absolute;inset:0;background:var(--bg);border:1px solid var(--ring);border-radius:14px;display:flex;flex-direction:column;overflow:hidden}}
.big .panel{{border:0;border-radius:0}}
.ph{{display:flex;justify-content:space-between;align-items:center;gap:8px;padding:10px 12px 8px;background:linear-gradient(180deg,var(--surface),var(--bg));border-bottom:1px solid var(--line)}}
.ph b{{color:var(--accent);font-size:14px;letter-spacing:.01em}} .ph .sub{{color:var(--mute);font-size:11px}}
.ph .about{{color:var(--fg);opacity:.85;font-size:12px;margin-top:2px}} .hbs{{display:flex;gap:6px;flex:0 0 auto}}
.hb{{border:0;background:var(--button);color:var(--mute);border-radius:7px;min-width:24px;height:24px;cursor:pointer;font-size:12px;padding:0 6px}} .hb:hover{{color:var(--fg);filter:brightness(1.25)}}
#x:hover{{background:var(--red);color:#fff;filter:none}}
.body{{flex:1;display:flex;min-height:0}}
.list{{flex:1;overflow-y:auto;padding:2px 10px 10px}}

.err{{margin:8px 10px 0;padding:7px 9px;border-radius:8px;background:color-mix(in srgb,var(--red) 16%,transparent);color:var(--warn);font-size:11.5px;-webkit-user-select:text}}
.flash{{margin:6px 10px 0;color:var(--warn);font-size:11px}}
h2{{font-size:10.5px;text-transform:uppercase;letter-spacing:.07em;color:var(--mute);margin:12px 0 3px;font-weight:600;display:flex;gap:6px}} h2 .n{{color:var(--accent)}}
.row{{display:flex;align-items:flex-start;gap:8px;padding:6px 6px;margin:0 -4px;border-radius:7px;cursor:pointer}}
.row:hover{{background:var(--surface)}} .row.sel{{background:var(--surface);box-shadow:inset 3px 0 0 var(--accent)}}
.cb{{flex:0 0 auto;width:15px;height:15px;margin-top:1px;border:1.5px solid var(--mute);border-radius:4px;cursor:pointer;display:flex;align-items:center;justify-content:center;font-size:10px;color:var(--bg)}}
.cb:hover{{border-color:var(--accent)}}
.del{{flex:0 0 auto;visibility:hidden;border:0;background:none;color:var(--mute);cursor:pointer;padding:1px 2px;margin-top:1px;line-height:0;border-radius:5px}}
.row:hover .del{{visibility:visible}} .del:hover{{color:var(--red)}}
#toast{{position:absolute;left:50%;bottom:64px;transform:translateX(-50%);background:var(--surface);border:1px solid var(--ring);color:var(--fg);border-radius:10px;padding:7px 8px 7px 12px;font-size:12px;display:none;align-items:center;gap:10px;box-shadow:0 6px 18px rgba(0,0,0,.45);max-width:88%;z-index:5}}
#toast span{{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}} #toast button{{border:0;border-radius:7px;background:var(--accent-dark);color:#fff;font:600 11.5px -apple-system,system-ui,sans-serif;padding:4px 10px;cursor:pointer}}
.btn.danger{{background:none;color:var(--mute);border:1px solid var(--line)}} .btn.danger:hover{{color:#fff;background:var(--red);filter:none}} .done .cb{{background:var(--accent-dark);border-color:var(--accent-dark);color:var(--fg)}}
.tt{{flex:1;min-width:0;word-wrap:break-word}} .done .tt{{color:var(--mute);text-decoration:line-through}}
.mine{{color:var(--mute);font-size:10px;margin-left:4px}}
.chip{{flex:0 0 auto;font-size:10.5px;padding:1px 7px;border-radius:9px;background:var(--button);color:var(--mute);white-space:nowrap;margin-top:1px}}
.chip.today{{color:var(--accent);background:color-mix(in srgb,var(--accent) 16%,transparent)}}
.chip.late{{color:#fff;background:color-mix(in srgb,var(--red) 75%,transparent)}}
.det{{margin:0 -4px 4px 19px;padding:4px 8px 8px;border-left:2px solid var(--accent-dark);font-size:11.5px;-webkit-user-select:text;cursor:auto}}
.det .k{{color:var(--mute);font-size:10px;text-transform:uppercase;letter-spacing:.06em;margin-top:6px}}
.det .v{{white-space:pre-wrap;word-wrap:break-word}}
a{{color:var(--accent);text-decoration:underline;text-decoration-color:color-mix(in srgb,var(--accent) 45%,transparent);cursor:pointer}}
.lnk{{border:0;background:none;color:var(--accent);padding:0;font:inherit;cursor:pointer;margin-top:8px}}
.empty{{color:var(--mute);font-style:italic;padding:3px 2px}}
details{{margin-top:12px}} summary{{color:var(--mute);font-size:10.5px;text-transform:uppercase;letter-spacing:.07em;font-weight:600;cursor:pointer;list-style:none}}
summary::before{{content:"▸ ";}} details[open] summary::before{{content:"▾ ";}}
.add{{display:flex;gap:6px;padding:8px 10px 10px;border-top:1px solid var(--line)}}
.add input{{flex:1;background:var(--input);border:1px solid var(--line);border-radius:9px;color:var(--fg);padding:7px 9px;font:12px -apple-system,system-ui,sans-serif;outline:none;-webkit-user-select:text}}
.add input:focus{{border-color:var(--accent)}} .add input::placeholder{{color:var(--mute);opacity:.75}}
.add button{{border:0;border-radius:9px;background:var(--accent-dark);color:#fff;width:30px;cursor:pointer;font-size:14px}}
.left{{display:flex;flex-direction:column;min-height:0}} .big .left{{flex:0 0 320px;border-right:1px solid var(--line)}} .big .left .list{{border:0}}
.compact .left{{flex:1;min-width:0}} .list{{min-width:0}} .add input{{min-width:0}}
.pane{{flex:1;overflow-y:auto;padding:16px 20px;-webkit-user-select:text;cursor:auto}}
.pane h1{{font-size:17px;margin:0 0 10px;color:var(--fg);font-weight:600;line-height:1.3}}
.pane .k{{color:var(--mute);font-size:10.5px;text-transform:uppercase;letter-spacing:.07em;margin:14px 0 4px;font-weight:600}}
.pane .v{{white-space:pre-wrap;word-wrap:break-word;font-size:12.5px;line-height:1.5}}
.ctl{{display:flex;gap:10px;flex-wrap:wrap;align-items:center}}
.ctl label{{color:var(--mute);font-size:11px;display:flex;gap:6px;align-items:center}}
select,input[type=date],textarea,.ti{{background:var(--input);border:1px solid var(--line);border-radius:8px;color:var(--fg);font:12px -apple-system,system-ui,sans-serif;padding:5px 7px;outline:none;color-scheme:dark}}
select:focus,input[type=date]:focus,textarea:focus{{border-color:var(--accent)}}
textarea{{width:100%;min-height:160px;resize:vertical;font-size:12.5px;line-height:1.5;padding:8px 10px}}
.saved{{color:var(--mute);font-size:10.5px;margin-left:6px}}
.meta{{color:var(--mute);font-size:10.5px;margin-top:16px}}
.btn{{border:0;border-radius:8px;background:var(--button);color:var(--fg);padding:6px 11px;font:600 11.5px -apple-system,system-ui,sans-serif;cursor:pointer}} .btn:hover{{filter:brightness(1.25)}}
.btn.go{{background:var(--accent-dark);color:#fff}}
.hint{{color:var(--mute);padding:40px 10px;text-align:center;font-style:italic}}
::-webkit-scrollbar{{width:8px}} ::-webkit-scrollbar-thumb{{background:var(--line);border-radius:4px}}
</style></head><body class="{'big' if mode == 'big' else 'compact'}">
<div class="panel">
 <div class="ph"><div><b id="ttl"></b>{'<div class="about" id="about"></div>' if mode == 'big' else ''}<div class="sub" id="sub"></div></div>
  <div class="hbs">{'<button class="hb" id="shrink" title="Back to the small panel">⤡</button><button class="hb" id="x" title="Close (Esc)">✕</button>' if mode == 'big' else '<button class="hb" id="grow" title="Open the bigger view">⤢</button><button class="hb" id="x" title="Close (Esc)">✕</button>'}</div></div>
 <div id="err"></div><div class="flash" id="flash"></div><div id="toast" role="status"><span id="toastt"></span><button id="undo">Undo</button></div>
 <div class="body"><div class="left"><div class="list" id="list"></div>
  <form class="add" id="addf"><input id="addq" autocomplete="off"><button title="Add to Today">+</button></form></div>
  {'<div class="pane" id="pane"></div>' if mode == 'big' else ''}</div>
</div>
<script>
const MODE={js(mode)}, TXT={js(txt)};
let D={js(data)};
let open=null, sel=null, pendingData=null;
const post=m=>{{try{{webkit.messageHandlers.familiartasks.postMessage(m)}}catch(e){{}}}};
const $=id=>document.getElementById(id);
const esc=v=>String(v==null?'':v).replace(/[&<>"']/g,c=>({{'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}})[c]);
const GROUPS=[['today','Today'],['week','This week'],['waiting','Waiting on others'],['later','Later']];
const pad=n=>String(n).padStart(2,'0');
const ymd=d=>d.getFullYear()+'-'+pad(d.getMonth()+1)+'-'+pad(d.getDate());
const todayStr=()=>ymd(new Date());
function parseDay(s){{const m=/^(\\d{{4}})-(\\d{{2}})-(\\d{{2}})$/.exec(s||'');return m?new Date(+m[1],+m[2]-1,+m[3]):null}}
function chip(t){{
  const td=todayStr(), late=!t.done&&t.due&&t.due<td;
  let label=t.dueLabel;
  const d=parseDay(t.due);
  if(!label&&d){{const diff=Math.round((d-parseDay(td))/864e5);
    label=diff===0?'Today':diff===1?'Tomorrow':diff===-1?'Yesterday':(diff>1&&diff<7)?d.toLocaleDateString(undefined,{{weekday:'short'}}):d.toLocaleDateString(undefined,{{month:'short',day:'numeric'}})}}
  if(!label)return '';
  const cls=late?'chip late':(t.due===td?'chip today':'chip');
  return '<span class="'+cls+'" title="'+esc(late?'Overdue: was due '+t.due:(t.due?'Due '+t.due:''))+'">'+esc(late?'⚠ '+label:label)+'</span>';
}}
const TRASH='<svg width="13" height="13" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><path d="M2.5 4h11M6 4V2.5h4V4M4 4l.7 9.5h6.6L12 4M6.8 6.5v4.5M9.2 6.5v4.5"/></svg>';
const byOrder=(a,b)=>(a.order-b.order)||a.title.toLowerCase().localeCompare(b.title.toLowerCase());
function rowHtml(t){{
  const cls='row'+(t.done?' done':'')+((MODE==='big'&&sel===t.key)?' sel':'');
  const by=t.createdBy==='owner'?'<span class="mine" title="You added this">· you</span>':'';
  let h='<div class="'+cls+'" data-k="'+esc(t.key)+'"><div class="cb" data-cb="1" title="'+(t.done?'Not done':'Done')+'">'+(t.done?'✓':'')+'</div><div class="tt">'+esc(t.title)+by+'</div>'+chip(t)+(D.ok?'<button class="del" data-del="1" title="Delete">'+TRASH+'</button>':'')+'</div>';
  if(MODE!=='big'&&open===t.key)h+=detHtml(t);
  return h;
}}
function srcHtml(t){{
  const u=t.source.url, l=t.source.label||u;
  if(!l)return '';
  return u?'<a data-url="'+esc(u)+'" title="'+esc(u)+'">'+esc(l)+'</a>':esc(l);
}}
function detHtml(t){{
  let h='<div class="det">';
  const f=(k,v,raw)=>{{if(v)h+='<div class="k">'+k+'</div><div class="v">'+(raw?v:esc(v))+'</div>'}};
  f('Why',t.why);f('Who',t.who);f('Source',srcHtml(t),true);f('Notes',t.notes);
  if(!t.why&&!t.who&&!srcHtml(t)&&!t.notes)h+='<div class="v" style="color:var(--mute)">No details yet.</div>';
  h+='<button class="lnk" data-bigk="'+esc(t.key)+'">Open in the bigger view to edit →</button></div>';
  return h;
}}
function recentDone(t){{if(!t.done)return false;if(!t.doneAt)return true;const d=new Date(t.doneAt);return isNaN(d)||(Date.now()-d.getTime())<7*864e5}}
function render(){{
  $('ttl').textContent=TXT.title; if($('about'))$('about').textContent=TXT.hint;
  const openT=D.tasks.filter(t=>!t.done), td=todayStr();
  const nToday=openT.filter(t=>t.group==='today').length, nLate=openT.filter(t=>t.due&&t.due<td).length;
  $('sub').textContent=D.ok?(nToday+' for today'+(nLate?' · '+nLate+' overdue':'')+' · '+openT.length+' open'):'';
  $('err').innerHTML=D.ok?'':'<div class="err">'+esc(D.error)+'</div>';
  $('addq').disabled=!D.ok; $('addq').placeholder=TXT.add;
  let h='';
  for(const [g,label] of GROUPS){{
    const ts=openT.filter(t=>t.group===g).sort(byOrder);
    if(!ts.length&&g!=='today')continue;
    h+='<h2>'+esc(label)+' <span class="n">'+ts.length+'</span></h2>';
    h+=ts.length?ts.map(rowHtml).join(''):(D.ok?'<div class="empty">'+esc(TXT.empty)+'</div>':'');
  }}
  const done=D.tasks.filter(recentDone).sort((a,b)=>String(b.doneAt).localeCompare(String(a.doneAt)));
  if(done.length){{const wasOpen=document.querySelector('details')?.open;
    h+='<details'+(wasOpen?' open':'')+'><summary>Done <span class="n">'+done.length+'</span></summary>'+done.map(rowHtml).join('')+'</details>'}}
  const sc=$('list').scrollTop; $('list').innerHTML=h; $('list').scrollTop=sc;
  if(MODE==='big')renderPane();
}}
function cur(){{return D.tasks.find(t=>t.key===sel)}}
function renderPane(){{
  const t=cur(), p=$('pane');
  if(!t){{p.innerHTML='<div class="hint">'+esc(TXT.pick)+'</div>';return}}
  const opts=GROUPS.map(([g,l])=>'<option value="'+g+'"'+(t.group===g?' selected':'')+'>'+esc(l)+'</option>').join('');
  let h='<h1>'+esc(t.title)+'</h1><div class="ctl"><label>Group <select id="eg"'+(D.ok?'':' disabled')+'>'+opts+'</select></label>'+
    '<label>Due <input type="date" id="ed" value="'+esc(t.due)+'"'+(D.ok?'':' disabled')+'></label>'+chip(t)+
    '<button class="btn'+(t.done?'':' go')+'" id="edone"'+(D.ok?'':' disabled')+'>'+(t.done?'Mark not done':'Mark done')+'</button>'+
    '<button class="btn danger" id="edel"'+(D.ok?'':' disabled')+'>Delete</button></div>';
  const f=(k,v,raw)=>{{if(v)h+='<div class="k">'+k+'</div><div class="v">'+(raw?v:esc(v))+'</div>'}};
  f('Why',t.why);f('Who',t.who);f('Source',srcHtml(t),true);
  h+='<div class="k">Notes <span class="saved" id="saved"></span></div><textarea id="en" placeholder="Anything you want to remember about this…"'+(D.ok?'':' disabled')+'>'+esc(t.notes)+'</textarea>';
  h+='<div class="meta">'+esc((t.createdBy?'Added by '+t.createdBy:'')+(t.id?' · '+t.id:''))+(t.done&&t.doneAt?esc(' · done '+t.doneAt.slice(0,10)):'')+'</div>';
  p.innerHTML=h;
  $('eg').onchange=e=>change(t,{{group:e.target.value}});
  $('ed').onchange=e=>change(t,{{due:e.target.value}});
  $('edone').onclick=()=>toggle(t);
  $('edel').onclick=()=>del(t);
  const n=$('en'); let tm=null;
  const save=()=>{{clearTimeout(tm);if(n.value!==t.notes){{change(t,{{notes:n.value}},true);$('saved').textContent='Saved'}}}};
  n.oninput=()=>{{$('saved').textContent='…';clearTimeout(tm);tm=setTimeout(save,900)}};
  n.onblur=()=>{{save();if(pendingData)setTimeout(()=>{{if(document.activeElement!==n&&pendingData){{const d=pendingData;pendingData=null;window.setData(d)}}}},0)}};
}}
function change(t,fields,quiet){{Object.assign(t,fields);if('due' in fields&&!('dueLabel' in fields))t.dueLabel='';
  post(msg(t,{{type:'update',fields}})); if(!quiet)render()}}
function msg(t,m){{m.key=t.key; if(!t.id)m.title_check=t.title; return m}}
// delete: hide it now, keep it in the file as a tombstone, offer Undo for 6 seconds
let toastT=null, undoMsg=null;
function del(t){{
  if(!D.ok)return;
  post(msg(t,{{type:'delete'}}));
  undoMsg=msg(t,{{type:'undelete'}});
  D.tasks=D.tasks.filter(x=>x.key!==t.key);
  if(open===t.key)open=null;
  if(sel===t.key){{const n=D.tasks.filter(x=>!x.done).sort(byOrder)[0];sel=n?n.key:null}}
  $('toastt').textContent='Deleted “'+t.title+'”';
  $('toast').style.display='flex';
  clearTimeout(toastT); toastT=setTimeout(()=>{{$('toast').style.display='none';undoMsg=null}},6000);
  render();
}}
$('undo').onclick=()=>{{if(undoMsg){{post(undoMsg);if(MODE==='big')sel=undoMsg.key;undoMsg=null}}clearTimeout(toastT);$('toast').style.display='none'}};
function toggle(t){{t.done=!t.done;t.doneAt=t.done?new Date().toISOString():'';post(msg(t,{{type:'toggle',done:t.done}}));render()}}
$('list').addEventListener('click',ev=>{{
  const a=ev.target.closest('[data-url]'); if(a){{post({{type:'url',url:a.dataset.url}});return}}
  const b=ev.target.closest('[data-bigk]'); if(b){{post({{type:'big',key:b.dataset.bigk}});return}}
  if(ev.target.closest('.det'))return;
  const r=ev.target.closest('.row'); if(!r)return;
  const t=D.tasks.find(x=>x.key===r.dataset.k); if(!t)return;
  if(ev.target.closest('[data-cb]')){{if(D.ok)toggle(t);return}}
  if(ev.target.closest('[data-del]')){{del(t);return}}
  if(MODE==='big'){{sel=t.key}}else{{open=open===t.key?null:t.key}}
  render();
}});
document.addEventListener('click',ev=>{{const a=ev.target.closest('#pane [data-url]');if(a)post({{type:'url',url:a.dataset.url}})}});
$('addf').addEventListener('submit',ev=>{{ev.preventDefault();const q=$('addq'),v=q.value.trim();if(!v||!D.ok)return;post({{type:'add',title:v}});q.value=''}});
// in the big view, leaving saves any notes being typed (blur) before the window goes away
const leave=t=>{{const a=document.activeElement;if(a&&a.blur)a.blur();post({{type:t,key:sel||''}})}};
if($('x'))$('x').onclick=()=>MODE==='big'?leave('closebig'):post({{type:'close'}});
if($('grow'))$('grow').onclick=()=>post({{type:'big',key:open||''}});
if($('shrink'))$('shrink').onclick=()=>leave('collapse');
document.addEventListener('keydown',ev=>{{if(ev.key!=='Escape')return;ev.preventDefault();MODE==='big'?leave('closebig'):post({{type:'close'}})}});
window.setData=d=>{{
  const n=$('en');
  if(MODE==='big'&&n&&document.activeElement===n){{pendingData=d;return}}   // don't clobber notes while you're typing
  D=d; if(d.flash)$('flash').textContent=d.flash; else $('flash').textContent='';
  render();
}};
window.select=k=>{{if(k){{sel=k;open=k}}render();if(MODE==='big'){{const r=document.querySelector('.row.sel');if(r)r.scrollIntoView({{block:'nearest'}})}}}};
window.focusAdd=()=>{{const q=$('addq');if(q&&!q.disabled)q.focus()}};
if(MODE==='big'&&!sel){{const f=D.tasks.filter(t=>!t.done).sort(byOrder).find(t=>t.group==='today')||D.tasks[0];if(f)sel=f.key}}
render();
</script></body></html>"""


def count(path):
    """Read-only: {"today": open Today tasks, "overdue": open overdue tasks, "ok": bool}. Never creates the file."""
    if not os.path.exists(path):
        return {"ok": True, "today": 0, "overdue": 0}
    try:
        with open(path, encoding="utf-8") as fh:
            doc = json.load(fh)
        tasks = live(doc.get("tasks", []))
    except Exception:
        return {"ok": False, "today": 0, "overdue": 0}
    tdy = today()
    return {"ok": True, "today": sum(1 for t in tasks if not t["done"] and t["group"] == "today"),
            "overdue": sum(1 for t in tasks if not t["done"] and t["due"] and t["due"] < tdy)}


def resolve_path(tasks_cfg, persona_id):
    """Same rule as familiar_tasks.lua: "" -> ~/.familiar/<id>/tasks.json; "~/" expands; relative -> under ~/.familiar/<id>/."""
    f = str((tasks_cfg or {}).get("file") or "").strip()
    base = os.path.join(os.path.expanduser("~/.familiar"), persona_id)
    if not f:
        return os.path.join(base, "tasks.json")
    if f.startswith("~/"):
        return os.path.expanduser(f)
    return f if f.startswith("/") else os.path.join(base, f)


def main(argv):
    if len(argv) < 3:
        sys.stderr.write(__doc__)
        return 2
    cmd = argv[1]
    if cmd == "load":
        path = os.path.expanduser(argv[2])
        doc, _, err = read(path)
        sys.stdout.write(js(summary(doc, err, path)))
    elif cmd == "apply":
        path = os.path.expanduser(argv[2])
        try:
            op = json.loads(argv[3]) if len(argv) > 3 else {}
        except json.JSONDecodeError:
            op = {}
        sys.stdout.write(js(cmd_apply(path, op if isinstance(op, dict) else {})))
    elif cmd == "page":
        sys.stdout.write(page(argv[2], os.path.expanduser(argv[3]), argv[4] if len(argv) > 4 else "compact"))
    else:
        sys.stderr.write(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
