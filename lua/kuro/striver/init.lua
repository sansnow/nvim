local api = vim.api
local data = require("kuro.striver.data")
local ui = require("kuro.striver.ui")
local M = {}
local sheet, query, view, daily_target
local views = { "All", "Unfinished", "Review", "Solved", "LeetCode" }
local rows, topics = {}, {}
local function selected()
  return rows[vim.fn.line(".")]
end

local function matches(item, row)
  local visible = { true, not row.done, row.star, row.done, item.leet }
  if not visible[view] then
    return false
  end
  if query == "" then
    return true
  end
  local text =
    table.concat({ item.number, item.topic, item.section, item.title, item.level, item.leet or "" }, " "):lower()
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
  topics = {}
  for _, item in ipairs(data.items) do
    local row = state[item.key] or {}
    if not total[item.topic] then
      topics[#topics + 1] = item.topic
      total[item.topic] = { size = 0, done = 0 }
    end
    local topic = total[item.topic]
    topic.size = topic.size + 1
    if row.done then
      done, topic.done = done + 1, topic.done + 1
      if row.done == date then
        today = today + 1
      end
    end
  end
  local line, draw = ui.page(sheet)
  local bar, rest = ui.progress(done, #data.items, 18)
  line({
    { "  STRIVER   /   A2Z     ", "Title" },
    bar,
    rest,
    { ("   %d / %d"):format(done, #data.items), "Number" },
    { ("    %d today"):format(today), "DiagnosticOk" },
  })
  line({
    { "  " .. views[view], "Special" },
    { query ~= "" and "   /   " .. query or "", "String" },
    { "    f View   F Filter   ★ Review   ▶ Video   L LeetCode", "Comment" },
  })
  rows = {}
  local topic, first, cursor, last
  for _, item in ipairs(data.items) do
    local row = state[item.key] or {}
    if matches(item, row) then
      if item.topic ~= topic then
        topic = item.topic
        local t = total[topic]
        local filled, empty = ui.progress(t.done, t.size, 10)
        line("")
        line({ { "  " .. topic .. "   ", "Title" }, filled, empty, { ("   %d/%d"):format(t.done, t.size), "Comment" } })
      end
      local level = item.lesson and "lesson" or item.level
      local n = line({
        { row.done and "  [x]" or "  [ ]", row.done and "DiagnosticOk" or "Comment" },
        { row.star and " ★ " or "   ", "DiagnosticWarn" },
        { ("%03d  "):format(item.number), "Comment" },
        { ("%-6s  "):format(level), ui.level[level] },
        { item.video and "▶ " or "· ", item.video and "Special" or "Comment" },
        { item.leet and "L   " or "    ", "DiagnosticInfo" },
        { item.title, row.done and "Comment" or "Normal" },
      })
      rows[n] = item
      first = first or n
      last = n
      if
        (target and not cursor and item.number >= target.number)
        or (daily and not cursor and not row.done and not item.lesson)
      then
        cursor = n
      end
    end
  end
  if not first then
    line("  No matches. Press Esc to clear filters.", "WarningMsg")
  end
  draw()
  if daily and not cursor then
    vim.notify("All Striver practice problems completed!")
  end
  api.nvim_win_set_cursor(0, { cursor or (target and last) or first or 1, 0 })
  daily_target = daily and rows[cursor] or nil
end

local function move(step, kind)
  local item = selected()
  local state = kind == "pending" and data.progress() or {}
  local start = vim.fn.line(".")
  local count = api.nvim_buf_line_count(sheet)
  for i = 1, count do
    local n = (start - 1 + i * step) % count + 1
    local candidate = rows[n]
    if candidate then
      local new_topic = kind == "topic" and (not item or item.topic ~= candidate.topic)
      local pending = kind == "pending" and not candidate.lesson and not (state[candidate.key] or {}).done
      if new_topic then
        while rows[n - 1] and rows[n - 1].topic == candidate.topic do
          n = n - 1
        end
      end
      if new_topic or pending then
        api.nvim_win_set_cursor(0, { n, 0 })
        vim.cmd("normal! zz")
        return
      end
    end
  end
end

local function jump(item)
  if not item or not api.nvim_buf_is_valid(sheet) then
    return
  end
  M.back()
  query, view = "", 1
  render(item)
  vim.cmd("normal! zz")
end

local function find()
  local state, items = data.progress(), {}
  for _, item in ipairs(data.items) do
    local row = state[item.key] or {}
    items[#items + 1] = {
      text = ("%03d %s  %s  %s"):format(item.number, item.title, item.topic, item.leet or ""),
      label = ("%s %03d  %s"):format(row.done and "✓" or "·", item.number, item.title),
      problem = item,
    }
  end
  Snacks.picker({
    title = "Striver A2Z",
    items = items,
    preview = "none",
    layout = { preset = "select" },
    format = function(entry)
      return { { entry.label, "Normal" }, { "   " .. entry.problem.topic, "Comment" } }
    end,
    confirm = function(picker, entry)
      picker:close()
      if entry then
        vim.schedule(function()
          jump(entry.problem)
        end)
      end
    end,
  })
end

local function reader(item, solution, code)
  require("kuro.striver.reader").open(item, solution, code)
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
  ui.resources(on_item)
  for key, step in pairs({ j = 1, k = -1 }) do
    map(key, "Move between entries", function()
      if vim.v.count > 0 then
        vim.cmd("normal! " .. vim.v.count .. key)
        return
      end
      for n = vim.fn.line(".") + step, step > 0 and api.nvim_buf_line_count(sheet) or 1, step do
        if rows[n] then
          api.nvim_win_set_cursor(0, { n, 0 })
          break
        end
      end
    end)
  end
  map("p", "Find any problem", find)
  map("t", "Jump to topic", function()
    vim.ui.select(topics, { prompt = "Jump to topic" }, function(topic)
      if topic then
        for _, item in ipairs(data.items) do
          if item.topic == topic then
            return jump(item)
          end
        end
      end
    end)
  end)
  map("<Esc>", "Clear filters", function(item)
    query, view = "", 1
    render(item)
  end)
  map("?", "Show sheet shortcuts", function()
    ui.help({
      "  NAVIGATE",
      "  p             Find a problem by name or number",
      "  t   [  ]      Choose a topic / previous / next",
      "  Tab  S-Tab    Next / previous unfinished problem",
      "  f   F   Esc   Choose view / filter / clear",
      "",
      "  PRACTICE",
      "  Enter         Read problem and examples",
      "  c   C         Code / choose language",
      "  x   *         Toggle completion / review",
      "  s   v   o     Solution / video (▶) or search / web",
      "  l   R         Open LeetCode (L) / sync",
      "  O   q         Open sheet website / close",
      "",
      "  ?   Esc       Dismiss help",
    })
  end)
  on_item("C", "Choose language", function(item)
    reader(item, false, "choose")
  end)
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
    map(key, "Jump to adjacent topic", function()
      move(step, "topic")
    end)
  end
  map("<Tab>", "Next unfinished problem", function()
    move(1, "pending")
  end)
  map("<S-Tab>", "Previous unfinished problem", function()
    move(-1, "pending")
  end)
  map("R", "Sync accepted LeetCode problems", function()
    vim.cmd.StriverSync()
  end)
  map("O", "Open full Striver sheet", function()
    ui.open_url(data.sheet)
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

function M.back()
  local win = sheet and vim.fn.win_findbuf(sheet)[1]
  if win then
    api.nvim_set_current_win(win)
  else
    M.open()
  end
end

function M.toggle(item, field)
  local state = data.toggle(item, field)
  M.refresh()
  vim.notify(item.title .. (state[item.key][field] and " · " .. field or " · cleared"))
end

function M.open(filter, daily)
  local win = sheet and vim.fn.win_findbuf(sheet)[1]
  if win then
    api.nvim_set_current_win(win)
  else
    sheet = ui.tab("a2z")
    vim.wo.winbar = " %#Title#A2Z%*  p Find  t Topic  Tab Next  Enter Read  c Code  x Done  ? Keys  q Close"
    setup()
    require("kuro.striver.sync").watch(sheet)
  end
  query, view = filter or "", 1
  render(not daily and query == "" and selected() or nil, daily)
  require("kuro.striver.sync").run(false)
end

return M
