local settings = {
  refresh_interval = 3,
}

local item
local next_refresh = 0
local last_key = nil
local context = nil

local PATH_PREFIX = 'PATH="/opt/homebrew/bin:/usr/local/bin:/usr/sbin:/sbin:/run/current-system/sw/bin:/etc/profiles/per-user/$(id -un)/bin:$PATH" '

local function run(command)
  if not context or not context.run then return nil, false end
  local output, ok = context.run(PATH_PREFIX .. command)
  if not output or output == "" then return nil, ok end
  return output, ok
end

local function interval()
  local value = tonumber(settings.refresh_interval) or 3
  if value < 1 then return 1 end
  return value
end

local function content(cpu, memory)
  return {
    type = "column",
    id = "rows",
    gap = 0,
    align = "start",
    children = {
      { type = "text", id = "cpu", text = " " .. cpu, style = { foreground = "#ffffff", font = { name = "JetBrainsMonoNF-Bold", size = 10 } } },
      { type = "text", id = "memory", text = "󰘚 " .. memory, style = { foreground = "#ffffff", font = { name = "JetBrainsMonoNF-Bold", size = 10 } } },
    },
  }
end

local function sample()
  local processes = run("/bin/ps -A -o %cpu 2>/dev/null")
  local pages = run("/usr/bin/vm_stat 2>/dev/null")
  local sizes = run("/usr/sbin/sysctl -n hw.pagesize hw.memsize 2>/dev/null")
  if not processes or not pages or not sizes then return nil end
  local total_cpu = 0
  for line in processes:gmatch("[^\n]+") do
    total_cpu = total_cpu + (tonumber(line:match("[%d%.]+")) or 0)
  end
  local page_size, physical = sizes:match("(%d+)%s+(%d+)")
  page_size, physical = tonumber(page_size), tonumber(physical)
  local active = tonumber(pages:match("Pages active:%s*(%d+)"))
  local wired = tonumber(pages:match("Pages wired down:%s*(%d+)"))
  local compressed = tonumber(pages:match("Pages occupied by compressor:%s*(%d+)"))
  if not page_size or not physical or physical <= 0 or not active or not wired or not compressed then return nil end
  return string.format("%.1f%%", total_cpu / 8),
    string.format("%.1f%%", (active + wired + compressed) * page_size * 100 / physical)
end

local function apply(key, body)
  if key == last_key then return nil end
  last_key = key
  item.content = body
  return { { id = item.id, content = body } }
end

local function refresh(force)
  local now = os.time()
  if not force and now < next_refresh then return nil end
  next_refresh = now + interval()
  local cpu, memory = sample()
  cpu = cpu or "--"
  memory = memory or "--"
  return apply(cpu .. "|" .. memory, content(cpu, memory))
end

item = {
  id = "utilization",
  position = "right",
  content = content("--", "--"),
  visible = true,
  style = {
    width = 68,
    padding = { left = 6, right = 6, top = 2, bottom = 2 },
    font = { name = "JetBrainsMonoNF-Bold", size = 10 },
  },
}

return {
  init = function(config, plugin_context)
    settings = config
    context = plugin_context
    next_refresh = 0
    last_key = nil
    refresh(true)
  end,
  items = { item },
  on_event = function(event)
    if event.type ~= "tick" then return {} end
    return refresh(false) or {}
  end,
}
