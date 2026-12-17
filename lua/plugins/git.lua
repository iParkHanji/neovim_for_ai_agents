vim.api.nvim_create_autocmd("BufReadPre", {
  group = vim.api.nvim_create_augroup("gitsigns_setup", { clear = true }),
  once = true,
  callback = function()
    require("gitsigns").setup()
  end,
})

vim.keymap.set("n", "]g", ":Gitsigns next_hunk<CR>", { desc = "Goto next git hunk" })
vim.keymap.set("n", "[g", ":Gitsigns prev_hunk<CR>", { desc = "Goto previous git hunk" })
vim.keymap.set("n", "gS", ":Gitsigns stage_buffer<CR>", { desc = "Stage Buffer" })
vim.keymap.set("n", "gx", ":Gitsigns reset_hunk<CR>", { desc = "Reset Hunk" })
vim.keymap.set("n", "gs", ":Gitsigns stage_hunk<CR>", { desc = "Stage Hunk" })
vim.keymap.set("n", "gX", ":Gitsigns reset_buffer<CR>", { desc = "Reset Buffer" })
vim.keymap.set("n", "gu", ":Gitsigns undo_stage_hunk<CR>", { desc = "Undo Stage Hunk" })
vim.keymap.set("n", "gh", ":Gitsigns preview_hunk<CR>", { desc = "Preview Hunk" })

vim.keymap.set("n", "<leader>gg", "<cmd>Git<cr>", { desc = "Fugitive status" })
vim.keymap.set("n", "<leader>gc", "<cmd>Git commit<cr>", { desc = "Fugitive commit" })
vim.keymap.set("n", "<leader>gb", "<cmd>Git blame<cr>", { desc = "Fugitive blame" })
vim.keymap.set("n", "<leader>gl", "<cmd>Git log --oneline<cr>", { desc = "Fugitive log" })

vim.api.nvim_create_autocmd("VimEnter", {
  group = vim.api.nvim_create_augroup("diffview_setup", { clear = true }),
  once = true,
  callback = function()
    require("diffview").setup({
      file_panel = {
        position = "bottom",
        height = 20,
      },
    })
  end,
})

vim.keymap.set("n", "<leader>gd", "<cmd>DiffviewOpen<cr>", { desc = "DiffviewOpen" })
vim.keymap.set("n", "<leader>gD", "<cmd>DiffviewClose<cr>", { desc = "DiffviewClose" })
