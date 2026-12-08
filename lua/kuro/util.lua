local M = {}
function M.remove_comments()
  local ok, parser = pcall(vim.treesitter.get_parser, 0)
  if not ok or not parser then
    vim.notify("No parser for this buffer. Run :TSInstall for its language.", vim.log.levels.WARN)
    return
  end
  local ranges = {}
  parser:for_each_tree(function(tree)
    local function visit(node)
      if node:type():find("comment") then
        ranges[#ranges + 1] = { node:range() }
        return
      end
      for child in node:iter_children() do
        visit(child)
      end
    end
    visit(tree:root())
  end)
  table.sort(ranges, function(a, b)
    return a[1] == b[1] and a[2] > b[2] or a[1] > b[1]
  end)
  local last_start
  local changed = false
  for _, r in ipairs(ranges) do
    -- Injected trees may repeat comments contained in an outer comment.
    local overlaps = last_start and (r[3] > last_start[1] or (r[3] == last_start[1] and r[4] > last_start[2]))
    if not overlaps then
      if changed then
        vim.cmd("undojoin")
      end
      vim.api.nvim_buf_set_text(0, r[1], r[2], r[3], r[4], {})
      last_start = { r[1], r[2] }
      changed = true
    end
  end
end
return M
