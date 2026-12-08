local M = {}
local web = {
  javascript = true,
  javascriptreact = true,
  typescript = true,
  typescriptreact = true,
  astro = true,
  vue = true,
  svelte = true,
  html = true,
  css = true,
  scss = true,
  mdx = true,
}
function M.options()
  local prettier = { "prettierd", "prettier", stop_after_first = true }
  return {
    notify_on_error = true,
    formatters_by_ft = {
      lua = { "stylua" },
      javascript = prettier,
      javascriptreact = prettier,
      typescript = prettier,
      typescriptreact = prettier,
      astro = prettier,
      vue = prettier,
      svelte = prettier,
      mdx = prettier,
      html = prettier,
      css = prettier,
      scss = prettier,
      json = prettier,
      jsonc = prettier,
      yaml = prettier,
      markdown = prettier,
      graphql = prettier,
      go = { "goimports", "gofmt" },
      c = { "clang_format" },
      cpp = { "clang_format" },
      python = { "ruff_organize_imports", "ruff_format" },
      rust = { "rustfmt" },
      sh = { "shfmt" },
      bash = { "shfmt" },
      toml = { "taplo" },
      terraform = { "terraform_fmt" },
    },
    formatters = {
      -- Conform's built-ins prefer project-local node_modules/.bin executables.
      -- These frameworks require the corresponding Prettier plugin in the project.
      prettier = { require_cwd = false },
    },
    format_on_save = function(buf)
      if
        vim.g.kuro_format_on_save == false
        or vim.b[buf].kuro_format_on_save == false
        or vim.bo[buf].buftype ~= ""
        or vim.bo[buf].filetype == "bigfile"
      then
        return
      end
      local ft = vim.bo[buf].filetype
      -- Avoid falling back to tsserver/eslint/HTML formatters when Prettier is absent.

      return { timeout_ms = 800, lsp_format = web[ft] and "never" or "fallback" }
    end,
  }
end
return M
