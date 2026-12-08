return {
  {
    "mfussenegger/nvim-dap",
    dependencies = { "rcarriga/nvim-dap-ui", "nvim-neotest/nvim-nio", "mason-org/mason.nvim" },
    cmd = "KuroDebugInstall",
    keys = {
      {
        "<F5>",
        function()
          require("kuro.debug").continue()
        end,
        desc = "Debug: continue / launch",
      },
      {
        "<F10>",
        function()
          require("dap").step_over()
        end,
        desc = "Debug: step over",
      },
      {
        "<F11>",
        function()
          require("dap").step_into()
        end,
        desc = "Debug: step into",
      },
      {
        "<F12>",
        function()
          require("dap").step_out()
        end,
        desc = "Debug: step out",
      },
      {
        "<leader>tb",
        function()
          require("dap").toggle_breakpoint()
        end,
        desc = "Toggle breakpoint",
      },
      {
        "<leader>tB",
        function()
          require("dap").set_breakpoint(vim.fn.input("Condition: "))
        end,
        desc = "Conditional breakpoint",
      },
      {
        "<leader>tu",
        function()
          require("dapui").toggle()
        end,
        desc = "Debug panels",
      },
      {
        "<leader>te",
        function()
          require("dapui").eval()
        end,
        mode = { "n", "x" },
        desc = "Evaluate expression",
      },
      {
        "<leader>tq",
        function()
          require("dap").terminate()
          require("dapui").close()
        end,
        desc = "Stop debugger",
      },
    },
    config = function()
      require("kuro.debug").setup()
    end,
  },
}
