local selection = dofile("selection.lua")
local rows = {
  { "claude", "88%/5h", "", "normal" },
  { "codex", "71%/5h", "", "normal" },
  { "cursor", "n/a", "", "normal" },
}

assert(selection.choose(rows, "", false)[1] == "codex", "initial selection prefers Codex")
assert(selection.choose(rows, "codex", false)[1] == "codex", "refresh keeps current provider")
assert(selection.choose(rows, "codex", true)[1] == "cursor", "click advances in snapshot order")
assert(selection.choose(rows, "cursor", true)[1] == "claude", "cycling wraps to first provider")
assert(selection.choose(rows, "removed-provider", false)[1] == "codex", "removed selection resets to Codex")
assert(selection.choose({}, "codex", true) == nil, "empty provider list has no selection")
print("selection tests passed")
