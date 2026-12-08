-- Themes load on selection or when the browser reads their palettes, never at startup.
-- KURO's five custom palettes reuse Gruvbox.
return {
  {
    "rebelot/kanagawa.nvim",
    opts = {
      compile = false,
      dimInactive = false,
      commentStyle = { italic = true },
      background = { dark = "dragon", light = "lotus" },
    },
  },
  {
    "folke/tokyonight.nvim",
    opts = {
      style = "night",
      light_style = "day",
      styles = { comments = { italic = true }, keywords = { italic = false } },
    },
  },
  {
    "neanias/everforest-nvim",
    main = "everforest",
    opts = { background = "hard", italics = true, dim_inactive_windows = false },
  },
  {
    "catppuccin/nvim",
    name = "catppuccin",
    opts = {
      flavour = "mocha",
      background = { light = "latte", dark = "mocha" },
      integrations = { blink_cmp = true, gitsigns = true, render_markdown = true, mini = { enabled = true } },
    },
  },
}
