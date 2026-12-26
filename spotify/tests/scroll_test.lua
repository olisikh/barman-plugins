local root = assert(os.getenv("TEST_PACKAGE"))
local now = 100
os.time = function() return now end
local title = "абвгде"
local mode = "playing"
local checks = 0
local function run(command)
  if command:find("pgrep %-x Spotify") then
    return mode == "closed" and "" or "42\n", true
  end
  if command:find("player state") then
    checks = checks + 1
    if mode == "timeout" then return "", false end
    return (mode == "paused" and "paused" or "playing") .. "\n" .. title .. "\nArtist\n", true
  end
  return "", false
end
local plugin = dofile(root .. "/init.lua")
plugin.init({refresh_interval=5, foreground="#a6e3a1", label_color="#cdd6f4", max_chars=4, font_size=13}, {run=run, package_dir=root})
local function tick(time, expected)
  now = time
  local updates = plugin.on_event({type="tick"})
  local ids = {}
  for _, update in ipairs(updates) do
    assert(not ids[update.id], "duplicate item update: " .. update.id)
    ids[update.id] = true
  end
  for _, item in ipairs(plugin.items) do
    if item.id == "label" then
      assert(item.content.text == expected, time .. ": expected " .. expected .. ", got " .. item.content.text)
      return
    end
  end
  error("missing label")
end
-- The combined title and artist scroll in code points, holding the first frame.
tick(100, "абвг")
tick(101, "абвг")
tick(102, "бвгд")
tick(103, "вгде")
assert(checks == 1, "scrolling must not poll Spotify every tick")
tick(104, "где ")
tick(105, "де -")
mode = "timeout"
tick(106, "е - ")
tick(107, " - A")
tick(108, "- Ar")
tick(109, " Art")
tick(110, "Arti")
-- End frame pauses for two ticks, then restarts.
tick(111, "rtis")
tick(112, "tist")
tick(113, "tist")
tick(114, "абвг")
-- A changed track resets the pause instead of inheriting the old offset.
mode = "playing"
title = "New"
tick(120, "New ")
tick(121, "New ")
tick(122, "ew -")
mode = "closed"
tick(125, "ew -")
mode = "playing"
tick(130, "New ")
-- A label that fits, or a disabled limit, never scrolls.
plugin.init({refresh_interval=5, foreground="#a6e3a1", label_color="#cdd6f4", max_chars=20, font_size=13}, {run=run, package_dir=root})
tick(140, "New - Artist")
tick(145, "New - Artist")
plugin.init({refresh_interval=5, foreground="#a6e3a1", label_color="#cdd6f4", max_chars=0, font_size=13}, {run=run, package_dir=root})
tick(150, "New - Artist")
tick(155, "New - Artist")
-- Fast animation advances one character per frame, independent of Spotify polling.
plugin.init({refresh_interval=5, foreground="#a6e3a1", label_color="#cdd6f4", max_chars=4, scroll_speed=3, font_size=13}, {run=run, package_dir=root, monotonic=function() return now end})
tick(160, "New ")
local function frame(time, expected)
  now = time
  plugin.on_event({type="animation"})
  for _, item in ipairs(plugin.items) do
    if item.id == "label" then
      assert(item.content.text == expected, time .. ": expected " .. expected .. ", got " .. item.content.text)
      return
    end
  end
end
local before = checks
frame(161.9, "New ")
frame(162, "ew -")
frame(162.34, "w - ")
frame(162.67, " - A")
frame(163, "- Ar")
frame(163.34, " Art")
frame(163.67, "Arti")
frame(164, "rtis")
frame(164.34, "tist")
frame(166.2, "tist")
frame(166.34, "New ")
assert(checks == before, "animation must not poll Spotify")
-- Configure characters per step separately from the step frequency.
plugin.init({refresh_interval=5, foreground="#a6e3a1", label_color="#cdd6f4", max_chars=4, scroll_speed=2, scroll_step=3, font_size=13}, {run=run, package_dir=root, monotonic=function() return now end})
tick(170, "New ")
frame(172, " - A")
frame(172.5, "Arti")
frame(173, "tist")
frame(174.9, "tist")
frame(175, "New ")
-- A delayed animation callback advances only one step, not a jump.
frame(180, " - A")
frame(180.1, " - A")
frame(180.5, "Arti")
-- Older hosts cap the speed to one step per second instead of skipping frames.
plugin.init({refresh_interval=5, foreground="#a6e3a1", label_color="#cdd6f4", max_chars=4, scroll_speed=3, font_size=13}, {run=run, package_dir=root})
tick(190, "New ")
tick(192, "ew -")
-- Invalid non-positive values fall back to one step per second.
plugin.init({refresh_interval=5, foreground="#a6e3a1", label_color="#cdd6f4", max_chars=4, scroll_speed=0, font_size=13}, {run=run, package_dir=root, monotonic=function() return now end})
tick(200, "New ")
frame(202, "ew -")
-- Fractional speeds and the maximum cadence are honored.
plugin.init({refresh_interval=5, foreground="#a6e3a1", label_color="#cdd6f4", max_chars=4, scroll_speed=0.5, font_size=13}, {run=run, package_dir=root, monotonic=function() return now end})
tick(210, "New ")
frame(212, "ew -")
frame(213, "ew -")
frame(214, "w - ")
plugin.init({refresh_interval=5, foreground="#a6e3a1", label_color="#cdd6f4", max_chars=4, scroll_speed=20, font_size=13}, {run=run, package_dir=root, monotonic=function() return now end})
tick(220, "New ")
frame(222, "ew -")
frame(222.05, "ew -")
frame(222.1, "w - ")
-- Paused playback remains visible and continues to scroll.
mode = "paused"
plugin.init({refresh_interval=5, foreground="#a6e3a1", label_color="#cdd6f4", max_chars=4, scroll_speed=1, font_size=13}, {run=run, package_dir=root, monotonic=function() return now end})
tick(230, "New ")
frame(232, "ew -")
print("spotify scroll test passed")
