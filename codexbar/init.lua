local settings = {}
local context = {}
local selection_file
local snapshot_file
local selection
local last_refresh = 0
local last_render_minute = -1
local selected = ""

local PROVIDER_ICONS = {
  abacusai = 0xE000, ["alibaba-coding-plan"] = 0xE005, amp = 0xE006,
  antigravity = 0xE007, augment = 0xE009, claude = 0xE00E,
  codebuff = 0xE012, codex = 0xE014, copilot = 0xE016,
  cursor = 0xE018, deepseek = 0xE01B, factory = 0xE021,
  gemini = 0xE026, jetbrains = 0xE031, kilo = 0xE032,
  kimi = 0xE033, kimik2 = 0xE033, kiro = 0xE034,
  minimax = 0xE03F, mistral = 0xE040, ollama = 0xE048,
  opencode = 0xE049, opencodego = 0xE04A, openrouter = 0xE04C,
  perplexity = 0xE04E, synthetic = 0xE05C, vertexai = 0xE067,
  warp = 0xE068, windsurf = 0xE06A, zai = 0xE06F,
}

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function read_file(path)
  local file = io.open(path, "r")
  if not file then return nil end
  local value = file:read("*a")
  file:close()
  return value
end

local function write_file(path, value)
  local file = io.open(path, "w")
  if not file then return false end
  file:write(value)
  file:close()
  return true
end

local function capture(command)
  if not context.run then return nil end
  local output = context.run(command)
  if not output or output == "" then return nil end
  return output
end

local function find_program(configured, names, fallbacks)
  if configured and configured ~= "" then return configured end
  for _, name in ipairs(names) do
    local path = capture("command -v " .. shell_quote(name))
    if path and path:match("%S") then return path:match("^%s*(.-)%s*$") end
  end
  for _, path in ipairs(fallbacks) do
    local file = io.open(path, "r")
    if file then file:close(); return path end
  end
  return nil
end

local function icon_for(provider)
  local codepoint = PROVIDER_ICONS[provider]
  if not codepoint then return provider end
  return utf8.char(codepoint)
end

local function split_tsv(line)
  local values = {}
  for value in (line .. "\t"):gmatch("(.-)\t") do values[#values + 1] = value end
  return values
end

local function local_utc_offset(now)
  local zone = os.date("%z", now)
  if type(zone) ~= "string" then return 0 end
  local sign = zone:sub(1, 1) == "-" and -1 or 1
  local hours = tonumber(zone:sub(2, 3)) or 0
  local minutes = tonumber(zone:sub(4, 5)) or 0
  return sign * (hours * 3600 + minutes * 60)
end

local function normalized_rows(json, now)
  local jq = settings.jq_path
  if not jq then return nil end
  now = now or os.time()
  local input_file = context.cache_dir .. "/normalize.json"
  if not write_file(input_file, json) then return nil end
  local command = shell_quote(jq) .. " -r -f " .. shell_quote(context.package_dir .. "/usage.jq")
    .. " --argjson now " .. tostring(now)
    .. " --argjson offset " .. tostring(local_utc_offset(now))
    .. " " .. shell_quote(input_file)
  local result = capture(command)
  os.remove(input_file)
  if not result or result == "" then return nil end
  local rows = {}
  for line in result:gmatch("[^\r\n]+") do
    local fields = split_tsv(line)
    if #fields == 4 and fields[1] ~= "" then rows[#rows + 1] = fields end
  end
  if #rows == 0 then return nil end
  return rows
end

local item = {
  id = "status",
  position = "right",
  visible = true,
  state = "normal",
  style = { foreground = "#9ece6a" },
  states = {
    warning = { foreground = "#e0af68" },
    critical = { foreground = "#f7768e" },
    error = { foreground = "#f7768e" },
  },
  content = { type = "text", text = "CodexBar: --" },
}

local function content_for(provider, line1, line2)
  local icon = {
    kind = "glyph",
    value = icon_for(provider),
  }
  local single_line = not line2 or line2 == ""
  local text_size = single_line and settings.font_size or settings.two_line_font_size
  local text_style = { font = { name = settings.font_name, size = tonumber(text_size) or (single_line and 13 or 10) } }
  local text = { type = "text", text = line1, style = text_style }
  local lines = { text }
  if line2 and line2 ~= "" then lines[#lines + 1] = { type = "text", text = line2, style = text_style } end
  return {
    type = "row",
    gap = 5,
    align = "center",
    children = {
      { type = "icon", icon = icon, style = { icon = { font = { name = settings.icon_font }, size = settings.icon_size } } },
      { type = "column", gap = tonumber(settings.row_gap) or 0, align = "start", children = lines },
    },
  }
end

local function render(rows, advance)
  local row = selection.choose(rows, selected, advance)
  if not row then return {} end
  selected = row[1]
  write_file(selection_file, selected .. "\n")
  item.state = row[4]
  item.content = content_for(row[1], row[2], row[3])
  last_render_minute = math.floor(os.time() / 60)
  return { { id = item.id, state = item.state, content = item.content, visible = true } }
end

local function fetch_snapshot()
  if not settings.codexbar_path or settings.codexbar_path == "" then return nil end
  local command = shell_quote(settings.codexbar_path) .. " usage --json-only"
  local raw = capture(command)
  if not raw or raw == "" then return nil end
  local array_start = raw:find("%[")
  if array_start then raw = raw:sub(array_start) end
  return raw
end

local function refresh(force)
  local now = os.time()
  local interval = math.max(1, tonumber(settings.refresh_interval) or 60)
  if now < last_refresh then last_refresh = 0 end
  if not force and now - last_refresh < interval then
    local minute = math.floor(now / 60)
    if minute ~= last_render_minute then
      last_render_minute = minute
      local cached_json = read_file(snapshot_file)
      local cached_rows = cached_json and normalized_rows(cached_json, now) or nil
      if cached_rows then return render(cached_rows, false) end
    end
    return nil
  end
  last_refresh = now

  local json = fetch_snapshot()
  local rows = json and normalized_rows(json, now) or nil
  if rows then
    write_file(snapshot_file, json)
  else
    json = read_file(snapshot_file)
    rows = json and normalized_rows(json, now) or nil
  end
  if not json then
    item.state = "error"
    item.content = content_for("codex", "CodexBar: missing", "")
    return { { id = item.id, state = item.state, content = item.content, visible = true } }
  end

  if not rows then
    item.state = "error"
    item.content = content_for("codex", "CodexBar: error", "")
    return { { id = item.id, state = item.state, content = item.content, visible = true } }
  end
  return render(rows, false)
end

return {
  init = function(config, plugin_context)
    settings = config
    context = plugin_context
    selection_file = context.cache_dir .. "/provider"
    snapshot_file = context.cache_dir .. "/snapshot.json"
    selection = dofile(context.package_dir .. "/selection.lua")
    selected = (read_file(selection_file) or ""):gsub("%s+$", "")
    settings.codexbar_path = find_program(settings.codexbar_path, { "codexbar" }, { "/opt/homebrew/bin/codexbar", "/usr/local/bin/codexbar" })
    settings.jq_path = find_program(settings.jq_path, { "jq" }, { "/opt/homebrew/bin/jq", "/run/current-system/sw/bin/jq" })
    settings.icon_font = settings.icon_font or "CodexBar Provider Icons"
    settings.icon_size = tonumber(settings.icon_size) or 15
    settings.font_name = settings.font_name or "JetBrainsMonoNF-Bold"
    settings.font_size = tonumber(settings.font_size) or 13
    settings.two_line_font_size = tonumber(settings.two_line_font_size) or 10
    item.style.foreground = settings.foreground or "#a9b1d6"
    item.states.warning.foreground = settings.warning or "#e0af68"
    item.states.critical.foreground = settings.critical or "#f7768e"
    item.states.error.foreground = settings.critical or "#f7768e"
    last_refresh = 0
    last_render_minute = -1
  end,
  items = { item },
  handlers = {
    status = {
      click = function()
        local json = read_file(snapshot_file)
        local rows = json and normalized_rows(json) or nil
        if not rows then return refresh(true) or {} end
        return render(rows, true)
      end,
    },
  },
  on_event = function(event)
    if event.type ~= "tick" then return {} end
    return refresh(false) or {}
  end,
}
