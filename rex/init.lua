local report_states = { done = true, error = true, blocked = true }
local function content(badged)
  local badge = { width = 5, height = 5, border = { radius = 3 } }
  if badged then badge.background = "#ff453a" end
  return {
    type = "row",
    align = "start",
    children = {
      -- The direct Rex glyph fits without the ligature's trailing space.
      {
        type = "icon",
        icon = "\u{ec4b}",
        style = { width = 13, icon = { font = { name = "sketchybar-app-font", size = 13 } } },
      },
      -- Reserve the dot's footprint even when clear so the bar doesn't shift.
      { type = "row", children = {}, style = badge },
    },
  }
end

local item = {
  id = "status",
  position = "right",
  content = content(false),
  visible = false,
  state = "closed",
  style = { padding = { left = 6, right = 6, top = 2, bottom = 2 } },
  states = { unavailable = { foreground = "#9399b2" } },
  menu = { { id = "acknowledge", title = "Mark Rex activity seen" } },
}

local run, clock, command, refresh_interval
local next_refresh, previous
local pending = {}
local current = item.state

local function shell_quote(value)
  return "'" .. value:gsub("'", "'\\''") .. "'"
end

local function parse_snapshot(output)
  if type(output) ~= "string" then return nil end
  local lines = output:gmatch("[^\r\n]+")
  if lines() ~= "rex-attention-v1" then return nil end
  local records = {}
  for line in lines do
    local state, key, time = line:match("^(%a+) (%x+:[%x%-]*) (%x+)$")
    if not report_states[state] or records[key] then return nil end
    records[key] = { state = state, time = time }
  end
  return records
end

local function render(state)
  if state == current then return end
  current = state
  return { { id = item.id, state = state, visible = state ~= "closed", content = content(state == "attention") } }
end

local function reconcile(records)
  local next_pending = {}
  for key, record in pairs(records) do
    local before = previous and previous[key]
    local changed = not before or before.state ~= record.state or before.time ~= record.time
    -- On start, alert on ongoing requests, not previously completed work.
    if pending[key] or (changed and (previous or record.state == "blocked")) then
      next_pending[key] = true
    end
  end
  previous, pending = records, next_pending
  return render(next(pending) and "attention" or "clear")
end

return {
  items = { item },
  init = function(settings, context)
    run = context.run
    clock = context.monotonic or os.time
    refresh_interval = math.max(1, tonumber(settings.refresh_interval) or 3)
    local cli = settings.rex_path
    local binary = type(cli) == "string" and cli ~= "" and shell_quote(cli) or '"$rex"'
    local discovery = binary == '"$rex"'
      and [[rex=$(command -v rex) || rex='/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex'; ]]
      or ""
    local app_check = [[app=$(/usr/bin/lsappinfo find bundleID=com.superlogical.rex 2>/dev/null) || exit 1; ]] ..
      [[if [ -z "$app" ]; then printf '%s\n' rex-app-closed; exit 0; fi; ]]
    command = app_check .. discovery .. binary .. " --autostart=false --timeout 2s --color never do "
      .. shell_quote(context.package_dir .. "/snapshot.lua")
  end,
  on_event = function(event)
    if event.type ~= "tick" then return end
    local now = clock()
    if next_refresh and now < next_refresh then return end
    next_refresh = now + refresh_interval

    local output, ok = run(command)
    if ok and output == "rex-app-closed\n" then return render("closed") end
    local records = ok and parse_snapshot(output)
    if not records then return render("unavailable") end
    return reconcile(records)
  end,
  handlers = {
    status = {
      click = function()
        run("/usr/bin/open -b com.superlogical.rex")
      end,
      menu_action = function(event)
        if event.action ~= "acknowledge" then return end
        pending = {}
        if current == "attention" then return render("clear") end
      end,
    },
  },
}
