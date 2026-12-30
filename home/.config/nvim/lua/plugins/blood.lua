return {
  -- Blood filetype, indent and Treesitter queries. The official plugin lives inside the compiler repo:
  -- https://github.com/anomalyco/blood/tree/dev/editors/nvim
  {
    "anomalyco/blood",
    version = "*", -- releases only, the dev branch gets hundreds of commits a day
    lazy = false,
    config = function(plugin)
      vim.opt.rtp:append(plugin.dir .. "/editors/nvim")
      vim.cmd("runtime! ftdetect/blood.lua")
    end,
  },
}
