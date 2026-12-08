local M = {}
local topics =
  { overview = "kuro", lsp = "kuro-lsp", windows = "kuro-windows", search = "kuro-search", keys = "kuro-keys" }
function M.open(topic)
  -- doc/tags is generated with the config, so opening help needs no startup indexing.
  local tag = topics[topic or "overview"]
  if not tag then
    vim.notify("Unknown help topic: " .. tostring(topic), vim.log.levels.WARN)
    return
  end
  vim.cmd.help(tag)
end
function M.topics()
  return { "overview", "lsp", "windows", "search", "keys" }
end
return M
