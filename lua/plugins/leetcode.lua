return {
  {
    "kawre/leetcode.nvim",
    cmd = "Leet",
    lazy = vim.fn.argv(0) ~= "leetcode.nvim",
    dependencies = { "MunifTanjim/nui.nvim", "nvim-lua/plenary.nvim", "folke/snacks.nvim" },
    opts = {
      lang = "cpp",
      picker = { provider = "snacks-picker" },
      plugins = { non_standalone = true },
      editor = { reset_previous_code = false },
      logging = false,
      hooks = {
        question_enter = {
          function(question)
            vim.wo[question.winid].number = true
            vim.wo[question.winid].relativenumber = true
          end,
        },
        enter = {
          function()
            require("kuro.striver.sync").attach()
          end,
        },
      },
    },
    config = function(_, opts)
      local leet = require("leetcode")
      leet.setup(opts)
      -- Upstream otherwise treats a session with a single buffer as standalone,
      -- even when it is modified. Reserve standalone mode for the CLI entry.
      local should_skip = leet.should_skip
      leet.should_skip = function(startup)
        if startup then
          return should_skip(true)
        end
        return false, false
      end
    end,
  },
}
