local terminal = "com.superlogical.terminal"
local initial_print = print
local output
local fail_pane = false
local root = { block_id = "A", creator_name = terminal, placement = "placed" }

_G.print = function(value) output = value end
_G.rex = {
  call = function(method, args)
    if method == "session.attach_all" then
      assert(args.event_scope == "session")
      return { sessions = { { session_id = "first" }, { session_id = "second" } } }
    elseif method == "session.list_blocks" then
      if args.session_id == "first" then
        return { blocks = {
          root,
          { block_id = "B", creator_name = terminal, placement = "detached" },
          { block_id = "C", creator_name = "other", placement = "placed" },
        } }
      end
      return { blocks = { root, { block_id = "D", creator_name = terminal, placement = "placed" } } }
    end
    assert(method == terminal .. ".program_status")
    if args.block_id == "A" then
      assert(args.session_id == "first") -- duplicate pane ID is queried only once
      return { records = {
        { state = "blocked", updated_at = "0", title = "private question" },
        { id = "a\nb", state = "done", updated_at = "1", msg = "private answer" },
        { state = "working", updated_at = "2" },
      } }
    end
    assert(args.block_id == "D" and args.session_id == "second")
    if fail_pane then return nil, "pane closed" end
    return { records = {} }
  end,
}

dofile("rex/snapshot.lua")
assert(output == "rex-attention-v1\nblocked 41:- 30\ndone 41:610a62 31")
output, fail_pane = nil, true
assert(not pcall(dofile, "rex/snapshot.lua") and output == nil)
_G.rex = { call = function() return { sessions = {} } end }
dofile("rex/snapshot.lua")
assert(output == "rex-attention-v1")
_G.rex = nil
_G.print = initial_print
print("Rex CLI snapshot tests passed")
