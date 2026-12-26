local root = assert(os.getenv("TEST_PACKAGE"))
local cache = assert(os.getenv("TEST_CACHE"))
local mode = "timeout"
local now = 100
os.time = function() return now end
local function run(command)
  if command:find("osascript") and command:find("with timeout") then
    error("osascript command must not use a short timeout around the permission prompt")
  end
  if command:find("pgrep %-x Spotify") then
    if mode == "closed" then return "", false end
    return "4242\n", true
  end
  if command:find("osascript") and command:find("player state") then
    if mode == "timeout" then return "", false end
    if mode == "stopped" then return "stopped\n\n\n", true end
    if mode == "playing" then return "playing\nSong name\nArtist name\n", true end
    if mode == "paused" then return "paused\nSong name\nArtist name\n", true end
  end
  return "", false
end
local plugin = dofile(root .. "/init.lua")
plugin.init({refresh_interval=5, foreground="#a6e3a1", label_color="#cdd6f4", max_chars=43, font_size=13, error_color="#f7768e", pending_color="#9399b2"}, {cache_dir=cache, package_dir=root, run=run})
local function tick()
  now = now + 6
  return plugin.on_event({type="tick"}) or {}
end
local function item(id)
  for _, value in ipairs(plugin.items) do if value.id == id then return value end end
end
local updates = tick()
assert(item("icon").visible == true)
assert(item("prev").visible == true)
assert(item("play").visible == true)
assert(item("next").visible == true)
assert(item("label").visible == false)
assert(item("play").content.icon == "󰐊")
mode = "playing"
updates = tick()
assert(item("label").visible == true)
assert(item("label").content.text == "Song name - Artist name")
assert(item("play").content.icon == "󰏤")
mode = "paused"
updates = tick()
assert(item("play").content.icon == "󰐊")
assert(item("label").content.text == "Song name - Artist name")
mode = "timeout"
updates = tick()
assert(item("icon").visible == true)
assert(item("label").visible == true)
assert(item("label").content.text == "Song name - Artist name")
mode = "stopped"
updates = tick()
assert(item("icon").visible == false)
assert(item("label").visible == false)
mode = "closed"
updates = tick()
assert(item("icon").visible == false)
mode = "timeout"
updates = tick()
assert(item("icon").visible == true)
local click_updates = plugin.handlers.play.click({button=1})
local pending_play = false
for _, update in ipairs(click_updates) do
  if update.id == "play" and update.state == "pending" then pending_play = true end
end
assert(pending_play, "play action must mark the bar control pending")
print("spotify runtime test passed")
