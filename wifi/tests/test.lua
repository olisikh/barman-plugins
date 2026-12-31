local config = { refresh_interval=2 }
local now, interface, incoming, outgoing = 100, "en0", 1000, 2000
os.time = function() return now end
local function run(command)
  if command:find("route %-n") then return interface and (interface .. "\n") or "", true end
  if command:find("netstat") then return incoming .. " " .. outgoing .. "\n", true end
  return "", false
end
local cache = assert(os.getenv("TEST_CACHE"))
os.remove(cache .. "/wifi_last")
local plugin = dofile("init.lua")
plugin.init(config, {cache_dir=cache, run=run})
local item = plugin.items[1]
assert(item.style.width == 104 and item.style.padding.left == 6 and item.style.padding.right == 6 and item.style.padding.top == 2 and item.style.padding.bottom == 2 and item.style.foreground == "#ffffff")
assert(item.states.offline.width == 34)
assert(item.state == "online")
assert(item.content.id == "layout" and item.content.gap == 0)
assert(item.content.children[1].id == "wifi-icon")
assert(item.content.children[1].state == "online")
assert(item.content.children[1].states.online.margin.right == 5)
assert(item.content.children[1].style.icon.size == 18)
assert(item.content.children[1].style.foreground == "#ffffff")
assert(item.content.children[2].id == "rates" and item.content.children[2].gap == 0)
assert(item.content.children[2].children[1].id == "upload")
assert(item.content.children[2].children[2].id == "download")
assert(item.content.children[2].children[2].state == "online")
assert(item.content.children[2].children[1].style.font.name == "JetBrainsMonoNF-Bold")
assert(item.content.children[2].children[1].text:find("???", 1, true))
now, incoming, outgoing = 102, 3048, 6096
local update = plugin.on_event({type="tick"})[1]
assert(update.content.children[2].children[1].text:find("2.0KB/s", 1, true))
assert(update.content.children[2].children[2].text:find("1.0KB/s", 1, true))
assert(update.state == "online" and update.content.id == "layout")
now, incoming, outgoing = 104, 5096, 10192
local reloaded = dofile("init.lua")
reloaded.init(config, {cache_dir=cache, run=run})
assert(reloaded.items[1].content.children[2].children[1].text:find("2.0KB/s", 1, true))
plugin = reloaded
now, incoming, outgoing = 106, 10, 20
local reset = plugin.on_event({type="tick"})[1]
assert(reset.content.children[2].children[1].text:find("???", 1, true))
now, interface = 108, nil
local offline = plugin.on_event({type="tick"})[1]
assert(offline.content.id == "layout")
assert(offline.content.children[1].icon.value == "wifi.slash")
assert(offline.content.children[1].id == "wifi-icon")
assert(offline.content.children[1].state == "offline")
assert(offline.content.children[1].states.offline == nil)
assert(offline.content.children[2].id == "rates")
assert(offline.content.children[2].children[1].id == "upload")
assert(offline.content.children[2].children[2].id == "download")
assert(offline.content.children[2].children[2].state == "offline")
assert(offline.content.gap == 0)
assert(offline.state == "offline")
assert(io.open(cache .. "/wifi_last", "r") == nil)
print("wifi fixture passed")
