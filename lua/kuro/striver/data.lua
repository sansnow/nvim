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

function M.dashboard(value)
  local path = cache .. "/dashboard.json"
  if value then
    save(path, value)
  elseif vim.fn.filereadable(path) == 1 then
    return read(path)
  end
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

function M.problem_url(item)
  local encode = vim.uri and vim.uri.encode or vim.uri_encode
  return "https://takeuforward.org/practice/dsa/" .. encode(item.slug, "rfc3986")
end

function M.url(item)
  if item.blog then
    return "https://takeuforward.org" .. item.blog
  elseif not item.lesson then
    return M.problem_url(item)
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

-- Cache public prompts and editorials independently. Starting an exercise
-- should not have to download the solution first.
local function fetch(item, kind, url, refresh, callback)
  local path = cache .. "/" .. item.key .. (kind == "practice" and "-problem" or "") .. ".json"
  local ok, previous = false, nil
  if vim.fn.filereadable(path) == 1 then
    ok, previous = pcall(read, path)
  end
  if ok and type(previous) == "table" and previous.prompt and not refresh then
    return callback(previous)
  end
  local function fail()
    callback(ok and previous or nil, "Unavailable · R retry   o source")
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
      url,
    },
    {},
    vim.schedule_wrap(function(response)
      if response.code ~= 0 then
        return fail()
      end
      vim.system(
        { "python3", "-I", config .. "/scripts/striver.py", kind, item.key:match("(%d+)$") },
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

function M.article(item, refresh, callback)
  local fallback = require("kuro.striver.examples")[item.slug]
  if not item.blog then
    return callback(fallback)
  end
  fetch(item, "article", M.url(item), refresh, function(result, err)
    callback(result or fallback, err)
  end)
end

function M.problem(item, refresh, callback)
  if item.lesson then
    return M.article(item, refresh, callback)
  end
  fetch(item, "practice", M.problem_url(item), refresh, function(result)
    if result then
      return callback(result)
    end
    M.article(item, refresh, callback)
  end)
end

return M
