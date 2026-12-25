local function row_content(icon, text)
  return {
    type = "row",
    gap = 2,
    align = "center",
    children = {
      { type = "icon", icon = icon },
      { type = "text", text = text },
    },
  }
end

local settings = {
  refresh_interval = 5,
  foreground = "#f9e2af",
}

local thermometer_icon = { kind = "sf_symbol", value = "thermometer.medium" }

local item = {
  id = "reading",
  position = "right",
  content = row_content(thermometer_icon, "--"),
  visible = true,
  state = "active",
  states = {
    active = { foreground = settings.foreground },
  },
}

local next_refresh = 0
local history = {}
local last_text = "--"
local context = nil
local PATH_PREFIX = 'PATH="/opt/homebrew/bin:/usr/local/bin:/run/current-system/sw/bin:/etc/profiles/per-user/$(id -un)/bin:$PATH" '

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function run(command)
  if not context or not context.run then return nil, false end
  local output, ok = context.run(PATH_PREFIX .. command)
  if not output or output == "" then return nil, ok end
  return output, ok
end

local function interval()
  local value = tonumber(settings.refresh_interval) or 5
  if value < 1 then return 1 end
  return value
end

local function parse_temperature(json)
  if not json then return nil end
  local section = json:match('"temp"%s*:%s*(%b{})')
  if not section then return nil end
  local values = {}
  for _, key in ipairs({ "cpu_temp_avg", "gpu_temp_avg" }) do
    local match = section:match('"' .. key .. '"%s*:%s*([%-%d%.]+)')
    local value = tonumber(match)
    if value and value > 0 then values[#values + 1] = value end
  end
  if #values == 0 then return nil end
  local sum = 0
  for _, value in ipairs(values) do sum = sum + value end
  return sum / #values
end

local function refresh(force)
  local now = os.time()
  if not force and now < next_refresh then return nil end
  next_refresh = now + interval()

  local value = parse_temperature(run("macmon pipe -s 1 -i 3000"))
  local text = "--"
  if value then
    history[#history + 1] = value
    if #history > 3 then table.remove(history, 1) end
    local sum = 0
    for _, sample in ipairs(history) do sum = sum + sample end
    text = string.format("%.1f°", sum / #history)
  end
  if last_text == text then return nil end
  last_text = text
  item.content = row_content(thermometer_icon, text)
  return { { id = item.id, content = item.content } }
end

return {
  init = function(config, plugin_context)
    settings = config
    context = plugin_context
    item.states.active.foreground = settings.foreground
    history = {}
    last_text = "--"
    next_refresh = 0
  end,
  items = { item },
  on_event = function(event)
    if event.type ~= "tick" then return {} end
    return refresh(false) or {}
  end,
}
