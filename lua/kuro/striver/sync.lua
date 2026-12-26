local M = {}
local data = require("kuro.striver.data")
local busy, last, hooked
local signin = "Sign in with :Leet or refresh your session with :Leet cookie update."

local function merge(slugs, live)
  local matched, added = data.accepted(slugs, live)
  local sheet = package.loaded["kuro.striver"]
  if sheet and added > 0 then
    sheet.refresh()
  end
  return matched, added
end

-- Called by the LeetCode enter hook, after its storage paths exist. The
-- pinned plugin calls change_status only for judged submissions, never runs.
function M.attach()
  if hooked then
    return
  end
  local problems = require("leetcode.cache.problemlist")
  local original = problems.change_status
  problems.change_status = function(slug, status)
    original(slug, status)
    if status == "ac" then
      vim.schedule(function()
        local _, added = merge({ [slug] = true }, true)
        if added > 0 then
          vim.notify(("Striver updated · %d newly completed"):format(added))
        end
      end)
    end
  end
  hooked = true
end

function M.parse(response)
  if response.code ~= 0 then
    return nil, "Cannot reach LeetCode. Try :StriverSync again."
  end
  local ok, payload = pcall(vim.json.decode, response.stdout)
  if
    not ok
    or type(payload) ~= "table"
    or type(payload.stat_status_pairs) ~= "table"
    or not vim.islist(payload.stat_status_pairs)
  then
    return nil, "Unexpected LeetCode response. Try :StriverSync again."
  end
  if type(payload.user_name) ~= "string" or payload.user_name == "" then
    return nil, signin
  end
  local accepted = {}
  for _, pair in ipairs(payload.stat_status_pairs) do
    if type(pair) == "table" and pair.status == "ac" and type(pair.stat) == "table" then
      local slug = pair.stat.question__title_slug
      if type(slug) == "string" then
        accepted[slug] = true
      end
    end
  end
  return accepted
end

-- Refresh independently of leetcode.nvim's week-long problem cache. Keep
-- credentials out of process arguments and never redirect the Cookie header.
function M.run(manual, callback)
  local function finish(err, result)
    if manual then
      vim.notify("Striver · " .. (err or result), err and vim.log.levels.WARN or vim.log.levels.INFO)
    end
    if callback then
      callback(err, result)
    end
  end
  if vim.env.KURO_OFFLINE == "1" then
    return finish("KURO_OFFLINE is enabled.")
  end
  if busy then
    return finish("Sync already in progress.")
  end
  if not manual and last and os.time() - last < 60 then
    return
  end
  local path = vim.fn.stdpath("cache") .. "/leetcode/cookie"
  if vim.fn.filereadable(path) ~= 1 then
    return finish(signin)
  end
  local cookie = vim.fn.readfile(path, "", 1)[1] or ""
  if not cookie:find("LEETCODE_SESSION=[^; ]+") or cookie:find("[\r\n]") then
    return finish(signin)
  end
  if vim.fn.executable("curl") == 0 then
    return finish("Install curl to sync.")
  end

  busy, last = true, os.time()
  vim.system(
    {
      "curl",
      "-q",
      "-fsS",
      "--compressed",
      "--max-time",
      "25",
      "--max-filesize",
      "16777216",
      "--referer",
      "https://leetcode.com/",
      "--user-agent",
      "Mozilla/5.0 (X11; Linux x86_64; rv:123.0) Gecko/20100101 Firefox/123.0",
      "--header",
      "Accept: application/json",
      "--header",
      "@-",
      "https://leetcode.com/api/problems/algorithms/",
    },
    { stdin = "Cookie: " .. cookie .. "\n" },
    vim.schedule_wrap(function(response)
      busy = false
      local slugs, err = M.parse(response)
      if not slugs then
        return finish(err)
      end
      local matched, added = merge(slugs, false)
      finish(nil, ("%d accepted · %d linked rows · %d newly completed"):format(vim.tbl_count(slugs), matched, added))
    end)
  )
end

function M.watch(buf)
  local function check()
    if vim.api.nvim_get_current_buf() == buf then
      M.run(false)
    end
  end
  vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter" }, { buffer = buf, callback = check })
  local timer = assert(vim.uv.new_timer())
  timer:start(300000, 300000, vim.schedule_wrap(check))
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      timer:close()
    end,
  })
end

return M
