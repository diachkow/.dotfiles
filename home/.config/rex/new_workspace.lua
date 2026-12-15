-- Open a new Rex session with three plain shell tabs in a directory.
-- Usage: rex do ~/.config/rex/new_workspace.lua dir=/path [name=label]
-- Runs the `workspace` action from init.lua.
local dir = rex.args.dir
if dir == nil or dir == "" then
  error("usage: rex do ~/.config/rex/new_workspace.lua dir=/path [name=label]", 0)
end
local r, err = rex.invoke("workspace", { dir = dir, name = rex.args.name })
if r == nil then error(err, 0) end
return r
