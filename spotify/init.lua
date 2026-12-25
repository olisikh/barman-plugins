local settings = {
  refresh_interval = 5,
  foreground = "#a6e3a1",
  label_color = "#cdd6f4",
  max_chars = 43,
  scroll_speed = 1,
  scroll_step = 1,
  animation_interval_ms = 100,
  font_size = 13,
  error_color = "#f7768e",
  pending_color = "#9399b2",
}

local control_font = { name = "JetBrainsMonoNF-Bold", size = 16 }
local app_icon_font = { name = "sketchybar-app-font", size = 15 }
local label_font = { name = "JetBrainsMonoNF-Bold", size = 13 }

local icon = {
  id = "icon",
  position = "left",
  content = { type = "icon", icon = ":spotify:" },
  visible = false,
  style = { foreground = settings.foreground, padding = { left = 1, right = 1, top = 2, bottom = 2 }, icon = { color = settings.foreground, font = app_icon_font } },
}
local prev = {
  id = "prev", position = "left", content = { type = "icon", icon = "󰒮" }, visible = false,
  style = { foreground = settings.foreground, padding = { left = 1, right = 1, top = 2, bottom = 2 }, icon = { color = settings.foreground, font = control_font } },
}
local play = {
  id = "play", position = "left", content = { type = "icon", icon = "󰐊" }, visible = false,
  style = { foreground = settings.foreground, padding = { left = 1, right = 1, top = 2, bottom = 2 }, icon = { color = settings.foreground, font = control_font } },
}
local next_item = {
  id = "next", position = "left", content = { type = "icon", icon = "󰒭" }, visible = false,
  style = { foreground = settings.foreground, padding = { left = 1, right = 1, top = 2, bottom = 2 }, icon = { color = settings.foreground, font = control_font } },
}
local label = {
  id = "label", position = "left", content = { type = "text", text = "" }, visible = false,
  style = { foreground = settings.label_color, padding = { left = 6, right = 6, top = 2, bottom = 2 }, font = label_font },
}

local items = { icon, prev, play, next_item, label }
local handlers = {}
local next_refresh = 0
local current_text = nil
local scroll_offset = 0
local scroll_next = 0
local rendered_text = nil
local current_play_icon = "󰐊"
local refresh
local context = nil
local action_seq = 0
local pending_action = nil
local error_item = nil
local error_until = 0

local function trim(value)
  return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

local PATH_PREFIX = 'PATH="/opt/homebrew/bin:/usr/local/bin:/run/current-system/sw/bin:/etc/profiles/per-user/$(id -un)/bin:$PATH" '

local function shell_quote(value)
  return "'" .. value:gsub("'", "'\\''") .. "'"
end

local function run(command)
  if not context or not context.run then return nil, false end
  local output, ok = context.run(PATH_PREFIX .. command)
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

local function animation_time()
  if context and context.monotonic then return context.monotonic() end
  return os.time()
end

local function interval()
  local value = tonumber(settings.refresh_interval) or 5
  if value < 1 then return 1 end
  return value
end

local function spotify_state()
  local pids = run("pgrep -x Spotify 2>/dev/null")
  if not pids or trim(pids) == "" then return nil end
  -- Do not wrap this in a short AppleScript timeout: the first Automation
  -- access may wait for the macOS permission prompt, and cancelling that
  -- request causes the prompt to return on the next refresh.
  local output = run([[osascript -e 'tell application "Spotify"' -e 'set s to player state as text' -e 'set t to name of current track' -e 'set a to artist of current track' -e 'return s & linefeed & t & linefeed & a' -e 'end tell' 2>/dev/null]])
  if not output then return "unknown", nil end
  local state, title, artist = output:match("^([^\r\n]*)[\r\n]+([^\r\n]*)[\r\n]+([^\r\n]*)")
  state = state and trim(state)
  if state ~= "playing" and state ~= "paused" then return nil end
  title = title and trim(title) or ""
  artist = artist and trim(artist) or ""
  local text = title
  if artist ~= "" then
    text = title == "" and artist or (title .. " - " .. artist)
  end
  return state, text
end

local function find_item(id)
  for _, item in ipairs(items) do
    if item.id == id then return item end
  end
  return nil
end

local function check_pending(now)
  if not pending_action then return nil end
  local status = read_status(pending_action.status_file)
  if status == nil and now <= pending_action.deadline then return nil end
  local action = pending_action
  pending_action = nil
  local item = find_item(action.item_id)
  if status == "0" then
    error_item = nil
    error_until = 0
    next_refresh = now + 1
    if item then
      item.state = "active"
      return { { id = item.id, state = "active" } }
    end
    return nil
  end
  error_item = action.item_id
  error_until = now + 3
  if item then
    if action.previous_play_icon then
      current_play_icon = action.previous_play_icon
      item.content = { type = "icon", icon = current_play_icon }
      item.state = "error"
      return { { id = item.id, content = item.content, state = "error" } }
    end
    item.state = "error"
    return { { id = item.id, state = "error" } }
  end
  return nil
end

local function change(item, fields, updates)
  local update = nil
  for key, value in pairs(fields) do
    if item[key] ~= value then
      if not update then update = { id = item.id } end
      item[key] = value
      update[key] = value
    end
  end
  if update then updates[#updates + 1] = update end
end

refresh = function(force)
  local now = os.time()
  local updates = check_pending(now) or {}
  if pending_action then return #updates > 0 and updates or nil end
  if error_item and now >= error_until then
    error_item = nil
    error_until = 0
    next_refresh = 0
  end
  if not force and now < next_refresh then return #updates > 0 and updates or nil end
  next_refresh = now + interval()

  local state, text = spotify_state()
  local visible = state ~= nil
  local label_text = text or current_text
  local label_visible = visible and label_text ~= nil and label_text ~= ""
  if not visible then
    current_text = nil
    current_play_icon = nil
  end
  for _, item in ipairs(items) do
    local fields = { visible = visible }
    if item.id == "label" then
      fields.visible = label_visible
      if label_visible and current_text ~= label_text then
        current_text = label_text
        scroll_offset = 0
        scroll_next = animation_time() + 2
      end
    end
    if visible and item.id == "play" and (state == "playing" or state == "paused") then
      local play_icon = state == "playing" and "󰏤" or "󰐊"
      if current_play_icon ~= play_icon then
        current_play_icon = play_icon
        fields.content = { type = "icon", icon = play_icon }
      end
    end
    if error_item == item.id and now < error_until then
      fields.state = "error"
    elseif item.state ~= "active" then
      fields.state = "active"
    end
    change(item, fields, updates)
  end
  return #updates > 0 and updates or nil
end

-- Barman does not expose measured text widths, so max_chars defines the
-- viewport in Unicode code points.
local function scroll_label(now, updates)
  if not label.visible or not current_text then
    rendered_text = nil
    return
  end
  local max_chars = math.floor(tonumber(settings.max_chars) or 43)
  local length = utf8.len(current_text)
  local text = current_text
  if length and max_chars > 0 and length > max_chars then
    local distance = length - max_chars
    local step = math.max(1, math.floor(tonumber(settings.scroll_step) or 1))
    local speed = tonumber(settings.scroll_speed) or 1
    if speed <= 0 or speed ~= speed then speed = 1 end
    -- Older Barman versions only deliver one tick per second.
    speed = math.min(speed, context and context.monotonic and 10 or 1)
    if now + 1e-9 >= scroll_next then
      if scroll_offset >= distance then
        scroll_offset = 0
        scroll_next = now + 2
      else
        scroll_offset = math.min(distance, scroll_offset + step)
        if scroll_offset == distance then
          scroll_next = now + 2
        else
          -- Keep the cadence, but never skip steps after a delayed callback.
          scroll_next = scroll_next + 1 / speed
          if scroll_next <= now then scroll_next = now + 1 / speed end
        end
      end
    end
    local first = utf8.offset(current_text, scroll_offset + 1)
    local last = utf8.offset(current_text, scroll_offset + max_chars + 1)
    text = current_text:sub(first, last and last - 1 or -1)
  end
  if text ~= rendered_text then
    rendered_text = text
    label.content = { type = "text", text = text }
    for _, update in ipairs(updates) do
      if update.id == label.id then
        update.content = label.content
        return
      end
    end
    updates[#updates + 1] = { id = label.id, content = label.content }
  end
end

local function clone(value)
  if type(value) ~= "table" then return value end
  local copy = {}
  for key, entry in pairs(value) do copy[key] = clone(entry) end
  return copy
end

local function apply_settings()
  local error_color = settings.error_color or "#f7768e"
  local pending_color = settings.pending_color or "#9399b2"
  for _, item in ipairs(items) do
    local style = item.style
    if item.id == "label" then
      style.foreground = settings.label_color
      style.font = { name = "JetBrainsMonoNF-Bold", size = tonumber(settings.font_size) or 13 }
    else
      style.foreground = settings.foreground
      if style.icon then style.icon.color = settings.foreground end
    end
    local function variant(color)
      local copy = clone(style)
      copy.foreground = color
      if copy.icon then copy.icon.color = color end
      return copy
    end
    item.states = item.states or {}
    item.states.error = variant(error_color)
    item.states.pending = variant(pending_color)
  end
end

local function start_action(item_id, command, optimistic_play)
  if pending_action then return {} end
  if not context or not context.cache_dir then return {} end
  local now = os.time()
  action_seq = action_seq + 1
  local status_file = context.cache_dir .. "/action_" .. action_seq .. ".status"
  os.remove(status_file)
  local body = PATH_PREFIX .. command .. " >/dev/null 2>&1; rc=$?; printf '%s\\n' \"$rc\" > " .. shell_quote(status_file)
  context.run("nohup /bin/sh -c " .. shell_quote(body) .. " >/dev/null 2>&1 < /dev/null &")
  local item = find_item(item_id)
  local previous_play_icon = nil
  local optimistic_icon = nil
  local update = nil
  if item then
    if optimistic_play and item_id == "play" then
      previous_play_icon = current_play_icon
      current_play_icon = current_play_icon == "󰏤" and "󰐊" or "󰏤"
      optimistic_icon = current_play_icon
      item.content = { type = "icon", icon = current_play_icon }
      update = { id = item.id, content = item.content, state = "pending" }
    else
      update = { id = item.id, state = "pending" }
    end
    item.state = "pending"
  end
  error_item = nil
  error_until = 0
  pending_action = {
    item_id = item_id,
    status_file = status_file,
    -- Allow time for the first macOS Automation prompt to be answered.
    deadline = now + 30,
    previous_play_icon = previous_play_icon,
    optimistic_play_icon = optimistic_icon,
  }
  return update and { update } or {}
end

local function spotify_action(script, item_id, optimistic_play)
  local command = [[osascript -e 'tell application "Spotify" to ]] .. script .. [[ ']]
  return start_action(item_id, command, optimistic_play)
end

handlers.icon = { click = function(event)
  if event.button ~= 1 then return {} end
  return start_action("icon", "open -a Spotify", false)
end }
handlers.prev = { click = function(event)
  if event.button ~= 1 then return {} end
  return spotify_action("previous track", "prev", false)
end }
handlers.play = { click = function(event)
  if event.button ~= 1 then return {} end
  return spotify_action("playpause", "play", true)
end }
handlers.next = { click = function(event)
  if event.button ~= 1 then return {} end
  return spotify_action("next track", "next", false)
end }

apply_settings()

return {
  init = function(config, plugin_context)
    settings = config
    context = plugin_context
    apply_settings()
    pending_action = nil
    error_item = nil
    error_until = 0
    next_refresh = 0
    current_text = nil
    rendered_text = nil
    scroll_offset = 0
    scroll_next = 0
  end,
  items = items,
  handlers = handlers,
  on_event = function(event)
    if event.type == "animation" then
      local updates = {}
      scroll_label(animation_time(), updates)
      return updates
    end
    if event.type ~= "tick" then return {} end
    local updates = refresh(false) or {}
    scroll_label(animation_time(), updates)
    return updates
  end,
}
