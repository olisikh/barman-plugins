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

local settings = { format = "%H:%M:%S", icon = ":clock:" }

local item = {
  id = "time",
  position = "right",
  content = row_content(settings.icon, os.date(settings.format)),
  visible = true,
  style = { foreground = "#ffffff", padding = { left = 6, right = 6, top = 2, bottom = 2 }, font = { size = 13 } },
}

return {
  init = function(config)
    settings = config
    local icon = settings.icon or ":clock:"
    item.content = row_content(icon, os.date(settings.format))
  end,
  items = { item },
  on_event = function(event)
    if event.type == "tick" then
      return { { id = "time", content = row_content(settings.icon or ":clock:", os.date(settings.format)) } }
    end
    return {}
  end,
  shutdown = function() end,
}
