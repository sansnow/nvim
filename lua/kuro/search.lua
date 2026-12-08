-- Search functions are loaded on the first search key, after Snacks is available.
local M = {}
function M.root()
  -- Follow the current file's repository, even when Neovim was opened elsewhere.
  return Snacks.git.get_root() or vim.fn.getcwd()
end
function M.project()
  return Snacks.picker.grep({ cwd = M.root() })
end
function M.directory()
  local file = vim.api.nvim_buf_get_name(0)
  local cwd = vim.bo.buftype == "" and file ~= "" and vim.fs.dirname(file) or vim.fn.getcwd()
  return Snacks.picker.grep({ cwd = cwd })
end
function M.word()
  -- Snacks reads either the word under the cursor or the active visual selection.
  return Snacks.picker.grep_word({ cwd = M.root() })
end
return M
