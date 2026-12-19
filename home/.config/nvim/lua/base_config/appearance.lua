-- EXPERIMENTAL (0.12+): redesigned message/cmdline UI, no "Press ENTER" prompts, highlighted cmdline,
-- messages pager in a real buffer. Remove this line to go back to the legacy message grid.
require("vim._core.ui2").enable()

-- Default border for floating windows (LSP hover, diagnostics, blink, gitsigns, ...) and the popup menu
vim.o.winborder = "rounded"
vim.o.pumborder = "rounded"

-- Show line numbers
vim.opt.number = true

-- Draw whitespace characters as special symbols
vim.opt.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

-- Disable showing current mode (normal/insert/visual) since it is already covered by statusline
vim.opt.showmode = false

-- Do not wrap lines
vim.opt.wrap = false
