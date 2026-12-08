local config = require("lazy.core.config")
local lock = vim.json.decode(table.concat(vim.fn.readfile(assert(vim.env.KURO_EXPECTED_LOCK))))
for name, entry in pairs(lock) do
  local plugin = config.plugins[name]
  local rev = plugin and vim.fn.systemlist({ "git", "-C", plugin.dir, "rev-parse", "HEAD" })[1]
  if rev ~= entry.commit then
    io.stderr:write(name .. " differs from lazy-lock.json. Run :Lazy restore and retry.\n")
    vim.cmd("cquit 1")
  end
end
if vim.v.errmsg ~= "" then
  io.stderr:write(vim.v.errmsg .. "\n")
  vim.cmd("cquit 1")
end
vim.fn.writefile({ "ok" }, assert(vim.env.KURO_VERIFIED))
