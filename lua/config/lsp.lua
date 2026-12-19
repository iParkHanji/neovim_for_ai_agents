-- Native Neovim LSP configuration (0.12+)
-- All server definitions live here without nvim-lspconfig or lazydev.nvim.
--
-- Only languages actually read in the editor get a server. Agents verify with
-- compilers, tests and linters in the terminal, so the editor's servers are for
-- reading code: go to definition, references, hover, diagnostics.
-- Servers come from the system package manager (MacPorts on macOS); there is no Mason.

vim.lsp.config("lua_ls", {
  cmd = { "lua-language-server" },
  filetypes = { "lua" },
  root_markers = {
    { ".emmyrc.json", ".luarc.json", ".luarc.jsonc" },
    { ".luacheckrc", ".stylua.toml", "stylua.toml", "selene.toml", "selene.yml" },
    { ".git" },
  },
  on_init = function(client)
    if client.workspace_folders then
      local path = client.workspace_folders[1].name
      if
        path ~= vim.fn.stdpath("config")
        and (vim.uv.fs_stat(path .. "/.luarc.json") or vim.uv.fs_stat(path .. "/.luarc.jsonc"))
      then
        return
      end
    end
    client.config.settings = client.config.settings or {}
    local lua_settings = client.config.settings.Lua
    if type(lua_settings) ~= "table" then
      lua_settings = {}
    end
    ---@cast lua_settings table
    client.config.settings.Lua = vim.tbl_deep_extend("force", lua_settings, {
      runtime = {
        version = "LuaJIT",
        path = { "lua/?.lua", "lua/?/init.lua" },
      },
      workspace = {
        checkThirdParty = false,
        library = { vim.env.VIMRUNTIME },
      },
    })
  end,
  settings = {
    Lua = {
      workspace = { checkThirdParty = false },
      telemetry = { enable = false },
      hint = { enable = true, semicolon = "Disable" },
    },
  },
})

vim.lsp.config("pyright", {
  cmd = { "pyright-langserver", "--stdio" },
  filetypes = { "python" },
  root_markers = {
    "pyrightconfig.json",
    "pyproject.toml",
    "setup.py",
    "setup.cfg",
    "requirements.txt",
    "Pipfile",
    ".git",
  },
  settings = {
    pyright = {
      disableTaggedHints = true,
    },
    python = {
      analysis = {
        autoSearchPaths = true,
        useLibraryCodeForTypes = true,
        diagnosticMode = "openFilesOnly",
      },
    },
  },
})

vim.lsp.config("rust_analyzer", {
  cmd = { "rust-analyzer" },
  filetypes = { "rust" },
  root_markers = { "Cargo.toml", "rust-project.json", ".git" },
})

vim.lsp.config("texlab", {
  cmd = { "texlab" },
  filetypes = { "tex", "plaintex", "bib" },
  root_markers = { ".latexmkrc", "latexmkrc", ".texlabroot", "texlabroot", "Tectonic.toml", ".git" },
})

-- lua_ls: the Neovim config itself; pyright: Python; rust_analyzer: Rust;
-- texlab: LaTeX. Shell is covered by native shellcheck integration (lint.lua).
vim.lsp.enable({ "lua_ls", "pyright", "rust_analyzer", "texlab" })

-- silverplate (https://github.com/ie-on-ai/silverplate): the author's local word-list
-- prose checker. Used only when on PATH, and only under a folder that opts in
-- (.silverplate.toml or .jargon-terms.csv in it or a parent); workspace_required
-- keeps it off everywhere else.
if vim.fn.executable("silverplate") == 1 then
  vim.lsp.config("silverplate", {
    cmd = { "silverplate", "lsp" },
    filetypes = { "org", "markdown", "html", "text" },
    root_markers = { ".silverplate.toml", ".jargon-terms.csv" },
    workspace_required = true,
  })
  vim.lsp.enable("silverplate")
end

-- Inline diagnostic text sorted by severity (errors first)
vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
})

-- Global LspAttach — native completion + inlay hints
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("native_lsp", { clear = true }),
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client then
      return
    end
    -- Native completion with autotrigger
    if client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, args.data.client_id, args.buf, {
        autotrigger = true,
      })
    end
    -- Inlay hints
    if client:supports_method("textDocument/inlayHint") then
      vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })
    end
  end,
})
