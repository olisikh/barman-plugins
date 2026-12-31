local root = assert(os.getenv("TEST_PACKAGE"))
local cache = assert(os.getenv("TEST_CACHE"))
local now, wall = 100, 10000
local commands = {}
os.time = function() return wall end

local context = {
  cache_dir = cache,
  monotonic = function() return now end,
  run = function(command)
    commands[#commands + 1] = command
    return "", true
  end,
}

local function load_plugin()
  local plugin = dofile(root .. "/init.lua")
  plugin.init({}, context)
  return plugin
end

local function find_item(plugin, id)
  for _, item in ipairs(plugin.items) do
    if item.id == id then return item end
  end
end

local function timer_text(item)
  return item.content.children[2].text
end

local function has_sound(name)
  for _, command in ipairs(commands) do
    if command:find(name, 1, true) then return true end
  end
  return false
end

local plugin = load_plugin()
local item = find_item(plugin, "status")
assert(item and item.state == "idle" and item.visible)
assert(item.content.type == "row" and item.content.children[1].icon.value == "circle.fill")
assert(timer_text(item) == "25:00")
assert(item.popup.trigger == "hover" and item.popup.placement == "below")
assert(item.popup.content.type == "column")
local buttons = item.popup.content.children[2].children
assert(#buttons == 3)
for i, minutes in ipairs({ 25, 50, 100 }) do
  assert(buttons[i].id == "start-" .. minutes and buttons[i].action == "start_" .. minutes)
  assert(item.menu[i].id == "start_" .. minutes)
end
assert(#item.menu == 4 and item.menu[4].id == "cancel_timer")
assert(item.popup.content.children[3].action == "cancel_timer")

-- A bar click starts the default 25-minute focus timer and preserves the
-- original TrackingOn sound without blocking the plugin worker.
plugin.handlers.status.click({ button = 1 })
assert(item.state == "focus" and timer_text(item) == "25:00")
assert(has_sound("TrackingOn.aiff"))
local state_file = assert(io.open(cache .. "/pomodoro.state", "r"))
local stored = state_file:read("*a")
state_file:close()
assert(stored:find("pomodoro%-v1"))

now, wall = now + 1, wall + 1
plugin.on_event({ type = "tick" })
assert(timer_text(item) == "24:59")

-- The legacy 25-minute block transitions to a five-minute green break and
-- plays GuideSuccess three times; finishing the break plays it three times
-- again and removes the persisted state.
now, wall = 1600, 11500
plugin.on_event({ type = "tick" })
assert(item.state == "break" and timer_text(item) == "05:00")
local break_popup = item.popup
assert(break_popup.content.children[1].children[1].text == "Break")
now, wall = 1900, 11800
plugin.on_event({ type = "tick" })
assert(item.state == "idle" and timer_text(item) == "25:00")
assert(not io.open(cache .. "/pomodoro.state", "r"))
local success_commands = 0
for _, command in ipairs(commands) do
  if command:find("GuideSuccess.aiff", 1, true) then
    assert(command:find("for i in 1 2 3", 1, true))
    success_commands = success_commands + 1
  end
end
assert(success_commands == 2)

-- Popup actions preserve the original 50-minute -> ten-minute break mapping.
plugin.handlers.status.click({ button = 1, target = "start-50", action = "start_50" })
assert(item.state == "focus" and timer_text(item) == "50:00")
now, wall = now + 3000, wall + 3000
plugin.on_event({ type = "tick" })
assert(item.state == "break" and timer_text(item) == "10:00")

-- The right-click menu and popup both cancel without playing a completion cue.
local count_before_cancel = #commands
plugin.handlers.status.menu_action({ action = "cancel_timer" })
assert(item.state == "idle" and timer_text(item) == "25:00")
assert(not io.open(cache .. "/pomodoro.state", "r"))
assert(#commands == count_before_cancel)

-- A 100-minute session and its 20-minute break survive plugin reloads.
plugin.handlers.status.click({ button = 1, target = "start-100", action = "start_100" })
now, wall = now + 10, wall + 10
local restored = load_plugin()
local restored_item = find_item(restored, "status")
assert(restored_item.state == "focus" and timer_text(restored_item) == "99:50")
now, wall = now + 5990, wall + 5990
restored.on_event({ type = "tick" })
assert(restored_item.state == "break" and timer_text(restored_item) == "20:00")
restored = load_plugin()
restored_item = find_item(restored, "status")
assert(restored_item.state == "break" and timer_text(restored_item) == "20:00")
restored.handlers.status.menu_action({ action = "cancel_timer" })

-- A focus deadline also survives a reload before a long delay.
restored.handlers.status.menu_action({ action = "start_25" })
now, wall = now + 10, wall + 10
restored = load_plugin()
restored_item = find_item(restored, "status")
assert(restored_item.state == "focus" and timer_text(restored_item) == "24:50")

-- Invalid popup actions are ignored.
local before = timer_text(restored_item)
restored.handlers.status.click({ button = 1, target = "unknown", action = "unknown" })
assert(timer_text(restored_item) == before)

-- A long delay transitions using the original deadline, not callback timing.
now, wall = now + 1800, wall + 1800
local sounds_before = #commands
restored.on_event({ type = "tick" })
assert(restored_item.state == "idle" and #commands == sounds_before + 2)

-- Inspection/init never plays a sound or mutates a stale state file.
local file = assert(io.open(cache .. "/pomodoro.state", "w"))
file:write("pomodoro-v1\nfocus\n1\n300\n")
file:close()
local inspected = load_plugin()
assert(#commands == sounds_before + 2)
file = assert(io.open(cache .. "/pomodoro.state", "r"))
file:close()
inspected.on_event({ type = "tick" })
assert(#commands == sounds_before + 4)
assert(not io.open(cache .. "/pomodoro.state", "r"))

-- All durations and the popup cancel are available without persistence.
local no_cache = dofile(root .. "/init.lua")
no_cache.init({}, { monotonic = function() return now end, run = context.run })
for _, duration in ipairs({ 25, 50, 100 }) do
  no_cache.handlers.status.click({ button = 1, action = "start_" .. duration })
  assert(find_item(no_cache, "status").state == "focus")
  assert(timer_text(find_item(no_cache, "status")) == string.format("%02d:00", duration))
end
no_cache.handlers.status.click({ button = 1, action = "cancel_timer" })
assert(find_item(no_cache, "status").state == "idle")
for _, duration in ipairs({ 5, 15 }) do
  no_cache.handlers.status.menu_action({ action = "start_" .. duration })
  assert(find_item(no_cache, "status").state == "idle")
end

print("Pomodoro plugin tests passed")
