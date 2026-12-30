-- LSP-related configuration plus mason for loading configuration
return {
  { -- LSP Configuration & Plugins
    "neovim/nvim-lspconfig",
    dependencies = {
      "mason-org/mason.nvim",
      "WhoIsSethDaniel/mason-tool-installer.nvim",
      "b0o/SchemaStore.nvim",
    },
    config = function()
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("kickstart-lsp-attach", { clear = true }),
        callback = function(event)
          local keybind = function(keymap, func, desc)
            vim.keymap.set("n", keymap, func, { buf = event.buf, desc = "LSP: " .. desc })
          end

          -- Overrides of Neovim's default LSP maps (grn, gra, K, ... stay built-in)
          keybind("gd", Snacks.picker.lsp_definitions, "Goto Definition")
          keybind("gD", vim.lsp.buf.declaration, "Goto Declaration")
          keybind("grr", Snacks.picker.lsp_references, "Goto References")
          keybind("gri", Snacks.picker.lsp_implementations, "Goto Implementations")
          keybind("grt", Snacks.picker.lsp_type_definitions, "Goto Type Definitions")
          keybind("gO", Snacks.picker.lsp_symbols, "Document Symbols")
          keybind("<leader>d", Snacks.picker.lsp_workspace_symbols, "Dynamic Workspace Symbols")
        end,
      })

      -- Diagnostic Config
      -- See :help vim.diagnostic.Opts
      vim.diagnostic.config({
        severity_sort = true,
        float = { source = "if_many" },
        underline = { severity = vim.diagnostic.severity.ERROR },
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = "󰅚 ",
            [vim.diagnostic.severity.WARN] = "󰀪 ",
            [vim.diagnostic.severity.INFO] = "󰋽 ",
            [vim.diagnostic.severity.HINT] = "󰌶 ",
          },
        },
        virtual_text = {
          source = "if_many",
          spacing = 2,
        },
      })

      -- NOTE: blink.cmp registers its completion capabilities for all clients by itself
      -- (vim.lsp.config("*") in its plugin/ file), so no capabilities setup is needed here.

      -- Setup Mason first
      require("mason").setup({
        PATH = "append",
      })

      local ensure_installed = {
        "lua-language-server",
        "ruff",
        "typescript-language-server",
        "typos-lsp",
        "tombi",
        "json-lsp",
        "yaml-language-server",
        "gopls",
        "stylua",
        "gofumpt",
        "oxlint",
        "oxfmt",
      }

      require("mason-tool-installer").setup({
        ensure_installed = ensure_installed,
        run_on_start = true,
      })

      vim.lsp.config("ty", {
        settings = {
          ty = {
            inlayHints = {
              variableTypes = false,
              callArgumentNames = false,
            },
          },
        },
      })

      -- Lua LSP setup (runtime, library and Snacks types come from lazydev.nvim)
      vim.lsp.config("lua_ls", {
        settings = {
          Lua = {
            completion = {
              callSnippet = "Replace",
            },
          },
        },
      })

      -- Rust LSP: rust-analyzer comes from the rustup toolchain (mise), not mason, so it matches rustc
      vim.lsp.config("rust_analyzer", {
        settings = {
          ["rust-analyzer"] = {
            check = { command = "clippy" }, -- clippy diagnostics on save instead of plain `cargo check`
          },
        },
      })

      -- Typos LSP setup
      vim.lsp.config("typos_lsp", {
        init_options = {
          config = vim.fn.stdpath("config") .. "/typos.toml",
        },
      })

      -- JSON LSP with SchemaStore catalog
      -- Schemas must be set in before_init (not on_init) for vim.lsp.config() API
      vim.lsp.config("jsonls", {
        settings = {
          json = {
            validate = { enable = true },
          },
        },
        before_init = function(_, config)
          config.settings.json.schemas = require("schemastore").json.schemas()
        end,
      })

      -- YAML LSP with SchemaStore catalog
      -- Built-in schemaStore must be disabled when using SchemaStore.nvim
      vim.lsp.config("yamlls", {
        settings = {
          redhat = { telemetry = { enabled = false } },
          yaml = {
            schemaStore = { enable = false, url = "" },
            validate = true,
          },
        },
        before_init = function(_, config)
          config.settings.yaml.schemas = require("schemastore").yaml.schemas()
        end,
      })

      vim.lsp.enable({
        "ty",
        "ruff",
        "gopls",
        "rust_analyzer",
        "blood", -- ships with the compiler (mise), not mason
        "lua_ls",
        "ts_ls",
        "oxlint",
        "typos_lsp",
        "tombi", -- TOML (actively-maintained successor to taplo)
        "jsonls",
        "yamlls",
      })
    end,
  },
}
