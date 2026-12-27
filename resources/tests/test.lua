local cache = assert(os.getenv("TEST_CACHE"))
local config = { refresh_interval = 3, cpu_color = "#e0af68", memory_color = "#ff9e64", font_name = "Menlo", font_size = 10, padding = 5, width = 68, row_gap = 1 }
local now, fail = 100, false
os.time = function() return now end
local function run(command)
  if fail then return "", false end
  if command:find("ps %-A") then return "%CPU\n40.0\n40.0\n", true end
  if command:find("vm_stat") then return "Pages active: 10.\nPages wired down: 5.\nPages occupied by compressor: 5.\n", true end
  if command:find("sysctl") then return "4096\n409600\n", true end
  return "", false
end
local plugin = dofile("init.lua")
plugin.init(config, {cache_dir=cache, run=run})
assert(plugin.items[1].id == "utilization")
assert(plugin.items[1].content.children[1].text:find("10.0%%"))
assert(plugin.items[1].content.children[2].text:find("20.0%%"))
assert(#plugin.on_event({type="tick"}) == 0)
now = 104
assert(#plugin.on_event({type="tick"}) == 0)
now, fail = 108, true
local failed = plugin.on_event({type="tick"})[1]
assert(failed.id == "utilization")
assert(failed.content.children[1].text:find("--", 1, true))
assert(failed.content.children[2].text:find("--", 1, true))
print("resources fixture passed")
