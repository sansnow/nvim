local M = {}
-- Server name, Mason package, executable, filetypes, optional runtime prerequisite.
M.servers = {
  vtsls = { "vtsls", "vtsls", { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue" } },
  astro = { "astro-language-server", "astro-ls", { "astro" } },
  tailwindcss = {
    "tailwindcss-language-server",
    "tailwindcss-language-server",
    { "html", "css", "scss", "javascriptreact", "typescriptreact", "astro", "vue", "svelte" },
  },
  eslint = {
    "eslint-lsp",
    "vscode-eslint-language-server",
    { "javascript", "javascriptreact", "typescript", "typescriptreact", "astro", "vue", "svelte" },
  },
  gopls = { "gopls", "gopls", { "go", "gomod", "gowork", "gotmpl" }, "go" },
  clangd = { "clangd", "clangd", { "c", "cpp", "objc", "objcpp", "cuda" } },
  lua_ls = { "lua-language-server", "lua-language-server", { "lua" } },
  html = { "html-lsp", "vscode-html-language-server", { "html" } },
  cssls = { "css-lsp", "vscode-css-language-server", { "css", "scss", "less" } },
  jsonls = { "json-lsp", "vscode-json-language-server", { "json", "jsonc" } },
  yamlls = { "yaml-language-server", "yaml-language-server", { "yaml", "yaml.docker-compose" } },
  bashls = { "bash-language-server", "bash-language-server", { "sh", "bash" } },
  basedpyright = { "basedpyright", "basedpyright-langserver", { "python" } },
  ruff = { "ruff", "ruff", { "python" } },
  rust_analyzer = { "rust-analyzer", "rust-analyzer", { "rust" }, "cargo" },
  vue_ls = { "vue-language-server", "vue-language-server", { "vue" } },
  svelte = { "svelte-language-server", "svelteserver", { "svelte" } },
  taplo = { "taplo", "taplo", { "toml" } },
  dockerls = { "dockerfile-language-server", "docker-langserver", { "dockerfile" } },
  docker_compose_language_service = {
    "docker-compose-language-service",
    "docker-compose-langserver",
    { "yaml.docker-compose" },
  },
  terraformls = { "terraform-ls", "terraform-ls", { "terraform", "terraform-vars" } },
  marksman = { "marksman", "marksman", { "markdown", "mdx" } },
  intelephense = { "intelephense", "intelephense", { "php" } },
}
M.formatters = {
  javascript = { "prettier" },
  javascriptreact = { "prettier" },
  typescript = { "prettier" },
  typescriptreact = { "prettier" },
  astro = { "prettier" },
  vue = { "prettier" },
  svelte = { "prettier" },
  html = { "prettier" },
  css = { "prettier" },
  scss = { "prettier" },
  json = { "prettier" },
  jsonc = { "prettier" },
  yaml = { "prettier" },
  markdown = { "prettier" },
  mdx = { "prettier" },
  graphql = { "prettier" },
  lua = { "stylua" },
  go = { "goimports" },
  c = { "clang-format" },
  cpp = { "clang-format" },
  python = { "ruff" },
  sh = { "shfmt" },
  bash = { "shfmt" },
}
M.core = {
  "vtsls",
  "astro-language-server",
  "tailwindcss-language-server",
  "eslint-lsp",
  "gopls",
  "clangd",
  "lua-language-server",
  "html-lsp",
  "css-lsp",
  "json-lsp",
  "prettier",
  "stylua",
  "goimports",
  "clang-format",
}
local requested, warned = {}, {}
local by_filetype, package_commands, encountered, executables = {}, { delve = "dlv" }, {}, {}
for name, spec in pairs(M.servers) do
  package_commands[spec[1]] = spec[2]
  for _, ft in ipairs(spec[3]) do
    by_filetype[ft] = by_filetype[ft] or {}
    table.insert(by_filetype[ft], name)
  end
end
local function available(command)
  -- Cache successes only: tools installed outside Neovim must be detected on retry.
  if not executables[command] and vim.fn.executable(command) == 1 then
    executables[command] = true
  end
  return executables[command] == true
end
function M.reset_executables()
  executables = {}
end
local enable_pending = false
local function enable_available()
  if not M.lsp_ready or enable_pending then
    return
  end
  enable_pending = true
  -- Leave FileType before enabling: native LSP must run its own FileType hooks.
  -- Coalesce requests when opening several buffers or finishing parallel installs.
  vim.schedule(function()
    enable_pending = false
    for name in pairs(encountered) do
      if not vim.lsp.is_enabled(name) and available(M.servers[name][2]) then
        vim.lsp.enable(name)
      end
    end
  end)
end

function M.install(names)
  enable_available()
  if vim.env.KURO_OFFLINE == "1" then
    return
  end
  local wanted = {}
  for _, name in ipairs(names) do
    local prerequisite = (name == "gopls" or name == "goimports" or name == "delve") and "go" or nil
    if prerequisite and not available(prerequisite) then
      if not warned[prerequisite] then
        warned[prerequisite] = true
        vim.notify("Install Go and restart Neovim to enable Go tooling. Then run :KuroInstall.", vim.log.levels.WARN)
      end
    elseif not requested[name] and not available(package_commands[name] or name) then
      wanted[#wanted + 1] = name
      requested[name] = true
    end
  end
  if #wanted == 0 then
    return
  end
  local registry = require("mason-registry")
  registry.refresh(function(success)
    vim.schedule(function()
      if not success then
        for _, name in ipairs(wanted) do
          requested[name] = nil
        end
        vim.notify("Mason registry unavailable. Check :MasonLog, then retry :KuroInstall.", vim.log.levels.WARN)
        return
      end
      for _, name in ipairs(wanted) do
        local ok, pkg = pcall(registry.get_package, name)
        if not ok then
          requested[name] = nil
          vim.notify("Mason package unavailable: " .. name, vim.log.levels.WARN)
        elseif not pkg:is_installed() and not pkg:is_installing() then
          pkg:once(
            "install:success",
            vim.schedule_wrap(function()
              if name == "vue-language-server" and vim.lsp.is_enabled("vtsls") then
                vim.lsp.enable("vtsls", false)
              end
              enable_available()
              vim.notify(name .. " ready", vim.log.levels.INFO)
            end)
          )
          pkg:once(
            "install:failed",
            vim.schedule_wrap(function()
              requested[name] = nil
              vim.notify(
                name .. " failed to install. See :MasonLog; retry with :MasonInstall " .. name,
                vim.log.levels.WARN
              )
            end)
          )
          pkg:install()
        end
      end
      enable_available()
    end)
  end)
end
function M.for_buffer(buf)
  if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then
    return
  end
  local ft = vim.bo[buf].filetype
  if ft == "bigfile" then
    return
  end
  local names = vim.list_extend({}, M.formatters[ft] or {})
  -- Index once instead of scanning every configured language on each FileType.
  for _, name in ipairs(by_filetype[ft] or {}) do
    local spec = M.servers[name]
    encountered[name] = true
    if not available(spec[2]) then
      names[#names + 1] = spec[1]
    end
  end
  M.install(names)
end
function M.setup_commands()
  vim.api.nvim_create_user_command("KuroInstall", function()
    M.install(M.core)
    require("nvim-treesitter").install(require("kuro.treesitter").core)
  end, { desc = "Install tools and parsers for the main languages" })
  vim.api.nvim_create_user_command("KuroInstallExtras", function()
    local names = { "ruff", "shfmt" }
    for _, spec in pairs(M.servers) do
      names[#names + 1] = spec[1]
    end
    M.install(names)
  end, { desc = "Install all configured language servers" })
end
return M
