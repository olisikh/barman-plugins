local settings = {
  refresh_interval = 2,
}

local context = nil
local state_file = nil
local item
local next_refresh = 0
local last_key = nil
local last_state = nil

local PATH_PREFIX = 'PATH="/opt/homebrew/bin:/usr/local/bin:/usr/sbin:/sbin:/run/current-system/sw/bin:/etc/profiles/per-user/$(id -un)/bin:$PATH" '

local function run(command)
  if not context or not context.run then return nil, false end
  local output, ok = context.run(PATH_PREFIX .. command)
  if not output or output == "" then return nil, ok end
  return output, ok
end

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function trim(value)
  return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function interval()
  local value = tonumber(settings.refresh_interval) or 2
  if value < 1 then return 1 end
  return value
end

local function icon_leaf(online)
  return {
    type = "icon",
    id = "wifi-icon",
    icon = { kind = "sf_symbol", value = online and "wifi" or "wifi.slash" },
    state = online and "online" or "offline",
    states = { online = { margin = { right = 5 } } },
    style = { foreground = "#ffffff", icon = { color = "#ffffff", size = 18 } },
  }
end

local function text_leaf(id, text, online)
  return {
    type = "text",
    id = id,
    state = online and "online" or "offline",
    text = text,
    style = { foreground = "#ffffff", font = { name = "JetBrainsMonoNF-Bold", size = 10 } },
  }
end

local function online_content(up, down)
  return {
    type = "row",
    id = "layout",
    gap = 0,
    align = "center",
    children = {
      icon_leaf(true),
      {
        type = "column",
        id = "rates",
        gap = 0,
        align = "start",
        children = {
          text_leaf("upload", "↑ " .. up, true),
          text_leaf("download", "↓ " .. down, true),
        },
      },
    },
  }
end

local function offline_content()
  return {
    type = "row",
    id = "layout",
    gap = 0,
    align = "center",
    children = {
      icon_leaf(false),
      {
        type = "column",
        id = "rates",
        gap = 0,
        align = "start",
        children = {
          text_leaf("upload", "", false),
          text_leaf("download", "", false),
        },
      },
    },
  }
end

local function write_state(now, ibytes, obytes, iface)
  if not state_file then return end
  local file = io.open(state_file, "w")
  if file then
    file:write(string.format("%d %s %s %s\n", now, tostring(ibytes), tostring(obytes), iface))
    file:close()
  end
end

local function read_state()
  if not state_file then return nil end
  local file = io.open(state_file, "r")
  if not file then return nil end
  local line = file:read("*l")
  file:close()
  if not line then return nil end
  local now, ibytes, obytes, iface = line:match("^(%d+)%s+(%d+)%s+(%d+)%s+(%S+)$")
  if not now then return nil end
  return tonumber(now), tonumber(ibytes), tonumber(obytes), iface
end

local function format_rate(rate)
  rate = math.floor(rate)
  if rate < 1024 then
    return tostring(rate) .. "B/s"
  elseif rate < 1048576 then
    return string.format("%.1fKB/s", rate / 1024)
  end
  return string.format("%.1fMB/s", rate / 1048576)
end

local function apply(key, content, state)
  if key == last_key and state == last_state then return nil end
  last_key = key
  last_state = state
  item.content = content
  item.state = state
  return { { id = item.id, content = content, state = state } }
end

local function offline()
  return apply("offline", offline_content(), "offline")
end

local function refresh(force)
  local now = os.time()
  if not force and now < next_refresh then return nil end
  next_refresh = now + interval()

  local iface = run("route -n get default 2>/dev/null | awk '/interface:/{print $2}'")
  iface = iface and trim(iface) or ""
  if iface == "" then
    if state_file then os.remove(state_file) end
    return offline()
  end

  local data = run("netstat -ibn | awk -v iface=" .. shell_quote(iface) .. " '$1 == iface {print $7, $10; exit}'")
  local ibytes, obytes
  if data then ibytes, obytes = data:match("^(%d+)%s+(%d+)") end
  if not ibytes or not obytes then
    if state_file then os.remove(state_file) end
    return offline()
  end
  ibytes = tonumber(ibytes)
  obytes = tonumber(obytes)

  local last_time, last_ibytes, last_obytes, last_iface = read_state()
  if not last_time or last_iface ~= iface then
    write_state(now, ibytes, obytes, iface)
    return apply("online:???", online_content("???", "???"), "online")
  end

  local elapsed = now - last_time
  if elapsed <= 0 then elapsed = 1 end
  local delta_in = ibytes - last_ibytes
  local delta_out = obytes - last_obytes
  if delta_in < 0 or delta_out < 0 then
    write_state(now, ibytes, obytes, iface)
    return apply("online:???", online_content("???", "???"), "online")
  end

  local up = format_rate(delta_out / elapsed)
  local down = format_rate(delta_in / elapsed)
  write_state(now, ibytes, obytes, iface)
  return apply("online:" .. up .. ":" .. down, online_content(up, down), "online")
end

item = {
  id = "status",
  position = "right",
  content = offline_content(),
  visible = true,
  state = "offline",
  style = { width = 104, foreground = "#ffffff", padding = { left = 6, right = 6, top = 2, bottom = 2 } },
  states = { online = { width = 104 }, offline = { width = 34 } },
}

return {
  init = function(config, plugin_context)
    settings = config
    context = plugin_context
    state_file = context and context.cache_dir and (context.cache_dir .. "/wifi_last") or nil
    next_refresh = 0
    last_key = nil
    last_state = nil
    refresh(true)
  end,
  items = { item },
  on_event = function(event)
    if event.type ~= "tick" then return {} end
    return refresh(false) or {}
  end,
}
