return {
  {
    "ellisonleao/gruvbox.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      require("kuro.theme").setup()
    end,
  },
  {
    "nvim-mini/mini.icons",
    lazy = false,
    opts = {},
    config = function(_, opts)
      require("mini.icons").setup(opts)
      require("mini.icons").mock_nvim_web_devicons()
    end,
  },
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    opts = function()
      local c = require("kuro.theme")
      return {
        options = {
          theme = "auto",
          globalstatus = true,
          component_separators = "",
          section_separators = "",
          disabled_filetypes = { statusline = { "snacks_dashboard" } },
          refresh = { statusline = 300 },
        },
        sections = {
          lualine_a = {
            {
              function()
                return " 黒 "
              end,
              padding = 0,
            },
          },
          lualine_b = {
            {
              "branch",
              icon = "",
              color = function()
                return { fg = c.muted }
              end,
            },
            { "diff", colored = false },
          },
          lualine_c = {
            {
              "filename",
              path = 1,
              symbols = { modified = " ●", readonly = " ", unnamed = "untitled" },
              color = function()
                return { fg = c.fg }
              end,
            },
          },
          lualine_x = {
            {
              "diagnostics",
              sources = { "nvim_diagnostic" },
              colored = false,
              symbols = { error = "● ", warn = "◐ ", info = "○ ", hint = "· " },
            },
            {
              function()
                local clients = vim.lsp.get_clients({ bufnr = 0 })
                local names = {}
                for _, client in ipairs(clients) do
                  names[#names + 1] = client.name
                end
                return table.concat(names, " · ")
              end,
              cond = function()
                return vim.o.columns > 110
              end,
            },
            { "filetype", icon_only = false, colored = false },
          },
          lualine_y = { "progress" },
          lualine_z = {
            {
              "location",
              color = function()
                return { fg = c.fg }
              end,
            },
          },
        },
        inactive_sections = { lualine_c = { "filename" }, lualine_x = { "location" } },
        extensions = { "quickfix", "oil", "lazy", "mason", "trouble", "nvim-dap-ui" },
      }
    end,
  },
  {
    "akinsho/bufferline.nvim",
    event = "VeryLazy",
    opts = {
      options = {
        mode = "buffers",
        separator_style = "thin",
        always_show_bufferline = false,
        show_buffer_close_icons = false,
        show_close_icon = false,
        color_icons = false,
        diagnostics = "nvim_lsp",
        indicator = { style = "none" },
        modified_icon = "●",
        left_trunc_marker = "‹",
        right_trunc_marker = "›",
        offsets = { { filetype = "oil", text = "  文  /  files", highlight = "Directory" } },
      },
    },
  },
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      preset = "helix",
      delay = 350,
      icons = { mappings = false },
      spec = {
        { "<leader>p", group = "project / find" },
        { "<leader>s", group = "search / replace" },
        { "<leader>h", group = "help guides" },
        { "<leader>v", group = "language (legacy)" },
        { "<leader>c", group = "code" },
        { "<leader>g", group = "git" },
        { "<leader>u", group = "toggles" },
        { "<leader>b", group = "buffers" },
        { "<leader>w", group = "windows" },
        { "<leader>t", group = "terminal / debug" },
        { "<leader>r", group = "refactor" },
        { "<leader>n", group = "notes / tasks" },
        { "<leader>m", group = "markdown" },
      },
    },
  },
  {
    "folke/persistence.nvim",
    event = "BufReadPre",
    opts = {},
    keys = {
      {
        "<leader>pr",
        function()
          require("persistence").load()
        end,
        desc = "Restore project session",
      },
      {
        "<leader>pS",
        function()
          require("persistence").select()
        end,
        desc = "Select session",
      },
    },
  },
}
