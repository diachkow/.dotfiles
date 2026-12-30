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

      if vim.fn.executable("blood") == 1 then
        lint.linters_by_ft.blood = { "blood" }
      end

      -- `blood lint` takes paths relative to the package root. Outside a package it reports no findings.
      lint.linters.blood = function()
        local path = vim.api.nvim_buf_get_name(0)
        local root = vim.fs.root(0, "workspace.blood") or vim.fs.root(0, "package.blood") or vim.fs.dirname(path)
        local file = vim.fs.relpath(root, path)
        return {
          name = "blood",
          cmd = "blood",
          args = { "lint", "--json", file },
          append_fname = false,
          cwd = root,
          stream = "stdout",
          ignore_exitcode = true,
          parser = function(output)
            local ok, report = pcall(vim.json.decode, output)
            -- There are no findings when the code doesn't compile: `blood lsp` reports those errors
            local findings = ok and report.findings or {}
            local diagnostics = {}
            for _, finding in ipairs(findings) do
              if finding.span.file == file then
                table.insert(diagnostics, {
                  lnum = finding.span.line - 1,
                  col = finding.span.col - 1,
                  severity = finding.severity == "error" and vim.diagnostic.severity.ERROR
                    or finding.severity == "warning" and vim.diagnostic.severity.WARN
                    or vim.diagnostic.severity.HINT,
                  source = "blood lint",
                  code = finding.rule,
                  message = finding.message .. "\n" .. finding.suggestion,
                })
              end
            end
            return diagnostics
          end,
        }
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
