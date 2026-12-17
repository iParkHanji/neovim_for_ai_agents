require("snacks").setup({
  dashboard = { enabled = false },
  picker = { enabled = true },
  explorer = { enabled = true },
  indent = { enabled = true },
  words = { enabled = true },
  quickfile = { enabled = true },
  scope = { enabled = true },
  notifier = { enabled = true },
  bigfile = { enabled = true },
  statuscolumn = { enabled = true },
  input = { enabled = true },
  scroll = { enabled = false },
})

vim.keymap.set("n", "<leader>ff", function() require("snacks").picker.files() end, { desc = "Find files" })
vim.keymap.set("n", "<leader>fg", function() require("snacks").picker.grep() end, { desc = "Grep" })
vim.keymap.set("n", "<leader>fb", function() require("snacks").picker.buffers() end, { desc = "Buffers" })
vim.keymap.set("n", "<leader>fh", function() require("snacks").picker.help() end, { desc = "Help" })
vim.keymap.set("n", "<leader>fr", function() require("snacks").picker.recent() end, { desc = "Recent files" })
vim.keymap.set("n", "<leader>e", function() require("snacks").explorer() end, { desc = "File explorer" })
