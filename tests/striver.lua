-- Run with the config loaded and isolated XDG paths. No browser or account needed.
local function test()
  assert(vim.env.KURO_OFFLINE == "1")
  assert(vim.fn.exists(":Striver") == 2 and vim.fn.exists(":Leet") == 2)
  assert(not package.loaded["kuro.striver"] and not package.loaded.leetcode)
  local api = vim.api
  local data = require("kuro.striver.data")
  local examples = require("kuro.striver.examples")
  local keys, topics, counts = {}, {}, { lesson = 0, video = 0, leet = 0, blog = 0 }
  for _, item in ipairs(data.items) do
    assert(not keys[item.key] and item.key:match("^[a-z0-9%-]+$"))
    keys[item.key], topics[item.topic] = true, true
    for name in pairs(counts) do
      if item[name] then
        counts[name] = counts[name] + 1
      end
    end
    assert(item.blog or examples[item.slug], item.slug)
    if not item.blog and not item.lesson then
      local code = examples[item.slug].approaches[1].code
      assert(code.python and code.cpp)
    end
    assert(data.video(item):match("^https://"))
    assert(not item.leet or item.leet:match("^[a-z0-9%-]+$"))
  end
  assert(#data.items == 495 and vim.tbl_count(topics) == 20)
  assert(vim.deep_equal(counts, { lesson = 42, video = 369, leet = 287, blog = 484 }), vim.inspect(counts))

  -- Isolate all progress, practice files and LeetCode session data from the user.
  local original = vim.fn.stdpath
  local root = vim.fn.tempname()
  vim.fn.mkdir(root .. "/data", "p")
  vim.fn.mkdir(root .. "/cache", "p")
  vim.fn.stdpath = function(kind)
    if kind == "data" or kind == "cache" then
      return root .. "/" .. kind
    end
    return original(kind)
  end
  package.loaded["kuro.striver.data"] = nil
  data = require("kuro.striver.data")
  local function has(text)
    return table.concat(api.nvim_buf_get_lines(0, 0, -1, false), "\n"):find(text, 1, true)
  end
  local function press(key)
    local map = vim.fn.maparg(key, "n", false, true)
    assert(map.callback, key)
    map.callback()
  end
  local function pick(name)
    vim.ui.select = function(list, _, cb)
      local i = vim.fn.index(list, name) + 1
      assert(i > 0, name)
      cb(name, i)
    end
  end
  local cwd = vim.fn.getcwd()
  api.nvim_buf_set_lines(0, 0, -1, false, { "unsaved" })
  vim.cmd.Leet()
  vim.wait(100)
  assert(vim.bo.filetype == "leetcode.nvim" and has("Sign in"))
  assert(require("leetcode.config").user.editor.reset_previous_code == false)
  vim.cmd("Leet exit")
  vim.wait(100)
  assert(vim.bo.modified and vim.fn.getline(1) == "unsaved" and cwd == vim.fn.getcwd())

  vim.cmd.StriverDaily()
  assert(vim.fn.getline("."):find("Pattern 1$"))
  assert(vim.wo.number and vim.wo.relativenumber)
  press("<Tab>")
  assert(vim.fn.getline("."):find("Pattern 2$"))
  press("<S-Tab>")
  press("?")
  assert(has("NAVIGATE"))
  press("q")
  pick("Sorting")
  press("t")
  assert(vim.fn.getline("."):find("Selection Sort$"))
  vim.cmd.StriverDaily()
  press("x")
  press("*")
  assert(has("1 today") and data.progress()["beginner-problem-401"].star)
  vim.cmd.StriverDaily()
  assert(vim.fn.getline("."):find("Pattern 2$"))
  pick("Review")
  press("f")
  assert(has("Pattern 1") and not has("Pattern 2"))
  vim.cmd("Striver two sum")
  assert(vim.fn.getline("."):find("Two Sum$"))
  press("<CR>")
  assert(has("distinct indices") and not has("unordered_map") and not vim.bo.modifiable)
  press("s")
  assert(has("unordered_map"))
  pick("python")
  press("L")
  assert(has("def two_sum"))
  press("c")
  assert(vim.fn.expand("%:t") == "Solution.py")
  assert(vim.wo.number and vim.wo.relativenumber)
  assert(has("def twoSum(self, nums: list[int], target: int) -> list[int]:"))
  assert(vim.trim(vim.fn.getline(".")) == "pass")
  api.nvim_buf_set_lines(0, 0, -1, false, { "# unsaved answer" })
  press(",p")
  pick("cpp")
  press("C")
  assert(vim.fn.winnr("$") == 2 and has("vector<int> twoSum(vector<int>& nums, int target)"))
  press(",p")
  pick("python")
  press("C")
  assert(vim.fn.winnr("$") == 2)
  assert(vim.fn.getline(1) == "# unsaved answer" and vim.bo.modified)
  api.nvim_buf_set_lines(0, 0, -1, false, { "print(42)" })
  vim.cmd("silent write")
  vim.cmd.close()
  press("c")
  assert(vim.fn.getline(1) == "print(42)")
  vim.cmd.close()
  vim.cmd.close()
  vim.cmd("Striver subsets ii")
  press("s")
  assert(has("unique_subsets"))
  vim.cmd.close()

  -- Exercise the real submission result handler without submitting anything.
  vim.cmd("Striver two sum")
  local sheet = api.nvim_get_current_buf()
  local question = { title_slug = "two-sum" }
  local list = require("leetcode.cache.problemlist")
  local cache = { data = { question } }
  list.read = function()
    return cache
  end
  list.write = function(value)
    cache = value
  end
  require("leetcode.config").stats.update_streak = function() end
  local popup = {
    border = { set_highlight = function() end },
    renderer = { handle_res = function() end },
    console = { question = { q = question } },
    draw = function() end,
  }
  local function judge(submission, code)
    require("leetcode-ui.popup.console.result").handle(popup, { _ = { submission = submission }, status_code = code })
    vim.wait(50)
  end
  judge(false, 10)
  judge(true, 11)
  assert(question.status == "notac" and not data.progress()["arrays-37"])
  vim.cmd.tabnew()
  local active = api.nvim_get_current_buf()
  judge(true, 10)
  assert(api.nvim_get_current_buf() == active and question.status == "ac")
  assert(data.progress()["arrays-37"].done == os.date("%Y-%m-%d"))
  vim.cmd.close()
  assert(api.nvim_get_current_buf() == sheet and vim.fn.getline("."):find("[x]", 1, true))
  press("*")
  local sync = require("kuro.striver.sync")
  local function response(rows)
    return { code = 0, stdout = vim.json.encode({ user_name = "fixture", stat_status_pairs = rows }) }
  end
  assert(not sync.parse({ code = 28 }))
  assert(not sync.parse({ code = 0, stdout = "invalid" }))
  assert(not sync.parse({ code = 0, stdout = '{"stat_status_pairs":[],"user_name":""}' }))
  local slugs = sync.parse(response({
    { status = "ac", stat = { question__title_slug = "two-sum" } },
    { status = "ac", stat = { question__title_slug = "subsets" } },
    { status = "notac", stat = { question__title_slug = "subsets-ii" } },
  }))
  assert(vim.tbl_count(slugs) == 2 and not slugs["subsets-ii"])
  local matched, added = data.accepted(slugs, false)
  assert(matched == 4 and added == 3)
  local progress = data.progress()
  assert(progress["arrays-37"].star and progress["arrays-37"].done == os.date("%Y-%m-%d"))
  assert(progress["recursion-867"].done == true and not progress["recursion-868"])
  press("x")
  assert(select(2, data.accepted(slugs, false)) == 0)
  assert(not data.progress()["arrays-37"].done and data.progress()["arrays-37"].star)
  judge(true, 10)
  judge(true, 11)
  assert(data.progress()["arrays-37"].done and has("2 today"))
  -- Exercise automatic refresh with a fake HTTP response, then restore offline mode.
  local system = vim.system
  local session = root .. "/cache/leetcode/cookie"
  vim.fn.writefile({ "LEETCODE_SESSION=fixture" }, session)
  local requests = 0
  vim.system = function(cmd, opts, cb)
    requests = requests + 1
    assert(not table.concat(cmd, " "):find("fixture"))
    assert(opts.stdin:find("fixture"))
    cb(response({ { status = "ac", stat = { question__title_slug = "subsets-ii" } } }))
  end
  vim.env.KURO_OFFLINE = nil
  vim.cmd("Striver subsets ii")
  assert(vim.wait(500, function()
    return has("[x]")
  end))
  api.nvim_exec_autocmds("FocusGained", { buffer = sheet })
  assert(requests == 1 and data.progress()["recursion-868"].done == true)
  vim.cmd.StriverSync()
  vim.wait(50)
  assert(requests == 2 and has("2 today"))
  vim.env.KURO_OFFLINE = "1"
  vim.system = system
  vim.cmd.tabnew()
  local home = Snacks.dashboard.open({ win = 0, buf = 0 })
  local function clean_home()
    assert(has("KURO") and has("Daily journal"))
    assert(not has("LeetCode") and not has("Striver") and not has("Daily challenge"))
    for _, key in ipairs({ "P", "L", "S", "D" }) do
      assert(vim.fn.maparg(key, "n", false, true).buffer == 1, key)
    end
  end
  clean_home()
  assert(not home.kuro_practice)
  press("P")
  assert(has("LeetCode streak") and has("Striver A2Z") and has("Daily challenge"))
  press("P")
  home:update()
  clean_home()
  press("S")
  assert(vim.bo.filetype == "striver")
  local dashboard = require("kuro.striver.dashboard")
  local mock = {
    opts = { width = 48 },
    kuro_practice = {
      snapshot = {
        date = os.date("!%Y-%m-%d"),
        streak = 0,
        number = "1",
        title = "Example",
        difficulty = "Easy",
      },
    },
  }
  local cards = dashboard.items(mock)
  assert(cards[1].key == "L" and cards[1].desc[3][1]:find("0 days"))
  assert(cards[2].key == "S" and cards[2].desc[#cards[2].desc][1]:find("6/495"))
  assert(cards[3].key == "D" and cards[3].desc[1][1]:find("Example"))
  mock.kuro_practice.snapshot.date = "2000-01-01"
  assert(not dashboard.items(mock)[3].desc[1][1]:find("Example"))
  print("PASS relative numbers, navigation, typed starters and dashboard")
  print("PASS accepted submission hook, background refresh, historical import and manual overrides")
  assert(vim.v.errmsg == "", vim.v.errmsg)
  print("PASS Striver catalog, progress, review, daily, reader, practice and LeetCode session")
end
local ok, err = xpcall(test, debug.traceback)
if not ok then
  io.stderr:write(err .. "\n")
  vim.cmd("cquit 1")
end
vim.cmd("qa!")
