local M = {}
local function source_action(kind)
  return function()
    vim.lsp.buf.code_action({ context = { only = { kind }, diagnostics = {} }, apply = true })
  end
end

function M.setup()
  local tools = require("kuro.tooling")
  vim.diagnostic.config({
    severity_sort = true,
    update_in_insert = false,
    underline = true,
    virtual_text = { spacing = 3, prefix = "·", severity = { min = vim.diagnostic.severity.WARN } },
    float = { border = "rounded", source = true },
    signs = {
      text = {
        [vim.diagnostic.severity.ERROR] = "●",
        [vim.diagnostic.severity.WARN] = "◐",
        [vim.diagnostic.severity.INFO] = "○",
        [vim.diagnostic.severity.HINT] = "·",
      },
    },
  })
  vim.lsp.config("*", {
    capabilities = vim.tbl_deep_extend("force", require("blink.cmp").get_lsp_capabilities(), {
      workspace = {
        fileOperations = {
          didRename = true,
          willRename = true,
          didCreate = true,
          willCreate = true,
          didDelete = true,
          willDelete = true,
        },
      },
    }),
    flags = { debounce_text_changes = 150 },
  })
  local inlay = {
    parameterNames = { enabled = "literals" },
    parameterTypes = { enabled = true },
    variableTypes = { enabled = false },
    propertyDeclarationTypes = { enabled = true },
    functionLikeReturnTypes = { enabled = true },
    enumMemberValues = { enabled = true },
  }
  local typescript = require("kuro.typescript")
  local js_ts = {
    updateImportsOnFileMove = { enabled = "always" },
    suggest = { autoImports = true, includeCompletionsForImportStatements = true, completeFunctionCalls = true },
    preferences = { importModuleSpecifier = "non-relative", includePackageJsonAutoImports = "auto" },
    inlayHints = inlay,
  }
  local configs = {
    vtsls = {
      filetypes = tools.servers.vtsls[3],
      root_dir = typescript.root_dir,
      before_init = typescript.before_init,
      flags = { debounce_text_changes = 75 },
      settings = {
        complete_function_calls = true,
        vtsls = {
          autoUseWorkspaceTsdk = true,
          experimental = { completion = { enableServerSideFuzzyMatch = true } },
          tsserver = {
            globalPlugins = {
              {
                name = "@vue/typescript-plugin",
                location = vim.fn.stdpath("data")
                  .. "/mason/packages/vue-language-server/node_modules/@vue/language-server",
                languages = { "vue" },
                configNamespace = "typescript",
                enableForWorkspaceTypeScriptVersions = true,
              },
            },
          },
        },
        typescript = js_ts,
        javascript = js_ts,
      },
    },
    astro = {
      before_init = function(params, config)
        local sdk = require("lspconfig.util").get_typescript_server_path(config.root_dir)
        if
          sdk == "" or not (vim.uv.fs_stat(sdk .. "/typescript.js") or vim.uv.fs_stat(sdk .. "/tsserverlibrary.js"))
        then
          sdk = vim.fn.stdpath("data") .. "/mason/packages/astro-language-server/node_modules/typescript/lib"
        end
        config.init_options = vim.tbl_deep_extend("force", config.init_options or {}, { typescript = { tsdk = sdk } })
        -- before_init receives an already-built request; update the wire payload too.
        params.initializationOptions = config.init_options
      end,
    },
    tailwindcss = {
      settings = {
        tailwindCSS = {
          classAttributes = { "class", "className", "class:list", "classList", "ngClass" },
          experimental = { classRegex = { { "(?:clsx|cn|cva|tw)\\(([^)]*)\\)", "[\"'`]([^\"'`]*).*?[\"'`]" } } },
        },
      },
    },
    eslint = { settings = { workingDirectory = { mode = "auto" }, format = false } },
    gopls = {
      settings = {
        gopls = {
          gofumpt = true,
          staticcheck = true,
          usePlaceholders = true,
          analyses = { nilness = true, unusedparams = true, unusedwrite = true },
          hints = {
            assignVariableTypes = true,
            compositeLiteralFields = true,
            constantValues = true,
            parameterNames = true,
          },
        },
      },
    },
    clangd = {
      cmd = {
        "clangd",
        "--background-index",
        "--clang-tidy",
        "--completion-style=detailed",
        "--header-insertion=never",
        "-j=4",
      },
    },
    lua_ls = {
      settings = {
        Lua = {
          runtime = { version = "LuaJIT" },
          workspace = { checkThirdParty = false },
          completion = { callSnippet = "Replace" },
          telemetry = { enable = false },
        },
      },
    },
    jsonls = { settings = { json = { validate = { enable = true } } } },
    yamlls = { settings = { yaml = { keyOrdering = false } } },
    basedpyright = {
      settings = { basedpyright = { analysis = { typeCheckingMode = "standard", diagnosticMode = "openFilesOnly" } } },
    },
    ruff = {
      on_attach = function(client)
        client.server_capabilities.hoverProvider = false
      end,
    },
    rust_analyzer = {
      settings = { ["rust-analyzer"] = { check = { command = "clippy" }, cargo = { allFeatures = true } } },
    },
  }
  for name in pairs(tools.servers) do
    vim.lsp.config(name, configs[name] or {})
  end
  local group = vim.api.nvim_create_augroup("KuroLsp", { clear = true })
  vim.api.nvim_create_autocmd("LspAttach", {
    group = group,
    callback = function(ev)
      -- Several clients may attach to one buffer; these mappings dispatch to all of them.
      if vim.b[ev.buf].kuro_lsp_keymaps then
        return
      end
      vim.b[ev.buf].kuro_lsp_keymaps = true
      local function map(lhs, rhs, desc, mode)
        vim.keymap.set(mode or "n", lhs, rhs, { buffer = ev.buf, desc = desc })
      end
      map("gd", function()
        Snacks.picker.lsp_definitions()
      end, "Go to definition")
      map("gD", vim.lsp.buf.declaration, "Go to declaration")
      map("gr", function()
        Snacks.picker.lsp_references()
      end, "References")
      map("gI", function()
        Snacks.picker.lsp_implementations()
      end, "Implementations")
      map("gy", function()
        Snacks.picker.lsp_type_definitions()
      end, "Type definition")
      map("K", function()
        vim.lsp.buf.hover({ border = "rounded" })
      end, "Hover documentation")
      map("grr", function()
        Snacks.picker.lsp_references()
      end, "References")
      map("gri", function()
        Snacks.picker.lsp_implementations()
      end, "Implementations")
      map("grt", function()
        Snacks.picker.lsp_type_definitions()
      end, "Type definition")
      map("grn", vim.lsp.buf.rename, "Rename symbol")
      map("gra", vim.lsp.buf.code_action, "Code action", { "n", "x" })
      map("<leader>ss", function()
        Snacks.picker.lsp_symbols()
      end, "Document symbols")
      map("<leader>sS", function()
        Snacks.picker.lsp_workspace_symbols()
      end, "Workspace symbols")
      map("<leader>cr", vim.lsp.buf.rename, "Rename symbol")
      map("<leader>vrn", vim.lsp.buf.rename, "Rename symbol (legacy)")
      map("<leader>ca", vim.lsp.buf.code_action, "Code action", { "n", "x" })
      map("<leader>vca", vim.lsp.buf.code_action, "Code action (legacy)", { "n", "x" })
      map("<leader>vrr", function()
        Snacks.picker.lsp_references()
      end, "References (legacy)")
      map("<leader>vws", function()
        Snacks.picker.lsp_workspace_symbols()
      end, "Workspace symbols")
      map("<leader>ci", source_action("source.organizeImports"), "Organize imports")
      map("<leader>cm", source_action("source.addMissingImports"), "Add missing imports")
      map("<leader>cu", source_action("source.removeUnusedImports"), "Remove unused imports")
      map("<leader>cE", function()
        if vim.fn.exists(":LspEslintFixAll") == 2 then
          vim.cmd.LspEslintFixAll()
        end
      end, "ESLint fix all")
      map("<C-h>", function()
        vim.lsp.buf.signature_help({ border = "rounded" })
      end, "Signature help", "i")
    end,
  })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    callback = function(ev)
      tools.for_buffer(ev.buf)
    end,
  })
  tools.lsp_ready = true
  tools.setup_commands()
  vim.api.nvim_create_user_command("KuroLspRestart", function()
    for name in pairs(tools.servers) do
      if vim.lsp.is_enabled(name) then
        vim.lsp.enable(name, false)
      end
    end
    tools.reset_executables()
    tools.for_buffer(vim.api.nvim_get_current_buf())
  end, { desc = "Restart configured language servers" })
  tools.for_buffer(vim.api.nvim_get_current_buf())
end
return M
