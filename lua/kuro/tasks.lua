local M = {}
M.pattern = "^\\s*(?:[-*+]|\\d+[.)])\\s+\\[[ -]\\]"
-- Return real tasks, excluding YAML metadata and fenced code examples.
function M.parse(lines)
  local items, fence = {}, nil
  local frontmatter = lines[1] == "---"
  for i, line in ipairs(lines) do
    if frontmatter then
      if i > 1 and (line == "---" or line == "...") then
        frontmatter = false
      end
    else
      local marker, tail = line:match("^%s*([`~]+)(.*)$")
      if marker and #marker >= 3 and (marker:match("^`+$") or marker:match("^~+$")) then
        if not fence then
          fence = { char = marker:sub(1, 1), size = #marker }
        elseif marker:sub(1, 1) == fence.char and #marker >= fence.size and tail:match("^%s*$") then
          fence = nil
        end
      elseif not fence then
        local state = line:match("^%s*[-*+]%s+%[([ xX%-])%]") or line:match("^%s*%d+[.)]%s+%[([ xX%-])%]")
        if state then
          items[#items + 1] = { lnum = i, state = state:lower(), line = line }
        end
      end
    end
  end
  return items
end
local function markdown()
  if vim.bo.filetype == "markdown" or vim.bo.filetype == "mdx" then
    return true
  end
  vim.notify("Task editing is available in Markdown buffers.", vim.log.levels.INFO)
  return false
end
function M.toggle()
  if not markdown() then
    return
  end
  local row = vim.api.nvim_win_get_cursor(0)[1]
  -- The prefix preserves frontmatter/fence state without scanning below the cursor.
  local lines = vim.api.nvim_buf_get_lines(0, 0, row, false)
  for _, item in ipairs(M.parse(lines)) do
    if item.lnum == row then
      local next_state = ({ [" "] = "-", ["-"] = "x", x = " " })[item.state]
      local updated = item.line:gsub("%[[ xX%-]%]", "[" .. next_state .. "]", 1)
      vim.api.nvim_buf_set_lines(0, row - 1, row, false, { updated })
      return
    end
  end
  vim.notify("Put the cursor on a Markdown checkbox; Space na inserts one.")
end
function M.add()
  if not markdown() then
    return
  end
  local row = vim.api.nvim_win_get_cursor(0)[1]
  local indent = vim.api.nvim_get_current_line():match("^%s*")
  local line = indent .. "- [ ] "
  vim.api.nvim_buf_set_lines(0, row, row, false, { line })
  vim.api.nvim_win_set_cursor(0, { row + 1, #line })
  vim.cmd.startinsert({ bang = true })
end
local function within(file, root)
  return file == root or file:sub(1, #root + 1) == root .. "/"
end
function M.scan(root, callback)
  root = vim.fs.normalize(root)
  if not vim.uv.fs_stat(root) then
    callback({}, "Folder does not exist: " .. root)
    return
  end
  local cmd = { "rg", "--json", "--hidden", "--glob", "*.md", "--glob", "*.mdx" }
  for _, glob in ipairs({
    ".git/**",
    ".obsidian/**",
    ".trash/**",
    "templates/**",
    "node_modules/**",
    ".next/**",
    "vendor/**",
  }) do
    vim.list_extend(cmd, { "--glob", "!" .. glob })
  end
  vim.list_extend(cmd, { "--", M.pattern, "." })
  vim.system(
    cmd,
    { cwd = root, text = true },
    vim.schedule_wrap(function(result)
      if result.code > 1 then
        callback({}, result.stderr)
        return
      end
      local candidates = {}
      for line in (result.stdout or ""):gmatch("[^\n]+") do
        local ok, entry = pcall(vim.json.decode, line)
        if ok and entry.type == "match" and entry.data.path.text then
          candidates[vim.fs.normalize(root .. "/" .. entry.data.path.text)] = true
        end
      end
      local buffers = {}
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        local file = vim.api.nvim_buf_get_name(buf)
        if
          vim.api.nvim_buf_is_loaded(buf)
          and within(file, root)
          and (vim.bo[buf].filetype == "markdown" or vim.bo[buf].filetype == "mdx")
        then
          buffers[file] = buf
          if not file:find("/templates/", 1, true) and not file:find("/.trash/", 1, true) then
            candidates[file] = true
          end
        end
      end
      local items = {}
      for file in pairs(candidates) do
        local ok, lines
        if buffers[file] then
          ok, lines = true, vim.api.nvim_buf_get_lines(buffers[file], 0, -1, false)
        else
          ok, lines = pcall(vim.fn.readfile, file)
        end
        if ok then
          for _, task in ipairs(M.parse(lines)) do
            if task.state == " " or task.state == "-" then
              items[#items + 1] = {
                file = file,
                pos = { task.lnum, 0 },
                line = task.line,
                text = file .. ":" .. task.lnum .. ": " .. task.line,
                -- Snacks reserves `status` for a two-character Git status string.
                task_priority = task.state == "-" and 0 or 1,
              }
            end
          end
        end
      end
      table.sort(items, function(a, b)
        if a.task_priority ~= b.task_priority then
          return a.task_priority < b.task_priority
        end
        if a.file ~= b.file then
          return a.file < b.file
        end
        return a.pos[1] < b.pos[1]
      end)
      callback(items)
    end)
  )
end
function M.pick(vault)
  local root = vault and require("kuro.notes").vault() or vim.fn.getcwd()
  M.scan(root, function(items, err)
    if err then
      vim.notify(err, vim.log.levels.ERROR)
      return
    end
    if #items == 0 then
      vim.notify("No open tasks in " .. root)
      return
    end
    Snacks.picker({
      title = (vault and "Vault" or "Project") .. " · " .. #items .. " open tasks",
      items = items,
      format = "file",
      preview = "file",
      sort = { fields = { "idx" } },
      matcher = { sort_empty = false },
    })
  end)
end
return M
