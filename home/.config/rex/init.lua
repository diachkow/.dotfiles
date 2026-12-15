-- Migrated from ~/.config/ghostty/config
rex.bind("shift+cmd+r", "client.config.reload")

-- New session with three plain shell tabs. dir defaults to the focused pane's
-- directory; also run by new_workspace.lua (the `workspace` CLI) with dir/name.
rex.action{
  name  = "workspace",
  title = "New Workspace Here (3 shells)",
  description = "Creates a new session with three plain shell tabs in the working directory of the focused pane.",
  args  = { dir = "string?", name = "string?" },
  run   = function(ctx, args)
    local dir = args.dir
    if dir == nil then
      if ctx.block_id == nil then error("run this from a terminal pane", 0) end
      local p = rex.block():pwd{}
      dir = p and p.pwd and p.pwd:gsub("^file://", "")
    end
    if dir == nil or dir == "" then error("this pane has not reported a directory", 0) end
    local shells = {}
    for _, label in ipairs{ "nvim", "test", "vibe" } do
      shells[#shells + 1] = {
        window_label = label,
        layout = rex.layout.block{
          flavor  = "com.superlogical.terminal.shell",
          options = { cwd = dir },
        },
      }
    end
    local r, err = rex.call("session.create", {
      label           = args.name or dir:match("[^/]+$"),
      initial_windows = shells,
    })
    if r == nil then error(err, 0) end
    -- switch the app to the new session; harmless no-op if the client refuses
    pcall(rex.client.queue, "session.select", { session_id = r.session_id })
    return { session_id = r.session_id }
  end,
}

-- App settings Rex can't set from init.lua yet (rex.set only covers resume
-- rules); run "Apply My Settings" from the palette on a new machine.
rex.action{
  name  = "apply_settings",
  title = "Apply My Settings",
  category = "Settings",
  run   = function(ctx, args)
    local s = "client.setting."
    rex.client.queue(s .. "terminal.typography.font", { value = "Maple Mono" })
    rex.client.queue(s .. "terminal.typography.size", { value = 16 })
    rex.client.queue(s .. "terminal.cursor.style", { value = "block" })
    rex.client.queue(s .. "terminal.cursor.blink", { value = "off" })
    rex.client.queue(s .. "interface.panes.headers", { value = "hidden" })
  end,
}

-- tmux-style prefix as native key sequences (Rex shows next-key hints)
rex.bind("ctrl+b>c", "client.tab.new")
rex.bind("ctrl+b>n", "client.tab.next")
rex.bind("ctrl+b>p", "client.tab.previous")
for i = 1, 9 do
  rex.bind("ctrl+b>" .. i, "client.tab.goto", { index = i })
end
rex.bind("ctrl+b>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+b>-", "pane.split", { direction = "down" })
rex.bind("ctrl+b>h", "pane.focus.left")
rex.bind("ctrl+b>j", "pane.focus.down")
rex.bind("ctrl+b>k", "pane.focus.up")
rex.bind("ctrl+b>l", "pane.focus.right")
rex.bind("ctrl+b>[", "pane.copy_mode.enter")
rex.bind("ctrl+b>]", "pane.paste")
rex.bind("ctrl+b>x", "pane.close")
rex.bind("ctrl+b>z", "pane.zoom")
rex.bind("ctrl+b>s", "session.switch")
-- double prefix sends ctrl+b to the running program (readline, less, ...)
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- switch to the Nth session in the sidebar order; missing index does nothing
rex.action{
  name  = "session_by_index",
  title = "Go to Session by Index",
  args  = { index = "integer" },
  run   = function(ctx, args)
    local l = rex.call("session.list")
    local s = l and l.sessions and l.sessions[args.index]
    if not s then return end
    rex.client.queue("session.select", { session_id = s.session_id })
  end,
}
for i = 1, 9 do
  rex.bind("ctrl+b>shift+" .. i, "session_by_index", { index = i })
end

-- sticky resize mode: arrows resize, shift+arrows bigger steps, = balances
rex.mode("resize", { exclusive = true })
rex.bind("ctrl+b>r", "client.mode.enter", { name = "resize" })
for _, d in ipairs{ "left", "right", "up", "down" } do
  rex.bind("resize/" .. d, "pane.resize", { direction = d })
  rex.bind("resize/shift+" .. d, "pane.resize", { direction = d, amount = 5 })
end
rex.bind("resize/=", "pane.balance")

-- keep agent-notify.lua running: start it once per machine; survives config reloads.
-- rex.on still doesn't work in init.lua, so it runs as a detached `rex do` script.
-- the sh -c wrapper redirects output (a detached child dies on EPIPE without it),
-- and uses the bundled CLI path because the server's PATH can't find `rex`
if not rex.exec{ "pgrep", "-f", "rex do .*agent-notify" }.ok then
  rex.exec.start({ "sh", "-c",
    'exec "$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex" do "$HOME/.config/rex/agent-notify.lua" --all > /tmp/rex-agent-notify.log 2>&1' },
    { detach = true })
end
