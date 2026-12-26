local M = {}

-- Leet registers its subcommands only after startup. Opening by slug uses
-- the same cache and question constructor as the pinned plugin's daily command.
function M.open(slug)
  vim.cmd.Leet()
  local config = require("leetcode.config")
  local menu = _Lc_state.menu
  local function ready(tries)
    if _Lc_state.menu ~= menu or not menu or not vim.api.nvim_win_is_valid(menu.winid or -1) then
      return
    end
    if config.auth.is_signed_in then
      local ok, err = pcall(function()
        if not slug then
          return vim.cmd("Leet daily")
        end
        local problem = require("leetcode.cache.problemlist").get_by_title_slug(slug)
        require("leetcode-ui.question")(problem):mount()
      end)
      if not ok then
        vim.notify("LeetCode: " .. tostring(err), vim.log.levels.ERROR)
      end
    elseif vim.fn.filereadable(config.storage.cache:absolute() .. "/cookie") == 0 or tries == 0 then
      vim.notify("Sign in using s in the LeetCode menu, then retry the challenge.")
    else
      vim.defer_fn(function()
        ready(tries - 1)
      end, 150)
    end
  end
  ready(80)
end

return M
