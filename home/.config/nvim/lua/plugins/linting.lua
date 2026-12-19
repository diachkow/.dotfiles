return {
  -- Linting & Static Type Checking
  {
    "mfussenegger/nvim-lint",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      local lint = require("lint")

      lint.linters_by_ft = {}
      if vim.fn.executable("golangci-lint") == 1 then
        lint.linters_by_ft.go = { "golangcilint" }
      end

      -- golangci-lint reads the file from disk, so lint only when the file is read or written
      vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
        group = vim.api.nvim_create_augroup("lint", { clear = true }),
        callback = function()
          if vim.bo.modifiable then
            lint.try_lint()
          end
        end,
      })

      -- Custom command to check which linters are configured for current buffer
      vim.api.nvim_create_user_command("LintInfo", function()
        local ft = vim.bo.filetype
        local linters = lint.linters_by_ft[ft] or {}

        if #linters == 0 then
          print("No linters configured for filetype: " .. ft)
        else
          print("Active linters for " .. ft .. ": " .. table.concat(linters, ", "))
        end
      end, {})
    end,
  },
}
