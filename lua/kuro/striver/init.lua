local api = vim.api
local data = require("kuro.striver.data")
local M = {}
local ns = api.nvim_create_namespace("striver")
local sheet, query, view, daily_target
local views = { "All", "Unfinished", "Review", "Solved", "LeetCode" }

local function tab(name)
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
  vim.wo.number = false
  vim.wo.relativenumber = false
  vim.wo.signcolumn = "no"
  vim.wo.foldcolumn = "0"
  vim.wo.foldenable = false
  vim.wo.wrap = true
  vim.wo.linebreak = true
  vim.wo.breakindent = true
  vim.wo.colorcolumn = ""
  vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = buf, desc = "Close practice view" })
  return buf
end

local function page(buf)
  local lines, marks = {}, {}
  local function line(text, hl)
    lines[#lines + 1] = text
    if hl then
      marks[#marks + 1] = { #lines - 1, hl }
    end
    return #lines
  end
  local function draw()
    vim.bo[buf].modifiable = true
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for _, mark in ipairs(marks) do
      api.nvim_buf_set_extmark(buf, ns, mark[1], 0, { line_hl_group = mark[2] })
    end
  end
  return line, draw
end

local function open_url(url)
  local _, err = vim.ui.open(url)
  if err then
    vim.notify(err .. "\n" .. url, vim.log.levels.WARN)
  end
end

local function resources(map)
  map("v", "Watch video or search YouTube", function(item)
    open_url(data.video(item))
  end)
  map("o", "Open original article or source", function(item)
    open_url(data.url(item))
  end)
  map("l", "Practice linked problem in LeetCode", function(item)
    if item.leet then
      require("kuro.striver.leet").open(item.leet)
    else
      vim.notify("No LeetCode problem linked. Press c for local practice.")
    end
  end)
end

local function reader(item, show_solution, practice)
  local buf = tab(item.slug)
  local article, message, approach, language
  local loading = false
  vim.wo.winbar = "  A2Z   %<c Code    s Solution    L Language    v Video    R Refresh    q Close"

  local solution_line, code_line
  local function render(jump)
    solution_line, code_line = nil, nil
    local line, draw = page(buf)
    local function paragraph(text)
      for _, s in ipairs(vim.split(text:gsub("\r", ""), "\n", { plain = true })) do
        line("  " .. s)
      end
    end
    line(("  %03d   %s    /    %s"):format(item.number, item.topic, item.section), "Comment")
    line("  " .. item.title, "Title")
    line(
      "  c  Code    s  Solution    l  LeetCode    v  "
        .. (item.video and "Video" or "Video search")
        .. "    o  Source    q  Close",
      "Special"
    )
    line("")
    if loading then
      line("  Loading takeUforward…", "Comment")
    end
    if message then
      line("  " .. message, "WarningMsg")
    end
    if article then
      line("  " .. (article.source or "takeUforward") .. (item.lesson and "   /   Lesson" or "   /   Problem"), "Title")
      paragraph(article.prompt)
      if show_solution then
        line("")
        local choice = article.approaches[approach]
        if choice then
          solution_line = line(
            ("  Approach %d of %d    [ ]  Switch    L  Language    s  Hide"):format(approach, #article.approaches),
            "Special"
          )
          paragraph(choice.why)
          line("")
          code_line = line("  " .. language .. "    /    " .. (article.source or "takeUforward"), "Title")
          paragraph(choice.code[language])
        else
          line("  No code in this article. Press o to read the original.", "Comment")
        end
      end
    end
    draw()
    local dest = jump == "code" and code_line or solution_line
    if jump and dest and api.nvim_get_current_buf() == buf then
      api.nvim_win_set_cursor(0, { dest, 0 })
      vim.cmd("normal! zt")
    end
  end

  local function choose(n, jump)
    approach = n
    local choice = article and article.approaches[n]
    if choice and not choice.code[language] then
      language = choice.code.cpp and "cpp" or vim.fn.sort(vim.tbl_keys(choice.code))[1]
    end
    render(jump)
  end

  local function load(refresh)
    if loading then
      return
    end
    loading, message = true, nil
    render()
    data.article(item, refresh, function(result, err)
      if not api.nvim_buf_is_valid(buf) then
        return
      end
      loading, message = false, err
      article = result or article
      choose(article and #article.approaches or 0, show_solution)
    end)
  end

  local function map(key, desc, fn)
    vim.keymap.set("n", key, function()
      fn(item)
    end, { buffer = buf, desc = desc })
  end
  resources(map)
  map("R", "Refresh public article", function()
    load(true)
  end)
  map("s", "Reveal or hide the explanation and solution", function()
    show_solution = not show_solution
    render(show_solution)
    if not show_solution then
      api.nvim_win_set_cursor(0, { 1, 0 })
    end
  end)
  for key, step in pairs({ ["["] = -1, ["]"] = 1 }) do
    map(key, "Cycle solution approaches", function()
      if article and #article.approaches > 0 then
        show_solution = true
        choose((approach - 1 + step) % #article.approaches + 1, true)
      end
    end)
  end
  map("L", "Choose reference language", function()
    local solution = article and article.approaches[approach]
    if not solution then
      return
    end
    vim.ui.select(vim.fn.sort(vim.tbl_keys(solution.code)), { prompt = "Solution language" }, function(lang)
      if lang and api.nvim_buf_is_valid(buf) then
        language, show_solution = lang, true
        render("code")
      end
    end)
  end)
  local function code()
    vim.ui.select(vim.fn.sort(vim.tbl_keys(data.languages)), { prompt = "Practice language" }, function(lang)
      if lang and api.nvim_get_current_buf() == buf then
        language = lang
        choose(approach)
        data.practice(item, lang)
      end
    end)
  end
  map("c", "Open your practice file in a split", code)
  load(false)
  if practice then
    code()
  end
end

local rows = {}
local function selected()
  return rows[vim.fn.line(".")]
end

local function matches(item, row)
  local visible = { true, not row.done, row.star, row.done, item.leet }
  if not visible[view] then
    return false
  end
  local text = table.concat({ item.topic, item.section, item.title, item.level, item.leet or "" }, " "):lower()
  for word in query:lower():gmatch("%S+") do
    if not text:find(word, 1, true) then
      return false
    end
  end
  return true
end

local function render(target, daily)
  local state = data.progress()
  local done, today, total = 0, 0, {}
  local date = os.date("%Y-%m-%d")
  for _, item in ipairs(data.items) do
    local row = state[item.key] or {}
    local topic = total[item.topic] or { size = 0, done = 0 }
    topic.size = topic.size + 1
    if row.done then
      done, topic.done = done + 1, topic.done + 1
      if row.done == date then
        today = today + 1
      end
    end
    total[item.topic] = topic
  end
  local line, draw = page(sheet)
  line(("  STRIVER   /   A2Z      %d / %d complete      %d today"):format(done, #data.items, today), "Title")
  line("  Enter  Read    c  Code    l  LeetCode    v  Video    s  Solution    o  Source", "Special")
  line("  x  Done    *  Review    f  View    F  Filter    [ ]  Topic    R  Sync    q  Close", "Comment")
  line(
    "  "
      .. views[view]
      .. (query ~= "" and "   /   " .. query or "")
      .. "     ·     V video   ? video search   L LeetCode",
    "Comment"
  )
  rows = {}
  local topic, first, cursor
  for _, item in ipairs(data.items) do
    local row = state[item.key] or {}
    if matches(item, row) then
      if item.topic ~= topic then
        topic = item.topic
        local t = total[topic]
        line("")
        line(("  %s   %d / %d"):format(topic, t.done, t.size), "Title")
      end
      local n = line(
        ("  %s%s  %03d  %-6s  %s %s   %s"):format(
          row.done and "[x]" or "[ ]",
          row.star and "*" or " ",
          item.number,
          item.lesson and "lesson" or item.level,
          item.video and "V" or "?",
          item.leet and "L" or " ",
          item.title
        ),
        row.done and "Comment" or row.star and "DiagnosticWarn" or nil
      )
      rows[n] = item
      first = first or n
      if item == target or (daily and not cursor and not row.done and not item.lesson) then
        cursor = n
      end
    end
  end
  if not first then
    line("  No matches. Press F to change the filter or f to change views.", "WarningMsg")
  end
  draw()
  if daily and not cursor then
    vim.notify("All Striver practice problems completed!")
  end
  api.nvim_win_set_cursor(0, { cursor or first or 1, 0 })
  daily_target = daily and rows[cursor] or nil
end

local function setup()
  local function map(key, desc, fn)
    vim.keymap.set("n", key, function()
      fn(selected())
    end, { buffer = sheet, desc = desc })
  end
  local function on_item(key, desc, fn)
    map(key, desc, function(item)
      if item then
        fn(item)
      end
    end)
  end
  resources(on_item)
  on_item("<CR>", "Read problem or lesson", function(item)
    reader(item)
  end)
  on_item("s", "Show explanation and solution", function(item)
    reader(item, true)
  end)
  on_item("c", "Start coding", function(item)
    reader(item, false, true)
  end)
  for key, field in pairs({ x = "done", ["*"] = "star" }) do
    on_item(key, "Toggle " .. field, function(item)
      data.toggle(item, field)
      render(item)
    end)
  end
  map("f", "Choose view", function(item)
    vim.ui.select(views, { prompt = "Striver view" }, function(_, index)
      if index and api.nvim_get_current_buf() == sheet then
        view = index
        render(item)
      end
    end)
  end)
  map("F", "Filter by title, topic, level or LeetCode slug", function()
    vim.ui.input({ prompt = "Striver filter (empty clears) ", default = query }, function(input)
      if input and api.nvim_get_current_buf() == sheet then
        query = input
        render()
      end
    end)
  end)
  for key, step in pairs({ ["["] = -1, ["]"] = 1 }) do
    map(key, "Jump to adjacent topic", function(item)
      for n = vim.fn.line(".") + step, step == 1 and api.nvim_buf_line_count(sheet) or 1, step do
        if rows[n] and (not item or rows[n].topic ~= item.topic) then
          while rows[n - 1] and rows[n - 1].topic == rows[n].topic do
            n = n - 1
          end
          api.nvim_win_set_cursor(0, { n, 0 })
          break
        end
      end
    end)
  end
  map("R", "Sync accepted LeetCode problems", function()
    vim.cmd.StriverSync()
  end)
  map("O", "Open full Striver sheet", function()
    open_url(data.sheet)
  end)
end

function M.refresh()
  local win = sheet and vim.fn.win_findbuf(sheet)[1]
  if not win then
    return
  end
  api.nvim_win_call(win, function()
    local item = selected()
    if daily_target and item == daily_target then
      render(nil, true)
    else
      render(item)
    end
  end)
end

function M.open(filter, daily)
  local win = sheet and vim.fn.win_findbuf(sheet)[1]
  if win then
    api.nvim_set_current_win(win)
  else
    sheet = tab("a2z")
    vim.wo.cursorline = true
    vim.wo.winbar = "  A2Z   %<Enter Read    c Code    l LeetCode    s Solution    x Done    F Filter    q Close"
    setup()
    require("kuro.striver.sync").watch(sheet)
  end
  query, view = filter or "", 1
  render(not daily and selected() or nil, daily)
  require("kuro.striver.sync").run(false)
end

return M
