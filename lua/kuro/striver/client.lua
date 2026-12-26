-- Keep session headers on stdin and never follow redirects with a cookie.
local M = {}

function M.cookie()
  local path = vim.fn.stdpath("cache") .. "/leetcode/cookie"
  local ok, lines = pcall(vim.fn.readfile, path, "", 1)
  local value = ok and lines[1] or ""
  if value:find("LEETCODE_SESSION=[^; ]+") and not value:find("[\r\n]") then
    return value
  end
end

function M.request(cookie, query, callback)
  local headers = cookie and "Cookie: " .. cookie .. "\n" or ""
  local args = {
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
  }
  if query then
    local csrf = cookie and cookie:match("csrftoken=([^; ]+)")
    if csrf then
      headers = headers .. "x-csrftoken: " .. csrf .. "\n"
    end
    vim.list_extend(args, {
      "--header",
      "Origin: https://leetcode.com",
      "--header",
      "Content-Type: application/json",
      "--data-raw",
      vim.json.encode({ query = query }),
    })
  end
  if headers ~= "" then
    vim.list_extend(args, { "--header", "@-" })
  end
  args[#args + 1] = query and "https://leetcode.com/graphql/" or "https://leetcode.com/api/problems/algorithms/"
  vim.system(args, { stdin = headers ~= "" and headers or nil }, vim.schedule_wrap(callback))
end

return M
