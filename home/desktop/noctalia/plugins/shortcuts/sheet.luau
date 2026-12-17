local columns = {
  { "Appearance", "Apps", "Media", "Monitors" },
  { "Windows", "Layouts", "Navigation" },
  { "Workspaces", "System" },
}
local icons = {
  Appearance = "palette", Apps = "apps", Media = "volume", Monitors = "device-desktop",
  Windows = "app-window", Layouts = "layout", Navigation = "arrows-move",
  Workspaces = "layers", System = "settings",
}
local colors = { "primary", "secondary", "tertiary" }
local rows, query, generation = {}, "", 0

local function shortcut(row, color)
  local children = {
    ui.label({ text = row.title, fontSize = 13, flexGrow = 1, maxLines = 2 }),
  }
  for i, key in ipairs(row.keys) do
    local last = i == #row.keys
    table.insert(children, ui.row({
      radius = 5, paddingH = 6, paddingV = 2,
      fill = last and (color .. "/0.18") or "surface_container_high",
    }, {
      ui.label({ text = key, fontSize = 12, fontWeight = "medium", color = last and color or "on_surface" }),
    }))
  end
  return ui.row({ align = "center", gap = 4, paddingV = 2 }, children)
end

local function section(name, items, color)
  local nodes = {
    ui.row({ gap = 8, align = "center", paddingV = 4 }, {
      ui.glyph({ name = icons[name], color = color, size = 18 }),
      ui.label({ text = name, color = color, fontSize = 15, fontWeight = "bold", flexGrow = 1 }),
      ui.label({ text = tostring(#items), color = "on_surface_variant", fontSize = 12 }),
    }),
  }
  for _, item in ipairs(items) do
    table.insert(nodes, shortcut(item, color))
  end
  return ui.column({ gap = 2, paddingH = 14, paddingV = 10, radius = 14, fill = "surface_container" }, nodes)
end

local function matches(text)
  for word in query:lower():gmatch("%S+") do
    if not text:find(word, 1, true) then return false end
  end
  return true
end

local function render(message)
  local groups, count = {}, 0
  for _, row in ipairs(rows) do
    if matches(row.search) then
      groups[row.group] = groups[row.group] or {}
      table.insert(groups[row.group], row)
      count = count + 1
    end
  end

  local grid = {}
  for i, names in ipairs(columns) do
    local cards = {}
    for _, name in ipairs(names) do
      if groups[name] then
        table.insert(cards, section(name, groups[name], colors[i]))
      end
    end
    if #cards > 0 then
      table.insert(grid, ui.column({ gap = 12, flexGrow = 1 }, cards))
    end
  end

  local header = ui.row({ gap = 14, align = "center" }, {
    ui.glyph({ name = "keyboard", size = 26, color = "primary" }),
    ui.label({ text = "Keyboard shortcuts", fontWeight = "bold", fontSize = 20 }),
    ui.glyph({ name = "search", size = 18, color = "on_surface_variant" }),
    ui.input({
      key = "search", value = query, placeholder = "Search by app, action or key",
      focus = true, flexGrow = 1, controlSize = "md",
      onChange = function(value)
        if query ~= value then
          query = value
          render()
        end
      end,
    }),
    ui.label({ text = count .. " / " .. #rows, fontSize = 13, color = "on_surface_variant" }),
    ui.button({ glyph = "close", variant = "ghost", tooltip = "Close", onClick = function() panel.close() end }),
  })
  local body
  if #grid == 0 then
    body = ui.column({ flexGrow = 1, align = "center", justify = "center" }, {
      ui.label({ text = message or "No shortcuts found. Try a shorter search.", color = "on_surface_variant" }),
    })
  else
    body = ui.scroll({ key = "results:" .. query, flexGrow = 1 }, {
      ui.row({ gap = 12, align = "start" }, grid),
    })
  end
  panel.render(ui.column({ flexGrow = 1, gap = 16 }, { header, body }))
end

function onOpen()
  generation = generation + 1
  local request = generation
  rows, query = {}, ""
  render("Loading shortcuts…")
  noctalia.readFileAsync(noctalia.expandPath("~/.config/sysmenu/shortcuts.json"), function(data)
    if generation ~= request then return end
    local ok, list = pcall(noctalia.json.decode, data or "")
    if not ok or type(list) ~= "table" then
      render("Could not load shortcuts. Run keybinds search for the plain list.")
      return
    end
    for _, row in ipairs(list) do
      row.search = (row.title .. " " .. row.group .. " " .. table.concat(row.keys, "+")):lower()
    end
    rows = list
    render()
  end)
end

function onClose()
  generation = generation + 1
end
