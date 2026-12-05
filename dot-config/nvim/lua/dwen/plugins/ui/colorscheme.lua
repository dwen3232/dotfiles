return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    lazy = true,
    ---@type CatppuccinOptions
    opts = {
      integrations = {
        blink_cmp = true,
      },
    },
  },
  {
    "folke/tokyonight.nvim",
    lazy = true,
  },
  {
    "ellisonleao/gruvbox.nvim",
    lazy = true,
  },
}
