vim.api.nvim_create_user_command("Striver", function(opts)
  require("kuro.striver").open(opts.args)
end, { nargs = "*", desc = "Browse Striver A2Z, optionally filtered by topic or title" })

vim.api.nvim_create_user_command("StriverDaily", function()
  require("kuro.striver").open("", true)
end, { desc = "Jump to the next unfinished Striver practice problem" })

vim.api.nvim_create_user_command("StriverSync", function()
  require("kuro.striver.sync").run(true)
end, { desc = "Sync accepted LeetCode problems to Striver" })

local function map(key, action, desc)
  vim.keymap.set("n", "<leader>l" .. key, action, { desc = desc, silent = true })
end

map("s", "<cmd>Striver<CR>", "Striver A2Z sheet")
map("n", "<cmd>StriverDaily<CR>", "Next Striver problem")
map("l", "<cmd>Leet<CR>", "LeetCode menu")
map("d", function()
  require("kuro.striver.leet").open()
end, "LeetCode daily challenge")
map("r", "<cmd>Leet run<CR>", "Run LeetCode tests")
map("S", "<cmd>Leet submit<CR>", "Submit LeetCode solution")
