-- Native Neovim LSP configuration (0.12+)
-- nvim-lspconfig provides cmd/filetypes/root_markers defaults.
-- This file adds server-specific settings and enables the servers in use.
--
-- Only languages actually read in the editor get a server. Agents verify with
-- compilers, tests and linters in the terminal, so the editor's servers are for
-- reading code: go to definition, references, hover, diagnostics.
-- Servers come from the system package manager (MacPorts on macOS); there is no Mason.

-- Server-specific settings (override defaults from nvim-lspconfig)
vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      workspace = { checkThirdParty = false },
      telemetry = { enable = false },
    },
  },
})

-- lua_ls: the Neovim config itself; pyright: Python; rust_analyzer: Rust;
-- texlab: LaTeX. Shell is covered by shellcheck through nvim-lint (lint.lua).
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

-- Global LspAttach — native completion + inlay hints
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("native_lsp", { clear = true }),
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client or client.name == "intellij" then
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
