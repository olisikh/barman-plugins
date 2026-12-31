local root = assert(os.getenv("TEST_PACKAGE"))
local cache = assert(os.getenv("TEST_CACHE"))
local now = 100
os.time = function() return now end
local mode = "playing"
local title = "Song One"
local artist = "Artist One"
local artwork = "https://i.scdn.co/image/aaa111"
local curl_fails = false
local commands = {}

local function run(command)
  if command:find("pgrep %-x Spotify") then
    if mode == "closed" then return "", false end
    return "4242\n", true
  end
  if command:find("osascript") and command:find("player state") then
    if mode == "timeout" then return "", false end
    return "playing\n" .. title .. "\n" .. artist .. "\n" .. artwork .. "\n", true
  end
  if command:find("curl") then
    if curl_fails then return "", false end
    local path = command:match("%-o '([^']+)'")
    assert(path, "curl command missing output path: " .. command)
    local file = assert(io.open(path, "wb"))
    file:write("\137PNG\r\n\26\nfake-artwork")
    file:close()
    return "", true
  end
  if command:find("osascript") then
    commands[#commands + 1] = command
    return "", true
  end
  return "", true
end

local settings = {
  refresh_interval = 5,
  max_chars = 43,
  error_color = "#f7768e",
  pending_color = "#9399b2",
  foreground = "#000000",
  label_color = "#111111",
  font_size = 99,
}
local context = { cache_dir = cache, package_dir = root, run = run }
local plugin = dofile(root .. "/init.lua")
plugin.init(settings, context)

local function tick()
  now = now + 6
  return plugin.on_event({ type = "tick" }) or {}
end

local function item(id)
  for _, value in ipairs(plugin.items) do
    if value.id == id then return value end
  end
end

local function find_node(content, id)
  if not content then return nil end
  if content.id == id then return content end
  for _, child in ipairs(content.children or {}) do
    local found = find_node(child, id)
    if found then return found end
  end
  return nil
end

local function find_update(updates, id)
  for _, update in ipairs(updates) do
    if update.id == id then return update end
  end
  return nil
end

tick()
local label = item("label")
assert(label.popup, "label must declare a popup")
assert(label.popup.trigger == "hover" and label.popup.placement == "below")
local art = find_node(label.popup.content, "art")
assert(art and art.type == "image")
assert(art.width == 64 and art.height == 64 and art.fit == "cover")
assert(art.id == "art")
assert(find_node(label.popup.content, "title").id == "title")
assert(find_node(label.popup.content, "artist").id == "artist")
assert(find_node(label.popup.content, "controls").id == "controls")
assert(label.style.foreground == "#ffffff" and label.style.font.name == "JetBrainsMonoNF-Bold" and label.style.font.size == 13,
  "label defaults must retain static typography and color regardless of plugin config")
assert(label.style.padding.left == 6 and label.style.padding.right == 6 and label.style.padding.top == 2 and label.style.padding.bottom == 2)
assert(item("icon").style.foreground == "#ffffff" and item("icon").style.icon.color == "#ffffff"
  and item("icon").style.icon.font.name == "sketchybar-app-font" and item("icon").style.icon.font.size == 15)
assert(item("play").style.icon.font.name == "JetBrainsMonoNF-Bold" and item("play").style.icon.font.size == 16)
assert(item("icon").style.padding.left == 10 and item("icon").style.padding.right == 2 and item("icon").style.padding.top == 2 and item("icon").style.padding.bottom == 2)
assert(item("play").style.padding.left == 1 and item("play").style.padding.right == 1 and item("play").style.padding.top == 2 and item("play").style.padding.bottom == 2)
assert(label.popup.style.background == "#1e1e2e" and label.popup.style.padding == 12 and label.popup.style.border.radius == 10)
assert(label.popup.style.border.color == "#89b4fa" and label.popup.style.border.width == 1)
assert(find_node(label.popup.content, "art").style.border.radius == 8)
assert(find_node(label.popup.content, "title").style.foreground == "#ffffff" and find_node(label.popup.content, "title").style.font.size == 13)
assert(find_node(label.popup.content, "artist").style.foreground == "#ffffff" and find_node(label.popup.content, "artist").style.font.size == 12)
assert(art.source:sub(1, #cache + 1) == cache .. "/", art.source)
assert(art.source:match("/artwork_[0-9a-f]+%.jpg$"), art.source)
local artwork_file = assert(io.open(art.source, "rb"))
artwork_file:close()
assert(find_node(label.popup.content, "title").text == "Song One")
assert(find_node(label.popup.content, "artist").text == "Artist One")
local prev_button = find_node(label.popup.content, "prev")
local play_button = find_node(label.popup.content, "play")
local next_button = find_node(label.popup.content, "next")
assert(prev_button.action == "previous" and prev_button.icon.kind == "sf_symbol")
assert(play_button.action == "play_pause" and play_button.icon.value == "pause.fill")
assert(next_button.action == "next" and next_button.icon.kind == "sf_symbol")
assert(play_button.style.background == "#313244" and play_button.style.padding.left == 8 and play_button.style.padding.top == 4)
assert(play_button.style.icon.color == "#ffffff" and play_button.style.icon.size == 15)
assert(play_button.states and play_button.states.hover.background == "#45475a" and play_button.states.pressed.background == "#585b70")
assert(play_button.states.pending and play_button.states.error)
assert(play_button.states.pending.foreground == "#9399b2" and play_button.states.error.foreground == "#f7768e")

local old_source = art.source
title = "Song Two"
artist = "Artist Two"
artwork = "https://i.scdn.co/image/bbb222"
tick()
label = item("label")
local art_two = find_node(label.popup.content, "art")
assert(art_two.source ~= old_source)
assert(art_two.source:sub(1, #cache + 1) == cache .. "/")
assert(art_two.source:match("/artwork_[0-9a-f]+%.jpg$"))
assert(find_node(label.popup.content, "title").text == "Song Two")
assert(find_node(label.popup.content, "artist").text == "Artist Two")

-- Clicking the popup play action uses the label handler and updates both the
-- bar control and open popup optimistically.
local before = #commands
local action_updates = plugin.handlers.label.click({ button = 1, target = "play", action = "play_pause" })
assert(#commands == before + 1)
assert(commands[#commands]:find("playpause"), commands[#commands])
local popup_update = find_update(action_updates, "label")
assert(popup_update and popup_update.popup)
assert(find_node(popup_update.popup.content, "play").icon.value == "play.fill")
local bar_update = find_update(action_updates, "play")
assert(bar_update and bar_update.state == "pending")

-- Previous and next map through the same label handler.
plugin.init(settings, context)
plugin.handlers.label.click({ button = 1, target = "prev", action = "previous" })
assert(commands[#commands]:find("previous track"), commands[#commands])
plugin.init(settings, context)
plugin.handlers.label.click({ button = 1, target = "next", action = "next" })
assert(commands[#commands]:find("next track"), commands[#commands])

-- Failed artwork download falls back to the bundled placeholder and does not
-- prevent popup metadata/controls from updating.
plugin.init(settings, context)
curl_fails = true
title = "Song Three"
artwork = "https://i.scdn.co/image/ccc333"
tick()
label = item("label")
assert(find_node(label.popup.content, "art").source == root .. "/assets/placeholder.png")
assert(find_node(label.popup.content, "title").text == "Song Three")

print("spotify popup test passed")
