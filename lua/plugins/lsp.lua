return {
  {
    "neovim/nvim-lspconfig",
    lazy = false,
    -- Provides cmd/filetypes/root_markers defaults for all servers.
    -- Must load before config/lsp.lua calls vim.lsp.enable().
  },
  {
    "JetBrains/intellij-lsp.nvim",
    ft = { "java", "kotlin" }, -- keep non-Java sessions and headless runs free of the 385 MB server download
    opts = {
      keymaps = { prefix = "<localleader>" }, -- avoids <leader>b (bn/bp) and visual <leader>rr clashes
      colorscheme = false, -- keep Hanji colorscheme
      git = false, -- Fugitive + Gitsigns + Diffview handle git
      completeopt = false, -- keep options.lua completeopt (noselect, popup)
      run = false, -- no nvim-dap in this config
      test = false,
      debug = false,
    },
  },
}
