return {
  {
    "mason-org/mason.nvim",
    cmd = { "Mason", "MasonInstall", "MasonUpdate", "MasonUninstall", "MasonLog" },
    opts = {
      ui = {
        border = "rounded",
        icons = { package_installed = "●", package_pending = "◐", package_uninstalled = "○" },
      },
      max_concurrent_installers = 3,
    },
  },
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    cmd = { "KuroInstall", "KuroInstallExtras", "KuroLspRestart" },
    dependencies = { "mason-org/mason.nvim", "saghen/blink.cmp" },
    keys = {
      { "<leader>cl", "<cmd>checkhealth vim.lsp<CR>", desc = "LSP health / clients" },
      { "<leader>cR", "<cmd>KuroLspRestart<CR>", desc = "Restart language servers" },
    },
    config = function()
      require("kuro.lsp").setup()
    end,
  },
}
