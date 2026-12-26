local api = vim.api
local ui = require("kuro.striver.ui")
local data = require("kuro.striver.data")
local practice = require("kuro.striver.practice")
local M = {}
local readers = {}

local function paragraph(line, text)
  for _, s in ipairs(vim.split(text:gsub("\r", ""), "\n", { plain = true })) do
    local label, value = s:match("^(%a+):%s*(.*)$")
    if label == "Input" or label == "Output" or label == "Explanation" then
      line({ { "  " .. label .. "   ", "Special" }, { value, label == "Explanation" and "Normal" or "String" } })
    elseif #s < 80 and (s:match("^%u[%a ]+%?$") or s:match("^%a+ Approach") or s == "Algorithm") then
      line("  " .. s, "Title")
    else
      line("  " .. s)
    end
  end
end

function M.open(item, solution, code)
  local old = readers[item.key]
  if old and api.nvim_win_is_valid(old.win) and api.nvim_win_get_buf(old.win) == old.buf then
    api.nvim_set_current_win(old.win)
    if code then
      old.code(code)
    else
      old.show(solution and "why" or "prompt")
    end
    return
  end
  local buf = ui.tab(item.slug)
  local win = api.nvim_get_current_win()
  local problem, article, problem_err, solution_err
  local pending, fetching, waiting, approach, lang, mode
  local anchors = {}
  lang = practice.last
  local function render(jump)
    anchors = {}
    local line, draw = ui.page(buf)
    local progress = data.progress()[item.key] or {}
    local level = item.lesson and "lesson" or item.level
    line({ { ("  %03d    "):format(item.number), "Number" }, { item.topic .. "   /   " .. item.section, "Comment" } })
    line({
      { "  " .. item.title, "Title" },
      { "    " .. level, ui.level[level] },
      { progress.done and "    ✓ Done" or "", "DiagnosticOk" },
      { progress.star and "  ★" or "", "DiagnosticWarn" },
    })
    line("")
    local function heading(key, label)
      anchors[key] = line("  ──  " .. label, "Title")
    end
    if pending then
      line("  Loading problem…", "Comment")
    end
    if problem_err and not problem then
      line("  " .. problem_err, "WarningMsg")
    end
    if problem then
      heading("prompt", item.lesson and "Lesson" or "Problem")
      paragraph(line, problem.prompt)
      for n, example in ipairs(problem.examples or {}) do
        line("")
        heading("example" .. n, "Example " .. n)
        paragraph(line, (example:gsub("\n+", "\n"):gsub("Explanation:\n", "Explanation: ")))
      end
      if problem.constraints and problem.constraints ~= "" then
        line("")
        heading("constraints", "Constraints")
        paragraph(line, problem.constraints)
      end
    end
    local body
    if mode ~= "prompt" then
      line("")
      local choice = article and article.approaches[approach]
      if fetching then
        heading("why", "Loading explanation…")
      elseif choice then
        heading(
          "why",
          ("Approach %d of %d   ·   %s"):format(approach, #article.approaches, article.source or "takeUforward")
        )
        paragraph(line, choice.why)
        line("")
        heading("code", lang .. "   ·   L  language    [ ]  approach")
        body = choice.code[lang]:gsub("\r", "")
        for _, s in ipairs(vim.split(body, "\n", { plain = true })) do
          line("  " .. s)
        end
      else
        heading("why", solution_err or "No reference code here. Press o to open the source.")
      end
    end
    draw()
    if body then
      pcall(ui.paint_code, buf, lang, body, anchors.code)
    end
    if jump and api.nvim_get_current_win() == win then
      local row = jump == "prompt" and 1 or anchors[jump] or anchors.why or 1
      api.nvim_win_set_cursor(win, { row, 0 })
      vim.cmd("normal! zt")
    end
  end

  local function choose(n)
    approach = n
    local choice = article and article.approaches[n]
    if choice and not choice.code[lang] then
      lang = choice.code.cpp and "cpp" or vim.fn.sort(vim.tbl_keys(choice.code))[1]
    end
    render(mode)
  end
  local function show(next_mode, refresh)
    mode = next_mode
    if mode == "prompt" or article and not refresh or fetching then
      return render(mode)
    end
    fetching = true
    render()
    data.article(item, refresh, function(result, err)
      if not api.nvim_buf_is_valid(buf) then
        return
      end
      fetching, article, solution_err = false, result, err
      choose(article and #article.approaches or 0)
    end)
  end
  local function load(refresh)
    if pending then
      return
    end
    pending = true
    render()
    data.problem(item, refresh, function(value, err)
      if not api.nvim_buf_is_valid(buf) then
        return
      end
      pending, problem, problem_err = false, value, err
      if value and value.approaches and not article then
        article = value
        choose(#article.approaches)
      else
        render(mode)
      end
      if waiting and api.nvim_get_current_win() == win then
        practice.open(item, problem, waiting, buf)
      end
      waiting = nil
    end)
  end
  local function start(force)
    if item.lesson then
      return vim.notify("This is a lesson. Choose a practice problem to code.")
    end
    practice.select(force == "choose", function(language)
      if api.nvim_get_current_win() ~= win or not api.nvim_buf_is_valid(buf) then
        return
      end
      if not article or not article.approaches[approach] or article.approaches[approach].code[language] then
        lang = language
        render()
      end
      if pending and not practice.exists(item, language) then
        waiting = language
        return
      end
      practice.open(item, problem, language, buf)
    end)
  end

  local function map(key, desc, fn)
    vim.keymap.set("n", key, function()
      fn(item)
    end, { buffer = buf, desc = desc })
  end
  ui.resources(map)
  map("O", "Open the public editorial", function()
    ui.open_url(data.url(item))
  end)
  map("R", "Refresh problem and visible solution", function()
    load(true)
    if mode ~= "prompt" then
      show(mode, true)
    end
  end)
  map("c", "Code or resume", function()
    start()
  end)
  map("C", "Choose practice language", function()
    start("choose")
  end)
  map("s", "Reveal or hide solution", function()
    show(mode == "prompt" and "why" or "prompt")
  end)
  map("a", "Jump to answer code", function()
    show("code")
  end)
  map("e", "Jump to examples", function()
    local row = anchors.example1
    if row then
      api.nvim_win_set_cursor(win, { row, 0 })
      vim.cmd("normal! zt")
    end
  end)
  map("b", "Back to sheet", function()
    require("kuro.striver").back()
  end)
  for key, field in pairs({ x = "done", ["*"] = "star" }) do
    map(key, "Toggle " .. field, function()
      require("kuro.striver").toggle(item, field)
      render()
    end)
  end
  for key, step in pairs({ ["["] = -1, ["]"] = 1 }) do
    map(key, "Switch approach", function()
      if not article then
        return show("why")
      end
      if #article.approaches > 0 then
        mode = "why"
        choose((approach - 1 + step) % #article.approaches + 1)
      end
    end)
  end
  map("L", "Choose reference language", function()
    local choice = article and article.approaches[approach]
    if not choice then
      return show("code")
    end
    vim.ui.select(vim.fn.sort(vim.tbl_keys(choice.code)), { prompt = "Solution language" }, function(language)
      if language and api.nvim_buf_is_valid(buf) then
        lang = language
        show("code")
      end
    end)
  end)
  map("?", "Show reader shortcuts", function()
    ui.help({
      "  READ",
      "  e   gg       Examples / problem",
      "  v   o        Video or search / original problem",
      "  O            Public editorial",
      "  c   C        Code / switch language",
      "  l            Open linked LeetCode problem",
      "",
      "  REVIEW",
      "  s   a        Explanation / jump to code",
      "  L   [ ]      Reference language / approach",
      "  x   *        Complete / mark for review",
      "  R            Refresh from takeUforward",
      "  b   q        Return to sheet / close prompt",
      "",
      "  IN YOUR CODE",
      "  ,p  ,s       Focus problem / toggle solution",
      "  ,x  ,b       Toggle completion / back to sheet",
    })
  end)
  readers[item.key] = { buf = buf, win = win, code = start, show = show }
  api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      readers[item.key] = nil
    end,
  })
  vim.wo.scrolloff = 0
  vim.wo.winbar = " %#Title#A2Z%*  c Code  s Explain  a Answer  b Back  ? Keys"
  mode = "prompt"
  load(false)
  if solution then
    show("why")
  end
  if code then
    start(code)
  end
end

return M
