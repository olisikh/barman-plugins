-- Deadlines use a monotonic clock while the host is running and wall time only
-- for recovery after a reload. No background timer or shell process owns state.
local durations = { [5] = 300, [15] = 300, [25] = 300, [50] = 600 }
local colors = { idle = "#f38ba8", focus = "#f38ba8", break_time = "#a6e3a1" }
local sound_dir = "/System/Library/PrivateFrameworks/ScreenReader.framework/Versions/A/Resources/Sounds/"
local context, clock, state_path
local phase, deadline, break_seconds = "idle", nil, 300
local last_signature

local item = {
  id = "status",
  position = "right",
  visible = true,
  state = "idle",
  classes = { "pomodoro" },
  style = { padding = { left = 6, right = 6, top = 2, bottom = 2 } },
  menu = {
    { id = "start_5", title = "5 minutes" },
    { id = "start_15", title = "15 minutes" },
    { id = "start_25", title = "25 minutes" },
    { id = "start_50", title = "50 minutes" },
    { id = "cancel_timer", title = "Cancel timer" },
  },
}

local function shell_quote(value)
  return "'" .. value:gsub("'", "'\\''") .. "'"
end

local function sound(name, repeat_count)
  if not context or not context.run then return end
  local path = shell_quote(sound_dir .. name .. ".aiff")
  local body
  if repeat_count == 3 then
    body = "for i in 1 2 3; do /usr/bin/afplay " .. path .. " >/dev/null 2>&1; [ \"$i\" = 3 ] || /bin/sleep 0.2; done"
  else
    body = "/usr/bin/afplay " .. path .. " >/dev/null 2>&1"
  end
  context.run("nohup /bin/sh -c " .. shell_quote(body) .. " >/dev/null 2>&1 < /dev/null &")
end

local function remaining()
  if not deadline then return 25 * 60 end
  return math.max(0, math.ceil(deadline - clock()))
end

local function format_time(seconds)
  return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function persist()
  if not state_path then return end
  if phase == "idle" then
    os.remove(state_path)
    return
  end
  local file = io.open(state_path .. ".tmp", "w")
  if not file then return end
  file:write("pomodoro-v1\n", phase, "\n", math.floor(os.time() + math.max(0, deadline - clock())), "\n", break_seconds, "\n")
  if file:close() then os.rename(state_path .. ".tmp", state_path) end
end

local function restore()
  if not state_path then return end
  local file = io.open(state_path, "r")
  if not file then return end
  local version, saved_phase = file:read("*l"), file:read("*l")
  local saved_deadline, saved_break = tonumber(file:read("*l")), tonumber(file:read("*l"))
  file:close()
  if version ~= "pomodoro-v1" or (saved_phase ~= "focus" and saved_phase ~= "break")
      or not saved_deadline or not saved_break or (saved_break ~= 300 and saved_break ~= 600) then
    return
  end
  phase, break_seconds = saved_phase, saved_break
  deadline = clock() + saved_deadline - os.time()
end

local function button(id, action, label)
  return {
    type = "text", id = id, action = action, text = label,
    style = {
      foreground = "#cdd6f4", background = "#313244",
      padding = { left = 9, right = 9, top = 5, bottom = 5 },
      border = { radius = 6 },
      font = { name = "JetBrainsMonoNF-Bold", size = 12 },
    },
    states = { hover = { background = "#45475a" }, pressed = { background = "#585b70" } },
  }
end

local function build_popup(seconds)
  local color = phase == "break" and colors.break_time or colors.focus
  local title = phase == "focus" and "Focus" or phase == "break" and "Break" or "Pomodoro"
  local subtitle = phase == "idle" and "Choose a focus session" or format_time(seconds) .. " remaining"
  return {
    trigger = "hover", placement = "below",
    style = { background = "#1e1e2e", padding = 12, border = { color = "#89b4fa", width = 1, radius = 10 } },
    content = {
      type = "column", id = "popup-root", gap = 8,
      children = {
        {
          type = "row", id = "heading", gap = 8, align = "center",
          children = {
            { type = "text", id = "title", text = title, style = { foreground = color, font = { name = "JetBrainsMonoNF-Bold", size = 13 } } },
            { type = "text", id = "subtitle", text = subtitle, style = { foreground = "#a6adc8", font = { name = "JetBrainsMonoNF-Bold", size = 11 } } },
          },
        },
        {
          type = "row", id = "durations", gap = 6, align = "center",
          children = {
            button("start-5", "start_5", "5m"), button("start-15", "start_15", "15m"),
            button("start-25", "start_25", "25m"), button("start-50", "start_50", "50m"),
          },
        },
        button("cancel", "cancel_timer", "Cancel timer"),
      },
    },
  }
end

local function render(force)
  local seconds = remaining()
  local signature = phase .. ":" .. seconds
  if not force and signature == last_signature then return end
  last_signature = signature
  local color = phase == "break" and colors.break_time or colors.focus
  item.state = phase
  item.content = {
    type = "row", id = "timer", gap = 3, align = "center",
    children = {
      -- A native filled circle avoids emoji fallback; the color encodes phase.
      { type = "icon", id = "indicator", icon = { kind = "sf_symbol", value = "circle.fill" },
        style = { icon = { color = color, size = 10 } } },
      { type = "text", id = "time", text = format_time(seconds),
        style = { foreground = phase == "idle" and "#a6adc8" or color } },
    },
  }
  item.popup = build_popup(seconds)
  return { { id = item.id, state = item.state, content = item.content, popup = item.popup } }
end

local function advance()
  local now = clock()
  if phase == "focus" and deadline and now >= deadline then
    deadline = deadline + break_seconds
    phase = "break"
    sound("GuideSuccess", 3)
    persist()
  end
  if phase == "break" and deadline and now >= deadline then
    phase, deadline = "idle", nil
    sound("GuideSuccess", 3)
    persist()
  end
end

local function start(minutes)
  local cooldown = durations[minutes]
  if not cooldown then return end
  phase, break_seconds = "focus", cooldown
  deadline = clock() + minutes * 60
  persist()
  sound("TrackingOn", 1)
  return render(true)
end

local function cancel()
  if phase == "idle" then return end
  phase, deadline = "idle", nil
  persist()
  return render(true)
end

local function action(event)
  local name = event.action
  if name == "cancel_timer" then return cancel() end
  local minutes = type(name) == "string" and tonumber(name:match("^start_(%d+)$"))
  if minutes then return start(minutes) end
end

return {
  items = { item },
  init = function(_, plugin_context)
    context = plugin_context or {}
    clock = context.monotonic or os.time
    state_path = context.cache_dir and (context.cache_dir .. "/pomodoro.state") or nil
    phase, deadline, break_seconds, last_signature = "idle", nil, 300, nil
    restore()
    render(true)
  end,
  on_event = function(event)
    if event.type ~= "tick" then return end
    advance()
    return render(false)
  end,
  handlers = {
    status = {
      click = function(event)
        if event.button ~= 1 then return end
        if event.action or event.target then return action(event) end
        return start(25)
      end,
      menu_action = action,
    },
  },
}
