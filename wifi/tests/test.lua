local config = { refresh_interval=2, color="#7aa2f7", font_name="Menlo", font_size=10, icon_size=13, padding=5, width=104, offline_width=34, gap=5, row_gap=1 }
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
assert(plugin.items[1].content.children[2].children[1].text:find("???", 1, true))
now, incoming, outgoing = 102, 3048, 6096
local update = plugin.on_event({type="tick"})[1]
assert(update.content.children[2].children[1].text:find("2.0KB/s", 1, true))
assert(update.content.children[2].children[2].text:find("1.0KB/s", 1, true))
now, incoming, outgoing = 104, 5096, 10192
local reloaded = dofile("init.lua")
reloaded.init(config, {cache_dir=cache, run=run})
assert(reloaded.items[1].content.children[2].children[1].text:find("2.0KB/s", 1, true))
plugin = reloaded
now, incoming, outgoing = 106, 10, 20
local reset = plugin.on_event({type="tick"})[1]
assert(reset.content.children[2].children[1].text:find("???", 1, true))
now, interface = 108, nil
assert(plugin.on_event({type="tick"})[1].content.icon.value == "wifi.slash")
assert(io.open(cache .. "/wifi_last", "r") == nil)
print("wifi fixture passed")
