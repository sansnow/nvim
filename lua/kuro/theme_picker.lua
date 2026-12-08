local M = {}
local active

-- Background, foreground, then six accent colors, taken from the configured palettes.
local function colors(item, custom)
  if custom then
    if item.accents then
      local c = item.accents
      return { custom.bg, custom.fg, c.red, c.yellow, c.green, c.aqua, c.blue, c.purple }
    end
    local light = item.background == "light"
    local gruvbox = require("gruvbox").palette
    return {
      custom.bg,
      custom.fg,
      light and gruvbox.faded_red or "#bc8076",
      custom.gold,
      light and gruvbox.faded_green or "#a3a486",
      light and gruvbox.faded_aqua or "#9da898",
      light and gruvbox.faded_blue or "#929e9b",
      light and gruvbox.faded_purple or "#a493a1",
    }
  end
  require("lazy").load({ plugins = { item.plugin } })
  if item.plugin == "kanagawa.nvim" then
    local c = require("kanagawa.colors").setup({ theme = item.name:gsub("kanagawa%-", "") }).theme
    return { c.ui.bg, c.ui.fg, c.term[2], c.term[4], c.term[3], c.term[7], c.term[5], c.term[6] }
  elseif item.plugin == "tokyonight.nvim" then
    local c = require("tokyonight.colors").setup({ style = item.name:gsub("tokyonight%-", "") })
    return { c.bg, c.fg, c.red, c.yellow, c.green, c.cyan, c.blue, c.magenta }
  elseif item.plugin == "everforest-nvim" then
    local c = require("everforest.colours").generate_palette(require("everforest").config, item.background)
    return { c.bg0, c.fg, c.red, c.yellow, c.green, c.aqua, c.blue, c.purple }
  else
    local c = require("catppuccin.palettes").get_palette(item.name:gsub("catppuccin%-", ""))
    return { c.base, c.text, c.red, c.yellow, c.green, c.teal, c.blue, c.mauve }
  end
end

local function truncate(text, width)
  if vim.fn.strdisplaywidth(text) <= width then
    return text
  end
  local ret = ""
  for _, char in ipairs(vim.fn.split(text, "\\zs")) do
    if vim.fn.strdisplaywidth(ret .. char) > width - 1 then
      break
    end
    ret = ret .. char
  end
  return ret .. "…"
end

function M.open(theme, palettes, saved)
  if active and not active.closed then
    active:focus("input")
    return active
  end
  local original = vim.g.kuro_theme or saved
  local mousemove = vim.o.mousemoveevent
  local confirmed, closed, generation = false, false, 0
  local items, saved_index = {}, 1
  for index, item in ipairs(theme.choices) do
    if item.name == saved then
      saved_index = index
    end
    local groups = {}
    for i = 1, 8 do
      groups[i] = "KuroThemeSwatch_" .. item.name:gsub("[^%w]", "_") .. "_" .. i
    end
    items[#items + 1] = {
      text = item.label,
      theme_name = item.name,
      theme_index = index,
      theme_colors = colors(item, palettes[item.name]),
      theme_swatch_groups = groups,
    }
  end
  local function highlights()
    for _, item in ipairs(items) do
      for i, color in ipairs(item.theme_colors) do
        vim.api.nvim_set_hl(0, item.theme_swatch_groups[i], { fg = color })
      end
    end
  end
  highlights()
  -- Every colorscheme clears highlight groups, including the other rows' swatches.
  local autocmd = vim.api.nvim_create_autocmd("ColorScheme", { callback = highlights })
  local function hover(picker)
    if picker.closed or not picker.list.win:valid() then
      return
    end
    local mouse = vim.fn.getmousepos()
    if mouse.winid ~= picker.list.win.win then
      return
    end
    local index = picker.list:row2idx(mouse.line)
    if index >= 1 and index <= picker.list:count() and index ~= picker.list.cursor then
      picker.list:view(index)
    end
  end
  active = Snacks.picker({
    title = "色 / Theme preview · Enter saves · Esc restores",
    items = items,
    preview = "none",
    sort = { fields = { "idx" } },
    matcher = { sort_empty = false },
    layout = {
      preset = "select",
      layout = { width = 0.86, min_width = 60, max_width = 116, height = math.min(#items + 4, vim.o.lines - 4) },
    },
    format = function(item, picker)
      local width = vim.api.nvim_win_get_width(picker.list.win.win)
      local prefix = (item.theme_name == saved and "● " or "  ") .. string.format("%2d ", item.theme_index)
      local label = truncate(item.text, math.max(8, width - vim.fn.strdisplaywidth(prefix) - 19))
      local swatches = {}
      for _, group in ipairs(item.theme_swatch_groups) do
        swatches[#swatches + 1] = { "██", group }
      end
      return {
        { prefix, "SnacksPickerIdx" },
        { label },
        { col = 0, virt_text = swatches, virt_text_pos = "right_align", hl_mode = "replace", priority = 200 },
      }
    end,
    actions = { theme_hover = hover },
    win = {
      input = {
        keys = {
          ["<Esc>"] = { "cancel", mode = { "i", "n" } },
          ["<MouseMove>"] = { "theme_hover", mode = { "i", "n" } },
        },
      },
      list = { keys = { ["<MouseMove>"] = "theme_hover" } },
    },
    on_show = function(picker)
      vim.o.mousemoveevent = true
      picker.list:view(saved_index)
    end,
    on_change = function(picker, item)
      generation = generation + 1
      local token = generation
      if not item then
        return
      end
      -- Coalesce rapid key/mouse movement and cancel pending previews on close.
      vim.defer_fn(function()
        if closed or picker.closed or token ~= generation or vim.g.kuro_theme == item.theme_name then
          return
        end
        theme.apply(item.theme_name, false, true)
        highlights()
      end, 40)
    end,
    confirm = function(picker, item)
      if item and theme.apply(item.theme_name) then
        confirmed = true
        picker:close()
      end
    end,
    on_close = function()
      closed = true
      generation = generation + 1
      vim.o.mousemoveevent = mousemove
      vim.api.nvim_del_autocmd(autocmd)
      if not confirmed then
        theme.apply(original, false, true)
      end
      active = nil
    end,
  })
  return active
end

return M
