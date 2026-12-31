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
  low_threshold = 33,
  icon_high = { kind = "sf_symbol", value = "speaker.wave.2.fill" },
  icon_low = { kind = "sf_symbol", value = "speaker.wave.1.fill" },
  icon_muted = { kind = "sf_symbol", value = "speaker.slash.fill" },
}

local item = {
  id = "level",
  position = "right",
  content = row_content(settings.icon_high, ""),
  visible = false,
  style = { foreground = "#ffffff", padding = { left = 6, right = 6, top = 2, bottom = 2 }, font = { size = 13 }, icon = { size = 18 } },
}

local next_refresh = 0
local current_text = ""
local current_icon = settings.icon_high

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

local function volume_state()
  local output = run([[osascript -e 'set v to output volume of (get volume settings)' -e 'set m to output muted of (get volume settings)' -e 'return (v as text) & ":" & (m as text)' 2>/dev/null]])
  if not output then return nil end
  local volume, muted = output:match("(%-?%d+)%s*:%s*(%a+)")
  volume = tonumber(volume)
  if not volume then return nil end
  return volume, muted == "true"
end

local function refresh(force)
  local now = os.time()
  if not force and now < next_refresh then return nil end
  next_refresh = now + interval()

  local volume, muted = volume_state()
  if not volume then
    if item.visible then
      item.visible = false
      return { { id = item.id, visible = false } }
    end
    return nil
  end

  local text = tostring(volume) .. "%"
  local icon
  if muted then
    text = "0%"
    icon = settings.icon_muted or "🔇"
  elseif volume <= (tonumber(settings.low_threshold) or 33) then
    icon = settings.icon_low or "🔉"
  else
    icon = settings.icon_high or "🔊"
  end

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
    next_refresh = 0
    refresh(true)
  end,
  items = { item },
  on_event = function(event)
    if event.type ~= "tick" then return {} end
    return refresh(false) or {}
  end,
}
