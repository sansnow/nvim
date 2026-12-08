-- Rearrange existing windows; buffers and their unsaved changes stay intact.
local M = {}
local function windows()
  local normal = {}
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_config(win).relative == "" then
      normal[#normal + 1] = win
    end
  end
  -- Preserve reading order when flattening a nested split layout.
  table.sort(normal, function(a, b)
    local x, y = vim.api.nvim_win_get_position(a), vim.api.nvim_win_get_position(b)
    return x[1] == y[1] and x[2] < y[2] or x[1] < y[1]
  end)
  return normal
end
function M.arrange(layout)
  local wins = windows()
  if #wins < 2 then
    return
  end
  if layout == "toggle" then
    local row = vim.api.nvim_win_get_position(wins[1])[1]
    local side_by_side = true
    for _, win in ipairs(wins) do
      if vim.api.nvim_win_get_position(win)[1] ~= row then
        side_by_side = false
        break
      end
    end
    layout = side_by_side and "horizontal" or "vertical"
  end
  assert(layout == "vertical" or layout == "horizontal", "Expected vertical, horizontal, or toggle")
  local current = vim.api.nvim_get_current_win()
  -- Moving in reverse order produces the original left-to-right/top-to-bottom order.
  for i = #wins, 1, -1 do
    vim.api.nvim_set_current_win(wins[i])
    vim.cmd.wincmd(layout == "vertical" and "H" or "K")
  end
  vim.cmd("wincmd =")
  if vim.api.nvim_win_is_valid(current) then
    vim.api.nvim_set_current_win(current)
  end
end
return M
