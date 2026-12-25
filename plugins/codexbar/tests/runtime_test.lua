local dir = assert(os.getenv("TEST_CACHE"))
local root = assert(os.getenv("TEST_PACKAGE"))
local real_popen = io.popen
local raw = assert(io.open(root .. "/tests/fixtures/usage.json")):read("*a")
local fetches = 0
local function run(command)
  if command:find("test%-codexbar") then
    fetches = fetches + 1
    return raw, true
  end
  local handle = real_popen(command)
  if not handle then return "", false end
  local output = handle:read("*a")
  local ok = handle:close()
  return output, ok ~= nil and ok ~= false
end
local now = 100
os.time = function() return now end
local p = dofile(root .. "/init.lua")
p.init({refresh_interval=60, codexbar_path="/test-codexbar", jq_path=assert(os.getenv("TEST_JQ")), icon_font="test", font_size=10, font_name="test-font"}, {cache_dir=dir, package_dir=root, run=run})
local first = p.on_event({type="tick"})[1]
assert(first.state == "warning")
assert(first.content.children[1].style.icon.font.name == "test")
assert(first.content.children[2].children[1].style.font.name == "test-font")
assert(first.content.children[2].children[1].text == "79%/5h")
local next = p.handlers.status.click()[1]
assert(next.content.children[2].children[1].text == "$5/$20")
assert(fetches == 1)
raw, now = "not json", 161
local fallback = p.on_event({type="tick"})[1]
assert(fallback.content.children[2].children[1].text == "$5/$20")
local saved = assert(io.open(dir .. "/snapshot.json")):read("*a")
assert(saved ~= raw)
print("runtime and cache tests passed")
