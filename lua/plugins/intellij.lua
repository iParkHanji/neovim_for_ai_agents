-- Defer loading intellij-lsp.nvim until a Java or Kotlin file opens so non-Java
-- sessions and headless checks never trigger its ~385 MB server download.
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("intellij_lsp_lazy", { clear = true }),
  pattern = { "java", "kotlin" },
  once = true,
  callback = function()
    vim.cmd.packadd("intellij-lsp.nvim")
    require("intellij-lsp").setup({
      keymaps = { prefix = "<localleader>" }, -- avoids <leader>b (bn/bp) and visual <leader>rr clashes
      colorscheme = false, -- keep Hanji colorscheme
      git = false, -- Fugitive + Gitsigns + Diffview handle git
      completeopt = false, -- keep options.lua completeopt (noselect, popup)
      run = false, -- no nvim-dap in this config
      test = false,
      debug = false,
    })
  end,
})
