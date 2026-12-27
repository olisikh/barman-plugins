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
  assert(update[1].visible == (state ~= "closed"))
  local content = update[1].content
  assert(content.type == "row" and content.align == "start")
  local icon, badge = content.children[1], content.children[2]
  assert(icon.type == "icon" and icon.icon == "\u{ec4b}")
  assert(icon.style.width == 13 and icon.style.icon.font.name == "sketchybar-app-font")
  assert(badge.style.width == 5 and badge.style.height == 5)
  assert(badge.style.background == (state == "attention" and "#ff453a" or nil))
end

local item = plugin.items[1]
assert(#plugin.items == 1 and item.id == "status")
assert(item.visible == false and not item.content.children[2].style.background)
assert(plugin.on_event({ type = "animation" }) == nil and #commands == 0)

expect(plugin.on_event(tick), "clear") -- Do not surface old completed work.
assert(commands[1]:find("/usr/bin/lsappinfo find bundleID=com.superlogical.rex", 1, true))
assert(commands[1]:find("'/tmp/rex'\\''s CLI' --autostart=false --timeout 2s --color never do '/tmp/rex'\\''s plugin/snapshot.lua'", 1, true))

now, output = 2, "rex-attention-v1\ndone 01:- 02\n"
assert(plugin.on_event(tick) == nil and #commands == 1)
now = 3
expect(plugin.on_event(tick), "attention")
now = 6
assert(plugin.on_event(tick) == nil and #commands == 3)

now, output = 9, "rex-attention-v1\ndone 01:- 02\nerror 02:- 01\nblocked 03:- 01\n"
assert(plugin.on_event(tick) == nil) -- More reports leave the same badge visible.
now, output = 12, "rex-attention-v1\nblocked 03:- 01\n"
assert(plugin.on_event(tick) == nil) -- One remaining report still keeps the badge.
plugin.handlers.status.click()
assert(commands[#commands] == "/usr/bin/open -b com.superlogical.rex")
assert(plugin.handlers.status.menu_action({ action = "different" }) == nil)
expect(plugin.handlers.status.menu_action({ action = "acknowledge" }), "clear")
now = 15
assert(plugin.on_event(tick) == nil) -- Same reports stay acknowledged.
now, output = 18, "rex-attention-v1\nblocked 03:- 02\n"
expect(plugin.on_event(tick), "attention") -- Rereported status can alert again.
now, ok = 21, false
expect(plugin.on_event(tick), "unavailable")
now, ok, output = 24, true, "unexpected output"
assert(plugin.on_event(tick) == nil)
now, output = 27, "rex-attention-v1\nblocked 03:- 02\n"
expect(plugin.on_event(tick), "attention") -- Failed poll did not lose pending state.
now, output = 30, "rex-attention-v1\n"
expect(plugin.on_event(tick), "clear")
now, output = 33, "rex-attention-v1\nerror 02:- 02\n"
expect(plugin.on_event(tick), "attention") -- A new error is also badged.
now, output = 36, "rex-app-closed\n"
expect(plugin.on_event(tick), "closed")
assert(plugin.handlers.status.menu_action({ action = "acknowledge" }) == nil)
now = 39
assert(plugin.on_event(tick) == nil)
now, output = 42, "rex-attention-v1\nblocked 03:- 03\n"
expect(plugin.on_event(tick), "attention") -- Reopening shows the icon again.

local fresh = dofile("rex/init.lua")
fresh.init({}, {
  package_dir = "/package",
  run = function(command)
    assert(command:find("command -v rex", 1, true))
    return "rex-attention-v1\nblocked 03:- 01\n", true
  end,
})
expect(fresh.on_event(tick), "attention")
print("Rex attention tests passed")
