local plugin = dofile("rex/init.lua")
local now, output, ok = 0, "clear\n", true
local commands = {}

plugin.init({ refresh_interval = 3, unread_color = "#fab387" }, {
  package_dir = "/tmp/rex's plugin",
  monotonic = function() return now end,
  run = function(command)
    commands[#commands + 1] = command
    return output, ok
  end,
})

local tick = { type = "tick" }
local function expect_update(state, icon)
  local updates = plugin.on_event(tick)
  assert(updates and #updates == 1, "expected one update for " .. state)
  local update = updates[1]
  assert(update.id == "status" and update.state == state)
  assert(update.content.type == "icon" and update.content.icon.value == icon)
end

local item = plugin.items[1]
assert(#plugin.items == 1 and item.id == "status" and item.content.type == "icon")
assert(item.state == "unavailable" and item.states.unread.foreground == "#fab387")
assert(plugin.on_event({ type = "animation" }) == nil and #commands == 0)

expect_update("clear", "terminal")
assert(commands[1] == "/usr/bin/osascript -l JavaScript '/tmp/rex'\\''s plugin/dock-badge.js'")

now, output = 2, "unread\n"
assert(plugin.on_event(tick) == nil and #commands == 1)
now = 3
expect_update("unread", "bell.badge.fill")
now = 6
assert(plugin.on_event(tick) == nil and #commands == 3)

now, output = 9, "clear\n"
expect_update("clear", "terminal")
now, ok = 12, false
expect_update("unavailable", "bell.slash")
now, output, ok = 15, "unexpected output", true
assert(plugin.on_event(tick) == nil)
now, output = 18, "unread\n"
expect_update("unread", "bell.badge.fill")
now, output = 21, "unavailable\n"
expect_update("unavailable", "bell.slash")

plugin.handlers.status.click()
assert(commands[#commands] == "/usr/bin/open -b com.superlogical.rex")
print("Rex plugin tests passed")
