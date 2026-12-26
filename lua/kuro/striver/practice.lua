local api = vim.api
local data = require("kuro.striver.data")
local ui = require("kuro.striver.ui")
local M = {}
local names = { cpp = "C++", python = "Python", java = "Java", javascript = "JavaScript", go = "Go", csharp = "C#" }
local imports = {
  cpp = "#include <bits/stdc++.h>\nusing namespace std;",
  java = "import java.util.*;",
  go = "package main",
  csharp = "using System;\nusing System.Collections.Generic;",
}

-- These local exercises also work before the first practice-page download.
local offline = {
  ["two-sum"] = {
    "vector<int> twoSum(vector<int>& nums, int target)",
    "twoSum(self, nums: list[int], target: int) -> list[int]",
  },
  ["pow(x,n)"] = { "double myPow(double x, int n)", "myPow(self, x: float, n: int) -> float" },
  ["subsets-i"] = { "vector<int> subsetSums(vector<int>& nums)", "subsetSums(self, nums: list[int]) -> list[int]" },
  ["subsets-ii"] = {
    "vector<vector<int>> subsetsWithDup(vector<int>& nums)",
    "subsetsWithDup(self, nums: list[int]) -> list[list[int]]",
  },
  ["removing-given-node-in-dll"] = {
    "void deleteGivenNode(ListNode* node)",
    "deleteGivenNode(self, node: 'ListNode') -> None",
  },
  ["shortest-job-first"] = { "long long solve(vector<int>& bt)", "solve(self, bt: list[int]) -> int" },
  ["number-of-islands"] = {
    "int numIslands(vector<vector<char>>& grid)",
    "numIslands(self, grid: list[list[str]]) -> int",
  },
}

function M.template(item, problem, lang)
  local source = problem and problem.starters and problem.starters[lang]
  if not source then
    local signature = offline[item.slug]
    local n = item.slug:match("^pattern%-(%d+)$")
    if n then
      signature = { "void pattern" .. n .. "(int n)", "pattern" .. n .. "(self, n: int) -> None" }
    end
    if signature and lang == "cpp" then
      source = "class Solution {\npublic:\n    " .. signature[1] .. " {\n\n    }\n};"
    elseif signature and lang == "python" then
      source = "class Solution:\n    def " .. signature[2] .. ":\n        pass"
    end
  end
  if not source then
    return
  end
  local prelude = imports[lang]
  if prelude and not source:find(prelude, 1, true) then
    source = prelude .. "\n\n" .. source
  end
  local comment = lang == "python" and "# " or "// "
  local lines = { comment .. item.title .. "  ·  " .. item.topic, "" }
  vim.list_extend(lines, vim.split(source, "\n", { plain = true }))
  -- Start at the first empty method body, not in an import or node definition.
  for i = 3, #lines do
    local text = vim.trim(lines[i])
    if text == "pass" or text:lower():match("^//%s*your code") then
      return lines, i
    end
    if text == "" and lines[i - 1]:match("{%s*$") and lines[i + 1] and lines[i + 1]:match("^%s*}") then
      lines[i] = lines[i + 1]:match("^%s*") .. "    // TODO"
      return lines, i
    end
  end
  return lines, 3
end

local function path(item, lang)
  return vim.fn.stdpath("data") .. "/striver/practice/" .. item.key .. "/Solution." .. data.languages[lang]
end

function M.exists(item, lang)
  local file = path(item, lang)
  return vim.fn.filereadable(file) == 1 or vim.fn.bufloaded(file) == 1
end

function M.select(force, callback)
  if not force and M.last then
    return callback(M.last)
  end
  vim.ui.select({ "cpp", "python", "java", "javascript", "go", "csharp" }, {
    prompt = "Practice language",
    format_item = function(lang)
      return names[lang]
    end,
  }, function(lang)
    if lang then
      M.last = lang
      callback(lang)
    end
  end)
end

function M.open(item, problem, lang, reader)
  local file = path(item, lang)
  local exists = M.exists(item, lang)
  local lines, row = M.template(item, problem, lang)
  if not exists and not lines then
    return vim.notify(
      "No " .. names[lang] .. " starter available. Press R to retry or C to change language.",
      vim.log.levels.WARN
    )
  end
  vim.fn.mkdir(vim.fs.dirname(file), "p")
  local win = vim.fn.bufwinid(file)
  -- Keep one answer pane per exercise. :hide preserves a modified answer
  -- when switching languages, even if the user has disabled 'hidden'.
  if win == -1 then
    for _, candidate in ipairs(api.nvim_tabpage_list_wins(0)) do
      local buf = api.nvim_win_get_buf(candidate)
      if vim.b[buf].striver_item == item.key then
        win = candidate
        break
      end
    end
  end
  if win ~= -1 then
    api.nvim_set_current_win(win)
    if api.nvim_buf_get_name(0) ~= file then
      vim.cmd("hide edit " .. vim.fn.fnameescape(file))
    end
  else
    local wide = api.nvim_win_get_width(0) >= 104
    vim.cmd((wide and "belowright vsplit " or "belowright split ") .. vim.fn.fnameescape(file))
  end
  vim.b.striver_item = item.key
  ui.numbers()
  vim.wo.winbar = " %#Title#" .. names[lang] .. "%*  ,p Prompt  ,s Explain  ,x Done  ,b Sheet"
  if not exists and not vim.bo.modified and vim.fn.line("$") == 1 and vim.fn.getline(1) == "" then
    api.nvim_buf_set_lines(0, 0, -1, false, lines)
    api.nvim_win_set_cursor(0, { row, #lines[row]:match("^%s*") })
  end
  local function prompt()
    local target = vim.fn.bufwinid(reader)
    if target == -1 then
      return false
    end
    api.nvim_set_current_win(target)
    return true
  end
  local function key(lhs, desc, action)
    vim.keymap.set("n", "<localleader>" .. lhs, action, { buffer = true, desc = desc })
  end
  key("p", "Focus Striver prompt", function()
    if not prompt() then
      vim.notify("Open the prompt from :Striver.")
    end
  end)
  key("s", "Toggle Striver explanation", function()
    if prompt() then
      vim.cmd("normal s")
    end
  end)
  key("x", "Toggle Striver completion", function()
    require("kuro.striver").toggle(item, "done")
  end)
  key("b", "Back to sheet", function()
    require("kuro.striver").back()
  end)
end

return M
