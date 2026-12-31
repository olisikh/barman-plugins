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
assert(p.items[1].style.foreground == "#ffffff")
assert(p.items[1].content.children[1].id == "provider-icon")
assert(p.items[1].content.children[2].id == "usage-lines")
assert(p.items[1].content.children[2].state == "two_line")
assert(p.items[1].content.children[2].children[1].id == "usage-line-1")
assert(p.items[1].content.children[2].children[2].id == "usage-line-2")
p.init({refresh_interval=60, codexbar_path="/test-codexbar", jq_path=assert(os.getenv("TEST_JQ")), warning="#e0af68", critical="#f7768e", font_size=14}, {cache_dir=dir, package_dir=root, run=run})
local first = p.on_event({type="tick"})[1]
assert(first.state == "warning")
assert(first.content.children[1].id == "provider-icon")
assert(first.content.children[1].style.icon.font.name == "CodexBar Provider Icons")
assert(first.content.children[1].style.icon.size == 18)

assert(first.content.children[2].id == "usage-lines")
assert(first.content.children[2].gap == 0)
assert(first.content.children[2].state == "two_line")
assert(first.content.children[2].states.one_line.font.size == 13)
assert(first.content.children[2].states.two_line.font.size == 10)
assert(first.content.children[2].children[1].id == "usage-line-1")
assert(first.content.children[2].children[2].id == "usage-line-2")
assert(first.content.children[2].children[1].text == "79%/5h")
local next = p.handlers.status.click()[1]
assert(next.content.children[2].children[1].text == "$5/$20")
assert(next.content.children[2].state == "two_line")
local single = p.handlers.status.click()[1]
assert(single.content.children[2].children[1].text == "8%")
assert(single.content.children[2].state == "one_line")
assert(single.content.children[2].states.one_line.font.size == 13)
assert(#single.content.children[2].children == 1)
assert(fetches == 1)
p.handlers.status.click()
p.handlers.status.click()
p.handlers.status.click()
raw, now = "not json", 161
local fallback = p.on_event({type="tick"})[1]
assert(fallback.content.children[2].children[1].text == "$5/$20")
local saved = assert(io.open(dir .. "/snapshot.json")):read("*a")
assert(saved ~= raw)
local reset_raw = '[{"provider":"codex","usage":{"primary":{"usedPercent":20,"windowMinutes":300,"resetsAt":"2026-01-01T02:30:00Z"}}}]'
raw, now = reset_raw, 1767225600
local fetches_before = fetches
p.init({refresh_interval=300, codexbar_path="/test-codexbar", jq_path=assert(os.getenv("TEST_JQ"))}, {cache_dir=dir, package_dir=root, run=run})
local countdown = p.on_event({type="tick"})[1]
assert(countdown.content.children[2].children[1].text == "80%/3h")
assert(countdown.content.children[2].state == "one_line")
assert(countdown.content.children[2].states.one_line.font.size == 13)
assert(fetches == fetches_before + 1)
now = now + 60
local next_minute = p.on_event({type="tick"})[1]
assert(next_minute.content.children[2].children[1].text == "80%/2h")
assert(fetches == fetches_before + 1)
print("runtime and cache tests passed")
