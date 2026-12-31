local volume = dofile("volume/init.lua")
local keyboard = dofile("keyboard/init.lua")
local calendar = dofile("calendar/init.lua")

-- SF Symbols fill their measured frame tightly, so the standard 2pt row gap
-- matches temperature/battery. Named sketchybar-app-font glyphs carry a wide
-- trailing advance and use the minimum gap.
local function assert_sf_icon(icon, label)
  assert(type(icon) == "table" and icon.kind == "sf_symbol", label .. " default icon must be an SF Symbol")
end

assert_sf_icon(volume.items[1].content.children[1].icon, "volume")
assert_sf_icon(keyboard.items[1].content.children[1].icon, "keyboard")
assert_sf_icon(calendar.items[1].content.children[1].icon, "calendar")
assert(volume.items[1].content.gap == 2, "volume default icon gap must match temperature/battery")
assert(keyboard.items[1].content.gap == 2, "keyboard default icon gap must match temperature/battery")
assert(calendar.items[1].content.gap == 2, "calendar default icon gap must match temperature/battery")

volume.init({ icon_high = ":volume_high:" }, { run = function() return "50:false", true end })
keyboard.init({ icon = ":keyboard:" }, { run = function() return '"KeyboardLayout Name" = "U.S.";', true end })
calendar.init({ icon = ":calendar:" })
assert(volume.items[1].content.gap == 0, "volume named glyphs must use the compact gap")
assert(keyboard.items[1].content.gap == 0, "keyboard named glyphs must use the compact gap")
assert(calendar.items[1].content.gap == 0, "calendar named glyphs must use the compact gap")
print("Icon gap tests passed")
