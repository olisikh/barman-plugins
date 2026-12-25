local M = {}

function M.choose(rows, current, advance)
  if #rows == 0 then return nil end
  local index
  for i, row in ipairs(rows) do
    if row[1] == current then index = i; break end
  end
  if not index then
    index = 1
    for i, row in ipairs(rows) do
      if row[1] == "codex" then index = i; break end
    end
  elseif advance then
    index = index % #rows + 1
  end
  return rows[index]
end

return M
