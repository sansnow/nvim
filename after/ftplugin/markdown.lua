vim.opt_local.conceallevel = 2
vim.opt_local.concealcursor = ""
vim.opt_local.wrap = true
vim.opt_local.linebreak = true
vim.opt_local.breakindent = true
vim.opt_local.spelllang = "en_us"
vim.keymap.set("n", "<leader>ms", function()
  vim.wo.spell = not vim.wo.spell
end, { buffer = true, desc = "Toggle Markdown spelling" })
vim.b.undo_ftplugin = (vim.b.undo_ftplugin or "")
  .. " | setlocal conceallevel< concealcursor< wrap< linebreak< breakindent< spelllang<"
