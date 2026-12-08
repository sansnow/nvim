-- Resolve search modules on keypress, keeping their code off the startup path.
local function search(action)
  return function()
    require("kuro.search")[action]()
  end
end
local project_grep, directory_grep, word_grep = search("project"), search("directory"), search("word")

return {
  {
    "stevearc/oil.nvim",
    cmd = "Oil",
    lazy = false, -- replaces netrw even for `nvim some-directory/`
    keys = {
      {
        "-",
        function()
          require("oil").open_float()
        end,
        desc = "Floating file manager",
      },
      {
        "<leader>pv",
        function()
          require("oil").open_float(vim.fn.getcwd())
        end,
        desc = "Files at project cwd",
      },
      {
        "<leader>pj",
        function()
          require("oil").open_float()
        end,
        desc = "Files beside current file",
      },
    },
    opts = {
      default_file_explorer = true,
      columns = { "icon" },
      delete_to_trash = vim.fn.executable("trash-put") == 1,
      skip_confirm_for_simple_edits = false,
      prompt_save_on_select_new_entry = true,
      watch_for_changes = true,
      view_options = { show_hidden = true, natural_order = true },
      float = { padding = 3, max_width = 100, max_height = 28, border = "rounded", win_options = { winblend = 0 } },
      preview_win = { update_on_cursor_moved = true, preview_method = "fast_scratch" },
      keymaps = {
        ["q"] = "actions.close",
        ["<Esc>"] = "actions.close",
        ["<C-s>"] = "actions.select_vsplit",
        ["<C-h>"] = "actions.select_split",
        ["<C-p>"] = "actions.preview",
        ["g."] = "actions.toggle_hidden",
        ["<C-l>"] = "actions.refresh",
        ["<BS>"] = "actions.parent",
      },
      win_options = { signcolumn = "no", number = false, relativenumber = false, cursorline = true },
    },
  },
  {
    "nvim-tree/nvim-tree.lua",
    cmd = { "NvimTreeOpen", "NvimTreeToggle", "NvimTreeFindFile" },
    keys = {
      { "<leader>e", "<cmd>NvimTreeToggle<CR>", desc = "Toggle file tree" },
      { "<leader>ef", "<cmd>NvimTreeFindFile<CR>", desc = "Reveal current file in tree" },
    },
    dependencies = { "nvim-mini/mini.icons" },
    config = function(_, opts)
      require("nvim-tree").setup(opts)
      local events = require("nvim-tree.api").events
      events.subscribe(events.Event.NodeRenamed, function(event)
        require("kuro.typescript").on_tree_rename(event)
      end)
    end,
    opts = {
      -- Oil remains the directory editor opened with `-` and `:Oil`.
      hijack_netrw = false,
      sync_root_with_cwd = true,
      update_focused_file = { enable = true, update_root = false },
      view = { side = "left", width = 36, preserve_window_proportions = true },
      renderer = { group_empty = true, highlight_git = "all", highlight_diagnostics = "all" },
      filters = { dotfiles = false, git_ignored = false },
      git = { enable = true, ignore = false, timeout = 250 },
      diagnostics = { enable = true, show_on_dirs = true, show_on_open_dirs = true },
      filesystem_watchers = { enable = true },
      actions = { open_file = { quit_on_open = false, resize_window = true } },
    },
  },
  {
    "ThePrimeagen/harpoon",
    branch = "harpoon2",
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = { settings = { save_on_toggle = true, sync_on_ui_close = true } },
    keys = {
      {
        "<leader>a",
        function()
          require("harpoon"):list():add()
        end,
        desc = "Harpoon add file",
      },
      {
        "<C-e>",
        function()
          local h = require("harpoon")
          h.ui:toggle_quick_menu(h:list(), { border = "rounded", title = " 栞 / bookmarks ", title_pos = "center" })
        end,
        desc = "Harpoon menu",
      },
      {
        "<C-t>",
        function()
          require("harpoon"):list():select(1)
        end,
        desc = "Harpoon file 1",
      },
      {
        "<C-y>",
        function()
          require("harpoon"):list():select(2)
        end,
        desc = "Harpoon file 2",
      },
      {
        "<C-l>",
        function()
          require("harpoon"):list():select(3)
        end,
        desc = "Harpoon file 3",
      },
      {
        "<C-;>",
        function()
          require("harpoon"):list():select(4)
        end,
        desc = "Harpoon file 4",
      },
      -- Reliable alternatives for terminals that cannot encode Ctrl-semicolon.
      {
        "<leader>1",
        function()
          require("harpoon"):list():select(1)
        end,
        desc = "Harpoon file 1",
      },
      {
        "<leader>2",
        function()
          require("harpoon"):list():select(2)
        end,
        desc = "Harpoon file 2",
      },
      {
        "<leader>3",
        function()
          require("harpoon"):list():select(3)
        end,
        desc = "Harpoon file 3",
      },
      {
        "<leader>4",
        function()
          require("harpoon"):list():select(4)
        end,
        desc = "Harpoon file 4",
      },
      {
        "[h",
        function()
          require("harpoon"):list():prev()
        end,
        desc = "Previous bookmark",
      },
      {
        "]h",
        function()
          require("harpoon"):list():next()
        end,
        desc = "Next bookmark",
      },
    },
  },
  {
    "folke/snacks.nvim",
    lazy = false,
    priority = 900,
    opts = function()
      return {
        bigfile = { enabled = true, size = 1024 * 1024 },
        quickfile = { enabled = true },
        input = { enabled = true },
        picker = {
          enabled = true,
          prompt = "  › ",
          layout = { preset = "default" },
          sources = {
            files = { hidden = true, exclude = { ".git", "node_modules", ".next", "dist", "build", "target" } },
            grep = { hidden = true, exclude = { ".git", "node_modules", ".next", "dist", "build", "target" } },
          },
        },
        notifier = { enabled = true, timeout = 2500, style = "compact" },
        indent = { enabled = true, animate = { enabled = false } },
        scope = { enabled = true },
        words = { enabled = true },
        statuscolumn = { enabled = false },
        scroll = { enabled = false },
        terminal = { enabled = true, win = { position = "float", border = "rounded", width = 0.85, height = 0.8 } },
        zen = { toggles = { dim = false }, win = { width = 100 } },
        dashboard = {
          enabled = true,
          width = 48,
          preset = {
            keys = {
              { icon = " ", key = "e", desc = "New file", action = ":enew | startinsert" },
              {
                icon = " ",
                key = "f",
                desc = "Find file",
                action = function()
                  Snacks.picker.files()
                end,
              },
              {
                icon = "󰱼 ",
                key = "g",
                desc = "Search words",
                action = project_grep,
              },
              { icon = "󱞁 ", key = "n", desc = "Obsidian notes", action = ":Obsidian quick_switch" },
              { icon = "󰃭 ", key = "d", desc = "Daily journal", action = ":Obsidian today" },
              { icon = "󰃭 ", key = "a", desc = "Calendar", action = ":KuroCalendar" },
              {
                icon = " ",
                key = "r",
                desc = "Recent files",
                action = function()
                  Snacks.picker.recent()
                end,
              },
              -- {
              --   icon = "󰄱 ",
              --   key = "t",
              --   desc = "Open tasks",
              --   action = function()
              --     require("kuro.tasks").pick(true)
              --   end,
              -- },
              {
                icon = "󰏘 ",
                key = "c",
                desc = "Choose theme",
                action = function()
                  require("kuro.theme").pick()
                end,
              },
              -- {
              --   icon = " ",
              --   key = "s",
              --   desc = "Restore session",
              --   action = function()
              --     require("persistence").load()
              --   end,
              -- },
              { icon = "󰒲 ", key = "l", desc = "Plugins", action = ":Lazy" },
              { icon = " ", key = "q", desc = "Quit", action = ":qa" },
            },
          },
          sections = require("kuro.dashboard").setup(),
        },
        styles = { notification = { wo = { wrap = true } } },
      }
    end,
    keys = {
      { "<leader>/", project_grep, desc = "Grep project" },
      { "<leader>sg", project_grep, desc = "Grep project" },
      { "<leader>sG", directory_grep, desc = "Grep file directory" },
      { "<leader>sw", word_grep, mode = { "n", "x" }, desc = "Grep word / selection" },
      {
        "<leader>sb",
        function()
          Snacks.picker.lines()
        end,
        desc = "Search buffer lines",
      },
      {
        "<leader>sh",
        function()
          Snacks.picker.help()
        end,
        desc = "Search Neovim help",
      },
      {
        "<leader>sm",
        function()
          Snacks.picker.man()
        end,
        desc = "Search man pages",
      },
      {
        "<leader>sk",
        function()
          Snacks.picker.keymaps()
        end,
        desc = "Search keymaps",
      },
      {
        "<leader>sc",
        function()
          Snacks.picker.commands()
        end,
        desc = "Search commands",
      },
      {
        "<leader>sR",
        function()
          Snacks.picker.resume()
        end,
        desc = "Resume last picker",
      },
      {
        "<leader>pf",
        function()
          Snacks.picker.files()
        end,
        desc = "Find files",
      },
      {
        "<C-p>",
        function()
          if Snacks.git.get_root() then
            Snacks.picker.git_files()
          else
            Snacks.picker.files()
          end
        end,
        desc = "Git files / files",
      },
      {
        "<leader>ps",
        project_grep,
        desc = "Search project",
      },
      {
        "<leader>pw",
        word_grep,
        mode = { "n", "x" },
        desc = "Search word / selection",
      },
      {
        "<leader>pb",
        function()
          Snacks.picker.buffers()
        end,
        desc = "Buffers",
      },
      {
        "<leader>po",
        function()
          Snacks.picker.recent()
        end,
        desc = "Recent files",
      },
      {
        "<leader>pp",
        function()
          Snacks.picker.projects()
        end,
        desc = "Projects",
      },
      {
        "<leader>ph",
        function()
          Snacks.picker.help()
        end,
        desc = "Help",
      },
      {
        "<leader>pm",
        function()
          Snacks.picker.man()
        end,
        desc = "Search man pages",
      },
      {
        "<leader>pk",
        function()
          Snacks.picker.keymaps()
        end,
        desc = "Keymaps",
      },
      {
        "<leader>pc",
        function()
          Snacks.picker.commands()
        end,
        desc = "Command palette",
      },
      {
        "<leader>p/",
        function()
          Snacks.picker.lines()
        end,
        desc = "Search buffer",
      },
      {
        "<leader>bd",
        function()
          Snacks.bufdelete()
        end,
        desc = "Delete buffer, keep window",
      },
      {
        "<leader>bo",
        function()
          Snacks.bufdelete.other()
        end,
        desc = "Close other buffers",
      },
      {
        "<leader>tt",
        function()
          Snacks.terminal.toggle()
        end,
        mode = { "n", "t" },
        desc = "Floating terminal",
      },
      {
        "<C-\\>",
        function()
          Snacks.terminal.toggle()
        end,
        mode = { "n", "t" },
        desc = "Floating terminal",
      },
      {
        "<leader>uz",
        function()
          Snacks.zen()
        end,
        desc = "Zen mode",
      },
      {
        "<leader>un",
        function()
          Snacks.notifier.show_history()
        end,
        desc = "Notifications",
      },
      {
        "<leader>gg",
        function()
          if vim.fn.executable("lazygit") == 1 then
            Snacks.lazygit()
          else
            Snacks.picker.git_status()
          end
        end,
        desc = "Lazygit / git status",
      },
      {
        "<leader>gl",
        function()
          Snacks.picker.git_log()
        end,
        desc = "Git log",
      },
    },
  },
}
