-- Integration checks against installed plugins. Run using the README command.
-- All filesystem edits happen under a fresh temporary fixture directory.
vim.defer_fn(function()
  local results = {}
  local function check(name, fn)
    local ok, err = pcall(fn)
    results[#results + 1] = { name = name, ok = ok, error = not ok and tostring(err) or nil }
    print((ok and "PASS " or "FAIL ") .. name .. (not ok and (": " .. tostring(err)) or ""))
  end
  local root = vim.fn.tempname() .. "-kuro"
  vim.fn.mkdir(root, "p")
  vim.cmd.cd(root)
  vim.fn.writefile({ '{"name":"kuro-fixture","private":true}' }, root .. "/package.json")
  vim.fn.writefile(
    { '{"compilerOptions":{"strict":true,"jsx":"preserve","checkJs":true},"include":["**/*"]}' },
    root .. "/tsconfig.json"
  )
  vim.fn.writefile({ "export const answer: string = 42;" }, root .. "/main.ts")
  vim.fn.writefile(
    { "export const label: string = 42;", "export default function App() { return <div>Hello</div>; }" },
    root .. "/App.tsx"
  )
  vim.fn.writefile({ "export function hello(name) { return name.toUpperCase(); }" }, root .. "/app.js")
  vim.fn.writefile({ "export default function App() { return <div>Hello</div>; }" }, root .. "/App.jsx")
  vim.fn.writefile({ "---", 'const greeting: string = "hello";', "---", "<h1>{greeting}</h1>" }, root .. "/page.astro")
  vim.fn.writefile({ "int main() { int x = 3; return x; }" }, root .. "/main.cpp")
  vim.fn.writefile({ "local answer = 42", "return answer" }, root .. "/main.lua")

  check("deferred UI / coding / debug plugins load", function()
    require("lazy").load({
      plugins = {
        "lualine.nvim",
        "bufferline.nvim",
        "which-key.nvim",
        "mini.ai",
        "mini.surround",
        "harpoon",
        "nvim-dap",
        "conform.nvim",
        "nvim-lspconfig",
      },
    })
    assert(require("harpoon").hooks_setup)
    assert(require("dap").adapters.codelldb)
    assert(require("dap").configurations.typescript[1].type == "pwa-node")
    assert(vim.v.errmsg == "", vim.v.errmsg)
  end)
  local function open(file, ft, server)
    vim.cmd.edit(root .. "/" .. file)
    assert(vim.bo.filetype == ft, "filetype: " .. vim.bo.filetype)
    assert(
      vim.wait(18000, function()
        local c = vim.lsp.get_clients({ bufnr = 0, name = server })[1]
        return c and c.initialized
      end, 100),
      server .. " did not attach"
    )
    assert(vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()], "syntax highlighting did not start")
  end
  check("TypeScript LSP reports real type errors", function()
    open("main.ts", "typescript", "vtsls")
    assert(
      vim.wait(18000, function()
        for _, d in ipairs(vim.diagnostic.get(0)) do
          if tostring(d.code) == "2322" then
            return true
          end
        end
        return false
      end, 100),
      "missing TS2322 diagnostic"
    )
    assert(vim.fn.maparg("<leader>vrn", "n") ~= "", "legacy rename mapping absent")
    for _, lhs in ipairs({ "grr", "gri", "grt", "grn", "gra", "<leader>ss", "<leader>sS" }) do
      local mapping = vim.fn.maparg(lhs, "n", false, true)
      assert(mapping.buffer == 1 and mapping.callback, "buffer-local LSP mapping missing: " .. lhs)
    end
  end)
  check("TSX / JSX / JavaScript LSP and parsers", function()
    open("App.tsx", "typescriptreact", "vtsls")
    open("App.jsx", "javascriptreact", "vtsls")
    open("app.js", "javascript", "vtsls")
  end)
  check("TypeScript completion returns string methods", function()
    vim.fn.writefile({ 'const message = "hello";', "message.toU" }, root .. "/complete.ts")
    open("complete.ts", "typescript", "vtsls")
    local client = assert(vim.lsp.get_clients({ bufnr = 0, name = "vtsls" })[1])
    local response = client:request_sync("textDocument/completion", {
      textDocument = { uri = vim.uri_from_bufnr(0) },
      position = { line = 1, character = 11 },
      context = { triggerKind = 1 },
    }, 8000, 0)
    assert(response and response.result, "completion request failed")
    local found = false
    for _, item in ipairs(response.result.items or response.result) do
      if item.label == "toUpperCase" then
        found = true
      end
    end
    assert(found, "toUpperCase missing from completion response")
  end)
  check("LSP restart attaches a new client and keeps buffer mappings", function()
    local buf = vim.api.nvim_get_current_buf()
    local previous = assert(vim.lsp.get_clients({ bufnr = buf, name = "vtsls" })[1]).id
    vim.cmd.KuroLspRestart()
    assert(
      vim.wait(18000, function()
        local client = vim.lsp.get_clients({ bufnr = buf, name = "vtsls" })[1]
        return client and client.id ~= previous and client.initialized
      end, 100),
      "vtsls did not restart"
    )
    assert(vim.fn.maparg("grn", "n", false, true).buffer == 1)
  end)
  check("Astro LSP and embedded parser", function()
    open("page.astro", "astro", "astro")
  end)
  check("C++ clangd and parser", function()
    open("main.cpp", "cpp", "clangd")
  end)
  check("Lua LSP and parser", function()
    open("main.lua", "lua", "lua_ls")
  end)
  check("Prettier formats JavaScript", function()
    vim.cmd.edit(root .. "/app.js")
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "const data={hello:'world'}" })
    local err
    require("conform").format({ async = false, timeout_ms = 8000, lsp_format = "never" }, function(e)
      err = e
    end)
    assert(not err, tostring(err))
    local text = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    assert(text:find('const data = { hello: "world" };', 1, true), text)
    vim.cmd.write()
  end)
  check("Harpoon add, jump, floating menu", function()
    local h = require("harpoon")
    h:list():add()
    vim.cmd.edit(root .. "/main.ts")
    h:list():select(1)
    assert(vim.api.nvim_buf_get_name(0) == root .. "/app.js")
    h.ui:toggle_quick_menu(h:list(), { border = "rounded" })
    assert(vim.api.nvim_win_get_config(0).relative ~= "")
    h.ui:close_menu()
  end)
  check("Oil creates and renames files as a floating buffer", function()
    local oil = require("oil")
    oil.open_float(root)
    assert(vim.wait(4000, function()
      return oil.get_current_dir() ~= nil and vim.bo.modifiable
    end, 50))
    vim.wait(300)
    assert(vim.api.nvim_win_get_config(0).relative ~= "")
    vim.api.nvim_buf_set_lines(0, -1, -1, false, { "oil-created.txt" })
    local done, failure
    oil.save({ confirm = false }, function(err)
      failure = err
      done = true
    end)
    assert(vim.wait(4000, function()
      return done
    end, 30))
    assert(not failure, tostring(failure))
    assert(vim.uv.fs_stat(root .. "/oil-created.txt"))
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    for i, line in ipairs(lines) do
      if line:find("oil-created.txt", 1, true) then
        vim.api.nvim_buf_set_lines(0, i - 1, i, false, { (line:gsub("oil%-created.txt", "oil-renamed.txt")) })
        break
      end
    end
    done = false
    oil.save({ confirm = false }, function(err)
      failure = err
      done = true
    end)
    assert(vim.wait(4000, function()
      return done
    end, 30))
    assert(not failure, tostring(failure))
    assert(vim.uv.fs_stat(root .. "/oil-renamed.txt"))
    assert(not vim.uv.fs_stat(root .. "/oil-created.txt"))
    oil.close()
  end)
  check("large files skip LSP and Treesitter", function()
    vim.fn.writefile({ string.rep("x", 1024 * 1024 + 1) }, root .. "/large.js")
    vim.cmd.edit(root .. "/large.js")
    assert(vim.bo.filetype == "bigfile", vim.bo.filetype)
    assert(not vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()])
    assert(#vim.lsp.get_clients({ bufnr = 0 }) == 0)
  end)
  check("no startup / plugin errors", function()
    assert(vim.v.errmsg == "", vim.v.errmsg)
  end)
  local failed = 0
  for _, r in ipairs(results) do
    if not r.ok then
      failed = failed + 1
    end
  end
  vim.fn.writefile({ vim.json.encode(results) }, vim.env.KURO_TEST_RESULT or "/tmp/kuro-smoke-results.json")
  vim.cmd(failed == 0 and "qa!" or "cquit " .. failed)
end, 100)
