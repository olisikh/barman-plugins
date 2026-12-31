local expected = {
  { path = "battery/init.lua", id = "status", icon_size = 18 },
  { path = "caffeine/init.lua", id = "status", icon_size = 18 },
  { path = "calendar/init.lua", id = "date", icon_size = 13 },
  { path = "keyboard/init.lua", id = "layout", icon_size = 18 },
  { path = "temperature/init.lua", id = "reading", icon_size = 18 },
  { path = "volume/init.lua", id = "level", icon_size = 18 },
}

local function assert_default_padding(style, path)
  assert(style.padding and style.padding.left == 6 and style.padding.right == 6
    and style.padding.top == 2 and style.padding.bottom == 2,
    path .. " declares its own 6pt horizontal and 2pt vertical padding")
end

for _, case in ipairs(expected) do
  local plugin = dofile(case.path)
  local found
  for _, item in ipairs(plugin.items) do
    if item.id == case.id then found = item break end
  end
  assert(found, case.path .. " must declare its expected item")
  assert(found.style.foreground == "#ffffff", case.path .. " defaults to white")
  assert(found.style.icon and found.style.icon.size == case.icon_size,
    case.path .. " declares its icon size at the plugin item")
  assert_default_padding(found.style, case.path)
end

local keyboard = dofile("keyboard/init.lua")
local volume = dofile("volume/init.lua")
assert(keyboard.items[1].content.gap == 2, "keyboard keeps the standard SF Symbol icon gap")
assert(volume.items[1].content.gap == 2, "volume keeps the standard SF Symbol icon gap")
print("plugin style defaults passed")

for _, case in ipairs({
  { path = "calendar/init.lua", settings = { icon = ":calendar:" } },
  { path = "keyboard/init.lua", settings = { icon = ":keyboard:" } },
  { path = "volume/init.lua", settings = { icon_high = ":volume_high:" } },
}) do
  local plugin = dofile(case.path)
  assert(plugin.items[1].content.children[1].style == nil, case.path .. " default glyph must use system fallback")
  plugin.init(case.settings, { run = function(command)
    if command:find("KeyboardLayout") or command:find("defaults") then return '"KeyboardLayout Name" = "U.S.";', true end
    return "50:false", true
  end })
  assert(plugin.items[1].content.children[1].style.icon.font == "sketchybar-app-font",
    case.path .. " must select app font for named glyphs")
  assert(plugin.items[1].content.gap == 0, case.path .. " named glyphs use the compact gap")
end
