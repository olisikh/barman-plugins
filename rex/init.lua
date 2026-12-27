local function content(symbol)
  return { type = "icon", icon = { kind = "sf_symbol", value = symbol } }
end

local icons = {
  clear = content("terminal"),
  unread = content("bell.badge.fill"),
  unavailable = content("bell.slash"),
}

local item = {
  id = "status",
  position = "right",
  content = icons.unavailable,
  state = "unavailable",
  states = {
    unread = { foreground = "#f9e2af" },
    unavailable = { foreground = "#9399b2" },
  },
}

local run, clock, command, refresh_interval
local next_refresh = nil
local current = item.state

local function shell_quote(value)
  return "'" .. value:gsub("'", "'\\''") .. "'"
end

return {
  items = { item },
  init = function(settings, context)
    run = context.run
    clock = context.monotonic or os.time
    command = "/usr/bin/osascript -l JavaScript " .. shell_quote(context.package_dir .. "/dock-badge.js")
    refresh_interval = math.max(1, tonumber(settings.refresh_interval) or 3)
    item.states.unread.foreground = settings.unread_color or "#f9e2af"
  end,
  on_event = function(event)
    if event.type ~= "tick" then return end
    local now = clock()
    if next_refresh and now < next_refresh then return end
    next_refresh = now + refresh_interval

    local output, ok = run(command)
    local state = ok and output and output:match("^%s*(%a+)%s*$") or "unavailable"
    if not icons[state] then state = "unavailable" end
    if state == current then return end
    current = state
    return { { id = item.id, content = icons[state], state = state } }
  end,
  handlers = {
    status = {
      click = function()
        run("/usr/bin/open -b com.superlogical.rex")
      end,
    },
  },
}
