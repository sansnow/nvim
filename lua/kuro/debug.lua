local M = {}
function M.setup()
  local dap = require("dap")
  require("dapui").setup({
    icons = { expanded = "", collapsed = "", current_frame = "›" },
    layouts = {
      {
        elements = { { id = "scopes", size = 0.6 }, { id = "breakpoints", size = 0.2 }, { id = "stacks", size = 0.2 } },
        size = 38,
        position = "left",
      },
      { elements = { "repl", "console" }, size = 10, position = "bottom" },
    },
    floating = { border = "rounded" },
  })
  dap.listeners.after.event_initialized.kuro = function()
    require("dapui").open()
  end
  dap.listeners.before.event_terminated.kuro = function()
    require("dapui").close()
  end
  dap.listeners.before.event_exited.kuro = function()
    require("dapui").close()
  end
  vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
  vim.fn.sign_define("DapStopped", { text = "›", texthl = "DiagnosticWarn", linehl = "Visual" })
  dap.adapters.codelldb = {
    type = "server",
    port = "${port}",
    executable = { command = "codelldb", args = { "--port", "${port}" } },
  }
  dap.adapters.delve = {
    type = "server",
    port = "${port}",
    executable = { command = "dlv", args = { "dap", "-l", "127.0.0.1:${port}" } },
  }
  for _, adapter in ipairs({ "pwa-node", "pwa-chrome" }) do
    dap.adapters[adapter] = {
      type = "server",
      host = "127.0.0.1",
      port = "${port}",
      executable = { command = "js-debug-adapter", args = { "${port}" } },
    }
  end
  local native = {
    {
      name = "Launch executable",
      type = "codelldb",
      request = "launch",
      program = function()
        return vim.fn.input("Executable: ", vim.fn.getcwd() .. "/", "file")
      end,
      cwd = "${workspaceFolder}",
      stopOnEntry = false,
    },
  }
  dap.configurations.c = native
  dap.configurations.cpp = vim.deepcopy(native)
  dap.configurations.rust = vim.deepcopy(native)
  dap.configurations.go = {
    { name = "Debug package", type = "delve", request = "launch", program = "${fileDirname}", mode = "debug" },
    { name = "Debug package tests", type = "delve", request = "launch", program = "${fileDirname}", mode = "test" },
    { name = "Attach process", type = "delve", request = "attach", processId = require("dap.utils").pick_process },
  }
  for _, ft in ipairs({ "javascript", "typescript", "javascriptreact", "typescriptreact", "astro", "vue", "svelte" }) do
    dap.configurations[ft] = {
      {
        name = "Attach Node (Next / Astro server)",
        type = "pwa-node",
        request = "attach",
        processId = require("dap.utils").pick_process,
        cwd = "${workspaceFolder}",
        sourceMaps = true,
        skipFiles = { "<node_internals>/**" },
      },
      {
        name = "Launch Node file",
        type = "pwa-node",
        request = "launch",
        program = "${file}",
        cwd = "${workspaceFolder}",
        sourceMaps = true,
        console = "integratedTerminal",
        skipFiles = { "<node_internals>/**" },
      },
      {
        name = "Browser: local dev server",
        type = "pwa-chrome",
        request = "launch",
        url = function()
          return vim.fn.input("Dev server URL: ", "http://localhost:3000")
        end,
        webRoot = "${workspaceFolder}",
        sourceMaps = true,
      },
    }
  end
  vim.api.nvim_create_user_command("KuroDebugInstall", function()
    require("kuro.tooling").install({ "codelldb", "js-debug-adapter", "delve" })
  end, { desc = "Install C/C++, JS and Go debug adapters" })
end
function M.continue()
  local ft = vim.bo.filetype
  local cmd, pkg
  if ft == "go" then
    cmd, pkg = "dlv", "delve"
  elseif ft == "c" or ft == "cpp" or ft == "rust" then
    cmd, pkg = "codelldb", "codelldb"
  else
    cmd, pkg = "js-debug-adapter", "js-debug-adapter"
  end
  if vim.fn.executable(cmd) == 0 then
    require("kuro.tooling").install({ pkg })
    vim.notify("Installing " .. pkg .. ". Press F5 again when Mason finishes.")
    return
  end
  require("dap").continue()
end
return M
