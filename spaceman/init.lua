local settings = {
  refresh_interval = 2,
  hide_empty = true,
  max_icons = 4,
  active_color = "#f38ba8",
  active_label_color = "#cdd6f4",
  inactive_color = "#585b70",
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
local last_displays = nil
local next_refresh = 0
local refresh
local context = nil
local action_seq = 0
local pending_action = nil
local error_sid = nil
local error_item_id = nil
local error_until = 0
local last_per_display = nil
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
  if not ok or not output or output == "" then return nil, ok end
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

local function supports_display_ids()
  return context and (tonumber(context.display_scope_version) or 0) >= 2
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

local function row_content(icon, text)
  return {
    type = "row",
    gap = 2,
    align = "center",
    children = {
      {
        type = "icon",
        id = "workspace-number",
        icon = icon,
        style = { icon = { font = { name = "JetBrainsMonoNF-Bold", size = 13 } } },
      },
      {
        type = "text",
        id = "workspace-apps",
        text = text,
        style = { font = { name = "sketchybar-app-font", size = 13 } },
      },
    },
  }
end

local function make_item(sid, id, visible)
  return {
    id = id or ("space-" .. sid),
    position = "left",
    content = row_content(tostring(sid), ""),
    visible = visible ~= false,
    state = "inactive",
    style = {
      foreground = "#ffffff",
      padding = { left = 0, right = 0, top = 2, bottom = 2 },
      font = { name = "sketchybar-app-font", size = 13 },
      icon = { color = "#585b70", font = { name = "JetBrainsMonoNF-Bold", size = 13 } },
    },
    states = {
      inactive = {
        foreground = settings.inactive_color,
        font = { name = "sketchybar-app-font", size = 13 },
        icon = { color = settings.inactive_color, font = { name = "JetBrainsMonoNF-Bold", size = 13 } },
      },
      active = {
        foreground = settings.active_label_color,
        font = { name = "sketchybar-app-font", size = 13 },
        icon = { color = settings.active_color, font = { name = "JetBrainsMonoNF-Bold", size = 13 } },
      },
      error = {
        foreground = settings.error_color or "#f7768e",
        font = { name = "sketchybar-app-font", size = 13 },
        icon = { color = settings.error_color or "#f7768e", font = { name = "JetBrainsMonoNF-Bold", size = 13 } },
      },
    },
  }
end

local function configure()
  for key in pairs(items) do items[key] = nil end
  for key in pairs(handlers) do handlers[key] = nil end
  local function add_workspace(sid, id, is_secondary)
    local item = make_item(sid, id, not is_secondary)
    items[#items + 1] = item
    handlers[id] = {
      click = function(event)
        if event.button ~= 1 then return {} end
        local now = os.time()
        if pending_action then
          check_pending(now)
          if pending_action then return {} end
        end
        if not context or not context.cache_dir then return {} end
        local wid = window_ids[id]
        local command
        if wid then
          command = "spaceman ctl switch-target " .. sid .. " --window " .. wid
        else
          command = "spaceman ctl switch " .. sid
        end
        local item_index = is_secondary and 10 + sid or sid
        local previous_state = items[item_index] and items[item_index].state or "inactive"
        error_sid = nil
        error_until = 0
        action_seq = action_seq + 1
        local status_file = context.cache_dir .. "/switch_" .. action_seq .. ".status"
        os.remove(status_file)
        local body = PATH_PREFIX .. command .. " >/dev/null 2>&1; rc=$?; printf '%s\\n' \"$rc\" > " .. shell_quote(status_file)
        context.run("nohup /bin/sh -c " .. shell_quote(body) .. " >/dev/null 2>&1 < /dev/null &")
        pending_action = {
          sid = sid,
          item_id = id,
          previous_state = previous_state,
          status_file = status_file,
          deadline = now + 5,
        }
        -- Return the whole optimistic workspace state immediately; waiting for
        -- the next refresh would leave the previous workspace highlighted too.
        local updates = {}
        for _, item in ipairs(items) do
          local is_workspace = item.position == "left" and item.id ~= "separator"
          local same_scope = is_workspace and (item.id == id
            or (items[item_index].display and item.display == items[item_index].display)
            or (not items[item_index].display and not is_secondary and item.id:match("^space%-%d+$")))
          if same_scope then
            local target_state = item.id == id and "active" or "inactive"
            local target_visible = item.visible or item.id == id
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
  for sid = 1, 10 do add_workspace(sid, "space-" .. sid, false) end
  for sid = 1, 10 do add_workspace(sid, "secondary-space-" .. sid, true) end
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
  local displays, names = {}, {}
  local main, secondary
  local ok = false
  for line in displays_output:gmatch("[^\n]+") do
    if line == "__OK__" then
      ok = true
    else
      local id, name, is_main = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)$")
      if id and id ~= "" then
        local display = { id = id, name = name }
        displays[id:lower()] = display
        if name ~= "" then
          if names[name] == nil then names[name] = display else names[name] = false end
        end
        if is_main == "true" and not main then main = display end
        if is_main == "false" and not secondary then secondary = display end
      end
    end
  end
  if not ok then return nil end
  local by_workspace = {}
  ok = false
  for line in workspaces_output:gmatch("[^\n]+") do
    if line == "__OK__" then
      ok = true
    else
      local workspace, monitor = line:match("^(%d+)\t(.*)$")
      if workspace then
        local token = trim(monitor)
        if token ~= "" then
          local display = token == "main" and main or token == "secondary" and secondary
          if token ~= "main" and token ~= "secondary" then
            display = displays[token:lower()] or names[token]
          end
          local scope
          if display and supports_display_ids() then
            scope = "id:" .. display.id
          elseif display and display.name ~= "" and names[display.name] == display then
            scope = display.name
          else
            -- Never let an unresolved or ambiguous assignment appear on another bar.
            scope = "spaceman-unavailable:" .. token
          end
          by_workspace[tonumber(workspace)] = scope
        end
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

local function parse_workspace_windows(output)
  if not output then return nil end
  local by_workspace, ok = {}, false
  for line in output:gmatch("[^\n]+") do
    line = trim(line)
    if line == "__OK__" then ok = true elseif line ~= "" then
      local workspace, pid, window = line:match("^(%d+)\t(%-?%d*)\t(%-?%d*)$")
      workspace = tonumber(workspace)
      if workspace then
        local info = by_workspace[workspace] or { pids = {}, window_ids = {} }
        by_workspace[workspace] = info
        pid, window = tonumber(pid or ""), tonumber(window or "")
        if pid then info.pids[#info.pids + 1] = pid end
        if window then info.window_ids[#info.window_ids + 1] = window end
      end
    end
  end
  if not ok then return nil end
  return by_workspace
end

local function runtime_displays()
  local active_output = run([[spaceman ctl debug 2>/dev/null | jq -er 'if (.displays | type) == "array" then (.displays[] | [.id, (.workspace | tostring)] | @tsv), "__OK__" else error("invalid") end' 2>/dev/null]])
  local display_output = run([[spaceman displays 2>/dev/null | jq -er 'if type == "array" then (.[] | [.id, .name, (if .is_main then "true" else "false" end)] | @tsv), "__OK__" else error("invalid") end' 2>/dev/null]])
  if not active_output or not display_output then return nil end
  local physical, runtime, seen = {}, {}, {}
  local ok = false
  for line in display_output:gmatch("[^\n]+") do
    if trim(line) == "__OK__" then ok = true else
      local id, name, main = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)$")
      if not id or id == "" or physical[id] then return nil end
      physical[id] = { id=id, name=name, main=main == "true" }
    end
  end
  if not ok then return nil end
  ok = false
  for line in active_output:gmatch("[^\n]+") do
    if trim(line) == "__OK__" then ok = true else
      local id, workspace = line:match("^([^\t]*)\t(%d+)$")
      if not id or not physical[id] or seen[id] then return nil end
      seen[id] = true
      local d = physical[id]
      runtime[#runtime+1] = {id=id,name=d.name,main=d.main,workspace=tonumber(workspace)}
    end
  end
  if not ok or #runtime < 1 or #runtime > 2 then return nil end
  local main_count, secondary_count = 0, 0
  for _, d in ipairs(runtime) do if d.main then main_count=main_count+1 else secondary_count=secondary_count+1 end end
  if main_count ~= 1 or secondary_count > 1 then return nil end
  if not supports_display_ids() then
    local names = {}
    for _, d in pairs(physical) do if d.name ~= "" then names[d.name]=(names[d.name] or 0)+1 end end
    for _, d in ipairs(runtime) do if d.name == "" or names[d.name] ~= 1 then return nil end end
  end
  return runtime
end

local function per_display_windows(display)
  local pool_expression
  if display.main then
    pool_expression = "."
  else
    local id = '"' .. display.id:gsub('"', '\\"') .. '"'
    pool_expression = ". as $root | ($root.fronts // [] | map(select(.[0] == " .. id .. ") | .[1]) | if length > 1 then error(\"ambiguous front\") elif length == 1 then .[0] else null end) as $front | ($root.display_pools // [] | map(select((.selector == \"Secondary\") or (((.selector | type) == \"object\") and .selector.Preferred == " .. id .. ") or (.selector == $front))) | if length == 1 then .[0] elif length == 0 and (($root.display_pools // []) | length) == 0 then {slots:[],floating:[]} else error(\"missing or ambiguous pool\") end)"
  end
  local expression = "(" .. pool_expression .. " | ([((.slots // []) | to_entries[] | .key as $i | .value[]? | select(.binding.state == \"bound\") | [($i + 1),.binding.app.pid,.binding.window_id]), ((.floating // [])[]? | [.[1],.[0].app.pid,.[0].window_id])] | .[] | @tsv)), \"__OK__\""
  local output = run("jq -er '" .. expression .. "' " .. shell_quote(state_file()) .. " 2>/dev/null")
  return parse_workspace_windows(output)
end

local function per_display_mode()
  local output = run("spaceman config get per_display_workspaces 2>/dev/null")
  if output then
    local value = trim(output)
    if value == "true" then last_per_display = true; return true end
    if value == "false" then last_per_display = false; return false end
  end
  return last_per_display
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
  error_item_id = action.item_id or ("space-" .. action.sid)
  error_until = now + 3
  local item
  for _, candidate in ipairs(items) do if candidate.id == error_item_id then item = candidate; break end end
  if item then
    item.state = "error"
    return { { id = item.id, state = "error" } }
  end
  return nil
end

local function refresh_per_display(now, updates)
  local displays = runtime_displays()
  if not displays then return #updates > 0 and updates or nil end
  local all_windows = {}
  for _, display in ipairs(displays) do
    local windows = per_display_windows(display)
    if not windows then return #updates > 0 and updates or nil end
    all_windows[display.id] = windows
  end
  local connected_secondary = false
  for _, display in ipairs(displays) do
    if not display.main then connected_secondary = true end
    local windows = all_windows[display.id]
    local scope = supports_display_ids() and "id:" .. display.id or display.name
    for sid = 1, 10 do
      local index = (display.main and 0 or 10) + sid
      local item = items[index]
      local info = windows[sid] or {pids={},window_ids={}}
      local icons, count = "", 0
      for _, pid in ipairs(info.pids) do
        if count >= max_icons() then break end
        local icon = app_icon(pid)
        if icon then icons=icons..icon; count=count+1 end
      end
      local occupied = #info.pids > 0 or #info.window_ids > 0
      local active = display.workspace == sid
      local state = active and "active" or "inactive"
      if pending_action and pending_action.item_id == item.id then state="active" end
      if error_item_id == item.id and now < error_until then state="error" end
      local visible = active or occupied or not settings.hide_empty
      local update = {id=item.id}
      local changed = false
      if item.display ~= scope then item.display=scope; update.display=scope; changed=true end
      if item.content.children[2].text ~= icons then
        local next_content=row_content(tostring(sid),icons)
        item.content=next_content; update.content=next_content; changed=true
      end
      if item.state ~= state then item.state=state; update.state=state; changed=true end
      if item.visible ~= visible then item.visible=visible; update.visible=visible; changed=true end
      window_ids[item.id]=info.window_ids[1]
      if changed then updates[#updates+1]=update end
    end
  end
  if not connected_secondary then
    for sid=1,10 do
      local item=items[10+sid]
      if item.visible then item.visible=false; updates[#updates+1]={id=item.id,visible=false} end
    end
  end
  return #updates > 0 and updates or nil
end

refresh = function(force)
  local now = os.time()
  local updates = check_pending(now) or {}
  if pending_action then return #updates > 0 and updates or nil end
  if error_sid and now >= error_until then
    error_sid = nil
    error_item_id = nil
    error_until = 0
    next_refresh = 0
  end
  if not force and now < next_refresh then return #updates > 0 and updates or nil end
  next_refresh = now + interval()

  local per_display = per_display_mode()
  if per_display == true then return refresh_per_display(now, updates) end
  if per_display == nil then return #updates > 0 and updates or nil end

  for sid = 1, 10 do
    local item = items[10 + sid]
    window_ids[item.id] = nil
    if item.visible then
      item.visible = false
      updates[#updates + 1] = { id = item.id, visible = false }
    end
  end

  local active = active_workspaces()
  if not active then return #updates > 0 and updates or nil end
  local displays = workspace_displays()
  if displays then last_displays = displays end
  local function update_display(item, sid, update)
    if not displays then return false end
    local display = displays[sid]
    if item.display == display then return false end
    if display then
      item.display = display
      update.display = display
      return true
    elseif supports_display_ids() then
      item.display = nil
      update.display = false
      return true
    end
    return false
  end
  local windows = windows_by_workspace()
  if not windows then
    for sid = 1, 10 do
      local item = items[sid]
      if item then
        local update = { id = item.id }
        local changed = update_display(item, sid, update)
        if not item.visible then
          item.visible = true
          update.visible = true
          changed = true
        end
        if changed then updates[#updates + 1] = update end
      end
    end
    return #updates > 0 and updates or nil
  end

  -- Keep one assigned workspace visible per connected display if Spaceman
  -- reports neither an active workspace nor any windows on that display.
  local first, has_visible = {}, {}
  local effective_displays = displays or last_displays
  if effective_displays then
    for sid = 1, 10 do
      local display = effective_displays[sid]
      if display and not display:find("^spaceman%-unavailable:") then
        first[display] = first[display] or sid
        local info = windows[sid]
        if active[sid] or (info and (#info.pids > 0 or #info.window_ids > 0)) then
          has_visible[display] = true
        end
      end
    end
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
    local scope = effective_displays and effective_displays[sid]
    local visible = is_active or occupied or not settings.hide_empty
      or (scope and first[scope] == sid and not has_visible[scope]) or false
    local state = is_active and "active" or "inactive"
    local item = items[sid]
    local item_id = "space-" .. sid
    if pending_action and pending_action.item_id == item_id then state = "active" end
    if error_item_id == item_id and now < error_until then state = "error" end
    if item then
      local update = { id = item.id }
      local changed = update_display(item, sid, update)
      if item.content.children[2].text ~= icons then
        item.content = row_content(tostring(sid), icons)
        update.content = item.content
        changed = true
      end
      if item.state ~= state then item.state = state; update.state = state; changed = true end
      if item.visible ~= visible then item.visible = visible; update.visible = visible; changed = true end
      window_ids[item_id] = info.window_ids[1]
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
    last_per_display = nil
    configure()
    window_ids = {}
    last_displays = nil
    pending_action = nil
    error_sid = nil
    error_item_id = nil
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
