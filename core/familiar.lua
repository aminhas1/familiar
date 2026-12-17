-- Familiar: a desktop face for an Orca bot, for Hammerspoon.
-- This is the shared engine. You should not need to edit it: everything about the
-- character (name, bot, colors, hotkeys, lines, pictures) lives in its persona folder.
--
-- Usage (install.sh writes this into ~/.hammerspoon/init.lua for you):
--   package.path = "<familiar>/core/?.lua;" .. package.path
--   require("familiar").start({persona = "<familiar>/personas/<id>", orca = "/path/to/orca"})
--
-- What it does: a floating avatar (drag to move), a status dot (red = needs you,
-- green = new since you last looked), a dropdown of what's going on in Orca, an ask box
-- that sends to the bot's Home chat, a voice-ask hotkey and speech bubbles. Right-click the
-- avatar (or press the tasks hotkey) for the tasks panel (familiar_tasks.lua + tasks.py).

local M = {}
M.instances = {}   -- one per persona id; also keeps timers and hotkeys from being garbage collected

---------------------------------------------------------------- helpers
local function hexColor(hex, alpha)
  hex = tostring(hex or "#888888"):gsub("#", "")
  if #hex == 3 then hex = hex:gsub("(.)", "%1%1") end
  local r, g, b = tonumber(hex:sub(1, 2), 16) or 136, tonumber(hex:sub(3, 4), 16) or 136, tonumber(hex:sub(5, 6), 16) or 136
  return {red = r / 255, green = g / 255, blue = b / 255, alpha = alpha or 1}
end

local function htmlEscape(s)
  return (tostring(s or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"):gsub("'", "&#39;"))
end

local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

local function parseHotkey(spec)
  if type(spec) ~= "string" or trim(spec) == "" then return nil end
  local parts = {}
  for p in spec:lower():gmatch("[^+%s]+") do table.insert(parts, p) end
  local key = table.remove(parts)
  local alias = {opt = "alt", option = "alt", control = "ctrl", command = "cmd"}
  local mods = {}
  for _, m in ipairs(parts) do table.insert(mods, alias[m] or m) end
  return mods, key
end

-- lines.txt: one bubble per line; "[group]" headers; "#" comments.
-- Groups: idle, needs you, new result, done, task done, hello, "title: <words>", "at HH:MM".
-- Any other [group] name is read into L.kinds too, so new groups need no parser change.
local function readLines(path)
  local L = {kinds = {}, titles = {}, timed = {}, idle = {}}
  local f = io.open(path, "r")
  if not f then return L end
  local cur = L.idle
  for raw in f:lines() do
    local line = trim(raw)
    if line == "" or line:sub(1, 1) == "#" then
      -- skip
    elseif line:match("^%[.*%]$") then
      local g = trim(line:sub(2, -2)):lower()
      local h, m = g:match("^at%s+(%d%d?):(%d%d)$")
      local t = g:match("^title:%s*(.+)$")
      if h then cur = {}; table.insert(L.timed, {tonumber(h), tonumber(m), cur})
      elseif t then cur = {}; table.insert(L.titles, {t, cur})
      elseif g == "idle" then cur = L.idle
      else L.kinds[g] = L.kinds[g] or {}; cur = L.kinds[g] end
    else
      table.insert(cur, line)
    end
  end
  f:close()
  return L
end

local function findOrca(given)
  local candidates = {given, "/Applications/Orca.app/Contents/Resources/bin/orca",
    os.getenv("HOME") .. "/Applications/Orca.app/Contents/Resources/bin/orca"}
  for _, c in ipairs(candidates) do
    if c and c ~= "" and hs.fs.attributes(c) then return c end
  end
  local out = hs.execute("command -v orca", true)
  out = out and trim(out) or ""
  return out ~= "" and out or "orca"
end

-- A gate that lets something through at most once every `gap` seconds (the [task done] bubble).
-- now() is passed in so tests can run it without Hammerspoon.
function M.throttle(gap)
  local last = nil
  return function(now)
    if last and now - last < gap then return false end
    last = now
    return true
  end
end
M.TASK_DONE_GAP = 120   -- seconds between [task done] bubbles

---------------------------------------------------------------- show from outside
-- hammerspoon://familiar-show shows every familiar (or just ?id=<persona id>).
-- The launcher app install.sh makes runs `open -g "hammerspoon://familiar-show"`,
-- which also starts Hammerspoon if it isn't running.
M.URL_EVENT = "familiar-show"
function M.showFromURL(params)
  local want = params and params.id
  for id, I in pairs(M.instances) do
    if (not want or want == "" or want == id) and I.show then I.show() end
  end
end

---------------------------------------------------------------- start
function M.start(opts)
  opts = opts or {}
  -- Opening (or re-opening) Hammerspoon, e.g. from the launcher, must not pop up its Console.
  -- The Console is still in the menu bar hammer menu.
  hs.openConsoleOnDockClick(false)
  hs.urlevent.bind(M.URL_EVENT, function(_, params) M.showFromURL(params) end)
  local pdir = assert(opts.persona, "familiar: persona folder missing"):gsub("/$", "")
  local core = opts.core or (debug.getinfo(1, "S").source:match("^@(.*)/[^/]+$") or ".")
  local P = hs.json.read(pdir .. "/persona.json")
  if not P then hs.alert.show("Familiar: can't read " .. pdir .. "/persona.json"); return end
  local ID = P.id or pdir:match("([^/]+)$")
  if M.instances[ID] then M.stop(ID) end

  local NAME = P.name or ID
  local BOT = P.orca_bot or NAME
  local C = P.colors or {}
  local PH_ = P.phrases or {}
  local BUB = P.bubbles or {}
  local QUIET = P.quiet or {}
  local TASKS = P.tasks or {}
  local function phrase(k, fallback) return PH_[k] or fallback end
  local function key(k) return "familiar." .. ID .. "." .. k end   -- settings never collide between personas

  local ORCA = findOrca(opts.orca)
  local script = core .. "/status.py"
  local AVATAR = hs.image.imageFromPath(pdir .. "/avatar.png")
  local LINES = readLines(pdir .. "/lines.txt")
  local S = tonumber(P.size) or 64
  local PW, PH, GAP = 320, 460, 8
  local isOpen, typing = false, false
  local pendingVoice, startVoice = false, nil
  local lastSeen = hs.settings.get(key("lastSeen")) or 0
  local info = {badge = 0, state = "idle", mood = ""}
  local tasks = nil   -- the tasks panel, set up below when persona.json has tasks.panel ~= false
  local finished, lastRunning = {}, nil
  local I = {id = ID, persona = P, dir = pdir, panels = {}}   -- the instance; phase 2 hooks hang off I.panels
  M.instances[ID] = I

  local scr = hs.screen.mainScreen():frame()
  local pos = hs.settings.get(key("pos")) or {x = scr.x + scr.w - S - 20, y = scr.y + 20}

  local function openChat(bot, chat)
    local function focus() hs.application.launchOrFocus("Orca") end
    if bot and chat then
      hs.task.new(ORCA, focus, {"bot", "chats", "open", chat, "--bot", bot, "--focus"}):start()
    else focus() end
  end

  ---------------------------------------------------------------- face (animated) + icon (clicks, ring, dot)
  local function hasAnim(n) return hs.fs.attributes(pdir .. "/anim/" .. n .. ".webp") ~= nil end
  local face = hs.webview.new({x = pos.x, y = pos.y + 2, w = S, h = S})
    :windowStyle({"borderless", "nonactivating"})
    :level(hs.drawing.windowLevels.floating)
    :behavior(hs.drawing.windowBehaviors.canJoinAllSpaces)
    :transparent(true):allowTextEntry(false):shadow(false)
  local faceState = nil
  local function setFace(state)
    local n = hasAnim(state) and state or (hasAnim("idle") and "idle" or nil)
    if not n then
      -- no animation for this mood and no idle.webp: fall back to the still avatar.png
      if faceState then faceState = nil; face:hide() end
      return
    end
    if n == faceState then return end
    faceState = n
    face:html(string.format([[<html><body style="margin:0;background:transparent;overflow:hidden">
<img src="anim/%s.webp" style="width:%dpx;height:%dpx;border-radius:50%%;display:block;object-fit:cover"></body></html>]], n, S, S),
      "file://" .. pdir .. "/")
  end

  local icon = hs.canvas.new({x = pos.x, y = pos.y, w = S + 8, h = S + 8})
  icon:level(hs.canvas.windowLevels.floating + 1)
  icon:behavior(hs.canvas.windowBehaviors.canJoinAllSpaces)
  icon:clickActivating(false)
  icon:canvasMouseEvents(true, true, false, false)

  local function drawIcon()
    local ring = (info.state == "alert") and hexColor(C.ring_alert or C.warn) or hexColor(C.ring)
    local r0 = S / 2
    local els = {
      {type = "circle", center = {x = r0 + 2, y = r0 + 4}, radius = r0, action = "fill",
       fillColor = {white = 0, alpha = faceState and 0 or 0.35}},
      {type = "circle", center = {x = r0, y = r0 + 2}, radius = r0, action = "clip"},
      faceState and {type = "circle", center = {x = r0, y = r0 + 2}, radius = r0, action = "fill", fillColor = {white = 0, alpha = 0.01}}
        or {type = "image", image = AVATAR, frame = {x = 0, y = 2, w = S, h = S}, imageScaling = "scaleProportionally"},
      {type = "resetClip"},
      {type = "circle", center = {x = r0, y = r0 + 2}, radius = r0 - 1, action = "stroke", strokeColor = ring, strokeWidth = 2.5},
    }
    local needsN = info.needs_n or 0
    local doneN = (info.fresh_n or 0) + #finished
    if needsN > 0 or doneN > 0 then
      local col = needsN > 0 and hexColor(C.red) or hexColor(C.green)
      local n = needsN > 0 and needsN or doneN
      local txt = n > 9 and "9+" or tostring(n)
      local d = r0 * 0.707   -- dot sits on the ring at bottom-right
      local cx, cy, r = r0 + d, r0 + 2 + d, 10
      table.insert(els, {type = "circle", center = {x = cx, y = cy}, radius = r, action = "strokeAndFill",
        fillColor = col, strokeColor = hexColor(C.bg), strokeWidth = 2})
      table.insert(els, {type = "text", text = hs.styledtext.new(txt, {font = {name = ".AppleSystemUIFontBold", size = 10.5},
        color = {white = 1}, paragraphStyle = {alignment = "center"}}), frame = {x = cx - r, y = cy - 7.5, w = 2 * r, h = 16}})
    end
    icon:replaceElements(els)
  end

  ---------------------------------------------------------------- dropdown
  local uc = hs.webview.usercontent.new("familiar")
  local panel = hs.webview.new({x = 0, y = 0, w = PW, h = PH}, {}, uc)
    :windowStyle({"borderless", "utility"})
    :level(hs.drawing.windowLevels.floating)
    :behavior(hs.drawing.windowBehaviors.canJoinAllSpaces)
    :transparent(true):allowTextEntry(true):shadow(true)

  local function placePanel()
    local f = icon:frame()
    local s = hs.screen.mainScreen():frame()
    local x = math.max(s.x + 4, f.x + f.w - PW)
    local y = f.y + f.h + GAP
    if y + PH > s.y + s.h then y = f.y - PH - GAP end
    panel:topLeft({x = x, y = y})
  end

  ---------------------------------------------------------------- speech bubble
  local BW_MAX, bubbleQ, bubbleBusy = 280, {}, false
  local bubble = hs.canvas.new({x = 0, y = 0, w = 10, h = 10})
  bubble:level(hs.canvas.windowLevels.floating + 2)
  bubble:behavior(hs.canvas.windowBehaviors.canJoinAllSpaces)
  bubble:clickActivating(false)
  bubble:canvasMouseEvents(true, false, false, false)
  local bubbleEv, showNextBubble = nil, nil
  bubble:mouseCallback(function()
    local ev = bubbleEv
    bubble:hide(0.15)
    if ev and ev.bot and ev.chat then openChat(ev.bot, ev.chat) end
  end)

  showNextBubble = function()
    local ev = table.remove(bubbleQ, 1)
    if not ev then bubbleBusy = false; return end
    if not icon:isShowing() or isOpen then bubbleQ = {}; bubbleBusy = false; return end
    bubbleBusy, bubbleEv = true, ev
    local HF = {font = {name = ".AppleSystemUIFontBold", size = 11}, color = hexColor(C.accent)}
    local BF = {font = {name = ".AppleSystemUIFont", size = 12}, color = hexColor(C.fg)}
    local htxt, btxt = ev.line or ev.kind or "", ev.title or ""
    local function tw(t, a) return hs.drawing.getTextDrawingSize(hs.styledtext.new(t, a)).w end
    local function wrapCount(t, a, maxw)
      if t == "" then return 0 end
      local n, cur = 1, ""
      for word in t:gmatch("%S+") do
        local try = cur == "" and word or (cur .. " " .. word)
        if cur ~= "" and tw(try, a) > maxw then n, cur = n + 1, word else cur = try end
      end
      return n
    end
    local w = math.min(BW_MAX, math.max(tw(htxt, HF), tw(btxt, BF)) + 28)
    local inner = w - 28
    local hl = math.max(1, wrapCount(htxt, HF, inner))
    local lines = math.min(6, wrapCount(btxt, BF, inner))
    local hh = hl * 15
    local h = 9 + hh + (lines > 0 and (4 + lines * 16) or 0) + 10
    local tail = 8
    local f = icon:frame()
    local sf = hs.screen.mainScreen():frame()
    local above = f.y - h - tail - 2 >= sf.y
    local x = math.max(sf.x + 4, math.min(f.x + S / 2 - w + 40, sf.x + sf.w - w - 4))
    local y = above and (f.y - h - tail + 2) or (f.y + f.h + 2)
    local tx = math.max(16, math.min(w - 16, f.x + S / 2 - x))
    local bg = hexColor(C.bg, 0.97)
    local edge = hexColor(C.accent_dark)
    local by = above and 0 or tail
    local tailPts = above and {{x = tx - 8, y = h - 1}, {x = tx, y = h + tail}, {x = tx + 8, y = h - 1}}
                          or {{x = tx - 8, y = tail + 1}, {x = tx, y = 0}, {x = tx + 8, y = tail + 1}}
    bubble:frame({x = x, y = y, w = w, h = h + tail})
    bubble:replaceElements({
      {type = "rectangle", frame = {x = 1, y = by + 1, w = w - 2, h = h - 2}, roundedRectRadii = {xRadius = 12, yRadius = 12},
       action = "strokeAndFill", fillColor = bg, strokeColor = edge, strokeWidth = 1.5},
      {type = "segments", coordinates = tailPts, action = "fill", fillColor = bg, closed = true},
      {type = "segments", coordinates = tailPts, action = "stroke", strokeColor = edge, strokeWidth = 1.5},
      {type = "rectangle", frame = {x = tx - 7, y = above and h - 3 or tail, w = 14, h = 3}, action = "fill", fillColor = bg},
      {type = "text", text = hs.styledtext.new(htxt, HF), frame = {x = 12, y = by + 9, w = w - 24, h = hh + 2}},
      {type = "text", text = hs.styledtext.new(btxt, BF), frame = {x = 12, y = by + 9 + hh + 4, w = w - 24, h = lines * 16 + 4}},
    })
    bubble:show(0.2)
    I.bubbleTimer = hs.timer.doAfter(math.min(14, 6 + (#htxt + #btxt) / 25), function()
      if bubbleEv == ev then bubble:hide(0.4) end
      I.bubbleNext = hs.timer.doAfter(0.6, showNextBubble)
    end)
  end

  local quiet = hs.settings.get(key("quiet")) or false
  local function say(ev)
    if quiet then return end
    if #bubbleQ >= (tonumber(BUB.max_queued) or 4) then table.remove(bubbleQ, 1) end
    table.insert(bubbleQ, ev)
    if not bubbleBusy then showNextBubble() end
  end
  I.say = function(text) say({kind = "", line = text, title = ""}) end

  local lastPick = {}
  local function pick(list)
    if not list or #list == 0 then return nil end
    if #list == 1 then return list[1] end
    local i, tries = nil, 0
    repeat i = math.random(#list); tries = tries + 1 until list[i] ~= lastPick[list] or tries > 10
    lastPick[list] = list[i]
    return list[i]
  end
  local function lineFor(ev)
    local t = (ev.title or ""):lower()
    for _, sp in ipairs(LINES.titles) do
      if t:find(sp[1], 1, true) and #sp[2] > 0 then return pick(sp[2]) end
    end
    return pick(LINES.kinds[(ev.kind or ""):lower()]) or ev.kind
  end
  math.randomseed(os.time())

  -- quiet while one of these apps is in front (default: Orca, where you're already looking)
  local quietApps = {}
  for _, a in ipairs(QUIET.when_these_apps_are_in_front or {"Orca"}) do quietApps[a] = true end
  local function appQuiet()
    local a = hs.application.frontmostApplication()
    return a and quietApps[a:name()] or false
  end

  -- bubbles + Mac notifications for anything new. The first check only records what exists.
  local notified = hs.settings.get(key("notified")) or {}
  local primed = next(notified) ~= nil
  local function notify(events)
    local fresh = false
    for _, ev in ipairs(events or {}) do
      if not notified[ev.key] then
        notified[ev.key] = true; fresh = true
        if primed then
          ev.line = lineFor(ev)
          local busy = appQuiet()
          if not busy or (ev.kind == "Needs you" and QUIET.needs_you_still_speaks ~= false) then say(ev) end
          if not busy and QUIET.mac_notifications ~= false then
            hs.notify.new(function() openChat(ev.bot, ev.chat) end,
              {title = NAME .. " · " .. ev.kind, subTitle = ev.title, informativeText = ev.text or "",
               contentImage = AVATAR, withdrawAfter = 0, hasActionButton = true, actionButtonTitle = "Open"}):send()
          end
        end
      end
    end
    primed = true
    if fresh then hs.settings.set(key("notified"), notified) end
  end

  local function statusArgs(mode, extra)
    local a = {script, pdir, ORCA, mode, tostring(math.floor(lastSeen))}
    if extra then table.insert(a, extra) end
    return a
  end

  local function refreshIcon()
    I.iconTask = hs.task.new("/usr/bin/python3", function(code, out)
      if code ~= 0 then return end
      local ok, d = pcall(hs.json.decode, out or "")
      if not (ok and d) then return end
      info = d
      local events = d.events or {}
      if d.ok and d.running then
        local now = {}
        for _, r in ipairs(d.running) do now[r.key] = r end
        if lastRunning then
          for k, r in pairs(lastRunning) do
            if not now[k] then
              table.insert(finished, r)
              table.insert(events, {key = "done:" .. k .. ":" .. math.floor(hs.timer.secondsSinceEpoch()),
                kind = "Done", title = r.title, text = r.sub or "", bot = r.bot, chat = r.chat})
            end
          end
        end
        lastRunning = now
      end
      setFace(d.state or "idle")
      if faceState and icon:isShowing() and not face:isVisible() then face:show() end
      drawIcon(); notify(events)
    end, statusArgs("icon"))
    I.iconTask:start()
  end

  local function refreshPanel()
    if typing or not isOpen then return end
    I.panelTask = hs.task.new("/usr/bin/python3", function(code, out)
      if code == 0 and out and #out > 0 then
        panel:html(out, "file://" .. pdir .. "/")
        if pendingVoice then I.voiceTimer = hs.timer.doAfter(0.5, startVoice) end
      end
    end, statusArgs("open", hs.json.encode(finished)))
    I.panelTask:start()
  end

  startVoice = function()
    pendingVoice = false
    hs.focus(); local w = panel:hswindow(); if w then w:focus() end
    panel:evaluateJavaScript("window.voiceAsk && window.voiceAsk()")
    I.dictTimer = hs.timer.doAfter(0.3, function()
      local hsapp = hs.application.get("Hammerspoon")
      if not (hsapp and hsapp:selectMenuItem({"Edit", "Start Dictation"})) then
        hs.alert.show("Couldn't start dictation. Press Fn twice instead.")
      end
    end)
  end

  local function refresh() refreshIcon(); refreshPanel() end

  local function setOpen(o)
    isOpen = o
    if o then
      if tasks then tasks.close() end
      panel:html(string.format("<body style='margin:0;background:%s;color:%s;font:12px -apple-system;padding:14px;border-radius:14px'>%s</body>",
        htmlEscape(C.bg or "#1f2126"), htmlEscape(C.muted or "#999"), htmlEscape(phrase("loading", "Loading…"))))
      bubbleQ = {}; bubble:hide()
      placePanel(); panel:show()
      hs.focus()
      local w = panel:hswindow(); if w then w:focus() end
      refreshPanel()
    else
      panel:hide(); typing = false; finished = {}
      lastSeen = hs.timer.secondsSinceEpoch() * 1000
      hs.settings.set(key("lastSeen"), lastSeen)
      refreshIcon()
    end
  end

  local function hideAll()
    icon:hide(); face:hide(); bubble:hide(); if isOpen then setOpen(false) end
    if tasks then tasks.close() end
  end
  local function showAll()
    if faceState then face:show() end; icon:show(); refresh()
  end

  ---------------------------------------------------------------- icon click / drag
  icon:mouseCallback(function(_, msg)
    if msg ~= "mouseDown" then return end
    -- right-click or control-click: the tasks panel
    local btn = hs.eventtap.checkMouseButtons()
    if tasks and (btn.right or hs.eventtap.checkKeyboardModifiers().ctrl) then
      tasks.toggle(); return
    end
    local start = hs.mouse.absolutePosition()
    local f0 = icon:frame()
    local moved = false
    if I.drag then I.drag:stop() end
    I.drag = hs.timer.doEvery(0.01, function()
      local p = hs.mouse.absolutePosition()
      local dx, dy = p.x - start.x, p.y - start.y
      if math.abs(dx) + math.abs(dy) > 3 then moved = true end
      if moved then
        icon:topLeft({x = f0.x + dx, y = f0.y + dy})
        face:topLeft({x = f0.x + dx, y = f0.y + dy + 2})
        if isOpen then placePanel() end
        if tasks and tasks.isOpen then tasks.close() end
        if bubble:isShowing() then bubble:hide() end
      end
      if not hs.eventtap.checkMouseButtons().left then
        I.drag:stop(); I.drag = nil
        if moved then
          local f = icon:frame(); hs.settings.set(key("pos"), {x = f.x, y = f.y})
        else
          setOpen(not isOpen)
        end
      end
    end)
  end)

  ---------------------------------------------------------------- messages from the dropdown
  uc:setCallback(function(msg)
    local b = msg.body or {}
    if b.type == "typing" then
      typing = b.active and true or false
    elseif b.type == "open" then
      if b.bot and b.chat then openChat(b.bot, b.chat)
      elseif b.wt then
        hs.task.new(ORCA, function() hs.application.launchOrFocus("Orca") end,
          {"worktree", "activate", "--worktree", "id:" .. b.wt}):start()
      else hs.application.launchOrFocus("Orca") end
      setOpen(false)
    elseif b.type == "ask" and b.text and #b.text > 0 then
      hs.task.new(ORCA, function(_, out)
        local ok, data = pcall(hs.json.decode, out or "")
        local home
        if ok and data and data.result then
          for _, c in ipairs(data.result.chats or {}) do if c.home then home = c.id end end
        end
        if home then
          hs.task.new(ORCA, function() hs.timer.doAfter(3, refreshPanel) end, {"agent", "send", home, b.text}):start()
        else
          hs.alert.show(NAME .. ": " .. phrase("no_home_chat", "Couldn't find my Home chat. Is Orca open?"))
        end
      end, {"bot", "chats", "--bot", BOT, "--json"}):start()
    elseif b.type == "tasks" then
      -- Phase 2 seam: a tasks panel registers itself as I.panels.tasks(I, TASKS).
      if I.panels.tasks then I.panels.tasks(I, TASKS)
      elseif tasks then setOpen(false); tasks.open(); return end
      setOpen(false)
    elseif b.type == "quit" then
      if P.close_button == "quit" then
        hs.timer.doAfter(0.1, function() hs.application.get("Hammerspoon"):kill() end)
      else
        hideAll()
      end
    end
  end)

  ---------------------------------------------------------------- start
  setFace("idle"); if faceState then face:show() end
  drawIcon(); icon:show()
  refresh()
  I.timer = hs.timer.doEvery(30, refresh)
  I.objects = {icon = icon, face = face, panel = panel, bubble = bubble, uc = uc}
  I.setOpen, I.hide, I.show, I.refresh = setOpen, hideAll, showAll, refresh   -- I.show is replaced below with show + [hello]
  I.voice = function() pendingVoice = true end

  -- a bubble that isn't about an Orca event: skipped (returns false) when the dropdown is open,
  -- the familiar is hidden, another bubble is showing, bubbles are off or a quiet app is in front
  local function chatter(text)
    if not text or quiet or isOpen or not icon:isShowing() or bubbleBusy or appQuiet() then return false end
    say({kind = "", line = text, title = ""})
    return true
  end

  -- [hello]: said when the familiar is shown by the launcher (hammerspoon://familiar-show) or the hide/show hotkey
  local function hello()
    I.helloTimer = hs.timer.doAfter(0.6, function() chatter(pick(LINES.kinds["hello"])) end)
  end
  I.show = function() showAll(); hello() end

  -- [task done]: said when you tick a task in the tasks panel, at most once every 2 minutes
  local taskDoneGate = M.throttle(M.TASK_DONE_GAP)
  local function taskDone()
    local list = LINES.kinds["task done"]
    if not list or #list == 0 then return end
    if not (icon:isShowing() and not isOpen and not bubbleBusy and not quiet and not appQuiet()) then return end
    if taskDoneGate(hs.timer.secondsSinceEpoch()) then chatter(pick(list)) end
  end

  I.hotkeys = {}
  local function bind(spec, fn)
    local mods, k = parseHotkey(spec)
    if mods then table.insert(I.hotkeys, hs.hotkey.bind(mods, k, fn)) end
  end
  local HK = P.hotkeys or {}
  bind(HK.ask, function()
    -- one key: open the ask box and start listening; it sends when you stop talking
    if faceState then face:show() end; icon:show()
    pendingVoice = true
    if isOpen then startVoice() else setOpen(true) end
  end)
  bind(HK.hide_show, function()
    if icon:isShowing() then hideAll() else I.show() end
  end)
  bind(HK.bubbles_on_off, function()
    quiet = not quiet
    hs.settings.set(key("quiet"), quiet)
    if quiet then
      bubbleQ = {}; bubble:hide(); hs.alert.show(NAME .. ": " .. phrase("bubbles_off", "Bubbles off."))
    else
      hs.alert.show(NAME .. ": bubbles on."); chatter(phrase("bubbles_on", nil))
    end
  end)

  -- a random aside every so often when nothing else is happening
  local lo = tonumber(BUB.idle_every_min_minutes) or 45
  local hi = math.max(lo, tonumber(BUB.idle_every_max_minutes) or 100)
  local function scheduleIdle()
    I.idle = hs.timer.doAfter(math.random(lo, hi) * 60, function()
      if (info.needs_n or 0) == 0 then chatter(pick(LINES.idle)) end
      scheduleIdle()
    end)
  end
  if #LINES.idle > 0 then scheduleIdle() end
  ---------------------------------------------------------------- tasks panel
  if TASKS.panel ~= false then
    local okT, FT = pcall(require, "familiar_tasks")
    if okT then
      local okA, t = pcall(FT.attach, {id = ID, name = NAME, pdir = pdir, core = core, cfg = TASKS,
        iconFrame = function() return icon:frame() end,
        onTaskDone = taskDone,
        closeDropdown = function() if isOpen then setOpen(false) end end})
      if okA then tasks = t; I.tasks = t else print("familiar: tasks panel failed to start: " .. tostring(t)) end
    else
      print("familiar: couldn't load familiar_tasks.lua: " .. tostring(FT))
    end
  end
  if tasks then
    bind(HK.tasks or "ctrl+alt+t", function()
      if faceState then face:show() end; icon:show()
      tasks.toggle()
    end)
    -- right-clicks never reach the canvas reliably, so catch them here (only on the avatar)
    I.rightTap = hs.eventtap.new({hs.eventtap.event.types.rightMouseDown}, function(ev)
      if not icon:isShowing() then return false end
      local p, f = ev:location(), icon:frame()
      if p.x >= f.x and p.x <= f.x + f.w and p.y >= f.y and p.y <= f.y + f.h then
        hs.timer.doAfter(0, tasks.toggle)
        return true
      end
      return false
    end):start()
  end
  local lastDay = os.date("%Y-%m-%d")
  local tasksTick = 0
  I.clock = hs.timer.doEvery(60, function()
    local d = os.date("*t")
    if tasks then
      tasksTick = tasksTick + 1
      local day = os.date("%Y-%m-%d")
      if day ~= lastDay or tasksTick % 10 == 0 then lastDay = day; tasks.reload() end   -- overdue changes at midnight
      tasks.morning(function()
        return not isOpen and not tasks.isOpen and icon:isShowing() and not bubbleBusy and not quiet
          and not appQuiet() and (info.needs_n or 0) == 0
      end, say, phrase("tasks_morning", "Today:"))
    end
    if BUB.timed_lines_weekdays_only ~= false and (d.wday == 1 or d.wday == 7) then return end
    for _, tm in ipairs(LINES.timed) do
      if d.hour == tm[1] and d.min == tm[2] then chatter(pick(tm[3])) end
    end
  end)

  return I
end

---------------------------------------------------------------- phase 2 seam
-- Register a second panel (e.g. tasks) for a persona: fn(instance, tasksConfig) is called
-- when the dropdown's tasks button is clicked.
function M.addPanel(id, name, fn)
  local I = M.instances[id]
  if I then I.panels[name] = fn end
end

M.readLines = readLines   -- exposed for tests

function M.stop(id)
  local I = M.instances[id]
  if not I then return end
  for _, t in ipairs({"timer", "idle", "clock", "drag", "bubbleTimer", "bubbleNext", "voiceTimer", "dictTimer", "helloTimer"}) do
    if I[t] then I[t]:stop() end
  end
  for _, h in ipairs(I.hotkeys or {}) do h:delete() end
  if I.rightTap then I.rightTap:stop() end
  if I.tasks then pcall(I.tasks.stop) end
  for _, o in pairs(I.objects or {}) do if o.delete then o:delete() end end
  M.instances[id] = nil
  if next(M.instances) == nil then hs.urlevent.bind(M.URL_EVENT, nil) end
end

return M
