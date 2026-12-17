-- Built-in Neovim 0.12+ plugin management (vim.pack + nvim-pack-lock.json).
-- Update on purpose with :packupdate (and :w in the review buffer).

vim.api.nvim_create_autocmd("PackChanged", {
  group = vim.api.nvim_create_augroup("pack_hooks", { clear = true }),
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == "nvim-treesitter" and (kind == "install" or kind == "update") then
      if not ev.data.active then
        vim.cmd.packadd("nvim-treesitter")
      end
      pcall(vim.cmd, "TSUpdate")
    end
  end,
})

vim.pack.add({
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  "https://github.com/folke/snacks.nvim",
  "https://github.com/tpope/vim-fugitive",
  "https://github.com/lewis6991/gitsigns.nvim",
  "https://github.com/sindrets/diffview.nvim",
  "https://github.com/nvim-orgmode/orgmode",
  "https://github.com/folke/which-key.nvim",
  "https://github.com/echasnovski/mini.icons",
  "https://github.com/echasnovski/mini.ai",
  "https://github.com/echasnovski/mini.pairs",
}, { confirm = false })

-- Keep installed and lockfile-tracked, but load only on Java/Kotlin filetypes so
-- non-Java sessions and headless runs do not trigger the ~385 MB server download.
vim.pack.add({
  "https://github.com/JetBrains/intellij-lsp.nvim",
}, {
  load = function() end,
  confirm = false,
})

require("plugins.theme")
require("plugins.editor")
require("plugins.snacks")
require("plugins.git")
require("plugins.tree-sitter")
require("plugins.orgmode")
require("plugins.intellij")
