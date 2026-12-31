local now = 100
os.time = function() return now end

local response, success
local app = dofile("init.lua")
app.init({ refresh_interval = 1, foreground = "#cdd6f4" }, {
  package_dir = "/test/front-app",
  run = function(command)
    if command == "lsappinfo front 2>/dev/null" then
      return "ASN:0x0-0x123:\n", true
    end
    assert(command == "lsappinfo info -only name 'ASN:0x0-0x123:' 2>/dev/null", command)
    return response, success
  end,
})

local function tick(output, ok)
  response, success = output, ok
  now = now + 1
  return app.on_event({ type = "tick" })[1]
end

local rex = assert(tick('"LSDisplayName"="Rex"\n', true))
assert(rex.content.gap == 2)
assert(rex.content.children[2].text == "Rex", rex.content.children[2].text)
assert(rex.content.children[1].type == "image")
assert(rex.content.children[1].id == "app-icon")
assert(rex.content.children[1].source == "/test/front-app/assets/icons/rex.png")
assert(rex.content.children[1].width == 16 and rex.content.children[1].height == 16)
assert(rex.content.children[1].fit == "contain" and rex.content.children[1].template == true)
local chrome = assert(tick('  "LSDisplayName" = "Google Chrome"\r\n', true))
assert(chrome.content.children[2].text == "Google Chrome")
assert(chrome.content.children[1].source == "/test/front-app/assets/icons/google_chrome.png")
assert(tick('"UnexpectedKey"="Finder"\n', true).visible == false)
assert(tick('"LSDisplayName"=""\n', true) == nil)
assert(tick('"LSDisplayName"="Finder"\n', false) == nil)
assert(tick('"LSDisplayName"="Finder"\n', true).visible == true)
local spotify = assert(tick('"Spotify" ASN:0x0-0x2d02d: (in front) \n    bundleID=[ NULL ]\n', true))
assert(spotify.content.children[2].text == "Spotify", spotify.content.children[2].text)
assert(spotify.content.children[1].source == "/test/front-app/assets/icons/spotify.png")
local unknown = assert(tick('"Unknown App" ASN:0x0-0x99: (in front) \n', true))
assert(unknown.content.children[2].text == "Unknown App")
assert(unknown.content.children[1].source == "/test/front-app/assets/icons/default.png")
print("front-app display name fixture passed")
