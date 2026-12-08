local map = vim.keymap.set
-- Keep the original editing/register mappings independent of plugin loading.
map("n", "J", "mzJ`z", { desc = "Join without moving cursor" })
map("n", "<C-d>", "<C-d>zz")
map("n", "<C-u>", "<C-u>zz")
map("n", "n", "nzzzv")
map("n", "N", "Nzzzv")
map("x", "J", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
map("x", "K", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })
map("x", "<", "<gv")
map("x", ">", ">gv")
map("x", "<leader>p", '"_dP', { desc = "Paste without replacing register" })
map({ "n", "x" }, "<leader>y", '"+y', { desc = "Yank to clipboard" })
map("n", "<leader>Y", '"+Y', { desc = "Yank line to clipboard" })
map({ "n", "x" }, "<leader>d", '"_d', { desc = "Delete without yanking" })
map("i", "<C-c>", "<Esc>")
map("n", "Q", "<nop>")
map("n", "<Esc>", "<cmd>nohlsearch<CR>")
map({ "n", "i", "x" }, "<C-s>", "<Esc><cmd>update<CR>", { desc = "Save file" })
map("n", "<leader>w", "<cmd>update<CR>", { desc = "Save file" })
map("n", "<leader>q", "<cmd>confirm q<CR>", { desc = "Quit window" })
vim.api.nvim_create_user_command("KuroCalendar", function()
  require("kuro.calendar").open()
end, { desc = "Floating calendar and daily journals" })
map("n", "<leader>nD", "<cmd>KuroCalendar<CR>", { desc = "Calendar / daily journals" })
map("n", "<leader>bn", "<cmd>enew<CR>", { desc = "New empty buffer" })
map("n", "<leader>pL", "<cmd>Lazy<CR>", { desc = "Plugin manager" })
map("n", "<C-k>", "<cmd>cnext<CR>zz", { desc = "Next quickfix" })
map("n", "<C-j>", "<cmd>cprevious<CR>zz", { desc = "Previous quickfix" })
map("n", "<leader>k", "<cmd>lnext<CR>zz", { desc = "Next location" })
map("n", "<leader>j", "<cmd>lprevious<CR>zz", { desc = "Previous location" })
map("n", "<leader>s", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]], { desc = "Replace word in file" })
map("n", "<leader>sr", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]], { desc = "Replace word in file" })
map("n", "<leader>x", function()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" or vim.bo.buftype ~= "" then
    return
  end
  vim.system({ "chmod", "+x", file }, {}, function(result)
    if result.code ~= 0 then
      vim.schedule(function()
        vim.notify(result.stderr, vim.log.levels.ERROR)
      end)
    end
  end)
end, { desc = "Make file executable" })
map("n", "<leader>vpp", function()
  vim.cmd.edit(vim.fn.stdpath("config") .. "/init.lua")
end, { desc = "Edit config" })
map("n", "<leader><leader>", function()
  if vim.bo.filetype == "lua" then
    vim.cmd.luafile("%")
  else
    vim.cmd.source("%")
  end
end, { desc = "Source current file" })
map("n", "<leader>rc", function()
  require("kuro.util").remove_comments()
end, { desc = "Remove comments (undoable)" })
-- Ctrl-j/k navigate quickfix and Ctrl-l selects Harpoon; use Space w for splits.
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  map("n", "<leader>w" .. key, "<C-w>" .. key, { desc = "Focus " .. direction .. " window" })
  map("n", "<leader>w" .. key:upper(), "<C-w>" .. key:upper(), { desc = "Move window " .. direction })
end
map("n", "<leader>wv", "<C-w>v", { desc = "Vertical split" })
map("n", "<leader>ws", "<C-w>s", { desc = "Horizontal split" })
for key, rhs in pairs({
  w = { "w", "Next window" },
  p = { "p", "Previous window" },
  c = { "c", "Close window" },
  o = { "o", "Only this window" },
  x = { "x", "Swap windows" },
  r = { "r", "Rotate windows" },
  R = { "R", "Rotate windows backward" },
  T = { "T", "Move window to new tab" },
  ["="] = { "=", "Equalize window sizes" },
  ["+"] = { "+", "Increase height" },
  ["-"] = { "-", "Decrease height" },
  [">"] = { ">", "Increase width" },
  ["<"] = { "<", "Decrease width" },
}) do
  map("n", "<leader>w" .. key, "<C-w>" .. rhs[1], { desc = rhs[2] })
end
map("n", "<C-Up>", "<cmd>resize +2<CR>", { desc = "Increase window height" })
map("n", "<C-Down>", "<cmd>resize -2<CR>", { desc = "Decrease window height" })
map("n", "<C-Left>", "<cmd>vertical resize -4<CR>", { desc = "Decrease window width" })
map("n", "<C-Right>", "<cmd>vertical resize +4<CR>", { desc = "Increase window width" })
vim.api.nvim_create_user_command("KuroLayout", function(opts)
  require("kuro.windows").arrange(opts.args == "" and "toggle" or opts.args)
end, {
  nargs = "?",
  complete = function()
    return { "vertical", "horizontal", "toggle" }
  end,
  desc = "Rearrange existing splits",
})
map("n", "<leader>wV", "<cmd>KuroLayout vertical<CR>", { desc = "Arrange splits side by side" })
map("n", "<leader>wS", "<cmd>KuroLayout horizontal<CR>", { desc = "Arrange splits top to bottom" })
map("n", "<leader>wt", "<cmd>KuroLayout toggle<CR>", { desc = "Toggle split layout" })

-- Native help pages are available even before LSP, pickers, or which-key load.
vim.api.nvim_create_user_command("KuroHelp", function(opts)
  require("kuro.help").open(opts.args == "" and "overview" or opts.args)
end, {
  nargs = "?",
  complete = function()
    return require("kuro.help").topics()
  end,
  desc = "KURO help: LSP, windows, search, keys",
})
for key, topic in pairs({ h = "overview", l = "lsp", w = "windows", s = "search", k = "keys" }) do
  map("n", "<leader>h" .. key, "<cmd>KuroHelp " .. topic .. "<CR>", { desc = "Help: " .. topic })
end
map("n", "<Tab>", "<cmd>bnext<CR>", { desc = "Next buffer" })
map("n", "<S-Tab>", "<cmd>bprevious<CR>", { desc = "Previous buffer" })
map("n", "<leader>lx", function()
  vim.diagnostic.config({ virtual_text = not vim.diagnostic.config().virtual_text })
end, { desc = "Toggle inline diagnostics" })
map("n", "<leader>vd", vim.diagnostic.open_float, { desc = "Line diagnostics" })
map("n", "[d", function()
  vim.diagnostic.jump({ count = -1, float = true })
end, { desc = "Previous diagnostic" })
map("n", "]d", function()
  vim.diagnostic.jump({ count = 1, float = true })
end, { desc = "Next diagnostic" })
map("n", "<leader>uh", function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }), { bufnr = 0 })
end, { desc = "Toggle inlay hints" })
map("n", "<leader>uf", function()
  vim.g.kuro_format_on_save = not (vim.g.kuro_format_on_save ~= false)
  vim.notify("Format on save: " .. (vim.g.kuro_format_on_save and "on" or "off"))
end, { desc = "Toggle format on save" })
map("n", "<leader>uu", function()
  if vim.fn.exists(":Undotree") == 0 then
    vim.cmd.packadd("nvim.undotree")
  end
  vim.cmd.Undotree()
end, { desc = "Toggle undo history" })
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Terminal normal mode" })
map("n", "<C-f>", function()
  if vim.env.TMUX and vim.fn.executable("tmux-sessionizer") == 1 then
    vim.system({ "tmux", "neww", "tmux-sessionizer" })
  else
    Snacks.picker.projects()
  end
end, { desc = "Tmux sessionizer / projects" })
