local settings = {
  refresh_interval = 2,
  foreground = "#fab387",
  error_color = "#f7768e",
}

local ERROR_DISPLAY_SECONDS = 3
local ACTION_TIMEOUT = 5

local icon_on = { kind = "sf_symbol", value = "cup.and.saucer.fill" }
local icon_off = { kind = "sf_symbol", value = "cup.and.saucer" }
local icon_error = { kind = "sf_symbol", value = "exclamationmark.triangle.fill" }

local item = {
  id = "status",
  position = "right",
  content = { type = "icon", icon = icon_off },
  visible = true,
  foreground = settings.foreground,
  state = "normal",
  states = {
    normal = { foreground = settings.foreground },
    error = { foreground = settings.error_color },
  },
}

local last_active = nil
local next_refresh = 0
local context = nil
local action_seq = 0
local pending = nil
local error_until = 0

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function run(command)
  if not context or not context.run then return nil, false end
  local output, ok = context.run(command)
  if not output or output == "" then return nil, ok end
  return output, ok
end

local function read_status(path)
  local file = io.open(path, "r")
  if not file then return nil end
  local status = file:read("*l")
  file:close()
  os.remove(path)
  if not status then return nil end
  return status:match("^%s*(.-)%s*$")
end

local function interval()
  local value = tonumber(settings.refresh_interval) or 2
  if value < 1 then return 1 end
  return value
end

local function active_pid()
  local output = run("pmset -g assertions")
  if not output then return nil end
  return tonumber(output:match("pid%s+(%d+)%(caffeinate%)"))
end

local function apply_style()
  item.foreground = settings.foreground
  item.states.normal.foreground = settings.foreground
  item.states.error.foreground = settings.error_color or "#f7768e"
end

local function render(active, state)
  local icon
  if state == "error" then
    icon = icon_error
  elseif active then
    icon = icon_on
  else
    icon = icon_off
  end
  local update = { id = item.id }
  local changed = false
  if item.state ~= state then
    item.state = state
    update.state = state
    changed = true
  end
  if
    item.content == nil
    or item.content.type ~= "icon"
    or type(item.content.icon) ~= "table"
    or item.content.icon.value ~= icon.value
  then
    item.content = { type = "icon", icon = icon }
    update.content = item.content
    changed = true
  end
  if changed then return { update } end
  return nil
end

local function launch_toggle(target)
  action_seq = action_seq + 1
  local status_file = context.cache_dir .. "/toggle_" .. action_seq .. ".status"
  os.remove(status_file)
  local body = [[
pid=$(pmset -g assertions 2>/dev/null | sed -n 's/.*pid \([0-9][0-9]*\)(caffeinate).*/\1/p' | head -n 1)
]]
  if target then
    body = body .. [[
if [ -z "$pid" ]; then
  nohup caffeinate -id >/dev/null 2>&1 < /dev/null &
fi
rc=0
]]
  else
    body = body .. [[
if [ -n "$pid" ]; then
  kill "$pid" >/dev/null 2>&1
  rc=$?
else
  rc=0
fi
]]
  end
  body = body .. "printf '%s\\n' \"$rc\" > " .. shell_quote(status_file)
  context.run("nohup /bin/sh -c " .. shell_quote(body) .. " >/dev/null 2>&1 < /dev/null &")
  return status_file
end

local function check_pending(now)
  if not pending then return nil end
  local status = read_status(pending.status_file)
  if status == nil and now <= pending.deadline then return nil end
  local action = pending
  pending = nil
  if status == "0" then
    last_active = action.target
    next_refresh = now + interval()
    error_until = 0
    return render(action.target, "normal")
  end
  last_active = action.previous_active
  error_until = now + ERROR_DISPLAY_SECONDS
  return render(action.previous_active, "error")
end

local function refresh(force)
  local now = os.time()
  local updates = check_pending(now) or {}
  if pending then return updates end
  if error_until > now then return #updates > 0 and updates or nil end
  if error_until ~= 0 then
    error_until = 0
    last_active = nil
    next_refresh = 0
  end
  if not force and now < next_refresh then return #updates > 0 and updates or nil end
  next_refresh = now + interval()

  local active = active_pid() ~= nil
  local update = render(active, "normal")
  if update then
    last_active = active
    updates[#updates + 1] = update[1]
  end
  return #updates > 0 and updates or nil
end

local function toggle()
  if pending then return {} end
  if not context or not context.cache_dir then return {} end
  local now = os.time()
  local previous = last_active
  local target = not (last_active == true)
  error_until = 0
  local status_file = launch_toggle(target)
  last_active = target
  pending = {
    previous_active = previous,
    target = target,
    status_file = status_file,
    deadline = now + ACTION_TIMEOUT,
  }
  next_refresh = now + interval()
  return render(target, "normal") or {}
end

return {
  init = function(config, plugin_context)
    settings = config
    context = plugin_context
    apply_style()
    pending = nil
    error_until = 0
    next_refresh = 0
    last_active = nil
    refresh(true)
  end,
  items = { item },
  on_event = function(event)
    if event.type ~= "tick" then return {} end
    return refresh(false) or {}
  end,
  handlers = {
    status = {
      click = function(event)
        if event.button == 1 then
          return toggle()
        end
        return {}
      end,
    },
  },
}
