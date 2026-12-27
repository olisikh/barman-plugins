local plugin = dofile("rex/init.lua")
local now, output, ok = 0, "rex-attention-v1\ndone 01:- 01\n", true
local commands = {}

plugin.init({ refresh_interval = 3, rex_path = "/tmp/rex's CLI" }, {
  package_dir = "/tmp/rex's plugin",
  monotonic = function() return now end,
  run = function(command)
    commands[#commands + 1] = command
    return output, ok
  end,
})

local tick = { type = "tick" }
local function expect(update, state)
  assert(update and #update == 1, "expected one update for " .. state)
  assert(update[1].id == "status" and update[1].state == state)
end

local item = plugin.items[1]
assert(#plugin.items == 1 and item.id == "status" and item.content.type == "icon")
assert(item.content.icon == ":rex:" and item.style.icon.font == "sketchybar-app-font")
assert(plugin.on_event({ type = "animation" }) == nil and #commands == 0)

expect(plugin.on_event(tick), "clear") -- Do not surface old completed work.
assert(commands[1] == "'/tmp/rex'\\''s CLI' --autostart=false --timeout 2s --color never do '/tmp/rex'\\''s plugin/snapshot.lua'")

now, output = 2, "rex-attention-v1\ndone 01:- 02\n"
assert(plugin.on_event(tick) == nil and #commands == 1)
now = 3
expect(plugin.on_event(tick), "done")
now = 6
assert(plugin.on_event(tick) == nil and #commands == 3)

now, output = 9, "rex-attention-v1\ndone 01:- 02\nerror 02:- 01\nblocked 03:- 01\n"
expect(plugin.on_event(tick), "blocked")
now, output = 12, "rex-attention-v1\ndone 01:- 02\nerror 02:- 01\n"
expect(plugin.on_event(tick), "error")
plugin.handlers.status.click()
assert(commands[#commands] == "/usr/bin/open -b com.superlogical.rex")
assert(plugin.handlers.status.menu_action({ action = "different" }) == nil)
expect(plugin.handlers.status.menu_action({ action = "acknowledge" }), "clear")
now = 15
assert(plugin.on_event(tick) == nil) -- Same reports stay acknowledged.
now, output = 18, "rex-attention-v1\ndone 01:- 02\nerror 02:- 02\n"
expect(plugin.on_event(tick), "error") -- Rereported status can alert again.
now, ok = 21, false
expect(plugin.on_event(tick), "unavailable")
now, ok, output = 24, true, "unexpected output"
assert(plugin.on_event(tick) == nil)
now, output = 27, "rex-attention-v1\nerror 02:- 02\n"
expect(plugin.on_event(tick), "error") -- Failed poll did not lose pending state.
now, output = 30, "rex-attention-v1\n"
expect(plugin.on_event(tick), "clear")
now, output = 33, "rex-attention-v1\nerror 02:- 02\n"
expect(plugin.on_event(tick), "error") -- A record returning after removal is new.

local fresh = dofile("rex/init.lua")
fresh.init({}, {
  package_dir = "/package",
  run = function(command)
    assert(command:find("command -v rex", 1, true))
    return "rex-attention-v1\nblocked 03:- 01\n", true
  end,
})
expect(fresh.on_event(tick), "blocked")
print("Rex attention tests passed")
