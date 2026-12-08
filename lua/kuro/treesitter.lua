local M = {}
M.core = {
  "lua",
  "vim",
  "vimdoc",
  "query",
  "javascript",
  "typescript",
  "tsx",
  "jsdoc",
  "astro",
  "html",
  "css",
  "json",
  "go",
  "gomod",
  "gowork",
  "gosum",
  "c",
  "cpp",
  "bash",
  "markdown",
  "markdown_inline",
  "yaml",
  "toml",
  "regex",
}
-- One install attempt per language/session; failed installs remain explicit retries via :TSInstall.
local pending = {}
function M.attach(buf)
  if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" or vim.bo[buf].filetype == "bigfile" then
    return
  end
  local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
  if not lang then
    return
  end
  local ok = pcall(vim.treesitter.start, buf, lang)
  if ok then
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      vim.wo[win].foldmethod = "expr"
      vim.wo[win].foldexpr = "v:lua.vim.treesitter.foldexpr()"
    end
    return
  end
  if pending[lang] or vim.env.KURO_OFFLINE == "1" then
    return
  end
  if not require("nvim-treesitter.parsers")[lang] then
    return
  end
  pending[lang] = true
  require("nvim-treesitter").install({ lang }):await(function()
    vim.schedule(function()
      for _, b in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(b) and vim.treesitter.language.get_lang(vim.bo[b].filetype) == lang then
          M.attach(b) -- Apply folding as well as highlighting after the asynchronous install.
        end
      end
    end)
  end)
end
function M.setup()
  require("nvim-treesitter").setup({ install_dir = vim.fn.stdpath("data") .. "/site" })
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("KuroTreesitter", { clear = true }),
    callback = function(ev)
      M.attach(ev.buf)
    end,
  })
end
return M
