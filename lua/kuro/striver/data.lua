local M = {}
local config = vim.fn.stdpath("config")
local root = vim.fn.stdpath("data") .. "/striver"
local cache = vim.fn.stdpath("cache") .. "/striver"
M.sheet = "https://takeuforward.org/prep-hub/strivers-a2z-dsa-sheet"
M.languages = { cpp = "cpp", python = "py", java = "java", javascript = "js", go = "go", csharp = "cs" }

local function read(path)
  return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
end

local function save(path, content)
  vim.fn.mkdir(vim.fs.dirname(path), "p", 448)
  local temp, name = assert(vim.uv.fs_mkstemp(path .. ".XXXXXX"))
  vim.uv.fs_close(temp)
  assert(vim.fn.writefile({ vim.json.encode(content) }, name) == 0)
  assert(vim.uv.fs_rename(name, path))
end

M.items = read(config .. "/lua/kuro/striver/sheet.json")
for n, item in ipairs(M.items) do
  item.number = n
end

local statefile = root .. "/progress.json"
function M.progress()
  if vim.fn.filereadable(statefile) == 0 then
    return {}
  end
  return read(statefile)
end

function M.toggle(item, field)
  local state = M.progress()
  local row = state[item.key] or {}
  if row[field] then
    row[field] = nil
  else
    row[field] = os.date("%Y-%m-%d")
  end
  state[item.key] = row
  save(statefile, state)
  return state
end

-- The status list has no solve dates. Reserve dated completions for manual
-- checks and submissions observed in Neovim, so a backfill never pads "today".
function M.accepted(slugs, live)
  local state = M.progress()
  local matched, added, changed = 0, 0, false
  for _, item in ipairs(M.items) do
    if item.leet and slugs[item.leet] then
      matched = matched + 1
      local row = state[item.key] or {}
      -- Remember imported links even when x later clears a check for revision.
      if not row.leetcode or live then
        if not row.done then
          row.done = live and os.date("%Y-%m-%d") or true
          added = added + 1
        end
        row.leetcode = true
        state[item.key] = row
        changed = true
      end
    end
  end
  if changed then
    save(statefile, state)
  end
  return matched, added
end

function M.practice(item, lang)
  local dir = root .. "/practice/" .. item.key
  vim.fn.mkdir(dir, "p")
  local file = dir .. "/Solution." .. M.languages[lang]
  vim.cmd.vsplit(vim.fn.fnameescape(file))
  vim.wo.winbar = ""
  if vim.fn.filereadable(file) == 0 and not vim.bo.modified then
    local prefix = lang == "python" and "# " or "// "
    local lines = { prefix .. item.title, prefix .. item.topic .. " / " .. item.section, "" }
    if lang == "cpp" then
      vim.list_extend(lines, { "#include <iostream>", "#include <vector>", "", "int main() {", "  ", "}" })
    elseif lang == "java" then
      vim.list_extend(lines, { "class Solution {", "  public static void main(String[] args) {", "    ", "  }", "}" })
    elseif lang == "go" then
      vim.list_extend(lines, { "package main", "", "func main() {", "  ", "}" })
    end
    vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    local closing = { java = 2, cpp = 1, go = 1 }
    vim.api.nvim_win_set_cursor(0, { #lines - (closing[lang] or 0), 0 })
  end
end

function M.url(item)
  if item.blog then
    return "https://takeuforward.org" .. item.blog
  elseif item.leet then
    return "https://leetcode.com/problems/" .. item.leet .. "/"
  end
  return M.sheet
end

function M.video(item)
  if item.video then
    return item.video
  end
  return "https://www.youtube.com/results?search_query="
    .. (vim.uri and vim.uri.encode or vim.uri_encode)("take U forward Striver " .. item.title, "rfc2396")
end

-- Fetch only the public article the reader requested. Keep the last working
-- copy on a failed refresh and treat all remote text as display data.
function M.article(item, refresh, callback)
  local fallback = require("kuro.striver.examples")[item.slug]
  if not item.blog then
    return callback(fallback)
  end
  local path = cache .. "/" .. item.key .. ".json"
  if not refresh and vim.fn.filereadable(path) == 1 then
    local ok, article = pcall(read, path)
    if ok and article and article.prompt then
      return callback(article)
    end
  end
  local function fail()
    callback(fallback, "Editorial unavailable. Use o to open the source or R to retry.")
  end
  if vim.env.KURO_OFFLINE == "1" or vim.fn.executable("curl") == 0 or vim.fn.executable("python3") == 0 then
    return fail()
  end
  vim.system(
    {
      "curl",
      "-q",
      "-fsSL",
      "--proto",
      "=https",
      "--max-time",
      "20",
      "--max-filesize",
      "8388608",
      M.url(item),
    },
    {},
    vim.schedule_wrap(function(response)
      if response.code ~= 0 then
        return fail()
      end
      vim.system(
        { "python3", "-I", config .. "/scripts/striver.py", "article" },
        { stdin = response.stdout },
        vim.schedule_wrap(function(decoded)
          if decoded.code ~= 0 then
            return fail()
          end
          local article = vim.json.decode(decoded.stdout)
          if not pcall(save, path, article) then
            vim.notify("Striver could not cache this article", vim.log.levels.WARN)
          end
          callback(article)
        end)
      )
    end)
  )
end

return M
