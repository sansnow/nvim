local M = {}
local active
local ns = vim.api.nvim_create_namespace("kuro_calendar")
local function stamp(date)
  return os.time({ year = date.year, month = date.month, day = date.day, hour = 12 })
end
function M.days_in_month(year, month)
  return os.date("*t", os.time({ year = year, month = month + 1, day = 0, hour = 12 })).day
end
function M.shift_days(date, amount)
  return os.date("*t", os.time({ year = date.year, month = date.month, day = date.day + amount, hour = 12 }))
end
function M.shift_months(date, amount)
  local first = os.date("*t", os.time({ year = date.year, month = date.month + amount, day = 1, hour = 12 }))
  first.day = math.min(date.day, M.days_in_month(first.year, first.month))
  return first
end
function M.grid(date)
  local first = os.date("*t", stamp({ year = date.year, month = date.month, day = 1 }))
  local offset = (first.wday + 5) % 7 -- Monday first
  local rows, positions = {}, {}
  for day = 1, M.days_in_month(date.year, date.month) do
    local index = offset + day - 1
    local row, column = math.floor(index / 7) + 1, index % 7
    rows[row] = rows[row] or { "   ", "   ", "   ", "   ", "   ", "   ", "   " }
    rows[row][column + 1] = string.format("%2d ", day)
    positions[day] = { row = row, col = column * 4 }
  end
  return rows, positions
end
function M.close()
  local current = active
  active = nil
  if not current then
    return
  end
  if vim.api.nvim_win_is_valid(current.win) then
    vim.api.nvim_win_close(current.win, true)
  end
  if vim.api.nvim_win_is_valid(current.origin) then
    vim.api.nvim_set_current_win(current.origin)
  end
end
local function render()
  if not active or not vim.api.nvim_win_is_valid(active.win) then
    return
  end
  local date = active.date
  local rows, positions = M.grid(date)
  local today = os.date("*t")
  local title = os.date("%B %Y", stamp(date))
  local lines =
    { string.rep(" ", math.max(0, math.floor((38 - #title) / 2))) .. title, "", "     Mon Tue Wed Thu Fri Sat Sun" }
  for _, row in ipairs(rows) do
    lines[#lines + 1] = "     " .. table.concat(row, " ")
  end
  while #lines < 9 do
    lines[#lines + 1] = ""
  end
  vim.list_extend(
    lines,
    { "", "  h/l day  j/k week  [/] month", "  t today  Enter journal  q close", "  Underlined dates have a journal" }
  )
  vim.bo[active.buf].modifiable = true
  vim.api.nvim_buf_set_lines(active.buf, 0, -1, false, lines)
  vim.bo[active.buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(active.buf, ns, 0, -1)
  vim.api.nvim_buf_set_extmark(active.buf, ns, 0, 0, { end_col = #lines[1], hl_group = "Title" })
  vim.api.nvim_buf_set_extmark(active.buf, ns, 2, 0, { end_col = #lines[3], hl_group = "Comment" })
  for row = 10, #lines - 1 do
    vim.api.nvim_buf_set_extmark(active.buf, ns, row, 0, { end_col = #lines[row + 1], hl_group = "Comment" })
  end
  local notes = Obsidian.opts.daily_notes
  local folder = vim.fs.joinpath(tostring(Obsidian.dir), notes.folder or "")
  active.positions = {}
  for day, pos in pairs(positions) do
    local row, col = pos.row + 2, pos.col + 5
    active.positions[day] = { row = row + 1, col = col }
    local timestamp = stamp({ year = date.year, month = date.month, day = day })
    local filename = require("obsidian.date").format(timestamp, notes.date_format) .. ".md"
    local existing = vim.uv.fs_stat(vim.fs.joinpath(folder, filename)) ~= nil
    local is_today = today.year == date.year and today.month == date.month and today.day == day
    local attrs = { fg = require("kuro.theme").fg }
    if is_today then
      attrs.fg = require("kuro.theme").gold
      attrs.bold = true
    end
    if existing then
      attrs.underline = true
    end
    if day == date.day then
      attrs.bg = require("kuro.theme").selection
      attrs.bold = true
    end
    local group = "KuroCalendarDay" .. day
    vim.api.nvim_set_hl(0, group, attrs)
    vim.api.nvim_buf_set_extmark(active.buf, ns, row, col, { end_col = col + 2, hl_group = group })
  end
  local selected = active.positions[date.day]
  vim.api.nvim_win_set_cursor(active.win, { selected.row, selected.col })
end
local function move(days, months)
  if not active then
    return
  end
  active.date = months and M.shift_months(active.date, months) or M.shift_days(active.date, days)
  render()
end
function M.open()
  if active and vim.api.nvim_win_is_valid(active.win) then
    M.close()
    return
  end
  if vim.o.columns < 42 or vim.o.lines < 17 then
    vim.notify("The calendar needs at least 42 columns and 17 rows.")
    return
  end
  require("lazy").load({ plugins = { "obsidian.nvim" } })
  if not Obsidian or Obsidian._config_error then
    return
  end
  local origin = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "kuro_calendar"
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = 38,
    height = 13,
    row = math.max(0, math.floor((vim.o.lines - 15) / 2)),
    col = math.floor((vim.o.columns - 40) / 2),
    border = "rounded",
    title = " 暦 / Calendar ",
    title_pos = "center",
    style = "minimal",
  })
  active = { buf = buf, win = win, origin = origin, date = os.date("*t") }
  vim.wo[win].wrap = false
  vim.wo[win].cursorline = false
  local function map(keys, fn, desc)
    for _, key in ipairs(keys) do
      vim.keymap.set("n", key, fn, { buffer = buf, silent = true, desc = desc })
    end
  end
  map({ "q", "<Esc>" }, M.close, "Close calendar")
  map({ "h", "<Left>" }, function()
    move(-1)
  end, "Previous day")
  map({ "l", "<Right>" }, function()
    move(1)
  end, "Next day")
  map({ "k", "<Up>" }, function()
    move(-7)
  end, "Previous week")
  map({ "j", "<Down>" }, function()
    move(7)
  end, "Next week")
  map({ "[", "H", "<PageUp>" }, function()
    move(0, -1)
  end, "Previous month")
  map({ "]", "L", "<PageDown>" }, function()
    move(0, 1)
  end, "Next month")
  map({ "t" }, function()
    active.date = os.date("*t")
    render()
  end, "Jump to today")
  map({ "<CR>" }, function()
    local selected = string.format("%04d-%02d-%02d", active.date.year, active.date.month, active.date.day)
    M.close()
    vim.cmd.Obsidian({ args = { "today", selected } })
  end, "Open selected daily journal")
  map({ "<LeftMouse>" }, function()
    local mouse = vim.fn.getmousepos()
    if mouse.winid ~= win then
      return
    end
    for day, pos in pairs(active.positions) do
      if mouse.line == pos.row and mouse.column >= pos.col + 1 and mouse.column <= pos.col + 2 then
        active.date.day = day
        render()
        break
      end
    end
  end, "Select calendar date")
  local colors = vim.api.nvim_create_autocmd("ColorScheme", {
    callback = function()
      vim.schedule(render)
    end,
  })
  vim.api.nvim_create_autocmd("WinClosed", {
    pattern = tostring(win),
    once = true,
    callback = function()
      vim.api.nvim_del_autocmd(colors)
      if active and active.win == win then
        active = nil
      end
    end,
  })
  render()
  return win
end
return M
