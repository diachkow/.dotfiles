return {
  -- Configures lua_ls for Neovim config/plugin development: adds $VIMRUNTIME and the types of
  -- plugins only once you `require` them, instead of indexing the whole runtimepath
  {
    "folke/lazydev.nvim",
    ft = "lua",
    opts = {
      library = {
        -- Snacks is used as a global and never required, so load its types when the word appears
        { path = "snacks.nvim", words = { "Snacks" } },
      },
    },
  },
}
