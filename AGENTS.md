# AGENTS.md

Shared guidance for AI coding agents working in this repository.

## Current State

- Plugin loader: lazy.nvim (no framework); 22 plugins pinned in `lazy-lock.json`
- LSP: native `vim.lsp.config/enable` (Neovim 0.12 or later; tested on 0.13), nvim-lspconfig for server defaults only.
  Servers come from the system package manager; there is no Mason.
- Completion, commenting, formatting and pane navigation are native: no plugin for them
- SQL workflow is `vim-dadbod` + `vim-dadbod-ui` + `vim-dadbod-completion` (no `sqls`)
- DAP/test extras were removed to keep plugin dependencies small

## Key Files

- `init.lua`: loads the modules under `lua/config/`
- `lua/config/lazy.lua`: lazy.nvim bootstrap and plugin spec loader (update checker off)
- `lua/config/lsp.lua`: native LSP server configs and LspAttach autocmd
- `lua/config/navigate.lua`: C-h/j/k/l across windows, tmux panes and Rex blocks
- `lua/config/format.lua`: `<leader>cf` through the language server or a formatter command
- `lua/config/agent.lua`: the agent bridge (`<leader>a`), target T3 Code (clipboard) > Rex > tmux:
  send references, snippets, diagnostics and hunks; pick changed files and worktrees; capture or
  live-tail an agent pane (its timer runs only while tailing)
- `lua/config/autocmds.lua`: autocmds, including `checktime` on focus and a quiet 2-second timer
  that reloads unmodified buffers an agent rewrote (normal mode only)
- `bin/jdtls-java`: runs jdtls on a JDK 21+ (`ftplugin/java.lua` passes it as `--java-executable`)
- `lua/plugins/*.lua`: plugin specs and overrides
- `README.org`: user-facing docs and keymaps

## Validation Commands

```bash
for f in init.lua lua/config/*.lua lua/plugins/*.lua ftplugin/*.lua; do luac -p "$f"; done
bash -n bin/jdtls-java
nvim --headless "+checkhealth" "+qa"
```

## Editing Rules

- Keep plugin minimization as a project goal; prefer a few lines of Lua over a new plugin.
- Do not re-enable removed extras (`dap.*`, `test.*`) unless explicitly requested.
- For SQL, keep the dadbod workflow; do not reintroduce `sqls` by default.
- No hostnames, connection names, credentials, work material or paths to private files in
  this repository: database connections come from the environment. A local checkout of a
  public plugin is fine when the spec falls back to its public source (`lua/plugins/theme.lua`).
- Update `README.org` when keymaps or workflow docs change.
