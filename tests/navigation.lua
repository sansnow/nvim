-- Real split, help-tag and ripgrep integration; all fixture writes stay in /tmp.
vim.defer_fn(function()
  local results = {}
  local function check(name, fn)
    local ok, err = pcall(fn)
    results[#results + 1] = { name = name, ok = ok, error = not ok and tostring(err) or nil }
    print((ok and "PASS " or "FAIL ") .. name .. (not ok and (": " .. tostring(err)) or ""))
    for _, picker in ipairs(Snacks.picker.get()) do
      picker:close()
    end
    vim.cmd.stopinsert()
  end
  vim.o.columns, vim.o.lines = 180, 50
  local bufs, wins = {}, {}
  vim.cmd.enew()
  for i = 1, 3 do
    if i > 1 then
      vim.cmd(i == 2 and "vnew" or "new")
    end
    bufs[i], wins[i] = vim.api.nvim_get_current_buf(), vim.api.nvim_get_current_win()
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "unsaved " .. i })
  end
  local function assert_buffers()
    for i, win in ipairs(wins) do
      assert(vim.api.nvim_win_is_valid(win), "window was recreated")
      assert(vim.api.nvim_win_get_buf(win) == bufs[i], "buffer moved to another window")
      assert(vim.bo[bufs[i]].modified and vim.api.nvim_buf_get_lines(bufs[i], 0, -1, false)[1] == "unsaved " .. i)
    end
  end
  local function aligned(axis)
    local position = vim.api.nvim_win_get_position(wins[1])[axis]
    for _, win in ipairs(wins) do
      assert(vim.api.nvim_win_get_position(win)[axis] == position)
    end
  end
  check("layout commands flatten nested splits and preserve unsaved buffers/focus", function()
    local focus = vim.api.nvim_get_current_win()
    vim.cmd.KuroLayout("vertical")
    aligned(1)
    assert_buffers()
    assert(vim.api.nvim_get_current_win() == focus)
    vim.cmd.KuroLayout("horizontal")
    aligned(2)
    assert_buffers()
    assert(vim.api.nvim_get_current_win() == focus)
    vim.cmd.KuroLayout()
    aligned(1)
    vim.cmd.KuroLayout()
    aligned(2)
  end)
  check("layout changes exclude floating windows and preserve their focus", function()
    local buf = vim.api.nvim_create_buf(false, true)
    local win = vim.api.nvim_open_win(buf, true, { relative = "editor", row = 2, col = 2, width = 20, height = 3 })
    local before = vim.api.nvim_win_get_config(win)
    vim.cmd.KuroLayout("vertical")
    aligned(1)
    assert(vim.deep_equal(before, vim.api.nvim_win_get_config(win)))
    assert(vim.api.nvim_get_current_win() == win)
    assert_buffers()
    vim.api.nvim_win_close(win, true)
  end)
  check("all local help topics resolve through Neovim's tag index", function()
    for _, topic in ipairs(require("kuro.help").topics()) do
      vim.cmd.KuroHelp(topic)
      assert(vim.bo.filetype == "help")
      assert(vim.api.nvim_buf_get_name(0):match("/doc/kuro%.txt$"))
      local tag = topic == "overview" and "kuro" or "kuro-" .. topic
      local row = vim.api.nvim_win_get_cursor(0)[1]
      assert(vim.api.nvim_buf_get_lines(0, row - 1, row, false)[1]:find("*" .. tag .. "*", 1, true))
    end
    vim.cmd.close()
  end)
  check("new mappings coexist with legacy editing and dashboard shortcuts", function()
    for _, lhs in ipairs({
      " /",
      " sg",
      " sG",
      " sw",
      " sb",
      " sh",
      " sk",
      " sm",
      " sR",
      " sr",
      " hl",
      " hw",
      " wV",
      " wS",
      " wt",
    }) do
      assert(next(vim.fn.maparg(lhs, "n", false, true)), "mapping missing: " .. lhs)
    end
    assert(vim.fn.maparg(" s", "n"):find("%%s/"))
    assert(vim.fn.maparg("<C-j>", "n"):find("cprevious", 1, true))
    local opts = require("lazy.core.plugin").values(require("lazy.core.config").plugins["snacks.nvim"], "opts", false)
    for _, action in ipairs(opts.dashboard.preset.keys) do
      assert(vim.fn.strchars(action.key) == 1, "unexpected dashboard shortcut: " .. action.key)
    end
  end)
  -- Search from a nested file while cwd points outside the repository.
  vim.cmd("silent! only!")
  local root = vim.fn.tempname() .. " repository"
  vim.fn.mkdir(root .. "/src", "p")
  assert(vim.system({ "git", "init", "--quiet", root }):wait().code == 0)
  vim.fn.writefile({ "kuro_search_needle" }, root .. "/root.txt")
  vim.fn.writefile({ "kuro_search_needle" }, root .. "/src/current.txt")
  vim.cmd.edit(root .. "/src/current.txt")
  vim.cmd.cd("/tmp")
  local function grep(picker, count)
    assert(
      vim.wait(1000, function()
        return picker.input.win:valid()
      end, 10),
      "picker did not open"
    )
    picker.input:set("", "kuro_search_needle")
    picker:find()
    assert(
      vim.wait(5000, function()
        return picker:count() == count and not picker:is_active()
      end, 20),
      "wrong grep results: " .. picker:count()
    )
    for item in picker:iter() do
      assert(item.line:find("kuro_search_needle", 1, true))
    end
  end
  check("project grep searches the file's Git root and finds sibling files", function()
    local picker = require("kuro.search").project()
    assert(picker:cwd() == root)
    grep(picker, 2)
  end)
  check("directory grep stays inside the current file's directory", function()
    local picker = require("kuro.search").directory()
    assert(picker:cwd() == root .. "/src")
    grep(picker, 1)
  end)
  check("word grep uses literal search and opens the matching file", function()
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    local picker = require("kuro.search").word()
    assert(picker.opts.regex == false)
    assert(vim.wait(5000, function()
      return picker:count() == 2 and not picker:is_active()
    end, 20))
    picker.list:view(1)
    local file = Snacks.picker.util.path(picker:current())
    picker:action("confirm")
    assert(vim.wait(1000, function()
      return vim.api.nvim_buf_get_name(0) == file
    end, 20))
  end)
  check("search outside a Git repository falls back to cwd", function()
    vim.cmd.enew()
    assert(require("kuro.search").root() == "/tmp")
  end)
  check("no asynchronous editor errors", function()
    vim.wait(100)
    assert(vim.v.errmsg == "", vim.v.errmsg)
  end)
  local failed = 0
  for _, result in ipairs(results) do
    if not result.ok then
      failed = failed + 1
    end
  end
  vim.fn.writefile({ vim.json.encode(results) }, "/tmp/kuro-navigation-results.json")
  vim.cmd(failed == 0 and "qa!" or "cquit " .. failed)
end, 100)
