-- Calendar and dashboard integration checks; creates only a temporary notes vault.
vim.defer_fn(function()
  local results = {}
  local function check(name, fn)
    local ok, err = pcall(fn)
    results[#results + 1] = { name = name, ok = ok, error = not ok and tostring(err) or nil }
    if require("lazy.core.config").headless() then
      print((ok and "PASS " or "FAIL ") .. name .. (not ok and (": " .. tostring(err)) or ""))
    end
  end
  local calendar = require("kuro.calendar")
  local root = vim.fn.tempname() .. " calendar vault"
  for _, folder in ipairs({ ".obsidian", "Journals", "templates" }) do
    vim.fn.mkdir(root .. "/" .. folder, "p")
  end
  vim.env.OBSIDIAN_VAULT = root
  vim.fn.writefile({ '{"folder":"Journals","format":"YYYY-MM-DD"}' }, root .. "/.obsidian/daily-notes.json")
  local today = os.date("*t")
  local today_file = root .. "/Journals/" .. os.date("%Y-%m-%d") .. ".md"
  vim.fn.writefile({ "# Existing journal" }, today_file)
  local function key(lhs)
    local mapping = vim.fn.maparg(lhs, "n", false, true)
    assert(mapping.callback, "calendar key missing: " .. lhs)
    mapping.callback()
  end
  local function selected_day()
    local pos = vim.api.nvim_win_get_cursor(0)
    return tonumber(vim.api.nvim_get_current_line():sub(pos[2] + 1, pos[2] + 2))
  end
  check("Gregorian calendar handles leap years and year/month boundaries", function()
    assert(calendar.days_in_month(2024, 2) == 29)
    assert(calendar.days_in_month(2023, 2) == 28)
    assert(calendar.days_in_month(1900, 2) == 28)
    assert(calendar.days_in_month(2000, 2) == 29)
    local next_year = calendar.shift_days({ year = 2026, month = 12, day = 31 }, 1)
    assert(next_year.year == 2027 and next_year.month == 1 and next_year.day == 1)
    local feb = calendar.shift_months({ year = 2024, month = 1, day = 31 }, 1)
    assert(feb.year == 2024 and feb.month == 2 and feb.day == 29)
    local rows, positions = calendar.grid({ year = 2026, month = 11, day = 1 })
    assert(#rows == 6 and positions[1].row == 1 and positions[1].col == 24, "November 2026 starts on Sunday")
    local _, leap = calendar.grid({ year = 2024, month = 2, day = 29 })
    assert(leap[29] and not leap[30])
  end)
  check("calendar opens a themed float on today and marks existing journals", function()
    vim.cmd.KuroCalendar()
    assert(vim.bo.filetype == "kuro_calendar")
    assert(vim.api.nvim_win_get_config(0).relative == "editor")
    assert(selected_day() == today.day)
    local group = vim.api.nvim_get_hl(0, { name = "KuroCalendarDay" .. today.day, link = false })
    assert(group.underline and group.bold, "today's existing journal is not marked")
    assert(group.bg == tonumber(require("kuro.theme").selection:sub(2), 16))
  end)
  check("calendar day/week/month keys navigate and today resets selection", function()
    key("l")
    assert(selected_day() == calendar.shift_days(today, 1).day)
    key("h")
    assert(selected_day() == today.day)
    key("j")
    assert(selected_day() == calendar.shift_days(today, 7).day)
    key("k")
    assert(selected_day() == today.day)
    key("]")
    local next_month = calendar.shift_months(today, 1)
    local title = vim.api.nvim_buf_get_lines(0, 0, 1, false)[1]
    assert(
      title:find(
        os.date("%B %Y", os.time({ year = next_month.year, month = next_month.month, day = 1, hour = 12 })),
        1,
        true
      )
    )
    key("[")
    key("t")
    assert(selected_day() == today.day)
  end)
  check("calendar Enter opens the selected journal using the planning template", function()
    key("l")
    local target = calendar.shift_days(today, 1)
    local filename = string.format("%04d-%02d-%02d.md", target.year, target.month, target.day)
    key("<CR>")
    assert(vim.wait(3000, function()
      return vim.api.nvim_buf_get_name(0) == root .. "/Journals/" .. filename
    end, 30))
    assert(vim.uv.fs_stat(root .. "/Journals/" .. filename))
    assert(table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n"):find("## Focus", 1, true))
    assert(vim.fn.readfile(today_file)[1] == "# Existing journal")
  end)
  check("calendar follows theme changes, closes cleanly, and toggles", function()
    local origin = vim.api.nvim_get_current_win()
    vim.cmd.KuroCalendar()
    require("kuro.theme").apply("paper", false)
    assert(vim.wait(1000, function()
      return vim.api.nvim_get_hl(0, { name = "KuroCalendarDay" .. today.day, link = false }).fg
        == tonumber(require("kuro.theme").gold:sub(2), 16)
    end, 30))
    key("q")
    assert(vim.api.nvim_get_current_win() == origin)
    vim.cmd.KuroCalendar()
    assert(vim.bo.filetype == "kuro_calendar")
    vim.cmd.KuroCalendar()
    assert(vim.api.nvim_get_current_win() == origin)
    require("kuro.theme").apply("kuro", false)
  end)
  local config = Snacks.config.get("dashboard")
  local keys = {}
  check("dashboard exposes unique calendar / plugin / recent / new-file shortcuts", function()
    for _, item in ipairs(config.preset.keys) do
      assert(not keys[item.key], "duplicate key: " .. item.key)
      keys[item.key] = item
    end
    assert(keys.a and keys.l and keys.r and keys.e)
    assert(#config.preset.keys == 12)
    local build = require("kuro.dashboard").setup()
    for _, size in ipairs({ { 80, 24 }, { 80, 20 }, { 120, 40 }, { 120, 46 } }) do
      vim.o.columns, vim.o.lines = size[1], size[2]
      local sections = build({ opts = config })
      if sections[1].header then
        local art = vim.split(sections[1].header, "\n", { plain = true })
        assert(#art + #config.preset.keys + (size[2] >= 36 and 7 or 3) <= size[2] - 1, "dashboard would clip")
      end
    end
  end)
  check("dashboard shortcuts open the calendar, recent picker, Lazy, and an empty buffer", function()
    local function run(item)
      if type(item.action) == "function" then
        item.action()
      else
        vim.cmd(item.action:sub(2))
      end
    end
    run(keys.a)
    assert(vim.bo.filetype == "kuro_calendar")
    calendar.close()
    vim.v.oldfiles = { today_file }
    run(keys.r)
    local picker
    assert(
      vim.wait(3000, function()
        picker = Snacks.picker.get({ source = "recent" })[1]
        return picker ~= nil
      end, 30),
      "recent-files picker did not open"
    )
    assert(picker:current().file == today_file, "recent-file entry missing")
    picker:close()
    run(keys.l)
    if not require("lazy.core.config").headless() then
      assert(
        vim.wait(2000, function()
          return vim.bo.filetype == "lazy"
        end, 30),
        "plugin manager did not open"
      )
      vim.cmd.close()
    end
    run(keys.e)
    vim.cmd.stopinsert()
    assert(vim.api.nvim_buf_get_name(0) == "" and vim.bo.buftype == "")
    assert(vim.api.nvim_buf_line_count(0) == 1 and vim.api.nvim_get_current_line() == "")
  end)
  check("no startup or scheduled errors", function()
    assert(vim.v.errmsg == "", vim.v.errmsg)
  end)
  calendar.close()
  for _, picker in ipairs(Snacks.picker.get()) do
    picker:close()
  end
  local failed = 0
  for _, result in ipairs(results) do
    if not result.ok then
      failed = failed + 1
    end
  end
  vim.fn.writefile({ vim.json.encode(results) }, "/tmp/kuro-calendar-results.json")
  vim.cmd(failed == 0 and "qa!" or "cquit " .. failed)
end, 100)
