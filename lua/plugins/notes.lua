return {
  {
    "obsidian-nvim/obsidian.nvim",
    version = "*",
    event = { "BufReadPre *.md,*.markdown", "BufNewFile *.md,*.markdown" },
    cmd = "Obsidian",
    opts = function()
      return require("kuro.notes").options()
    end,
    keys = {
      { "<leader>nn", "<cmd>Obsidian new<CR>", desc = "New note" },
      { "<leader>nd", "<cmd>Obsidian today<CR>", desc = "Today's daily note" },
      { "<leader>ny", "<cmd>Obsidian yesterday<CR>", desc = "Yesterday's daily note" },
      { "<leader>nf", "<cmd>Obsidian quick_switch<CR>", desc = "Find note" },
      { "<leader>ns", "<cmd>Obsidian search<CR>", desc = "Search vault text" },
      { "<leader>nb", "<cmd>Obsidian backlinks<CR>", desc = "Note backlinks" },
      { "<leader>ng", "<cmd>Obsidian tags<CR>", desc = "Vault tags" },
      { "<leader>nl", "<cmd>Obsidian links<CR>", desc = "Note links" },
      { "<leader>nr", "<cmd>Obsidian rename<CR>", desc = "Rename note and backlinks" },
      { "<leader>np", "<cmd>Obsidian template<CR>", desc = "Insert note template" },
      { "<leader>no", "<cmd>Obsidian open<CR>", desc = "Open in Obsidian app" },
      { "<leader>ne", ":Obsidian extract_note<CR>", mode = "x", desc = "Extract selection into note" },
      {
        "<leader>nv",
        function()
          require("oil").open_float(require("kuro.notes").vault())
        end,
        desc = "Explore vault",
      },
      {
        "<leader>ni",
        function()
          require("kuro.notes").inbox()
        end,
        desc = "Open vault todo.md",
      },
      {
        "<leader>nt",
        function()
          require("kuro.tasks").pick(true)
        end,
        desc = "Vault open tasks",
      },
      {
        "<leader>nT",
        function()
          require("kuro.tasks").pick(false)
        end,
        desc = "Project Markdown tasks",
      },
      {
        "<leader>nc",
        function()
          require("kuro.tasks").toggle()
        end,
        desc = "Task: todo / doing / done",
      },
      {
        "<leader>na",
        function()
          require("kuro.tasks").add()
        end,
        desc = "Insert task below cursor",
      },
    },
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    event = { "BufReadPre *.md,*.markdown,*.mdx", "BufNewFile *.md,*.markdown,*.mdx" },
    cmd = "RenderMarkdown",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-mini/mini.icons" },
    opts = {
      file_types = { "markdown", "mdx" },
      render_modes = { "n", "c", "t" },
      win_options = { conceallevel = { default = 0, rendered = 2 } },
      heading = {
        sign = false,
        icons = { "一 ", "二 ", "三 ", "四 ", "五 ", "六 " },
        width = "block",
        right_pad = 2,
      },
      code = { sign = false, style = "full", width = "block", right_pad = 2 },
      checkbox = { custom = { doing = { raw = "[-]", rendered = "◐ ", highlight = "RenderMarkdownTodo" } } },
    },
    keys = {
      {
        "<leader>mr",
        function()
          require("render-markdown").toggle()
        end,
        desc = "Toggle rendered Markdown",
      },
      {
        "<leader>mt",
        function()
          vim.cmd.edit(vim.fn.stdpath("config") .. "/assets/tour.md")
        end,
        desc = "Markdown feature tour",
      },
    },
  },
  {
    "folke/todo-comments.nvim",
    event = { "BufReadPost", "BufNewFile" },
    cmd = { "TodoQuickFix", "TodoLocList", "TodoTrouble" },
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = { signs = false, highlight = { keyword = "fg", after = "" } },
    keys = {
      {
        "<leader>nC",
        function()
          Snacks.picker.todo_comments()
        end,
        desc = "Code TODO / FIXME / NOTE",
      },
      {
        "]t",
        function()
          require("todo-comments").jump_next()
        end,
        desc = "Next code TODO",
      },
      {
        "[t",
        function()
          require("todo-comments").jump_prev()
        end,
        desc = "Previous code TODO",
      },
    },
  },
}
