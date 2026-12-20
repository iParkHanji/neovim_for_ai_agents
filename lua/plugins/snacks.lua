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
  input = {
    enabled = true,
    -- One <Esc> or <C-c> cancels a prompt such as the agent message; the default
    -- leaves insert mode first and needs a second <Esc>.
    win = {
      keys = {
        i_esc = { "<esc>", { "cmp_close", "cancel" }, mode = "i", expr = true },
        i_cc = { "<c-c>", "cancel", mode = { "i", "n" } },
      },
    },
  },
  scroll = { enabled = false },
})

-- Pickers & Explorer (aligned with Emacs SPC / , . and SPC g r; <C-q> exports to quickfix)
vim.keymap.set("n", "<leader>/", function() require("snacks").picker.grep() end, { desc = "Grep project" })
vim.keymap.set("n", "<leader>,", function() require("snacks").picker.buffers() end, { desc = "Switch buffer" })
vim.keymap.set("n", "<leader>.", function() require("snacks").picker.files() end, { desc = "Find files" })
vim.keymap.set("n", "<leader>ff", function() require("snacks").picker.files() end, { desc = "Find files" })
vim.keymap.set("n", "<leader>fg", function() require("snacks").picker.grep() end, { desc = "Grep" })
vim.keymap.set("n", "<leader>fb", function() require("snacks").picker.buffers() end, { desc = "Buffers" })
vim.keymap.set("n", "<leader>fh", function() require("snacks").picker.help() end, { desc = "Help" })
vim.keymap.set("n", "<leader>fr", function() require("snacks").picker.recent() end, { desc = "Recent files" })
local function pick_projects()
  require("snacks").picker.projects({
    dev = { "~/workspace", "~/workspace/simulation", "~/org" },
    projects = { "~/.config/emacs", "~/.config/nvim" },
  })
end
vim.keymap.set("n", "<leader>fp", pick_projects, { desc = "Projects / repositories" })
vim.keymap.set("n", "<leader>gr", pick_projects, { desc = "Repositories (projects)" })
vim.keymap.set("n", "<leader>gs", function() require("snacks").picker.git_status() end, { desc = "Git status (picker)" })
vim.keymap.set("n", "<leader>e", function() require("snacks").explorer() end, { desc = "File explorer (root)" })
vim.keymap.set("n", "<leader>E", function()
  local file = vim.api.nvim_buf_get_name(0)
  local dir = file ~= "" and vim.fs.dirname(file) or vim.uv.cwd()
  require("snacks").explorer({ cwd = dir })
end, { desc = "File explorer (current file dir)" })
