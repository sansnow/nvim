-- Actual Snacks picker integration. Use a temporary XDG_STATE_HOME (see README).
local run = coroutine.wrap(function()
  local function allow_input(ms)
    local thread = coroutine.running()
    vim.defer_fn(function()
      local ok, err = coroutine.resume(thread)
      if not ok then
        print(err)
        vim.cmd("cquit 1")
      end
    end, ms)
    coroutine.yield()
  end
  local results = {}
  local function check(name, fn)
    local ok, err = pcall(fn)
    results[#results + 1] = { name = name, ok = ok, error = not ok and tostring(err) or nil }
    print((ok and "PASS " or "FAIL ") .. name .. (not ok and (": " .. tostring(err)) or ""))
  end
  local theme = require("kuro.theme")
  local state_file = vim.fn.stdpath("state") .. "/kuro/theme.json"
  local function saved()
    return table.concat(vim.fn.readfile(state_file), "\n")
  end
  local function wait_for(name)
    assert(
      vim.wait(3000, function()
        return vim.g.kuro_theme == name
      end, 20),
      "did not preview " .. name
    )
  end
  local function open()
    local picker = theme.pick()
    assert(
      vim.wait(3000, function()
        return picker.shown and picker.list:count() == #theme.choices
      end, 20),
      "theme picker did not open"
    )
    return picker
  end
  theme.apply("paper")
  theme.apply("kuro")
  local before, mousemove = saved(), vim.o.mousemoveevent
  local picker
  check("all theme rows render eight right-aligned palette swatches", function()
    picker = open()
    for item in picker:iter() do
      assert(#item.theme_colors == 8, item.theme_name)
      local _, marks = picker.list:format(item)
      local found = false
      for _, mark in ipairs(marks) do
        if mark.virt_text_pos == "right_align" then
          found = true
          assert(#mark.virt_text == 8)
          for i, chunk in ipairs(mark.virt_text) do
            assert(chunk[1] == "██")
            local actual = vim.api.nvim_get_hl(0, { name = chunk[2], link = false })
            assert(actual.fg == tonumber(item.theme_colors[i]:sub(2), 16), item.theme_name .. " swatch color")
          end
        end
      end
      assert(found, item.theme_name .. " missing color strip")
    end
  end)
  check("keyboard selection previews without writing saved preferences", function()
    picker.list:view(2)
    wait_for("sumi")
    assert(vim.api.nvim_get_hl(0, { name = "Normal", link = false }).bg == 0x101319)
    local cursor = vim.api.nvim_get_hl(0, { name = "SnacksPickerListCursorLine", link = false })
    local normal = vim.api.nvim_get_hl(0, { name = "NormalFloat", link = false })
    assert(cursor.bg ~= normal.bg, "highlighted row blends into the picker")
    assert(saved() == before, "browsing saved a theme")
    assert(theme.pick() == picker, "opened duplicate picker")
  end)
  check("Paradise previews its upstream colors without changing preferences", function()
    for index, item in ipairs(theme.choices) do
      if item.name == "paradise" then
        picker.list:view(index)
        break
      end
    end
    wait_for("paradise")
    assert(vim.api.nvim_get_hl(0, { name = "Normal", link = false }).bg == 0x151515)
    assert(vim.api.nvim_get_hl(0, { name = "Function", link = false }).fg == 0x8da3b9)
    assert(vim.api.nvim_get_hl(0, { name = "String", link = false }).fg == 0x8c977d)
    assert(saved() == before)
  end)
  check("light preview preserves all rows' palette colors", function()
    picker.list:view(4)
    wait_for("paper")
    assert(vim.o.background == "light")
    for item in picker:iter() do
      for i, group in ipairs(item.theme_swatch_groups) do
        local actual = vim.api.nvim_get_hl(0, { name = group, link = false })
        assert(actual.fg == tonumber(item.theme_colors[i]:sub(2), 16), "swatch lost after ColorScheme")
      end
    end
    assert(saved() == before)
  end)
  check("mouse hover previews the row under the pointer", function()
    local pos = vim.api.nvim_win_get_position(picker.list.win.win)
    local row = picker.list:idx2row(3)
    vim.api.nvim_input_mouse("move", "", "", 0, pos[1] + row - 1, pos[2] + 3)
    allow_input(150)
    wait_for("moss")
    assert(picker:current().theme_name == "moss")
    assert(saved() == before)
  end)
  check("cancel restores original theme and cancels pending previews", function()
    picker.list:view(5)
    picker:action("cancel")
    wait_for("kuro")
    vim.wait(150)
    assert(vim.g.kuro_theme == "kuro", "late preview ran after close")
    assert(saved() == before)
    assert(vim.o.mousemoveevent == mousemove)
    -- Previewing Moss must not replace the remembered dark theme.
    theme.toggle()
    assert(vim.g.kuro_theme == "paper")
    theme.toggle()
    assert(vim.g.kuro_theme == "kuro")
  end)
  check("Enter saves only the confirmed theme", function()
    before = saved()
    picker = open()
    picker.list:view(13)
    wait_for("everforest-light")
    assert(saved() == before)
    picker:action("confirm")
    assert(picker.closed)
    vim.wait(150)
    local value = vim.json.decode(saved())
    assert(value.current == "everforest-light")
    assert(value.last_dark == "kuro" and value.last_light == "everforest-light")
    assert(vim.g.kuro_theme == "everforest-light" and vim.o.background == "light")
    assert(vim.o.mousemoveevent == mousemove)
  end)
  check("Escape cancels directly from the search input", function()
    picker = open()
    picker.list:view(2)
    wait_for("sumi")
    vim.api.nvim_input(vim.api.nvim_replace_termcodes("<Esc>", true, false, true))
    allow_input(150)
    assert(
      vim.wait(3000, function()
        return picker.closed
      end, 20),
      "Escape did not close picker"
    )
    wait_for("everforest-light")
    assert(vim.json.decode(saved()).current == "everforest-light")
  end)
  check("no scheduled or picker errors", function()
    assert(vim.v.errmsg == "", vim.v.errmsg)
  end)
  if picker and not picker.closed then
    picker:close()
  end
  local failed = 0
  for _, result in ipairs(results) do
    if not result.ok then
      failed = failed + 1
    end
  end
  vim.fn.writefile({ vim.json.encode(results) }, "/tmp/kuro-theme-picker-results.json")
  vim.cmd(failed == 0 and "qa!" or "cquit " .. failed)
end)
vim.defer_fn(run, 100)
