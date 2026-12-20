local icons = require("mini.icons")
icons.setup()
icons.mock_nvim_web_devicons()

vim.api.nvim_create_autocmd("BufReadPre", {
  group = vim.api.nvim_create_augroup("mini_ai_setup", { clear = true }),
  once = true,
  callback = function()
    require("mini.ai").setup()
  end,
})

vim.api.nvim_create_autocmd("InsertEnter", {
  group = vim.api.nvim_create_augroup("mini_pairs_setup", { clear = true }),
  once = true,
  callback = function()
    require("mini.pairs").setup()
  end,
})

vim.api.nvim_create_autocmd("VimEnter", {
  group = vim.api.nvim_create_augroup("which_key_setup", { clear = true }),
  once = true,
  callback = function()
    require("which-key").setup({
      preset = "modern",
      delay = 0,
      icons = { mappings = false },
      win = {
        row = -2,
        border = "rounded",
        padding = { 1, 2 },
      },
      spec = {
        { "<leader>a", group = "agent" },
        { "<leader>b", group = "buffer" },
        { "<leader>c", group = "code" },
        { "<leader>f", group = "find" },
        { "<leader>g", group = "git" },
        { "<leader>i", group = "image" },
        { "<leader>x", group = "diagnostics/lists" },
        { "<leader>y", group = "clipboard" },
      },
      plugins = {
        marks = true,
        registers = false,
        spelling = { enabled = false },
        presets = {
          operators = false,
          motions = true,
          text_objects = true,
          windows = true,
          nav = true,
          z = true,
          g = true,
        },
      },
    })
  end,
})
