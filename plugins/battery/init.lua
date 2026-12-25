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

local settings = {
  refresh_interval = 60,
  foreground = "#7dcfff",
  padding = 6,
  icon = "🔋",
  icon_charging = "⚡",
}

local item = {
  id = "status",
  position = "right",
  content = row_content(settings.icon, ""),
  visible = false,
  padding = settings.padding,
  foreground = settings.foreground,
}

local next_refresh = 0
local current_text = ""
local current_icon = settings.icon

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
  local value = tonumber(settings.refresh_interval) or 60
  if value < 1 then return 1 end
  return value
end

local function battery_state()
  local output = run("pmset -g batt 2>/dev/null")
  if not output then return nil end
  local percent = tonumber(output:match("(%d+)%%"))
  if not percent then return nil end
  return percent, output:find("AC Power", 1, true) ~= nil
end

local function apply_style()
  current_icon = settings.icon or "🔋"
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

  local icon = charging and (settings.icon_charging or "⚡") or (settings.icon or "🔋")
  local text = tostring(percent) .. "%"
  local update = { id = item.id }
  local changed = false
  if current_text ~= text or current_icon ~= icon then
    current_text = text
    current_icon = icon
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
    settings = config
    context = plugin_context
    apply_style()
    current_text = ""
    current_icon = settings.icon or "🔋"
    next_refresh = 0
    refresh(true)
  end,
  items = { item },
  on_event = function(event)
    if event.type ~= "tick" then return {} end
    return refresh(false) or {}
  end,
}
