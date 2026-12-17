-- Familiar tasks panel: a persona-styled task list that slides out beside the avatar.
-- Loaded by familiar.lua; you should not need to edit it. The data and the page come from
-- tasks.py (so file writes are atomic and keep fields and key order); this file is the glue:
-- windows, clicks, hotkey, live file watching, the avatar badge count and the morning bubble.

local T = {}

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

-- Where the tasks file lives: persona.json tasks.file, "~" allowed. Empty means
-- ~/.familiar/<persona id>/tasks.json (outside the install folder, so reinstalling never loses it).
function T.resolvePath(cfg, id)
  local home = os.getenv("HOME")
  local f = trim(cfg and cfg.file)
  if f == "" then return home .. "/.familiar/" .. id .. "/tasks.json" end
  if f:sub(1, 2) == "~/" then return home .. f:sub(2) end
  if f:sub(1, 1) ~= "/" then return home .. "/.familiar/" .. id .. "/" .. f end
  return f
end

-- ctx: id, name, pdir, core, cfg (persona tasks), iconFrame(), closeDropdown(), onTaskDone()
function T.attach(ctx)
  local cfg = ctx.cfg or {}
  local file = T.resolvePath(cfg, ctx.id)
  local script = ctx.core .. "/tasks.py"
  local W, H, GAP = 340, 500, 10
  local self = {file = file, badge = 0, data = nil, isOpen = false}
  local uc = hs.webview.usercontent.new("familiartasks")
  local ucBig = hs.webview.usercontent.new("familiartasks")
  local panel = hs.webview.new({x = 0, y = 0, w = W, h = H}, {}, uc)
    :windowStyle({"borderless", "utility"})
    :level(hs.drawing.windowLevels.floating)
    :behavior(hs.drawing.windowBehaviors.canJoinAllSpaces)
    :transparent(true):allowTextEntry(true):shadow(true)
  local big = nil
  local timers = {}

  local function py(args, cb)
    local t = hs.task.new("/usr/bin/python3", function(code, out, err)
      if code ~= 0 then print("familiar tasks: tasks.py failed: " .. tostring(err)) end
      cb(code, out or "")
    end, args)
    self.lastTask = t
    t:start()
  end

  -- push fresh data to whichever views are showing, and update the badge
  local function push(out)
    out = trim(out)
    if out == "" then return end
    local ok, d = pcall(hs.json.decode, out)
    if not (ok and d) then return end
    self.data = d
    self.badge = d.ok and (tonumber(d.badge) or 0) or 0
    if self.isOpen then panel:evaluateJavaScript("window.setData && window.setData(" .. out .. ")") end
    if big and big:isVisible() then big:evaluateJavaScript("window.setData && window.setData(" .. out .. ")") end
  end

  function self.reload() py({script, "load", file}, function(code, out) if code == 0 then push(out) end end) end

  local function apply(op, after)
    py({script, "apply", file, hs.json.encode(op)}, function(code, out)
      if code == 0 then push(out); if after then after() end end
    end)
  end

  -- watch the folder, not the file: atomic writes (ours and the bot's) replace the file
  local dir, base = file:match("^(.*)/([^/]+)$")
  local parent = dir:match("^(.*)/[^/]+$")
  if parent and not hs.fs.attributes(parent) then hs.fs.mkdir(parent) end
  if not hs.fs.attributes(dir) then hs.fs.mkdir(dir) end
  local function startWatcher()
    if self.watcher then self.watcher:stop() end
    self.watcher = hs.pathwatcher.new(dir, function(paths)
      for _, p in ipairs(paths) do
        if p:match("([^/]+)$") == base then
          if timers.debounce then timers.debounce:stop() end
          timers.debounce = hs.timer.doAfter(0.3, self.reload)
          return
        end
      end
    end):start()
  end
  startWatcher()

  ---------------------------------------------------------------- compact panel
  local function placement()
    local f = ctx.iconFrame()
    local s = hs.screen.mainScreen():frame()
    for _, sc in ipairs(hs.screen.allScreens()) do
      local sf = sc:frame()
      local cx, cy = f.x + f.w / 2, f.y + f.h / 2
      if cx >= sf.x and cx < sf.x + sf.w and cy >= sf.y and cy < sf.y + sf.h then s = sf end
    end
    -- slide out on the side away from the nearer screen edge
    local right = (f.x + f.w / 2) < (s.x + s.w / 2)
    local x = right and (f.x + f.w + GAP) or (f.x - W - GAP)
    x = math.max(s.x + 4, math.min(x, s.x + s.w - W - 4))
    local y = math.max(s.y + 4, math.min(f.y, s.y + s.h - H - 4))
    return x, y, right and -1 or 1
  end

  local closeTap
  local escKey
  local function stopOutside()
    if closeTap then closeTap:stop(); closeTap = nil end
    if escKey then escKey:delete(); escKey = nil end
  end

  function self.close()
    if not self.isOpen then return end
    self.isOpen = false
    stopOutside()
    if timers.slide then timers.slide:stop() end
    panel:hide(0.12)
  end

  local function inside(p, f) return p.x >= f.x and p.x <= f.x + f.w and p.y >= f.y and p.y <= f.y + f.h end

  function self.open(selectKey)
    if ctx.closeDropdown then ctx.closeDropdown() end
    self.isOpen = true
    py({script, "page", ctx.pdir, file, "compact"}, function(code, out)
      if code ~= 0 or not self.isOpen then return end
      panel:html(out, "file://" .. ctx.pdir .. "/")
      local x, y, dir_ = placement()
      local step, n = 0, 7
      panel:topLeft({x = x + dir_ * 28, y = y})
      panel:show(0.15)
      hs.focus(); local w = panel:hswindow(); if w then w:focus() end
      if timers.slide then timers.slide:stop() end
      timers.slide = hs.timer.doEvery(0.016, function()
        step = step + 1
        local k = 1 - (1 - step / n) ^ 3
        panel:topLeft({x = x + dir_ * 28 * (1 - k), y = y})
        if step >= n then timers.slide:stop(); timers.slide = nil end
      end)
      if selectKey then panel:evaluateJavaScript("window.select(" .. hs.json.encode({selectKey}):sub(2, -2) .. ")") end
      self.reload()
    end)
    -- click anywhere else (or Esc) closes it
    stopOutside()
    closeTap = hs.eventtap.new({hs.eventtap.event.types.leftMouseDown, hs.eventtap.event.types.rightMouseDown}, function(ev)
      local p = ev:location()
      if inside(p, panel:frame()) or inside(p, ctx.iconFrame()) then return false end
      hs.timer.doAfter(0, self.close)
      return false
    end):start()
    escKey = hs.hotkey.bind({}, "escape", function() self.close() end)
  end

  function self.toggle() if self.isOpen then self.close() else self.open() end end

  ---------------------------------------------------------------- bigger view
  function self.openBig(key)
    self.close()
    if not big then
      local s = hs.screen.mainScreen():frame()
      big = hs.webview.new({x = s.x + (s.w - 760) / 2, y = s.y + (s.h - 600) / 2, w = 760, h = 600}, {}, ucBig)
        :windowStyle({"titled", "closable", "resizable", "miniaturizable"})
        :level(hs.drawing.windowLevels.normal)
        :allowTextEntry(true):shadow(true):deleteOnClose(false)
        :windowTitle((cfg.title and cfg.title ~= "") and cfg.title or (ctx.name .. "'s tasks"))
      big:windowCallback(function(action) if action == "closing" then big = nil end end)
    end
    py({script, "page", ctx.pdir, file, "big"}, function(code, out)
      if code ~= 0 then return end
      big:html(out, "file://" .. ctx.pdir .. "/")
      big:show()
      hs.focus(); local w = big:hswindow(); if w then w:focus() end
      if key and key ~= "" then
        timers.sel = hs.timer.doAfter(0.25, function()
          big:evaluateJavaScript("window.select(" .. hs.json.encode({key}):sub(2, -2) .. ")")
        end)
      end
    end)
  end

  ---------------------------------------------------------------- messages from either view
  local function onMessage(msg)
    local b = msg.body or {}
    if b.type == "close" then self.close()
    elseif b.type == "big" then self.openBig(b.key)
    elseif b.type == "closebig" then if big then big:hide() end
    elseif b.type == "collapse" then
      if big then big:hide() end
      self.open()
    elseif b.type == "url" and type(b.url) == "string" then
      local scheme = b.url:match("^(%a[%w+.-]*):")
      if scheme and scheme:lower() ~= "javascript" then
        self.close(); hs.urlevent.openURL(b.url)
      end
    elseif b.type == "toggle" then
      -- ticking a task off (not un-ticking) lets the familiar say a [task done] line
      apply(b, (b.done and ctx.onTaskDone) and ctx.onTaskDone or nil)
    elseif b.type == "add" or b.type == "update" or b.type == "delete" or b.type == "undelete" then
      apply(b)
    end
  end
  uc:setCallback(onMessage)
  ucBig:setCallback(onMessage)

  ---------------------------------------------------------------- morning bubble
  -- once a day, the first time the familiar is idle after morning_after (default 08:00)
  local mh, mm = tostring(cfg.morning_after or "08:00"):match("^(%d%d?):(%d%d)$")
  mh, mm = tonumber(mh) or 8, tonumber(mm) or 0
  function self.morning(canSpeak, say, header)
    if cfg.morning_bubble == false then return end
    local d = os.date("*t")
    if d.hour * 60 + d.min < mh * 60 + mm then return end
    local today = os.date("%Y-%m-%d")
    local k = "familiar." .. ctx.id .. ".tasksMorning"
    if hs.settings.get(k) == today then return end
    local list = self.data and self.data.ok and self.data.morning or {}
    if #list == 0 or not canSpeak() then return end
    hs.settings.set(k, today)
    say({kind = "", line = header, title = table.concat(list, " · ")})
  end

  function self.stop()
    self.isOpen = false
    stopOutside()
    for _, t in pairs(timers) do if t.stop then t:stop() end end
    if self.watcher then self.watcher:stop() end
    panel:delete()
    if big then big:delete() end
  end

  self.reload()
  return self
end

return T
