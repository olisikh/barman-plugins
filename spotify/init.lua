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
  artwork_size = 64,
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
local current_title = nil
local current_artist = nil
local current_artwork_url = nil
local current_artwork_path = nil
local artwork_failed_url = nil
local popup_key = nil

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
  local output = run([[osascript -e 'tell application "Spotify"' -e 'set s to player state as text' -e 'set t to name of current track' -e 'set a to artist of current track' -e 'try' -e 'set u to artwork url of current track' -e 'on error' -e 'set u to ""' -e 'end try' -e 'return s & linefeed & t & linefeed & a & linefeed & u' -e 'end tell' 2>/dev/null]])
  if not output then return "unknown", nil end
  local state, title, artist, artwork = output:match("^([^\r\n]*)[\r\n]+([^\r\n]*)[\r\n]+([^\r\n]*)[\r\n]*([^\r\n]*)")
  state = state and trim(state)
  if state ~= "playing" and state ~= "paused" then return nil end
  title = title and trim(title) or ""
  artist = artist and trim(artist) or ""
  artwork = artwork and trim(artwork) or ""
  local text = title
  if artist ~= "" then
    text = title == "" and artist or (title .. " - " .. artist)
  end
  return state, text, title, artist, artwork
end

local function file_exists(path)
  local file = io.open(path, "rb")
  if file then
    file:close()
    return true
  end
  return false
end

local function hash_url(value)
  local hash = 2166136261
  for index = 1, #value do
    hash = ((hash ~ value:byte(index)) * 16777619) & 0xffffffff
  end
  return string.format("%08x", hash)
end

local function artwork_path_for(url)
  if not context or not context.cache_dir then return nil end
  return context.cache_dir .. "/artwork_" .. hash_url(url) .. ".jpg"
end

local function download_artwork(url, path)
  if not url or not url:match("^https://") then return false end
  if not context or not context.run then return false end
  local part = path .. ".part"
  os.remove(part)
  local command = PATH_PREFIX .. "curl -fsSL --max-time 15 " .. shell_quote(url) .. " -o " .. shell_quote(part)
  local _, ok = context.run(command)
  if not ok then
    os.remove(part)
    return false
  end
  local file = io.open(part, "rb")
  if not file then return false end
  local magic = file:read(8)
  file:close()
  if not magic or #magic == 0 then
    os.remove(part)
    return false
  end
  if not os.rename(part, path) then
    os.remove(part)
    return false
  end
  return true
end

local function update_artwork(artwork_url)
  artwork_url = artwork_url and trim(artwork_url) or ""
  if artwork_url == "" then
    current_artwork_url = nil
    current_artwork_path = nil
    artwork_failed_url = nil
    return
  end
  if current_artwork_url ~= artwork_url then
    current_artwork_url = artwork_url
    current_artwork_path = nil
    artwork_failed_url = nil
  end
  if current_artwork_path then return end
  local path = artwork_path_for(artwork_url)
  if not path then return end
  if file_exists(path) then
    current_artwork_path = path
    artwork_failed_url = nil
    return
  end
  if artwork_failed_url == artwork_url then return end
  if download_artwork(artwork_url, path) and file_exists(path) then
    current_artwork_path = path
    artwork_failed_url = nil
  else
    artwork_failed_url = artwork_url
  end
end

local function popup_placeholder()
  if context and context.package_dir then
    return context.package_dir .. "/assets/placeholder.png"
  end
  return ""
end

local function popup_button(id, action, symbol)
  return {
    type = "icon",
    id = id,
    action = action,
    icon = { kind = "sf_symbol", value = symbol },
    style = {
      foreground = settings.foreground,
      background = "#313244",
      padding = { left = 8, right = 8, top = 4, bottom = 4 },
      corner_radius = 6,
      icon = { color = settings.foreground, size = 15 },
    },
    states = {
      hover = { background = "#45475a" },
      pressed = { background = "#585b70" },
    },
  }
end

local function artwork_size()
  local value = math.floor(tonumber(settings.artwork_size) or 64)
  if value < 8 then return 8 end
  if value > 512 then return 512 end
  return value
end

local function build_popup()
  local size = artwork_size()
  local artwork_source = current_artwork_path or popup_placeholder()
  local play_symbol = current_play_icon == "󰏤" and "pause.fill" or "play.fill"
  return {
    trigger = "hover",
    placement = "below",
    style = {
      background = "#1e1e2e",
      padding = 12,
      corner_radius = 10,
      border = { color = "#89b4fa", width = 1 },
    },
    content = {
      type = "row",
      id = "popup_root",
      gap = 12,
      align = "center",
      children = {
        {
          type = "image",
          id = "art",
          source = artwork_source,
          width = size,
          height = size,
          fit = "cover",
          style = { corner_radius = 8 },
        },
        {
          type = "column",
          id = "meta",
          gap = 4,
          children = {
            {
              type = "text",
              id = "title",
              text = current_title or "",
              style = {
                foreground = "#ffffff",
                font = { name = "JetBrainsMonoNF-Bold", size = tonumber(settings.font_size) or 13 },
              },
            },
            {
              type = "text",
              id = "artist",
              text = current_artist or "",
              style = {
                foreground = "#a6adc8",
                font = { name = "JetBrainsMonoNF-Bold", size = math.max(10, (tonumber(settings.font_size) or 13) - 1) },
              },
            },
            {
              type = "row",
              id = "controls",
              gap = 6,
              align = "center",
              children = {
                popup_button("prev", "previous", "backward.fill"),
                popup_button("play", "play_pause", play_symbol),
                popup_button("next", "next", "forward.fill"),
              },
            },
          },
        },
      },
    },
  }
end

local function popup_signature()
  return table.concat({
    current_title or "",
    current_artist or "",
    current_artwork_path or "",
    current_play_icon or "",
    tostring(artwork_size()),
    popup_placeholder(),
  }, "\0")
end

local function sync_popup(updates)
  local signature = popup_signature()
  if signature == popup_key then return end
  popup_key = signature
  local popup = build_popup()
  label.popup = popup
  for _, update in ipairs(updates) do
    if update.id == label.id then
      update.popup = popup
      return
    end
  end
  updates[#updates + 1] = { id = label.id, popup = popup }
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

  local state, text, title, artist, artwork_url = spotify_state()
  local visible = state ~= nil
  local label_text = text or current_text
  local label_visible = visible and label_text ~= nil and label_text ~= ""
  if not visible then
    current_text = nil
    current_play_icon = nil
    current_title = nil
    current_artist = nil
    current_artwork_url = nil
    current_artwork_path = nil
    artwork_failed_url = nil
    popup_key = nil
  elseif state ~= "unknown" then
    current_title = title or ""
    current_artist = artist or ""
    update_artwork(artwork_url)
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
  if visible then sync_popup(updates) end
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
  local updates = update and { update } or {}
  if optimistic_play then sync_popup(updates) end
  return updates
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
local function popup_action(event)
  if event.button ~= nil and event.button ~= 1 then return {} end
  local target = event.target or ""
  local action = event.action or ""
  if target == "prev" or action == "previous" then
    return spotify_action("previous track", "prev", false)
  elseif target == "play" or action == "play_pause" then
    return spotify_action("playpause", "play", true)
  elseif target == "next" or action == "next" then
    return spotify_action("next track", "next", false)
  end
  return {}
end
handlers.label = { click = function(event)
  if event.button ~= 1 then return {} end
  return popup_action(event)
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
    current_title = nil
    current_artist = nil
    current_artwork_url = nil
    current_artwork_path = nil
    artwork_failed_url = nil
    popup_key = nil
    label.popup = build_popup()
    popup_key = popup_signature()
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
