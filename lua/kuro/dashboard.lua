local M = {}

local function practice_items(dashboard)
  if dashboard and dashboard.buf and dashboard.show_practice == nil then
    dashboard.show_practice = false
    vim.keymap.set("n", "P", function()
      dashboard.show_practice = not dashboard.show_practice
      dashboard:update()
    end, { buffer = dashboard.buf, desc = "Toggle practice stats" })
  end
  if dashboard and dashboard.show_practice then
    local cards = require("kuro.striver.dashboard").items(dashboard)
    cards[#cards].padding = 1
    return cards, #cards + 1
  end
  -- Keep direct shortcuts without loading practice data on startup.
  local shortcuts = {
    { hidden = true, key = "L", action = ":Leet" },
    { hidden = true, key = "S", action = ":Striver" },
    {
      hidden = true,
      key = "D",
      action = function()
        require("kuro.striver.leet").open()
      end,
    },
  }
  return shortcuts, 0
end

local function read(name)
  local lines = vim.fn.readfile(vim.fn.stdpath("config") .. "/assets/" .. name)
  local width = 0
  for _, line in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(line))
  end
  return {
    width = width,
    height = #lines,
    text = table.concat(
      vim.tbl_map(function(line)
        return line .. string.rep(" ", width - vim.fn.strdisplaywidth(line))
      end, lines),
      "\n"
    ),
  }
end

function M.setup()
  local variants = {}
  for _, name in ipairs({
    "dashboard.txt",
    "dashboard-medium.txt",
    "dashboard-compact.txt",
    "dashboard-tiny.txt",
    "dashboard-micro.txt",
  }) do
    variants[#variants + 1] = read(name)
  end
  return function(dashboard)
    local roomy = vim.o.lines >= 36
    local key_count = dashboard and #dashboard.opts.preset.keys or 12
    local practice, rows = practice_items(dashboard)
    local max_height = vim.o.lines - key_count - rows - (roomy and 8 or 4)
    local art
    for _, candidate in ipairs(variants) do
      if candidate.height <= max_height and candidate.width <= vim.o.columns - 4 then
        art = candidate
        break
      end
    end
    local sections = {}
    if art then
      sections[#sections + 1] = { header = art.text, padding = roomy and 1 or 0 }
    end
    sections[#sections + 1] =
      { text = { { "静  /  KURO", hl = "SnacksDashboardTitle" } }, align = "center", padding = roomy and 1 or 0 }
    if roomy then
      sections[#sections + 1] =
        { text = { { "無常  ·  静かな心", hl = "SnacksDashboardFooter" } }, align = "center", padding = 1 }
    end
    vim.list_extend(sections, practice)
    sections[#sections + 1] = { section = "keys", gap = 0, padding = 1 }
    sections[#sections + 1] = { section = "startup", icon = "◌ " }
    return sections
  end
end

return M
