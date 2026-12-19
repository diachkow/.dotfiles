-- Defaults (4 spaces, expandtab, textwidth=100) come from the runtime ftplugin (g:rust_recommended_style),
-- matching rustfmt's defaults. A project's rustfmt.toml overrides them, the same way rustfmt picks it up.
local width, hard_tabs, tab_spaces = 100, nil, nil

local config = vim.fs.find({ "rustfmt.toml", ".rustfmt.toml" }, {
  upward = true,
  path = vim.fs.dirname(vim.api.nvim_buf_get_name(0)),
})[1]
if config then
  -- shortcut: line-matches top-level keys instead of parsing TOML; fine for rustfmt's flat config
  for _, line in ipairs(vim.fn.readfile(config)) do
    width = tonumber(line:match("^%s*max_width%s*=%s*(%d+)")) or width
    tab_spaces = tonumber(line:match("^%s*tab_spaces%s*=%s*(%d+)")) or tab_spaces
    hard_tabs = line:match("^%s*hard_tabs%s*=%s*(%a+)") or hard_tabs
  end
end

if tab_spaces then
  vim.opt_local.shiftwidth = tab_spaces
  vim.opt_local.softtabstop = tab_spaces
  vim.opt_local.tabstop = tab_spaces
end
if hard_tabs then
  vim.opt_local.expandtab = hard_tabs ~= "true"
end

vim.opt_local.textwidth = width
vim.opt_local.colorcolumn = tostring(width)
