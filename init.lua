-- 黒 / KURO — a quiet, fast workspace. Neovim 0.12+.
if vim.fn.has("nvim-0.12") == 0 then
  vim.notify("KURO requires Neovim 0.12 or newer", vim.log.levels.ERROR)
  return
end

vim.g.mapleader = " "
vim.g.maplocalleader = ","
require("kuro.options")
require("kuro.keymaps")
require("kuro.autocmds")
require("kuro.lazy")
