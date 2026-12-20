# AGENTS.md

Shared guidance for AI coding agents working in this repository.

## Current State

- Plugin loader: built-in `vim.pack` (`nvim-pack-lock.json`); 12 plugins (11 GitHub plugins tracked in `nvim-pack-lock.json` plus local/GitHub `hanji`)
- LSP: native `vim.lsp.config/enable` in `lua/config/lsp.lua` (Neovim 0.12 or later; tested on 0.13); no server-defaults plugin and no Mason. Servers come from the system package manager.
- Completion, linting (`shellcheck` via `vim.system()`), commenting, formatting, statusline (`lua/config/statusline.lua`), PNG preview (`vim.ui.img` + `vim.net.request`), UI2 messages, undo tree (`nvim.undotree`), and pane navigation are native
- No SQL database plugin or removed DAP/test extras; do not re-add them unless explicitly requested

## Key Files

- `init.lua`: enables `vim._core.ui2` and loads `config/*` modules
- `lua/config/pack.lua`: `PackChanged` hook (`TSUpdate`), `vim.pack.add` declarations, and `lua/plugins/*.lua` requires
- `lua/config/lsp.lua`: native LSP server configs (`lua_ls`, `ruff`, `rust_analyzer`, `texlab`, optional `silverplate`) and `LspAttach` autocmd
- `lua/config/statusline.lua`: zero-dep native statusline synced with Hanji (mode pill, buffer, filetype glyph, git branch, LSP, diagnostics)
- `lua/config/lint.lua`: async `shellcheck` linter via `vim.system()` and `vim.diagnostic.set()`
- `lua/config/image.lua`: native Neovim 0.13 PNG preview (`<leader>ip` / `<leader>ix`) for Markdown and Org links
- `lua/config/navigate.lua`: C-h/j/k/l across windows, tmux panes and Rex blocks
- `lua/config/format.lua`: `<leader>cf` through the language server or a formatter command
- `lua/config/agent.lua`: the agent bridge (`<leader>a`), target T3 Code (clipboard) > Rex > tmux:
  send references, snippets, diagnostics and hunks; pick changed files and worktrees; capture or
  live-tail an agent pane (its timer runs only while tailing)
- `lua/config/autocmds.lua`: autocmds, including `checktime` on focus and a quiet 2-second timer
  that reloads unmodified buffers an agent rewrote (normal mode only)
- `bin/jdtls-java`: runs jdtls on a JDK 21+ (`ftplugin/java.lua` passes it as `--java-executable`)
- `lua/plugins/*.lua`: setup modules loaded by `lua/config/pack.lua`
- `ftplugin/java.lua`: lazy-loads `nvim-jdtls` and attaches `jdtls` on Java buffers
- `tests/check.sh`: single-command config linter (syntax + LuaLS 0-warning check, `tests/keys.lua`, headless options)
- `tests/keys.lua`: headless key-binding regression checks
- `README.org`: user-facing docs and keymaps

## Validation Commands

Run after any config change:

```bash
./tests/check.sh
nvim --headless "+checkhealth" "+qa"
```

## Editing Rules

- Keep plugin minimization as a project goal; prefer built-in Neovim 0.13 APIs and a few lines of Lua over a new plugin.
- Do not reintroduce replaced plugins (`nvim-lspconfig`, `nvim-lint`, `trouble.nvim`, `todo-comments.nvim`, `grug-far.nvim`, `lazydev.nvim`, `nvim-ts-autotag`, `vim-dadbod*`, `dap.*`, `test.*`) unless explicitly requested.
- No hostnames, connection names, credentials, work material or paths to private files in this repository. A local checkout of a public plugin is fine when `lua/plugins/theme.lua` falls back to its public source.
- Update `README.org` when keymaps or workflow docs change.
