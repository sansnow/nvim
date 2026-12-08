local o = vim.opt
o.termguicolors = true
o.background = "dark"
o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
o.cursorlineopt = "number"
o.laststatus = 3
o.showmode = false
o.cmdheight = 1
o.pumheight = 12
o.winborder = "rounded"
o.fillchars = { eob = " ", fold = " ", foldopen = "", foldclose = "", diff = "╱" }
o.list = true
o.listchars = { tab = "  ", trail = "·", nbsp = "␣" }
o.wrap = false
o.breakindent = true
o.scrolloff = 8
o.sidescrolloff = 8
o.splitright = true
o.splitbelow = true
o.splitkeep = "screen"
o.mouse = "a"
o.ignorecase = true
o.smartcase = true
o.inccommand = "split"
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.softtabstop = 2
o.smartindent = true
o.undofile = true
o.swapfile = false
o.backup = false
o.updatetime = 200
o.timeoutlen = 350
o.ttimeoutlen = 10
o.completeopt = "menu,menuone,noselect"
o.shortmess:append("cI")
o.foldlevel = 99
o.foldlevelstart = 99
o.foldtext = ""
o.grepprg = "rg --vimgrep --smart-case"
o.grepformat = "%f:%l:%c:%m"
o.wildignore:append({ "*/node_modules/*", "*/.git/*", "*/.next/*", "*/dist/*", "*/target/*" })
-- Keep registers Vim-like; Space y explicitly uses the clipboard on demand.
-- Disable legacy remote-plugin hosts; direct LSP processes still use Node/Python.
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_node_provider = 0
vim.filetype.add({ extension = { astro = "astro", mdx = "mdx", templ = "templ" } })
