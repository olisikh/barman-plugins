local settings = {
  refresh_interval = 2,
  hide_empty = true,
  max_icons = 4,
  active_color = "#f38ba8",
  active_label_color = "#cdd6f4",
  inactive_color = "#585b70",
  workspace_font = "JetBrainsMonoNF-Bold",
  font_size = 13,
  app_icon_font = "sketchybar-app-font",
  app_icon_size = 13,
  error_color = "#f7768e",
}

local APP_ICONS = {
  ["Activity Monitor"] = ":activity_monitor:",
  ["Brave Browser"] = ":brave_browser:",
  ["Calendar"] = ":calendar:",
  ["Codex"] = ":codex:",
  ["Discord"] = ":discord:",
  ["Finder"] = ":finder:",
  ["Firefox"] = ":firefox:",
  ["Google Chrome"] = ":google_chrome:",
  ["Mail"] = ":mail:",
  ["Messages"] = ":messages:",
  ["Music"] = ":music:",
  ["Notes"] = ":notes:",
  ["Rex"] = ":rex:",
  ["Safari"] = ":safari:",
  ["Slack"] = ":slack:",
  ["Spotify"] = ":spotify:",
  ["System Settings"] = ":gear:",
  ["Telegram"] = ":telegram:",
  ["Terminal"] = ":terminal:",
  ["TextEdit"] = ":textedit:",
  ["Code"] = ":code:",
  ["Visual Studio Code"] = ":code:",
  ["zoom.us"] = ":zoom:",
  ["Zoom"] = ":zoom:",
}

local items = {}
local handlers = {}
local window_ids = {}
local next_refresh = 0
local refresh
local context = nil
local action_seq = 0
local pending_action = nil
local error_sid = nil
local error_until = 0
local check_pending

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

local function interval()
  local value = tonumber(settings.refresh_interval) or 2
  if value < 1 then return 1 end
  return value
end

local function max_icons()
  local value = tonumber(settings.max_icons) or 4
  if value < 0 then return 0 end
  return value
end

local function state_file()
  local base = os.getenv("SPACEMAN_APPLICATION_SUPPORT")
  if not base or base == "" then
    local home = os.getenv("HOME") or ""
    base = home .. "/Library/Application Support/Spaceman"
  end
  return base .. "/workspace-state.json"
end

local function font(name, size)
  return { name = name, size = size }
end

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

local function make_item(sid)
  local icon_font = font(settings.workspace_font, tonumber(settings.font_size) or 13)
  local label_font = font(settings.app_icon_font, tonumber(settings.app_icon_size) or 11)
  return {
    id = "space-" .. sid,
    position = "left",
    content = row_content(tostring(sid), ""),
    visible = true,
    state = "inactive",
    style = {
      foreground = settings.inactive_color,
      font = label_font,
      padding = { left = 0, right = 0, top = 2, bottom = 2 },
      icon = { color = settings.inactive_color, font = icon_font },
    },
    states = {
      active = {
        foreground = settings.active_label_color,
        font = label_font,
        padding = { left = 0, right = 0, top = 2, bottom = 2 },
        icon = { color = settings.active_color, font = icon_font },
      },
      error = {
        foreground = settings.error_color or "#f7768e",
        font = label_font,
        padding = { left = 0, right = 0, top = 2, bottom = 2 },
        icon = { color = settings.error_color or "#f7768e", font = icon_font },
      },
    },
  }
end

local function configure()
  for key in pairs(items) do items[key] = nil end
  for key in pairs(handlers) do handlers[key] = nil end
  for sid = 1, 10 do
    local item = make_item(sid)
    items[#items + 1] = item
    handlers["space-" .. sid] = {
      click = function(event)
        if event.button ~= 1 then return {} end
        local now = os.time()
        if pending_action then
          check_pending(now)
          if pending_action then return {} end
        end
        if not context or not context.cache_dir then return {} end
        local wid = window_ids[sid]
        local command
        if wid then
          command = "spaceman ctl switch-target " .. sid .. " --window " .. wid
        else
          command = "spaceman ctl switch " .. sid
        end
        local previous_state = items[sid] and items[sid].state or "inactive"
        error_sid = nil
        error_until = 0
        action_seq = action_seq + 1
        local status_file = context.cache_dir .. "/switch_" .. action_seq .. ".status"
        os.remove(status_file)
        local body = PATH_PREFIX .. command .. " >/dev/null 2>&1; rc=$?; printf '%s\\n' \"$rc\" > " .. shell_quote(status_file)
        context.run("nohup /bin/sh -c " .. shell_quote(body) .. " >/dev/null 2>&1 < /dev/null &")
        pending_action = {
          sid = sid,
          previous_state = previous_state,
          status_file = status_file,
          deadline = now + 5,
        }
        -- Return the whole optimistic workspace state immediately; waiting for
        -- the next refresh would leave the previous workspace highlighted too.
        local updates = {}
        for other_sid = 1, 10 do
          local item = items[other_sid]
          if item then
            local target_state = other_sid == sid and "active" or "inactive"
            local target_visible = item.visible or other_sid == sid
            if item.state ~= target_state or item.visible ~= target_visible then
              item.state = target_state
              item.visible = target_visible
              updates[#updates + 1] = {
                id = item.id,
                state = target_state,
                visible = target_visible,
              }
            end
          end
        end
        return updates
      end,
    }
  end
  local separator = {
    id = "separator",
    position = "left",
    content = {
      type = "icon",
      icon = { kind = "glyph", value = "" },
      style = {
        foreground = "#e0af68",
        icon = {
          color = "#e0af68",
          font = { name = "JetBrainsMonoNF-Regular", size = 16 },
        },
      },
    },
    visible = true,
    style = { padding = { left = 8, right = 8, top = 0, bottom = 0 } },
  }
  items[#items + 1] = separator
end

local function active_workspaces()
  local output = run([[spaceman ctl status 2>/dev/null | jq -er 'if (.active_workspaces | type) == "array" then (.active_workspaces[] | tostring), "__OK__" else error("invalid") end' 2>/dev/null]])
  if not output then return nil end
  local active = {}
  local ok = false
  for line in output:gmatch("[^\n]+") do
    line = trim(line)
    if line == "__OK__" then
      ok = true
    elseif line ~= "" then
      local sid = tonumber(line)
      if sid then active[sid] = true end
    end
  end
  if not ok then return nil end
  return active
end

local function workspace_displays()
  local workspaces_output = run([[spaceman workspaces list --json 2>/dev/null | jq -er 'if (.workspaces | type) == "array" then (.workspaces[] | [.workspace, (.monitor // "")] | @tsv), "__OK__" else error("invalid") end' 2>/dev/null]])
  if not workspaces_output then return nil end
  local displays_output = run([[spaceman displays 2>/dev/null | jq -er 'if type == "array" then (.[] | [.id, .name, (if .is_main then "true" else "false" end)] | @tsv), "__OK__" else error("invalid") end' 2>/dev/null]])
  if not displays_output then return nil end
  local displays = {}
  local main_name
  local secondary_name
  local ok = false
  for line in displays_output:gmatch("[^\n]+") do
    line = trim(line)
    if line == "__OK__" then
      ok = true
    elseif line ~= "" then
      local id, name, is_main = line:match("^([^\t]*)\t([^\t]+)\t([^\t]+)$")
      if id and name then
        displays[id] = name
        displays[name] = name
        if is_main == "true" and not main_name then main_name = name end
        if is_main == "false" and not secondary_name then secondary_name = name end
      end
    end
  end
  if not ok then return nil end
  if main_name then displays["main"] = main_name end
  if secondary_name then displays["secondary"] = secondary_name end
  local by_workspace = {}
  ok = false
  for line in workspaces_output:gmatch("[^\n]+") do
    line = trim(line)
    if line == "__OK__" then
      ok = true
    elseif line ~= "" then
      local workspace, monitor = line:match("^(%d+)\t(.*)$")
      if workspace then
        local token = trim(monitor)
        local name = displays[token]
        if not name and token ~= "" then
          if token == "main" or token == "secondary" then
            name = "spaceman-unavailable:" .. token
          else
            name = token
          end
        end
        if name and name ~= "" then by_workspace[tonumber(workspace)] = name end
      end
    end
  end
  if not ok then return nil end
  return by_workspace
end

local function windows_by_workspace()
  local expression = [[([(.slots // [] | to_entries[] | .key as $index | .value[]? | select(.binding.state == "bound") | [($index + 1), .binding.app.pid, .binding.window_id]), (.floating // [] | .[]? | [.[1], .[0].app.pid, .[0].window_id])] | .[] | @tsv), "__OK__"]]
  local output = run("jq -er '" .. expression .. "' " .. shell_quote(state_file()) .. " 2>/dev/null")
  if not output then return nil end
  local by_workspace = {}
  local ok = false
  for line in output:gmatch("[^\n]+") do
    line = trim(line)
    if line == "__OK__" then
      ok = true
    elseif line ~= "" then
      local workspace, pid, window = line:match("^(%d+)\t(%-?%d*)\t(%-?%d*)$")
      workspace = tonumber(workspace)
      if workspace then
        local info = by_workspace[workspace] or { pids = {}, window_ids = {} }
        by_workspace[workspace] = info
        pid = tonumber(pid or "")
        window = tonumber(window or "")
        if pid then info.pids[#info.pids + 1] = pid end
        if window then info.window_ids[#info.window_ids + 1] = window end
      end
    end
  end
  if not ok then return nil end
  return by_workspace
end

local function app_icon(pid)
  local output = run("ps -p " .. tostring(pid) .. " -o comm= 2>/dev/null")
  if not output then return nil end
  local path = trim(output)
  if path == "" then return nil end
  local base = path:match("^(.-)%.app/") or path
  local name = base:match("([^/]+)$") or base
  return APP_ICONS[name] or ":default:"
end

check_pending = function(now)
  if not pending_action then return nil end
  local status = read_status(pending_action.status_file)
  if status == nil and now <= pending_action.deadline then return nil end
  local action = pending_action
  pending_action = nil
  if status == "0" then
    next_refresh = 0
    return nil
  end
  error_sid = action.sid
  error_until = now + 3
  local item = items[action.sid]
  if item then
    item.state = "error"
    return { { id = item.id, state = "error" } }
  end
  return nil
end

refresh = function(force)
  local now = os.time()
  local updates = check_pending(now) or {}
  if pending_action then return #updates > 0 and updates or nil end
  if error_sid and now >= error_until then
    error_sid = nil
    error_until = 0
    next_refresh = 0
  end
  if not force and now < next_refresh then return #updates > 0 and updates or nil end
  next_refresh = now + interval()

  local active = active_workspaces()
  if not active then return nil end
  local displays = workspace_displays()
  local windows = windows_by_workspace()
  if not windows then
    for sid = 1, 10 do
      local item = items[sid]
      if item and not item.visible then
        item.visible = true
        updates[#updates + 1] = { id = item.id, visible = true }
      end
    end
    return #updates > 0 and updates or nil
  end

  for sid = 1, 10 do
    local info = windows[sid] or { pids = {}, window_ids = {} }
    local occupied = #info.pids > 0 or #info.window_ids > 0
    local is_active = active[sid] == true
    local icons = ""
    local count = 0
    for _, pid in ipairs(info.pids) do
      if count >= max_icons() then break end
      local icon = app_icon(pid)
      if icon then
        icons = icons .. icon
        count = count + 1
      end
    end
    local visible = is_active or occupied or not settings.hide_empty
    local state = is_active and "active" or "inactive"
    if pending_action and pending_action.sid == sid then state = "active" end
    if error_sid == sid and now < error_until then state = "error" end
    local item = items[sid]
    if item then
      local changed = false
      local update = { id = item.id }
      local display = displays and displays[sid] or nil
      if display and item.display ~= display then
        item.display = display
        update.display = display
        changed = true
      end
      if item.content.children[2].text ~= icons then
        item.content = row_content(tostring(sid), icons)
        update.content = item.content
        changed = true
      end
      if item.state ~= state then item.state = state; update.state = state; changed = true end
      if item.visible ~= visible then item.visible = visible; update.visible = visible; changed = true end
      window_ids[sid] = info.window_ids[1]
      if changed then updates[#updates + 1] = update end
    end
  end
  return #updates > 0 and updates or nil
end

configure()

return {
  init = function(config, plugin_context)
    settings = config
    context = plugin_context
    configure()
    window_ids = {}
    pending_action = nil
    error_sid = nil
    error_until = 0
    next_refresh = 0
    refresh(true)
  end,
  items = items,
  handlers = handlers,
  on_event = function(event)
    if event.type ~= "tick" then return {} end
    return refresh(false) or {}
  end,
}
