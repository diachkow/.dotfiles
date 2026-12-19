return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000, -- load before other plugins so they pick up its highlights
    config = function()
      require("catppuccin").setup({
        flavour = "mocha",
        no_italic = true,
      })
      vim.o.background = "dark"
      vim.cmd.colorscheme("catppuccin")
    end,
  },
}
