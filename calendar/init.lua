local function row_content(icon, text)
  local glyph = type(icon) == "table" and icon.kind == "glyph" and icon.value or icon
  local app_font = type(glyph) == "string" and glyph:match("^:[%w_]+:$")
  return {
    type = "row",
    gap = 2,
    align = "center",
    children = {
      { type = "icon", icon = icon, style = app_font and { icon = { font = "sketchybar-app-font" } } or nil },
      { type = "text", text = text },
    },
  }
end

local settings = {
  format = "%a %d %b %H:%M",
  icon = "📅",
}

local item = {
  id = "date",
  position = "right",
  content = row_content(settings.icon, ""),
  visible = true,
  style = { foreground = "#ffffff", font = { size = 13 }, icon = { size = 13 } },
}

local current_icon = settings.icon
local last_text = nil

local function date_text()
  local format = type(settings.format) == "string" and settings.format or "%a %d %b %H:%M"
  local ok, value = pcall(os.date, format)
  if ok and type(value) == "string" and value ~= "" then return value end
  return os.date("%a %d %b %H:%M") or ""
end

local function refresh()
  local text = date_text()
  if last_text == text then return nil end
  last_text = text
  item.content = row_content(current_icon, text)
  return { { id = item.id, content = item.content } }
end

return {
  init = function(config)
    settings = config
    current_icon = settings.icon or "📅"
    last_text = nil
    item.content = row_content(current_icon, "")
    refresh()
  end,
  items = { item },
  on_event = function(event)
    if event.type ~= "tick" then return {} end
    return refresh() or {}
  end,
}
