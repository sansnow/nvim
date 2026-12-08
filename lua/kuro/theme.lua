local M = {}
local palettes = {
  kuro = {
    bg = "#0e0f0e",
    surface = "#171916",
    line = "#2b2d28",
    fg = "#d4cbbb",
    muted = "#77796f",
    gold = "#b8ab83",
    border = "#45483e",
    selection = "#30332a",
  },
  sumi = {
    bg = "#101319",
    surface = "#181d25",
    line = "#29313c",
    fg = "#c7cdd4",
    muted = "#77818e",
    gold = "#9caec0",
    border = "#424e5e",
    selection = "#2b3543",
  },
  moss = {
    bg = "#111610",
    surface = "#192017",
    line = "#2d3829",
    fg = "#cad0bb",
    muted = "#79836f",
    gold = "#a9b590",
    border = "#47533e",
    selection = "#303e2b",
  },
  paper = {
    bg = "#f2ecdf",
    surface = "#e9e1d1",
    line = "#d3c9b6",
    fg = "#3c3831",
    muted = "#7c7567",
    gold = "#79623a",
    border = "#aca08a",
    selection = "#dcd1bb",
  },
  mist = {
    bg = "#edf1f3",
    surface = "#e1e8ec",
    line = "#cbd5db",
    fg = "#303c46",
    muted = "#697c88",
    gold = "#42677d",
    border = "#9baeb9",
    selection = "#ccdce5",
  },
  paradise = {
    bg = "#151515",
    surface = "#1d1d1d",
    line = "#2e2e2e",
    fg = "#e8e3e3",
    muted = "#858585",
    gold = "#8da3b9",
    border = "#424242",
    selection = "#2e2e2e",
  },
}
M.choices = {
  { name = "kuro", label = "黒 / Kuro — charcoal, ivory, muted Gruvbox", background = "dark" },
  { name = "sumi", label = "墨 / Sumi — cool blue ink", background = "dark" },
  { name = "moss", label = "苔 / Moss — quiet woodland", background = "dark" },
  { name = "paper", label = "紙 / Paper — warm rice paper", background = "light" },
  { name = "mist", label = "霧 / Mist — cool morning light", background = "light" },
  {
    name = "kanagawa-dragon",
    label = "Kanagawa Dragon — muted ink",
    background = "dark",
    plugin = "kanagawa.nvim",
    scheme = "kanagawa-dragon",
  },
  {
    name = "kanagawa-wave",
    label = "Kanagawa Wave — Hokusai blue",
    background = "dark",
    plugin = "kanagawa.nvim",
    scheme = "kanagawa-wave",
  },
  {
    name = "kanagawa-lotus",
    label = "Kanagawa Lotus — soft parchment",
    background = "light",
    plugin = "kanagawa.nvim",
    scheme = "kanagawa-lotus",
  },
  {
    name = "tokyonight-night",
    label = "Tokyo Night — deep indigo",
    background = "dark",
    plugin = "tokyonight.nvim",
    scheme = "tokyonight-night",
  },
  {
    name = "tokyonight-moon",
    label = "Tokyo Moon — calm blue gray",
    background = "dark",
    plugin = "tokyonight.nvim",
    scheme = "tokyonight-moon",
  },
  {
    name = "tokyonight-day",
    label = "Tokyo Day — clear daylight",
    background = "light",
    plugin = "tokyonight.nvim",
    scheme = "tokyonight-day",
  },
  {
    name = "everforest-dark",
    label = "Everforest — dark forest",
    background = "dark",
    plugin = "everforest-nvim",
    scheme = "everforest",
  },
  {
    name = "everforest-light",
    label = "Everforest — light meadow",
    background = "light",
    plugin = "everforest-nvim",
    scheme = "everforest",
  },
  {
    name = "catppuccin-mocha",
    label = "Catppuccin Mocha — dark pastel",
    background = "dark",
    plugin = "catppuccin",
    scheme = "catppuccin-mocha",
  },
  {
    name = "catppuccin-latte",
    label = "Catppuccin Latte — light pastel",
    background = "light",
    plugin = "catppuccin",
    scheme = "catppuccin-latte",
  },
  {
    name = "paradise",
    label = "Paradise — charcoal and muted accents",
    background = "dark",
    -- Upstream Paradise ANSI palette: https://github.com/paradise-theme/paradise
    accents = {
      red = "#b66467",
      yellow = "#d9bc8c",
      green = "#8c977d",
      aqua = "#8aa6a2",
      blue = "#8da3b9",
      purple = "#a988b0",
    },
  },
}
local state = { current = "paradise", last_dark = "paradise", last_light = "paper" }
local state_file = vim.fn.stdpath("state") .. "/kuro/theme.json"
local applying = false
local function definition(name)
  for _, item in ipairs(M.choices) do
    if item.name == name then
      return item
    end
  end
end
local function set_palette(p)
  for k, v in pairs(p) do
    M[k] = v
  end
end
set_palette(palettes.kuro)
local function hl(name)
  return vim.api.nvim_get_hl(0, { name = name, link = false })
end
local function hex(value, fallback)
  return value and string.format("#%06x", value) or fallback
end
function M.highlights()
  local h = {
    Normal = { fg = M.fg, bg = M.bg },
    NormalNC = { fg = M.fg, bg = M.bg },
    NormalFloat = { fg = M.fg, bg = M.surface },
    FloatBorder = { fg = M.border, bg = M.surface },
    FloatTitle = { fg = M.gold, bg = M.surface, bold = true },
    WinSeparator = { fg = M.line, bg = M.bg },
    SignColumn = { bg = M.bg },
    LineNr = { fg = M.muted, bg = M.bg },
    CursorLineNr = { fg = M.gold, bg = M.bg, bold = true },
    CursorLine = { bg = M.surface },
    Visual = { bg = M.selection },
    Pmenu = { fg = M.fg, bg = M.surface },
    PmenuSel = { fg = M.fg, bg = M.selection, bold = true },
    Search = { fg = M.fg, bg = M.selection },
    IncSearch = { fg = M.bg, bg = M.gold },
    StatusLine = { fg = M.fg, bg = M.bg },
    StatusLineNC = { fg = M.muted, bg = M.bg },
    TabLineFill = { bg = M.bg },
    EndOfBuffer = { fg = M.bg },
    Directory = { fg = M.fg, bold = true },
    NonText = { fg = M.line },
    SnacksDashboardHeader = { fg = M.fg },
    SnacksDashboardFooter = { fg = M.muted },
    SnacksDashboardKey = { fg = M.gold },
    SnacksDashboardDesc = { fg = M.fg },
    SnacksDashboardIcon = { fg = M.muted },
    SnacksDashboardTitle = { fg = M.gold },
    SnacksDashboardSpecial = { fg = M.gold },
    SnacksIndent = { fg = M.line },
    SnacksIndentScope = { fg = M.border },
    SnacksPickerBorder = { fg = M.border, bg = M.surface },
    SnacksPickerNormal = { fg = M.fg, bg = M.surface },
    SnacksPickerTitle = { fg = M.gold, bold = true },
    SnacksPickerMatch = { fg = M.gold, bold = true },
    SnacksPickerListCursorLine = { bg = M.selection },
    OilDir = { fg = M.fg, bold = true },
    OilDirIcon = { fg = M.muted },
    OilFile = { fg = M.fg },
    OilHidden = { fg = M.muted },
    BlinkCmpMenu = { fg = M.fg, bg = M.surface },
    BlinkCmpMenuBorder = { fg = M.border, bg = M.surface },
    BlinkCmpDoc = { fg = M.fg, bg = M.surface },
    BlinkCmpDocBorder = { fg = M.border, bg = M.surface },
    BlinkCmpLabelMatch = { fg = M.gold, bold = true },
    BufferLineFill = { bg = M.bg },
    BufferLineBackground = { fg = M.muted, bg = M.bg },
    BufferLineBufferSelected = { fg = M.fg, bg = M.surface, bold = true, italic = false },
    BufferLineSeparator = { fg = M.line, bg = M.bg },
    BufferLineSeparatorSelected = { fg = M.line, bg = M.surface },
    RenderMarkdownH1Bg = { bg = M.surface },
    RenderMarkdownH2Bg = { bg = M.surface },
    RenderMarkdownH3Bg = { bg = M.surface },
    RenderMarkdownH4Bg = { bg = M.surface },
    RenderMarkdownH5Bg = { bg = M.surface },
    RenderMarkdownH6Bg = { bg = M.surface },
    RenderMarkdownChecked = { fg = M.muted },
    RenderMarkdownUnchecked = { fg = M.gold },
    RenderMarkdownTodo = { fg = M.gold },
  }
  for _, name in ipairs({ "Azure", "Blue", "Cyan", "Green", "Grey", "Orange", "Purple", "Red", "Yellow" }) do
    h["MiniIcons" .. name] = { fg = M.muted }
  end
  return h
end
function M.sync()
  local n, f, c, b, s = hl("Normal"), hl("NormalFloat"), hl("Comment"), hl("FloatBorder"), hl("Visual")
  set_palette({
    bg = hex(n.bg, M.bg),
    fg = hex(n.fg, M.fg),
    surface = hex(f.bg, hex(n.bg, M.bg)),
    muted = hex(c.fg, M.muted),
    gold = hex(hl("Function").fg, M.gold),
    border = hex(b.fg, M.border),
    line = hex(hl("WinSeparator").fg, M.line),
    selection = hex(s.bg, M.selection),
  })
  for name, value in pairs(M.highlights()) do
    vim.api.nvim_set_hl(0, name, value)
  end
  if package.loaded.lualine then
    require("lualine").setup({ options = { theme = "auto" } })
    require("lualine").refresh()
  end
end
function M.apply(name, save, preview)
  local item = definition(name)
  if not item then
    vim.notify("Unknown KURO theme: " .. tostring(name), vim.log.levels.WARN)
    return false
  end
  applying = true
  local ok, err = pcall(function()
    vim.o.background = item.background
    if palettes[name] then
      set_palette(palettes[name])
      local light = item.background == "light"
      local overrides = vim.tbl_extend("force", M.highlights(), { Comment = { fg = M.muted, italic = true } })
      local accents = {}
      if item.accents then
        for color, value in pairs(item.accents) do
          accents["bright_" .. color] = value
          accents["neutral_" .. color] = value
        end
        accents.bright_orange = item.accents.yellow
        -- Use Paradise's editor palette for these syntax roles.
        overrides.Function = { fg = item.accents.blue }
        overrides.Keyword = { fg = item.accents.purple }
        overrides.Operator = { fg = item.accents.purple }
        overrides.Number = { fg = item.accents.yellow }
        overrides.Float = { link = "Number" }
      end
      require("gruvbox").setup({
        contrast = "hard",
        italic = { strings = false, comments = true, operators = false, folds = false },
        palette_overrides = vim.tbl_extend("force", {
          dark0_hard = light and "#1d2021" or M.bg,
          dark0 = light and "#282828" or M.bg,
          dark0_soft = light and "#32302f" or M.surface,
          dark1 = light and "#3c3836" or M.surface,
          dark2 = light and "#504945" or M.line,
          dark3 = light and "#665c54" or M.border,
          light0_hard = light and M.bg or M.fg,
          light0 = light and M.bg or M.fg,
          light0_soft = light and M.surface or "#d4cbbb",
          light1 = light and M.surface or M.fg,
          light2 = light and M.line or "#b8b0a1",
          bright_red = "#bc8076",
          bright_green = "#a3a486",
          bright_yellow = light and "#b8ab83" or M.gold,
          bright_blue = "#929e9b",
          bright_purple = "#a493a1",
          bright_aqua = "#9da898",
          bright_orange = "#b89b7a",
          neutral_red = "#a05048",
          neutral_green = "#637848",
          neutral_yellow = "#896a30",
          neutral_blue = "#4c7183",
          -- Gruvbox mutates its palette, so restore these after previewing Paradise.
          neutral_purple = "#b16286",
          neutral_aqua = "#689d6a",
        }, accents),
        overrides = overrides,
      })
      vim.cmd.colorscheme("gruvbox")
      -- Gruvbox setup keeps its palette across calls; explicitly apply this variant's UI.
      for group, value in pairs(M.highlights()) do
        vim.api.nvim_set_hl(0, group, value)
      end
      if package.loaded.lualine then
        require("lualine").setup({ options = { theme = "auto" } })
      end
    else
      require("lazy").load({ plugins = { item.plugin } })
      vim.cmd.colorscheme(item.scheme)
      M.sync()
    end
  end)
  applying = false
  if not ok then
    vim.notify("Could not load " .. name .. ": " .. tostring(err), vim.log.levels.ERROR)
    return false
  end
  vim.g.kuro_theme = name
  if preview then
    return true
  end
  state.current = name
  state[item.background == "light" and "last_light" or "last_dark"] = name
  if save ~= false then
    vim.fn.mkdir(vim.fs.dirname(state_file), "p")
    vim.fn.writefile({ vim.json.encode(state) }, state_file)
  end
  return true
end
function M.pick()
  return require("kuro.theme_picker").open(M, palettes, state.current)
end
function M.toggle()
  M.apply(vim.o.background == "dark" and state.last_light or state.last_dark)
end
function M.setup()
  local ok, value = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(state_file), "\n"))
  end)
  if ok and type(value) == "table" then
    for _, key in ipairs({ "current", "last_dark", "last_light" }) do
      if definition(value[key]) then
        state[key] = value[key]
      end
    end
  end
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("KuroTheme", { clear = true }),
    callback = function()
      if not applying then
        M.sync()
      end
    end,
  })
  vim.api.nvim_create_user_command("KuroTheme", function(opts)
    if opts.args == "" then
      M.pick()
    else
      M.apply(opts.args)
    end
  end, {
    nargs = "?",
    complete = function()
      return vim.tbl_map(function(item)
        return item.name
      end, M.choices)
    end,
  })
  vim.api.nvim_create_user_command("KuroThemeToggle", M.toggle, { desc = "Toggle your last dark / light themes" })
  vim.keymap.set("n", "<leader>ut", M.pick, { desc = "Choose theme (saved)" })
  vim.keymap.set("n", "<leader>ub", M.toggle, { desc = "Toggle dark / light theme" })
  M.apply(vim.env.KURO_THEME and definition(vim.env.KURO_THEME) and vim.env.KURO_THEME or state.current, false)
end
return M
