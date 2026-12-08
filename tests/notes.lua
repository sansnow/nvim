-- Integration checks with a temporary Obsidian vault. Never edits the real vault.
vim.defer_fn(function()
  local results = {}
  local function check(name, fn)
    local ok, err = pcall(fn)
    results[#results + 1] = { name = name, ok = ok, error = not ok and tostring(err) or nil }
    print((ok and "PASS " or "FAIL ") .. name .. (not ok and (": " .. tostring(err)) or ""))
  end
  local root = vim.fn.tempname() .. " kuro vault"
  for _, folder in ipairs({ ".obsidian", "templates", ".trash", "Journals" }) do
    vim.fn.mkdir(root .. "/" .. folder, "p")
  end
  vim.env.OBSIDIAN_VAULT = root
  vim.fn.writefile({ '{"folder":"Journals"}' }, root .. "/.obsidian/daily-notes.json")
  vim.fn.writefile(
    { "# Original", "", "[[target]]", "", "- [ ] a todo", "- [-] ongoing", "- [x] finished" },
    root .. "/original.md"
  )
  vim.fn.writefile({ "# Target", "", "A linked note." }, root .. "/target.md")
  check("Obsidian respects vault settings and initializes its LSP", function()
    vim.cmd.edit(root .. "/original.md")
    assert(Obsidian and not Obsidian._config_error, tostring(Obsidian and Obsidian._config_error))
    assert(tostring(Obsidian.dir) == root, tostring(Obsidian.dir))
    assert(Obsidian.opts.daily_notes.folder == "Journals")
    assert(not Obsidian.opts.ui.enable)
    assert(vim.b.kuro_format_on_save == false)
    assert(
      vim.wait(4000, function()
        local client = vim.lsp.get_clients({ name = "obsidian-ls", bufnr = 0 })[1]
        return client and client.initialized
      end, 30),
      "Obsidian LSP did not attach"
    )
  end)
  check("wiki links navigate to the target note", function()
    vim.api.nvim_win_set_cursor(0, { 3, 3 })
    vim.cmd("Obsidian follow_link")
    assert(vim.wait(3000, function()
      return vim.api.nvim_buf_get_name(0) == root .. "/target.md"
    end, 30))
  end)
  check("daily notes use the bundled planning template", function()
    vim.cmd("Obsidian today")
    assert(vim.wait(3000, function()
      return vim.api.nvim_buf_get_name(0):find("/Journals/", 1, true) ~= nil
    end, 30))
    local text = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    for _, line in ipairs(vim.fn.readfile(vim.fn.stdpath("config") .. "/assets/templates/daily.md")) do
      if line ~= "" and not line:find("{{", 1, true) then
        assert(text:find(line, 1, true), "missing daily template line: " .. line)
      end
    end
    assert(not text:find("{{", 1, true), "template variables were not expanded")
    assert(vim.uv.fs_stat(vim.api.nvim_buf_get_name(0)))
  end)
  check("new notes have readable filenames and no injected frontmatter", function()
    vim.cmd("Obsidian new Quiet Thought")
    assert(vim.wait(3000, function()
      return vim.api.nvim_buf_get_name(0) == root .. "/quiet-thought.md"
    end, 30))
    assert(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] ~= "---")
    assert(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1]:match("^# "), "new note heading missing")
    vim.cmd.write()
  end)
  check("checkbox cycle preserves numbered lists and indentation", function()
    vim.cmd.edit(root .. "/original.md")
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "  1. [ ] numbered task", "```md", "- [ ] example", "```" })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    for _, expected in ipairs({ "-", "x", " " }) do
      require("kuro.tasks").toggle()
      assert(vim.api.nvim_get_current_line() == "  1. [" .. expected .. "] numbered task")
    end
    vim.api.nvim_win_set_cursor(0, { 3, 0 })
    require("kuro.tasks").toggle()
    assert(vim.api.nvim_get_current_line() == "- [ ] example", "changed fenced code")
    vim.api.nvim_buf_set_lines(
      0,
      0,
      -1,
      false,
      { "# Agenda", "", "- [-] unsaved ongoing", "- [ ] unsaved todo", "- [x] done" }
    )
  end)
  check("agenda ignores examples / templates / completed tasks and includes unsaved changes", function()
    vim.fn.writefile(
      { "---", "tasks:", "  - [ ] metadata", "---", "", "```md", "- [ ] example", "```", "", "- [ ] actual task" },
      root .. "/agenda.md"
    )
    vim.fn.writefile({ "- [ ] template task" }, root .. "/templates/template.md")
    vim.fn.writefile({ "- [ ] deleted task" }, root .. "/.trash/old.md")
    local done, items, err
    require("kuro.tasks").scan(root, function(found, failure)
      done, items, err = true, found, failure
    end)
    assert(vim.wait(4000, function()
      return done
    end, 30))
    assert(not err, tostring(err))
    local seen = {}
    for _, item in ipairs(items) do
      seen[item.line] = true
    end
    assert(seen["- [-] unsaved ongoing"] and seen["- [ ] unsaved todo"] and seen["- [ ] actual task"])
    assert(
      not seen["- [ ] template task"]
        and not seen["- [ ] deleted task"]
        and not seen["- [ ] example"]
        and not seen["  - [ ] metadata"]
    )
    assert(not seen["- [x] done"])
    assert(items[1].line == "- [-] unsaved ongoing", "doing tasks should come first")
    vim.bo.modified = false
  end)
  check("vault and project task pickers render real task rows", function()
    vim.cmd.cd(root)
    for _, vault in ipairs({ true, false }) do
      require("kuro.tasks").pick(vault)
      local picker
      assert(
        vim.wait(4000, function()
          picker = Snacks.picker.get()[1]
          return picker and picker:count() > 0
        end, 30),
        "task picker did not open"
      )
      local ok, err = pcall(function()
        local found = false
        for item in picker:iter() do
          -- Exercise Snacks' actual file formatter, including its Git metadata handling.
          picker.list:format(item)
          if item.line == "- [-] unsaved ongoing" then
            found = true
          end
        end
        assert(found, "task picker lost the unsaved in-progress task")
        picker.list:render()
        assert(vim.v.errmsg == "", vim.v.errmsg)
      end)
      picker:close()
      assert(ok, err)
    end
  end)
  check("Markdown renderer validates and draws headings / tasks", function()
    vim.cmd.edit(root .. "/agenda.md")
    vim.api.nvim_buf_set_lines(0, 0, -1, false, {
      "# Heading",
      "",
      "- [ ] task",
      "",
      "> [!NOTE] Callout",
      "> Calm words",
      "",
      "| A | B |",
      "| --- | --- |",
      "| one | two |",
    })
    local render = require("render-markdown")
    assert(#require("render-markdown.state").validate() == 0, vim.inspect(require("render-markdown.state").validate()))
    render.render({ buf = vim.api.nvim_get_current_buf() })
    local ns = vim.api.nvim_get_namespaces()["render-markdown.nvim"]
    assert(
      vim.wait(3000, function()
        return #vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {}) > 0
      end, 30),
      "no Markdown decorations"
    )
    render.toggle()
    assert(not render.get())
    render.toggle()
    assert(render.get())
    assert(
      vim.wait(1000, function()
        return vim.wo.conceallevel == 2
      end, 30),
      "rendered conceallevel"
    )
    assert(vim.wo.wrap and vim.wo.linebreak, "Markdown word wrap")
    vim.bo.modified = false
  end)
  check("all themes load with readable backgrounds and matching UI", function()
    require("lazy").load({ plugins = { "lualine.nvim", "bufferline.nvim" } })
    local themes = require("kuro.theme")
    for _, item in ipairs(themes.choices) do
      assert(themes.apply(item.name, false), item.name)
      assert(vim.o.background == item.background, item.name .. " wrong background")
      local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
      assert(normal.fg and normal.bg and normal.fg ~= normal.bg, item.name .. " unreadable Normal")
      local float = vim.api.nvim_get_hl(0, { name = "NormalFloat", link = false })
      assert(float.fg and float.bg and float.fg ~= float.bg, item.name .. " unreadable float")
    end
    assert(themes.apply("paper"))
    vim.cmd.KuroThemeToggle()
    assert(vim.o.background == "dark")
    vim.cmd.KuroThemeToggle()
    assert(vim.g.kuro_theme == "paper")
    themes.apply("kuro", false)
  end)
  check("no plugin errors", function()
    assert(vim.v.errmsg == "", vim.v.errmsg)
  end)
  local failed = 0
  for _, result in ipairs(results) do
    if not result.ok then
      failed = failed + 1
    end
  end
  vim.fn.writefile({ vim.json.encode(results) }, "/tmp/kuro-notes-results.json")
  vim.cmd(failed == 0 and "qa!" or "cquit " .. failed)
end, 100)
