local M = {}

local lockfiles = { "package-lock.json", "pnpm-lock.yaml", "yarn.lock", "bun.lock", "bun.lockb" }
local project_files = { "tsconfig.json", "jsconfig.json", "package.json" }

function M.root_dir(buf, on_dir)
  -- Share a server across a package-manager workspace. Without a lockfile,
  -- use the file's project instead of whichever directory Neovim was launched in.
  local root = vim.fs.root(buf, lockfiles) or vim.fs.root(buf, project_files) or vim.fs.root(buf, ".git")
  local deno = vim.fs.root(buf, { "deno.json", "deno.jsonc", "deno.lock" })
  if deno and (not root or #deno >= #root) then
    return
  end
  local name = vim.api.nvim_buf_get_name(buf)
  on_dir(root or (name ~= "" and vim.fs.dirname(name)) or vim.fn.getcwd())
end

function M.before_init(_, config)
  if not config.root_dir or config.settings.typescript.tsdk then
    return
  end
  -- vtsls auto-selects the workspace SDK. Supply a path for hoisted installs
  -- and Yarn PnP SDKs, which need not live under this workspace's node_modules.
  local yarn = vim.fs.joinpath(config.root_dir, ".yarn/sdks/typescript/lib")
  local sdk = vim.uv.fs_stat(yarn .. "/tsserver.js") and yarn
    or require("lspconfig.util").get_typescript_server_path(config.root_dir)
  if sdk ~= "" and vim.uv.fs_stat(sdk .. "/tsserver.js") then
    -- Neovim already holds a reference to the settings table at this point.
    config.settings.typescript = vim.tbl_extend("force", config.settings.typescript, { tsdk = sdk })
  end
end

function M.on_tree_rename(event)
  local old, new = vim.fs.normalize(event.old_name), vim.fs.normalize(event.new_name)
  local stat = vim.uv.fs_stat(new)
  local filetypes = require("kuro.tooling").servers.vtsls[3]
  if
    not stat or (stat.type ~= "directory" and not vim.tbl_contains(filetypes, vim.filetype.match({ filename = old })))
  then
    return
  end
  local method = "workspace/didRenameFiles"
  for _, client in ipairs(vim.lsp.get_clients({ name = "vtsls", method = method })) do
    local root = client.root_dir
    if root and vim.fs.relpath(root, old) then
      client:notify(method, { files = { { oldUri = vim.uri_from_fname(old), newUri = vim.uri_from_fname(new) } } })
    end
  end
end

return M
