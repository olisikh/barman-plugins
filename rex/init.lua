local report_states = { done = true, error = true, blocked = true }
local app_font = "sketchybar-app-font"
local direct_glyph = "\u{ec4b}"
local compact = false

local function content(badged)
  local icon = { type = "icon", icon = ":rex:" }
  if compact then
    -- The direct glyph fits its ink width without wrapping the ligature.
    icon.icon = direct_glyph
    icon.style = { width = 13, icon = { font = { name = app_font, size = 13 } } }
  end
  local badge = { width = 5, height = 5, border = { radius = 3 } }
  if badged then badge.background = "#ff453a" end
  return {
    type = "row",
    align = "start",
    children = {
      icon,
      -- Reserve the dot's footprint even when clear so the bar doesn't shift.
      { type = "row", children = {}, style = badge },
    },
  }
end

local item = {
  id = "status",
  position = "right",
  content = content(false),
  style = { icon = { font = app_font } },
  state = "unavailable",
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
  return { { id = item.id, state = state, content = content(state == "attention") } }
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
    local glyph, ok = run("/usr/bin/osascript -l JavaScript " .. shell_quote(context.package_dir .. "/compact-glyph.js"))
    compact = ok and glyph and glyph:match("^%s*(.-)%s*$") == direct_glyph
    item.content = content(false)
    clock = context.monotonic or os.time
    refresh_interval = math.max(1, tonumber(settings.refresh_interval) or 3)
    local cli = settings.rex_path
    local binary = type(cli) == "string" and cli ~= "" and shell_quote(cli) or '"$rex"'
    local discovery = binary == '"$rex"'
      and [[rex=$(command -v rex) || rex='/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex'; ]]
      or ""
    command = discovery .. binary .. " --autostart=false --timeout 2s --color never do "
      .. shell_quote(context.package_dir .. "/snapshot.lua")
  end,
  on_event = function(event)
    if event.type ~= "tick" then return end
    local now = clock()
    if next_refresh and now < next_refresh then return end
    next_refresh = now + refresh_interval

    local output, ok = run(command)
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
        if current ~= "unavailable" then return render("clear") end
      end,
    },
  },
}
