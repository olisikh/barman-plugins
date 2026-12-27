-- Run by `rex do`, not by Barman's Lua runtime.
---@diagnostic disable-next-line: undefined-global
local call = rex.call
local terminal = "com.superlogical.terminal"

local function hex(value)
  return (value:gsub(".", function(byte) return string.format("%02x", byte:byte()) end))
end

local function collect()
  local lines = { "rex-attention-v1" }
  local seen = {}
  -- A Barman LaunchAgent has no focused Rex pane to attach the CLI to.
  local snapshot = assert(call("session.attach_all", { event_scope = "session" }))
  for _, session in ipairs(snapshot.sessions or {}) do
    local session_id = session.session_id
    local blocks = assert(call("session.list_blocks", { session_id = session_id })).blocks
    for _, block in ipairs(blocks or {}) do
      local id = block.block_id
      if block.placement == "placed" and block.creator_name == terminal and not seen[id] then
        seen[id] = true
        local status = assert(call(terminal .. ".program_status", { session_id = session_id, block_id = id, args = {} }))
        for _, record in ipairs(status.records) do
          local state = record.state
          if state == "blocked" or state == "error" or state == "done" then
            local key = hex(id) .. ":" .. (record.id and hex(record.id) or "-")
            lines[#lines + 1] = state .. " " .. key .. " " .. hex(record.updated_at)
          end
        end
      end
    end
  end
  return table.concat(lines, "\n")
end

-- A pane may disappear mid-scan. Never publish a partial snapshot.
print(collect())
