local api = vim.api
local client = require("kuro.striver.client")
local data = require("kuro.striver.data")
local M = {}

local query = [[
  query KuroDashboard {
    userStatus { isSignedIn }
    streakCounter { streakCount }
    activeDailyCodingChallengeQuestion {
      date userStatus
      question { questionFrontendId title difficulty }
    }
  }
]]

local function today()
  return os.date("!%Y-%m-%d")
end

local function decode(raw)
  local result = vim.json.decode(raw).data
  local challenge = result.activeDailyCodingChallengeQuestion
  local question = challenge.question
  assert(challenge.date == today() and type(question.title) == "string")
  local signed_in = result.userStatus.isSignedIn
  local streak = signed_in and result.streakCounter.streakCount
  return {
    date = challenge.date,
    number = question.questionFrontendId,
    title = question.title,
    difficulty = question.difficulty,
    complete = challenge.userStatus == "Finish",
    streak = type(streak) == "number" and streak or nil,
    signed_in = signed_in,
  }
end

local function active(dash)
  return dash.show_practice
    and dash.win
    and api.nvim_win_is_valid(dash.win)
    and api.nvim_win_get_buf(dash.win) == dash.buf
end

-- Only a real dashboard starts requests. Resizing and redrawing reuse its state.
local function attach(dash)
  local ok, cached = pcall(data.dashboard)
  local state = { snapshot = ok and cached or nil }
  dash.kuro_practice = state
  local function draw()
    if active(dash) then
      dash:update()
    end
  end
  local function refresh(event)
    if not active(dash) then
      return
    end
    -- Reread local progress on return from the sheet.
    if event then
      draw()
    end
    if vim.env.KURO_OFFLINE == "1" or vim.fn.executable("curl") == 0 or state.busy then
      return
    end
    local now = os.time()
    if (not event or event.event == "FocusGained") and now - (state.checked or 0) < 60 then
      return
    end
    state.checked, state.busy = now, true
    local cookie = client.cookie()
    client.request(cookie, query, function(response)
      state.busy = false
      local valid, value = pcall(decode, response.stdout)
      state.failed = response.code ~= 0 or not valid
      if not state.failed then
        state.snapshot = value
        pcall(data.dashboard, value)
      end
      draw()
    end)
    if cookie and now - (state.synced or 0) >= 300 then
      state.synced = now
      require("kuro.striver.sync").run(false, draw)
    end
  end
  api.nvim_create_autocmd({ "BufEnter", "FocusGained" }, {
    buffer = dash.buf,
    group = dash.augroup,
    callback = vim.schedule_wrap(refresh),
  })
  state.refresh = refresh
  return state
end

local function clip(text, width)
  if vim.fn.strdisplaywidth(text) <= width then
    return text
  end
  local n = math.min(width - 1, vim.fn.strchars(text))
  while n > 0 and vim.fn.strdisplaywidth(vim.fn.strcharpart(text, 0, n)) >= width do
    n = n - 1
  end
  return vim.fn.strcharpart(text, 0, n) .. "…"
end

local function progress()
  local ok, rows = pcall(data.progress)
  if not ok then
    return "Unavailable"
  end
  local count = 0
  for _, item in ipairs(data.items) do
    if rows[item.key] and rows[item.key].done then
      count = count + 1
    end
  end
  local total = #data.items
  return ("%d/%d  ·  %.1f%%"):format(count, total, 100 * count / total), count, total
end

local difficulty = { Easy = "DiagnosticOk", Medium = "DiagnosticWarn", Hard = "DiagnosticError" }

function M.items(dash)
  local state = dash.kuro_practice or (dash.buf and attach(dash)) or {}
  if state.refresh and os.time() - (state.checked or 0) >= 60 then
    vim.schedule(state.refresh)
  end
  local info = state.snapshot
  local offline = state.failed or vim.env.KURO_OFFLINE == "1" or vim.fn.executable("curl") == 0
  local streak = offline and "Offline" or "…"
  local daily, level = "Daily challenge", streak
  if type(info) == "table" and info.date == today() and type(info.title) == "string" then
    if type(info.streak) == "number" then
      streak = ("%d day%s"):format(info.streak, info.streak == 1 and "" or "s")
      if offline then
        streak = "Cached · " .. streak
      end
    elseif info.signed_in == false then
      streak = "Sign in"
    end
    daily = ("Daily  #%s %s"):format(info.number, info.title)
    level = info.complete and "Solved" or (type(info.difficulty) == "string" and info.difficulty or "")
  end

  -- Snacks reserves three columns for the icon and two for the key.
  local width = math.max(24, math.min(dash.opts.width, vim.o.columns) - 5)
  local function row(key, icon, label, value, hl, action)
    local space = width - vim.fn.strdisplaywidth(value)
    label = clip(label, space - 1)
    return {
      key = key,
      icon = icon,
      action = action,
      desc = {
        { label, hl = "desc" },
        { string.rep(" ", math.max(1, space - vim.fn.strdisplaywidth(label))) },
        { value, hl = hl },
      },
    }
  end
  local summary, count, total = progress()
  local sheet = row("S", "󰄱 ", "Striver A2Z", summary, "special", ":Striver")
  local size = #sheet.desc[2][1] - 4
  if count and size >= 6 then
    local filled, rest = require("kuro.striver.ui").progress(count, total, size)
    sheet.desc = {
      sheet.desc[1],
      { "  " },
      { filled[1], hl = filled[2] },
      { rest[1], hl = rest[2] },
      { "  " .. summary, hl = "special" },
    }
  end
  return {
    row("L", "󰈸 ", "LeetCode streak", streak, "special", ":Leet"),
    sheet,
    row("D", "󰃭 ", daily, level, difficulty[level] or "special", function()
      require("kuro.striver.leet").open()
    end),
  }
end

return M
