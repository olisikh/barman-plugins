local root = assert(os.getenv("TEST_PACKAGE"))
local cache = assert(os.getenv("TEST_CACHE"))
local support = assert(os.getenv("SPACEMAN_APPLICATION_SUPPORT"))
os.execute("mkdir -p " .. cache)
local clock = 100
local workspace_list_calls = 0
local launched_command = nil
local mode = "default"
os.time = function() return clock end

local function run(command)
  if command:find("config get per_display_workspaces") then
    if mode:find("per%-display") or mode == "debug-failed" or mode == "secondary-disconnected" then return "true\n", true end
    if mode == "probe-failed" then return "", false end
    return "false\n", true
  end
  if command:find("ctl debug") then
    if mode == "debug-failed" then return "", false end
    if mode == "secondary-disconnected" then return "uuid-main\t1\n__OK__\n", true end
    return "uuid-main\t1\nuuid-secondary\t1\n__OK__\n", true
  end
  if command:find("nohup") then launched_command=command; return "", true end
  if command:find("workspace%-state%.json") then
    local state=io.open(support .. "/workspace-state.json", "r")
    if not state then return "__OK__\n", true end
    state:close()
    local pipe=assert(io.popen(command .. " 2>&1", "r")); local out=pipe:read("*a"); local ok,_,code=pipe:close()
    return out, ok == true or code == 0
  end
  if command:find("ps %-p") then return "/Applications/Terminal.app/Contents/MacOS/Terminal\n", true end
  if command:find("spaceman workspaces list %-%-json") then
    workspace_list_calls = workspace_list_calls + 1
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
  error_color = "#f7768e",
  workspace_font = "WrongConfigFont",
  font_size = 99,
  app_icon_font = "WrongConfigIconFont",
  app_icon_size = 88,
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
assert(item("space-1").style.foreground == "#ffffff", "ordinary workspace styling defaults to white")
assert(item("space-1").style.font.name == "sketchybar-app-font" and item("space-1").style.font.size == 13,
  "workspace app icons retain the static font default, not plugin config")
assert(item("space-1").style.icon.font.name == "JetBrainsMonoNF-Bold" and item("space-1").style.icon.font.size == 13,
  "workspace numbers retain the static font default, not plugin config")
assert(item("space-1").style.padding.left == 0 and item("space-1").style.padding.right == 0 and item("space-1").style.padding.top == 2 and item("space-1").style.padding.bottom == 2, "workspace items own compact padding")
assert(item("space-1").states.inactive.foreground == "#585b70" and item("space-1").states.inactive.icon.color == "#585b70")
assert(item("space-1").states.active.font.size == 13 and item("space-1").states.active.padding == nil)
assert(item("space-1").states.active.icon.color == "#f38ba8" and item("space-1").states.active.foreground == "#cdd6f4")
assert(item("space-1").content.children[1].id == "workspace-number")
assert(item("space-1").content.children[2].id == "workspace-apps")
assert(item("space-1").content.children[2].style.font.name == "sketchybar-app-font"
  and item("space-1").content.children[2].style.font.size == 13,
  "workspace app icons declare their required descendant font explicitly")
assert(item("space-1").states.error.foreground == "#f7768e", "semantic error color survives base-style overrides")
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

local function write_state(json)
  local file=assert(io.open(support .. "/workspace-state.json", "w")); file:write(json); file:close()
end
mode="per-display"
write_state([=[{"slots":[[],[{"binding":{"state":"bound","app":{"pid":44},"window_id":144}}]],"floating":[],"fronts":[["uuid-secondary","Secondary"]],"display_pools":[{"selector":"Secondary","slots":[[{"binding":{"state":"bound","app":{"pid":55},"window_id":255}}]],"floating":[]}]}]=])
init(2)
assert(item("space-1").state=="active" and item("secondary-space-1").state=="active", "runtime debug may report workspace 1 active on both displays")
assert(item("secondary-space-1").content.children[2].text==":terminal:", "secondary icon comes from its own pool")
local before_lists=workspace_list_calls
mode="debug-failed"; clock=clock+3
plugin.on_event({type="tick"})
assert(workspace_list_calls==before_lists, "known per-display mode must not fall back when debug fails")
assert(item("secondary-space-1").display=="id:uuid-secondary")
mode="probe-failed"; clock=clock+3
plugin.on_event({type="tick"})
assert(workspace_list_calls==before_lists, "a failed config probe retains known per-display mode")

mode="per-display"
write_state([=[{"slots":[],"floating":[],"fronts":[["uuid-secondary","Secondary"]],"display_pools":[{"selector":"Secondary","slots":[[],[{"binding":{"state":"bound","app":{"pid":55},"window_id":266}}]],"floating":[]}]}]=])
clock=clock+3
local content_updates=plugin.on_event({type="tick"})
assert(update_for(content_updates,"secondary-space-2") and update_for(content_updates,"secondary-space-2").content.children[2].text==":terminal:", "changed pool icons emit content updates")

plugin.handlers["secondary-space-2"].click({button=1})
assert(launched_command and launched_command:find("switch%-target 2 %-%-window 266"), "secondary click uses its pool window")
local first_launch=launched_command
plugin.handlers["secondary-space-1"].click({button=1})
assert(launched_command==first_launch, "pending actions serialize clicks across displays")
local status_seq=tonumber(launched_command:match("switch_(%d+)%.status"))
assert(status_seq, "click writes async status file")
local status=assert(io.open(cache.."/switch_"..status_seq..".status","w")); status:write("1\n"); status:close()
clock=clock+1
local failure=plugin.on_event({type="tick"})
assert(item("secondary-space-2").state=="error" and update_for(failure,"secondary-space-2").state=="error", "failed click retains error feedback")

mode="secondary-disconnected"; clock=clock+4
local disconnected=plugin.on_event({type="tick"})
assert(item("secondary-space-1").visible==false and update_for(disconnected,"secondary-space-1").visible==false)
mode="per-display"
write_state([=[{"slots":[],"floating":[]}]=])
clock=clock+3
plugin.on_event({type="tick"})
assert(item("secondary-space-1").display=="id:uuid-secondary", "reconnected empty placeholder pool remains safe")

mode="default"; clock=clock+3
local global_updates=plugin.on_event({type="tick"})
assert(not item("secondary-space-1").visible and update_for(global_updates,"secondary-space-1").visible == false,
  "switching to global mode hides secondary pool items")

mode="no-displays"
init(2)
assert(item("space-1").display == nil and item("space-1").state == "active")
local unscoped_click=plugin.handlers["space-2"].click({button=1})
assert(item("space-1").state == "inactive" and update_for(unscoped_click,"space-1"),
  "unscoped global clicks clear the previous optimistic active state")
print("spaceman monitor test passed")
