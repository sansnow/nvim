local M = {}
function M.check()
  require("lazy").load({ plugins = { "mason.nvim" } })
  vim.health.start("KURO runtime")
  vim.health.info("Neovim " .. tostring(vim.version()))
  for _, cmd in ipairs({ "git", "curl", "tar", "unzip", "rg", "fd", "node", "npm", "gcc", "tree-sitter" }) do
    if vim.fn.executable(cmd) == 1 then
      vim.health.ok(cmd .. " found")
    else
      vim.health.warn(cmd .. " missing")
    end
  end
  vim.health.start("Language runtimes")
  for cmd, info in pairs({
    go = "Go LSP, imports, tests and debugging",
    cargo = "Rust projects",
    python3 = "Python projects",
    java = "optional Java tooling",
  }) do
    if vim.fn.executable(cmd) == 1 then
      vim.health.ok(cmd .. " found")
    else
      vim.health.warn("Install " .. cmd .. " for " .. info)
    end
  end
  vim.health.start("Installed language servers")
  for name, spec in pairs(require("kuro.tooling").servers) do
    if vim.fn.executable(spec[2]) == 1 then
      vim.health.ok(name .. " ready")
    else
      vim.health.info(name .. " installs on first use")
    end
  end
  vim.health.info("Use a Nerd Font Mono with CJK fallback. :MasonLog shows installation failures.")
end
return M
