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
  format = "%a %d %b %H:%M",
  icon = "📅",
  foreground = "#bb9af7",
  padding = 6,
}

local item = {
  id = "date",
  position = "right",
  content = row_content(settings.icon, ""),
  visible = true,
  padding = settings.padding,
  foreground = settings.foreground,
}

local current_icon = settings.icon
local last_text = nil

local function date_text()
  local format = type(settings.format) == "string" and settings.format or "%a %d %b %H:%M"
  local ok, value = pcall(os.date, format)
  if ok and type(value) == "string" and value ~= "" then return value end
  return os.date("%a %d %b %H:%M") or ""
end

local function apply_style()
  current_icon = settings.icon or "📅"
  item.foreground = settings.foreground
  item.padding = tonumber(settings.padding) or 6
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
    apply_style()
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
