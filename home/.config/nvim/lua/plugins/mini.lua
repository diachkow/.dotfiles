return {
  {
    "nvim-mini/mini.statusline",
    dependencies = {
      { "nvim-mini/mini.icons" },
    },
    config = function(opts)
      require("mini.icons").setup()

      local statusline = require("mini.statusline")
      statusline.setup({
        use_icons = true,
        section_location = function()
          return "%2l:%-2v"
        end,
      })
    end,
  },

  -- Surround actions: sa (add), sd (delete), sr (replace), sf/sF (find), sh (highlight)
  { "nvim-mini/mini.surround", event = "VeryLazy", opts = {} },
}
