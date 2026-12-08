local M = {}
function M.vault()
  return vim.fs.normalize(vim.fn.expand(vim.env.OBSIDIAN_VAULT or "~/Documents/notes"))
end
function M.settings(file)
  local ok, value = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(M.vault() .. "/.obsidian/" .. file .. ".json"), "\n"))
  end)
  return ok and type(value) == "table" and value or {}
end
function M.options()
  local daily = M.settings("daily-notes")
  local template = M.settings("templates")
  return {
    legacy_commands = false,
    workspaces = { { name = "notes", path = M.vault(), strict = true } },
    picker = { name = "snacks.picker" },
    new_notes_location = "notes_subdir",
    note_id_func = require("obsidian.builtin").title_id,
    note = { template = vim.fn.stdpath("config") .. "/assets/templates/note.md" },
    frontmatter = { enabled = false },
    daily_notes = {
      enabled = true,
      folder = daily.folder or "Journals",
      date_format = daily.format or "YYYY-MM-DD",
      template = daily.template and daily.template ~= "" and daily.template
        or (vim.fn.stdpath("config") .. "/assets/templates/daily.md"),
      workdays_only = false,
    },
    templates = {
      enabled = true,
      folder = template.folder or "templates",
      date_format = "YYYY-MM-DD",
      time_format = "HH:mm",
    },
    ui = { enable = false }, -- render-markdown handles headings, callouts, links and checkboxes
    footer = { enabled = false },
    statusline = { enabled = false },
    checkbox = { order = { " ", "-", "x" } },
    callbacks = {
      enter_note = function()
        vim.b.kuro_format_on_save = false -- prose is formatted explicitly with Space f
      end,
    },
  }
end
function M.inbox()
  local file = M.vault() .. "/todo.md"
  vim.cmd.edit(file)
end
return M
