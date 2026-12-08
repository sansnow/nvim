local path = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(path) then
  local lock = vim.json.decode(table.concat(vim.fn.readfile(vim.fn.stdpath("config") .. "/lazy-lock.json")))
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  -- Publish the clone only after checkout so an interrupted bootstrap can be retried.
  local staging = assert(vim.uv.fs_mkdtemp(path .. ".XXXXXX"))
  local result = vim.fn.system({
    "git", "clone", "--filter=blob:none", "--no-checkout", "https://github.com/folke/lazy.nvim.git", staging,
  })
  if vim.v.shell_error == 0 then
    result = vim.fn.system({ "git", "-C", staging, "checkout", "--detach", lock["lazy.nvim"].commit })
  end
  if vim.v.shell_error ~= 0 then
    vim.fn.delete(staging, "rf")
    error("Could not install locked lazy.nvim. Check your network and Git.\n" .. result)
  end
  local moved, err = vim.uv.fs_rename(staging, path)
  if not moved then
    vim.fn.delete(staging, "rf")
    assert(vim.uv.fs_stat(path), err)
  end
end
vim.opt.rtp:prepend(path)
require("lazy").setup({
  spec = { { import = "plugins" } },
  defaults = { lazy = true },
  install = { colorscheme = { "gruvbox", "habamax" } },
  checker = { enabled = false },
  change_detection = { notify = false },
  ui = { border = "rounded" },
  performance = {
    rtp = { disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin" } },
  },
})
