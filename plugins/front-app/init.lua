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
  refresh_interval = 1,
  foreground = "#cdd6f4",
}

local APP_ICONS = {
  ["Activity Monitor"] = ":activity_monitor:",
  ["Brave Browser"] = ":brave_browser:",
  ["Calendar"] = ":calendar:",
  ["Code"] = ":code:",
  ["Codex"] = ":codex:",
  ["Discord"] = ":discord:",
  ["Finder"] = ":finder:",
  ["Firefox"] = ":firefox:",
  ["Google Chrome"] = ":google_chrome:",
  ["Mail"] = ":mail:",
  ["Messages"] = ":messages:",
  ["Music"] = ":music:",
  ["Notes"] = ":notes:",
  ["Rex"] = ":rex:",
  ["Safari"] = ":safari:",
  ["Slack"] = ":slack:",
  ["Spotify"] = ":spotify:",
  ["System Settings"] = ":gear:",
  ["Telegram"] = ":telegram:",
  ["Terminal"] = ":terminal:",
  ["TextEdit"] = ":textedit:",
  ["Visual Studio Code"] = ":code:",
  ["zoom.us"] = ":zoom:",
  ["Zoom"] = ":zoom:",
}

local item = {
  id = "status",
  position = "left",
  content = row_content(":default:", ""),
  visible = false,
  state = "active",
  states = {
    active = { foreground = settings.foreground },
  },
}

local next_refresh = 0
local current_icon = ":default:"
local current_name = ""

local function trim(value)
  return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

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
  local value = tonumber(settings.refresh_interval) or 1
  if value < 1 then return 1 end
  return value
end

local function front_app_name()
  local asn = run("lsappinfo front 2>/dev/null")
  if not asn then return nil end
  asn = trim(asn)
  if asn == "" then return nil end
  local output = run("lsappinfo info -only name '" .. asn:gsub("'", "'\\''") .. "' 2>/dev/null")
  if not output then return nil end
  local name = output:match('^"(.-)"') or trim(output:match("^([^%s]+)") or "")
  if not name or name == "" then return nil end
  return name
end

local function refresh(force)
  local now = os.time()
  if not force and now < next_refresh then return nil end
  next_refresh = now + interval()

  local name = front_app_name()
  if not name then
    if item.visible then
      item.visible = false
      return { { id = item.id, visible = false } }
    end
    return nil
  end

  local icon = APP_ICONS[name] or ":default:"
  local changed = false
  local update = { id = item.id }
  if current_name ~= name or current_icon ~= icon then
    current_name = name
    current_icon = icon
    item.content = row_content(icon, name)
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
    item.states.active.foreground = settings.foreground
    next_refresh = 0
  end,
  items = { item },
  on_event = function(event)
    if event.type ~= "tick" then return {} end
    return refresh(false) or {}
  end,
}
