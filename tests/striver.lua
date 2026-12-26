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
  api.nvim_buf_set_lines(0, 0, -1, false, { "print(42)" })
  vim.cmd("silent write")
  vim.cmd.close()
  press("c")
  assert(vim.fn.getline(1) == "print(42)")
  vim.cmd.close()
  vim.cmd.close()
  vim.cmd("Striver subsets ii")
  press("s")
  assert(has("uniqueSubsets"))
  assert(vim.v.errmsg == "", vim.v.errmsg)
  print("PASS Striver catalog, progress, review, daily, reader, practice and LeetCode session")
end
local ok, err = xpcall(test, debug.traceback)
if not ok then
  io.stderr:write(err .. "\n")
  vim.cmd("cquit 1")
end
vim.cmd("qa!")
