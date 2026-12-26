local root = assert(os.getenv("TEST_PACKAGE"))
local cache = assert(os.getenv("TEST_CACHE"))
local clock = 100
local mode = "default"
os.time = function() return clock end

local function run(command)
  if command:find("spaceman workspaces list %-%-json") then
    local monitors = {
      [1] = "main",
      [2] = "main",
      [3] = "main",
      [4] = "main",
      [5] = "main",
      [6] = "secondary",
      [7] = "secondary",
      [8] = "secondary",
      [9] = "secondary",
      [10] = "secondary",
    }
    if mode == "named" then
      monitors[1] = "uuid-main"
      monitors[6] = "Secondary Display"
    elseif mode == "moved" then
      monitors[6] = "main"
    elseif mode == "unassigned" then
      monitors[6] = ""
    elseif mode == "duplicate" then
      monitors[1] = "uuid-main"
      monitors[6] = "uuid-secondary"
    end
    local lines = {}
    for sid = 1, 10 do
      lines[#lines + 1] = tostring(sid) .. "\t" .. monitors[sid]
    end
    lines[#lines + 1] = "__OK__"
    return table.concat(lines, "\n") .. "\n", true
  end
  if command:find("spaceman displays") then
    if mode == "no-displays" then return "", false end
    if mode == "duplicate" then
      return "uuid-main\tSame Display\ttrue\nuuid-secondary\tSame Display\tfalse\n__OK__\n", true
    end
    if mode == "single-display" then
      return "uuid-main\tMain Display\ttrue\n__OK__\n", true
    end
    return "uuid-main\tMain Display\ttrue\nuuid-secondary\tSecondary Display\tfalse\n__OK__\n", true
  end
  if command:find("active_workspaces") then
    if mode == "blank-active" then return "1\n__OK__\n", true end
    return "1\n6\n__OK__\n", true
  end
  if command:find("workspace%-state%.json") then
    return "__OK__\n", true
  end
  return "", false
end

local plugin = dofile(root .. "/init.lua")
local settings = {
  refresh_interval = 2,
  hide_empty = true,
  max_icons = 4,
  active_color = "#f38ba8",
  active_label_color = "#cdd6f4",
  inactive_color = "#585b70",
  workspace_font = "JetBrainsMonoNF-Bold",
  font_size = 13,
  app_icon_font = "sketchybar-app-font",
  app_icon_size = 13,
  error_color = "#f7768e",
}
local function init(version)
  plugin.init(settings, { cache_dir = cache, package_dir = root, run = run, display_scope_version = version })
end
local function item(id)
  for _, value in ipairs(plugin.items) do
    if value.id == id then return value end
  end
end
local function update_for(updates, id)
  for _, update in ipairs(updates or {}) do
    if update.id == id then return update end
  end
end

init()
assert(item("space-1").display == "Main Display", "main workspace must bind to main display")
assert(item("space-5").display == "Main Display")
assert(item("space-6").display == "Secondary Display", "secondary workspace must bind to secondary display")
assert(item("space-10").display == "Secondary Display")
assert(item("space-1").visible and item("space-1").state == "active")
assert(item("space-6").visible and item("space-6").state == "active")
assert(item("space-2").visible == false, "empty inactive main workspace is hidden")
assert(item("space-7").visible == false, "empty inactive secondary workspace is hidden")
assert(item("separator").display == nil, "unscoped separator remains visible on every display")

mode = "named"
init()
assert(item("space-1").display == "Main Display", "UUID monitor assignment must resolve to display name")
assert(item("space-6").display == "Secondary Display", "display-name monitor assignment must resolve to display name")

mode = "moved"
init()
assert(item("space-6").display == "Main Display", "monitor reassignment must update item display")
clock = 103
mode = "default"
local updates = plugin.on_event({ type = "tick" }) or {}
local moved = update_for(updates, "space-6")
assert(moved and moved.display == "Secondary Display", "tick must update item display after monitor reassignment")
assert(item("space-6").display == "Secondary Display")

mode = "single-display"
init()
assert(item("space-1").display == "Main Display")
assert(item("space-6").display and item("space-6").display:find("spaceman%-unavailable") ~= nil,
  "missing secondary display must keep its workspaces off the main display")
mode = "no-displays"
init()
assert(item("space-1").display == nil, "missing display data must fall back to unscoped items")
assert(item("space-6").display == nil)
-- Version 2 uses exact IDs even when names collide, and keeps independent
-- optimistic highlights on other displays.
mode = "duplicate"
init(2)
assert(item("space-1").display == "id:uuid-main")
assert(item("space-6").display == "id:uuid-secondary")
assert(item("space-6").visible and item("space-6").state == "active", "active empty secondary is visible")
local click_updates = plugin.handlers["space-2"].click({ button = 1 })
assert(item("space-2").state == "active")
assert(item("space-6").state == "active" and not update_for(click_updates, "space-6"))

mode = "duplicate"
init()
assert(item("space-1").display:find("^spaceman%-unavailable:"), "old hosts must hide duplicate names")
assert(item("space-6").display:find("^spaceman%-unavailable:"))

mode = "blank-active"
init(2)
assert(item("space-6").visible and item("space-6").state == "inactive", "empty secondary gets inactive fallback")
assert(not item("space-7").visible)

mode = "default"
init(2)
clock = clock + 3
mode = "single-display"
local disconnected = plugin.on_event({ type = "tick" })
assert(update_for(disconnected, "space-6").display:find("^spaceman%-unavailable:"))
clock = clock + 3
mode = "default"
local reconnected = plugin.on_event({ type = "tick" })
assert(update_for(reconnected, "space-6").display == "id:uuid-secondary")
clock = clock + 3
mode = "no-displays"
plugin.on_event({ type = "tick" })
assert(item("space-6").display == "id:uuid-secondary", "failed mapping retains scope")
clock = clock + 3
mode = "unassigned"
local cleared = plugin.on_event({ type = "tick" })
assert(update_for(cleared, "space-6").display == false and item("space-6").display == nil)

mode = "default"
init()
clock = clock + 3
mode = "unassigned"
local legacy = plugin.on_event({ type = "tick" })
assert(item("space-6").display == "Secondary Display", "legacy host cannot clear scope")
assert(not update_for(legacy, "space-6") or update_for(legacy, "space-6").display == nil)
mode = "unassigned"
init(2)
assert(item("space-6").display == nil, "initial declarations never contain false")
print("spaceman-workspaces monitor test passed")
