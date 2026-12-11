--!nonstrict
-- Active workspace as a solid rounded square; inactive workspaces as numbers.
-- Works on Umbriel and Hyprland, per monitor, with click and scroll switching.

local comp = noctalia.compositor.name() or ""
local list = {}
local busy = false
local pending = false
local cachedOutput = nil

-- Compositor/async callbacks lack the bar snapshot, so cache the monitor name from update().
local function myOutput()
  local out = type(barWidget.outputName) == "function" and barWidget.outputName() or barWidget.outputName
  if type(out) == "string" and out ~= "" then
    cachedOutput = out
  end
  return cachedOutput
end

local function switchWorkspace(w)
  if comp == "umbriel" then
    if w.output and w.output ~= "" then
      noctalia.runAsync({ "umbriel", "msg", "workspace-switch", "--index", w.target, "--output", w.output })
    else
      noctalia.runAsync({ "umbriel", "msg", "workspace-switch", "--index", w.target })
    end
  elseif comp == "hyprland" then
    noctalia.runAsync({ "hyprctl", "dispatch", "workspace", w.target })
  end
end

local function renderBar()
  local items = {}
  for _, w in ipairs(list) do
    local ws = w
    local child
    if ws.active then
      child = ui.box({
        width = 11,
        height = 11,
        radius = 3,
        fill = ws.urgent and "error" or (ws.focused and "primary" or "on_surface"),
      })
    else
      child = ui.label({
        text = ws.label,
        fontSize = 12,
        fontWeight = ws.occupied and "medium" or nil,
        color = ws.urgent and "error" or (ws.occupied and "on_surface" or "on_surface_variant"),
      })
    end
    table.insert(items, ui.row({
      key = "ws-" .. ws.key,
      width = 18,
      height = 20,
      align = "center",
      justify = "center",
      tooltip = "Workspace " .. ws.label,
      onClick = function()
        switchWorkspace(ws)
      end,
    }, { child }))
  end
  barWidget.render(ui.row({ gap = 6, align = "center" }, items))
end

local function finish(nextList)
  busy = false
  if nextList then
    list = nextList
    renderBar()
  end
  if pending then
    pending = false
    refresh()
  end
end

function refresh()
  if busy then
    pending = true
    return
  end
  busy = true
  local out = myOutput()

  if comp == "umbriel" then
    noctalia.runAsync({ "umbriel", "workspaces", "--json" }, function(res)
      if res.exitCode ~= 0 then
        finish(nil)
        return
      end
      local ok, data = pcall(noctalia.json.decode, res.stdout or "")
      if not ok or type(data) ~= "table" then
        finish(nil)
        return
      end
      if not out or out == "" then
        local seen = nil
        for _, w in ipairs(data) do
          if type(w) == "table" and type(w.output) == "string" and w.output ~= "" then
            if seen and seen ~= w.output then
              finish(nil)
              return
            end
            seen = w.output
          end
        end
      end
      local rows = {}
      for _, w in ipairs(data) do
        if type(w) == "table" and (not out or out == "" or w.output == out) then
          table.insert(rows, {
            order = tonumber(w.index) or 0,
            key = tostring(w.id or w.index),
            target = tostring(w.index),
            output = tostring(w.output or ""),
            label = tostring(w.name or w.index),
            active = w.active == true,
            focused = w.focused == true,
            occupied = w.occupied == true,
            urgent = w.urgent == true,
          })
        end
      end
      table.sort(rows, function(a, b)
        return a.order < b.order
      end)
      finish(rows)
    end)
    return
  end

  if comp == "hyprland" then
    noctalia.runAsync({ "hyprctl", "-j", "monitors" }, function(mres)
      local mok, mons = pcall(noctalia.json.decode, mres.stdout or "")
      if (not out or out == "") and mok and type(mons) == "table" and #mons > 1 then
        finish(nil)
        return
      end
      local activeId, monFocused = nil, false
      if mok and type(mons) == "table" then
        for _, m in ipairs(mons) do
          if type(m) == "table" and (not out or out == "" or m.name == out) then
            activeId = type(m.activeWorkspace) == "table" and m.activeWorkspace.id or nil
            monFocused = m.focused == true
            if out and out ~= "" then
              break
            end
          end
        end
      end
      noctalia.runAsync({ "hyprctl", "-j", "workspaces" }, function(wres)
        local wok, wsData = pcall(noctalia.json.decode, wres.stdout or "")
        if not wok or type(wsData) ~= "table" then
          finish(nil)
          return
        end
        local rows = {}
        for _, w in ipairs(wsData) do
          if type(w) == "table" and (tonumber(w.id) or 0) > 0 and (not out or out == "" or w.monitor == out) then
            local isActive = w.id == activeId
            table.insert(rows, {
              order = tonumber(w.id) or 0,
              key = tostring(w.id),
              target = tostring(w.id),
              output = tostring(w.monitor or ""),
              label = tostring(w.name or w.id),
              active = isActive,
              focused = isActive and monFocused,
              occupied = (tonumber(w.windows) or 0) > 0,
              urgent = false,
            })
          end
        end
        table.sort(rows, function(a, b)
          return a.order < b.order
        end)
        finish(rows)
      end)
    end)
    return
  end

  finish(nil)
end

-- Subscribe natively to compositor workspace events (Umbriel + Hyprland).
pcall(function()
  noctalia.compositor.subscribe({ events = { "workspaces" } }, function(event)
    if event ~= "error" then
      refresh()
    end
  end)
end)

function onScroll(dir)
  local down = (type(dir) == "number" and dir > 0) or dir == "down"
  if comp == "umbriel" then
    noctalia.runAsync({ "umbriel", "msg", down and "workspace-next" or "workspace-previous" })
  elseif comp == "hyprland" then
    noctalia.runAsync({ "hyprctl", "dispatch", "workspace", down and "m+1" or "m-1" })
  end
end

function update()
  noctalia.setUpdateInterval(2000)
  refresh()
end

refresh()
