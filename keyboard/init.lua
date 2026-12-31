local function row_content(icon, text)
  local glyph = type(icon) == "table" and icon.kind == "glyph" and icon.value or icon
  local app_font = type(glyph) == "string" and glyph:match("^:[%w_]+:$")
  return {
    type = "row",
    gap = app_font and 0 or 2,
    align = "center",
    children = {
      { type = "icon", icon = icon, style = app_font and { icon = { font = "sketchybar-app-font" } } or nil },
      { type = "text", text = text },
    },
  }
end

local settings = {
  refresh_interval = 2,
  icon = { kind = "sf_symbol", value = "keyboard.fill" },
}

local item = {
  id = "layout",
  position = "right",
  content = row_content(settings.icon, ""),
  visible = false,
  style = { foreground = "#ffffff", padding = { left = 6, right = 6, top = 2, bottom = 2 }, font = { size = 13 }, icon = { size = 18 } },
}

local next_refresh = 0
local current_icon = settings.icon
local current_label = ""

local context = nil

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function run(command)
  if not context or not context.run then return nil, false end
  local output, ok = context.run(command)
  if not output or output == "" then return nil, ok end
  return output, ok
end

local function interval()
  local value = tonumber(settings.refresh_interval) or 2
  if value < 1 then return 1 end
  return value
end

local function read_layout_from_defaults()
  local output = run("defaults read com.apple.HIToolbox AppleSelectedInputSources 2>/dev/null")
  if not output then return nil end
  for line in output:gmatch("[^\n]+") do
    if line:find("KeyboardLayout Name", 1, true) then
      local value = line:match("=%s*(.-)%s*$")
      if value then
        value = value:gsub('"', ""):gsub(";", ""):gsub("^%s+", ""):gsub("%s+$", "")
        if value ~= "" then return value end
      end
    end
  end
  return nil
end

local function read_layout()
  local layout = read_layout_from_defaults()
  if layout then return layout end
  local fallback = run([[osascript -e 'tell application "System Events" to get name of current input source' 2>/dev/null]])
  if not fallback then return nil end
  fallback = fallback:gsub("[\r\n]+", ""):gsub("^%s+", ""):gsub("%s+$", "")
  if fallback == "" then return nil end
  return fallback
end

local function short_label(layout)
  local lowered = string.lower(layout)
  if lowered:find("polish", 1, true) then return "PL" end
  if lowered:find("ukrainian", 1, true) then return "UA" end
  if lowered:find("british", 1, true) or lowered:find("united kingdom", 1, true) or lowered:find("uk-", 1, true) then return "UK" end
  if lowered:find("u.s.", 1, true) or lowered:find("american", 1, true) or lowered:find("us-", 1, true) or lowered:find("united states", 1, true) then return "US" end
  if lowered:find("german", 1, true) then return "DE" end
  if lowered:find("french", 1, true) then return "FR" end
  if lowered:find("spanish", 1, true) then return "ES" end
  local cleaned = layout:gsub("[^%w ]", "")
  cleaned = cleaned:gsub("^%s+", ""):gsub("%s+$", "")
  if cleaned ~= "" then
    local initials = {}
    for word in cleaned:gmatch("%S+") do
      initials[#initials + 1] = string.upper(string.sub(word, 1, 1))
    end
    local result = table.concat(initials):sub(1, 2)
    if result ~= "" then return result end
  end
  return string.upper(string.sub(layout, 1, 2))
end

local function refresh(force)
  local now = os.time()
  if not force and now < next_refresh then return nil end
  next_refresh = now + interval()

  local layout = read_layout()
  if not layout then
    if item.visible then
      item.visible = false
      return { { id = item.id, visible = false } }
    end
    return nil
  end

  local label = short_label(layout)
  local update = { id = item.id }
  local changed = false
  if current_label ~= label then
    current_label = label
    item.content = row_content(current_icon, label)
    update.content = item.content
    changed = true
  end
  if not item.visible then item.visible = true; update.visible = true; changed = true end
  if changed then return { update } end
  return nil
end

return {
  init = function(config, plugin_context)
    settings = config
    context = plugin_context
    current_icon = settings.icon or "⌨"
    next_refresh = 0
    refresh(true)
  end,
  items = { item },
  on_event = function(event)
    if event.type ~= "tick" then return {} end
    return refresh(false) or {}
  end,
}
