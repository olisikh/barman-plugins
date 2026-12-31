local now = 100
local percent, ac, available = 100, false, true
os.time = function() return now end

local function run(command)
  if not command:find("pmset %-g batt") then return "", false end
  if not available then return "", false end
  local source = ac and "AC Power" or "Battery Power"
  local state = ac and "charging" or "discharging"
  return "Now drawing from '" .. source .. "'\n -InternalBattery-0 (id=1)\t"
    .. percent .. "%; " .. state .. "; 0:00 remaining present: true\n", true
end

local plugin = dofile("init.lua")
plugin.init({ refresh_interval = 60 }, { run = run })
assert(plugin.items[1].style.foreground == "#ffffff")
assert(plugin.items[1].style.font.size == 13)
assert(plugin.items[1].style.padding.left == 6 and plugin.items[1].style.padding.right == 6 and plugin.items[1].style.padding.top == 2 and plugin.items[1].style.padding.bottom == 2)

local function tick()
  now = now + 61
  return plugin.on_event({ type = "tick" }) or {}
end

local function icon_value()
  local icon = plugin.items[1].content.children[1].icon
  if type(icon) == "table" then return icon.value end
  return icon
end

local function expect(p, value, visible)
  percent = p
  available = visible ~= false
  tick()
  assert(icon_value() == value, "percent " .. p .. " expected " .. value .. ", got " .. tostring(icon_value()))
  assert(plugin.items[1].style.icon.size == 18, "battery icon size survives state refreshes")
  if visible == false then
    assert(plugin.items[1].visible == false)
  else
    assert(plugin.items[1].visible == true)
    assert(plugin.items[1].content.children[2].text == tostring(p) .. "%")
  end
end

-- Default thresholds: 90–100 full, then 75/50/25/empty capacity bands.
expect(100, "battery.100")
expect(90, "battery.100")
expect(89, "battery.75")
expect(65, "battery.75")
expect(64, "battery.50")
expect(40, "battery.50")
expect(39, "battery.25")
expect(15, "battery.25")
expect(14, "battery.0")
expect(0, "battery.0")

-- Connected to AC power uses the matching SF Symbol charging battery.
ac = true
expect(40, "battery.100.bolt")
expect(100, "battery.100.bolt")
ac = false

-- Missing battery hides the item and does not emit repeated hide updates.
available = false
now = now + 61
local hidden = plugin.on_event({ type = "tick" })
assert(#hidden == 1 and hidden[1].visible == false)
assert(plugin.items[1].visible == false)
now = now + 61
assert(#plugin.on_event({ type = "tick" }) == 0)
expect(90, "battery.100")

-- Thresholds and string icons are configurable.
now = now + 61
percent = 94
plugin.init({
  refresh_interval = 60,
  full_threshold = 95,
  high_threshold = 70,
  medium_threshold = 45,
  low_threshold = 20,
  icon_full = "F",
  icon_high = "H",
  icon_medium = "M",
  icon_low = "L",
  icon_empty = "E",
  icon_charging = "C",
}, { run = run })
assert(icon_value() == "H")
expect(95, "F")
percent = 70
tick()
assert(icon_value() == "H")
percent = 45
tick()
assert(icon_value() == "M")
percent = 20
tick()
assert(icon_value() == "L")
expect(19, "E")
ac = true
expect(10, "C")

print("battery fixture passed")
