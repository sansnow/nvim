local api = vim.api
local M = {}
local ns = api.nvim_create_namespace("striver")
M.level = { basic = "DiagnosticOk", core = "DiagnosticWarn", pro = "DiagnosticError", lesson = "DiagnosticInfo" }

function M.numbers()
  vim.wo.number = true
  vim.wo.relativenumber = true
  vim.wo.numberwidth = 4
  vim.wo.cursorline = true
  vim.wo.cursorlineopt = "both"
end

function M.tab(name)
  vim.cmd.tabnew()
  local buf = api.nvim_get_current_buf()
  vim.bo.buftype = "nofile"
  vim.bo.bufhidden = "wipe"
  vim.bo.buflisted = false
  vim.bo.swapfile = false
  vim.bo.modeline = false
  vim.bo.undolevels = -1
  vim.bo.filetype = "striver"
  api.nvim_buf_set_name(buf, "striver://" .. name .. "/" .. buf)
  M.numbers()
  vim.wo.signcolumn = "no"
  vim.wo.foldcolumn = "0"
  vim.wo.foldenable = false
  vim.wo.wrap = true
  vim.wo.linebreak = true
  vim.wo.breakindent = true
  vim.wo.colorcolumn = ""
  vim.wo.scrolloff = 3
  vim.wo.list = false
  vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = buf, desc = "Close practice view" })
  return buf
end

function M.page(buf)
  local lines, marks = {}, {}
  local function line(text, hl)
    local parts = type(text) == "table" and text or { { text, hl } }
    local full = ""
    for _, part in ipairs(parts) do
      if part[2] and #part[1] > 0 then
        marks[#marks + 1] = { #lines, #full, #full + #part[1], part[2] }
      end
      full = full .. part[1]
    end
    lines[#lines + 1] = full
    return #lines
  end
  local function draw()
    vim.bo[buf].modifiable = true
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for _, mark in ipairs(marks) do
      api.nvim_buf_set_extmark(buf, ns, mark[1], mark[2], { end_col = mark[3], hl_group = mark[4] })
    end
  end
  return line, draw
end

-- Parse just the reference code. The prompt and explanation stay plain text.
function M.paint_code(buf, language, code, offset)
  local lang = language == "csharp" and "c_sharp" or language
  local parser = vim.treesitter.get_string_parser(code, lang)
  local query = vim.treesitter.query.get(lang, "highlights")
  if not parser or not query then
    return
  end
  for id, node in query:iter_captures(parser:parse()[1]:root(), code) do
    local row, col, last, finish = node:range()
    if last == row then
      api.nvim_buf_set_extmark(buf, ns, offset + row, col + 2, {
        end_col = finish + 2,
        hl_group = "@" .. query.captures[id] .. "." .. lang,
      })
    end
  end
end

function M.progress(count, total, size)
  local blocks = math.max(count > 0 and 1 or 0, math.floor(count * size * 8 / total + 0.5))
  local whole = math.floor(blocks / 8)
  local part = vim.fn.strcharpart(" ▏▎▍▌▋▊▉", blocks % 8, 1)
  local filled = ("█"):rep(whole) .. (blocks % 8 == 0 and "" or part)
  return { filled, "DiagnosticOk" }, { ("─"):rep(size - vim.fn.strchars(filled)), "Comment" }
end

function M.help(lines)
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  local width, height = math.min(56, vim.o.columns - 6), math.min(#lines, vim.o.lines - 5)
  local win = api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    style = "minimal",
    border = "rounded",
    title = "  A2Z   /   Shortcuts  ",
    title_pos = "center",
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2) - 1,
  })
  for _, key in ipairs({ "q", "?", "<Esc>", "<CR>" }) do
    vim.keymap.set("n", key, function()
      api.nvim_win_close(win, true)
    end, { buffer = buf })
  end
end

function M.resources(map)
  local data = require("kuro.striver.data")
  map("v", "Watch video or search YouTube", function(item)
    M.open_url(data.video(item))
  end)
  map("o", "Open original problem or lesson", function(item)
    M.open_url(item.lesson and data.url(item) or data.problem_url(item))
  end)
  map("l", "Practice linked problem in LeetCode", function(item)
    if item.leet then
      require("kuro.striver.leet").open(item.leet)
    else
      vim.notify("No LeetCode problem linked. Press c for local practice.")
    end
  end)
end

function M.open_url(url)
  local _, err = vim.ui.open(url)
  if err then
    vim.notify(err .. "\n" .. url, vim.log.levels.WARN)
  end
end

return M
