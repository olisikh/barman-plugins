local function row_content(icon, text)
  return {
    type = "row",
    gap = 2,
    align = "center",
    children = {
      { type = "icon", icon = icon },
      { type = "text", text = text },
    },
  }
end

local default_settings = {
  refresh_interval = 60,
  foreground = "#7dcfff",
  padding = 6,
  full_threshold = 90,
  high_threshold = 65,
  medium_threshold = 40,
  low_threshold = 15,
  icon_full = { kind = "sf_symbol", value = "battery.100" },
  icon_high = { kind = "sf_symbol", value = "battery.75" },
  icon_medium = { kind = "sf_symbol", value = "battery.50" },
  icon_low = { kind = "sf_symbol", value = "battery.25" },
  icon_empty = { kind = "sf_symbol", value = "battery.0" },
  icon_charging = { kind = "sf_symbol", value = "battery.100.bolt" },
}

local settings = default_settings

local item = {
  id = "status",
  position = "right",
  content = row_content(settings.icon_full, ""),
  visible = false,
  padding = settings.padding,
  foreground = settings.foreground,
}

local next_refresh = 0
local current_text = ""
local current_icon_key = nil

local context = nil

local function run(command)
  if not context or not context.run then return nil, false end
  local output, ok = context.run(command)
  if not output or output == "" then return nil, ok end
  return output, ok
end

local function configure(config)
  local merged = {}
  for key, value in pairs(default_settings) do
    merged[key] = value
  end
  for key, value in pairs(config or {}) do
    if value ~= nil then merged[key] = value end
  end
  settings = merged
end

local function interval()
  local value = tonumber(settings.refresh_interval) or 60
  if value < 1 then return 1 end
  return value
end

local function threshold(key)
  local value = tonumber(settings[key])
  if not value then value = tonumber(default_settings[key]) or 0 end
  if value < 0 then return 0 end
  if value > 100 then return 100 end
  return value
end

local function icon_key(icon)
  if type(icon) == "table" then
    return "table:" .. tostring(icon.kind or "glyph") .. ":" .. tostring(icon.value or "")
  end
  return "text:" .. tostring(icon)
end

local function battery_state()
  local output = run("pmset -g batt 2>/dev/null")
  if not output then return nil end
  local percent = tonumber(output:match("(%d+)%%"))
  if not percent then return nil end
  return percent, output:find("AC Power", 1, true) ~= nil
end

local function select_icon(percent, charging)
  if charging then return settings.icon_charging end
  if percent >= threshold("full_threshold") then return settings.icon_full end
  if percent >= threshold("high_threshold") then return settings.icon_high end
  if percent >= threshold("medium_threshold") then return settings.icon_medium end
  if percent >= threshold("low_threshold") then return settings.icon_low end
  return settings.icon_empty
end

local function apply_style()
  item.foreground = settings.foreground
  item.padding = tonumber(settings.padding) or 6
end

local function refresh(force)
  local now = os.time()
  if not force and now < next_refresh then return nil end
  next_refresh = now + interval()

  local percent, charging = battery_state()
  if not percent then
    if item.visible then
      item.visible = false
      return { { id = item.id, visible = false } }
    end
    return nil
  end

  local icon = select_icon(percent, charging)
  local icon_key_value = icon_key(icon)
  local text = tostring(percent) .. "%"
  local update = { id = item.id }
  local changed = false
  if current_text ~= text or current_icon_key ~= icon_key_value then
    current_text = text
    current_icon_key = icon_key_value
    item.content = row_content(icon, text)
    update.content = item.content
    changed = true
  end
  if not item.visible then item.visible = true; update.visible = true; changed = true end
  if changed then return { update } end
  return nil
end

return {
  init = function(config, plugin_context)
    configure(config)
    context = plugin_context
    apply_style()
    current_text = ""
    current_icon_key = nil
    next_refresh = 0
    refresh(true)
  end,
  items = { item },
  on_event = function(event)
    if event.type ~= "tick" then return {} end
    return refresh(false) or {}
  end,
}
