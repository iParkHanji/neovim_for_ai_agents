-- buffer
vim.keymap.set("n", "<leader>bn", "<cmd>bn<cr>", { desc = "Next" })
vim.keymap.set("n", "<leader>bp", "<cmd>bp<cr>", { desc = "Previous" })

-- increment/decrement (match Doom Emacs evil-numbers bindings)
vim.keymap.set("n", "g=", "<C-a>", { desc = "Increment number" })
vim.keymap.set("n", "g-", "<C-x>", { desc = "Decrement number" })
vim.keymap.set("v", "g=", "g<C-a>", { desc = "Increment numbers sequentially" })
vim.keymap.set("v", "g-", "g<C-x>", { desc = "Decrement numbers sequentially" })

-- clipboard (matches Emacs SPC y pattern)
vim.keymap.set("v", "<leader>y", '"+y', { desc = "Yank to clipboard" })
vim.keymap.set("n", "<leader>yp", '"+p', { desc = "Paste from clipboard (after)" })
vim.keymap.set("n", "<leader>yP", '"+P', { desc = "Paste from clipboard (before)" })

-- window zoom toggle (matches tmux C-b z)
vim.keymap.set("n", "<C-w>z", function()
  if vim.t.zoom_winid then
    vim.cmd("wincmd =")
    vim.t.zoom_winid = nil
  else
    vim.t.zoom_winid = vim.api.nvim_get_current_win()
    vim.cmd("wincmd _")
    vim.cmd("wincmd |")
  end
end, { desc = "Zoom toggle" })

vim.keymap.set("v", "<C-s>", "<cmd>sort<CR>") -- Sort highlighted text in visual mode with Control+S
vim.keymap.set("v", "<leader>rr", '"hy:%s/<C-r>h//g<left><left>') -- Replace all instances of highlighted words
vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv") -- Move current line down
vim.keymap.set("v", "K", ":m '>-2<CR>gv=gv") -- Move current line up

-- Diagnostics, lists, TODO search, and undo tree
vim.keymap.set("n", "<leader>xx", function() require("snacks").picker.diagnostics() end, { desc = "Diagnostics (snacks)" })
vim.keymap.set("n", "<leader>xX", function() require("snacks").picker.diagnostics_buffer() end, { desc = "Buffer diagnostics (snacks)" })
vim.keymap.set("n", "<leader>xq", function()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].buftype == "quickfix" and vim.fn.getwininfo(win)[1].loclist == 0 then
      vim.cmd("cclose")
      return
    end
  end
  vim.cmd("copen")
end, { desc = "Quickfix list toggle" })
vim.keymap.set("n", "<leader>xl", function()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local info = vim.fn.getwininfo(win)[1]
    if info and info.loclist == 1 then
      vim.cmd("lclose")
      return
    end
  end
  pcall(function()
    vim.cmd("lopen")
  end)
end, { desc = "Location list toggle" })
vim.keymap.set("n", "<leader>xt", function()
  require("snacks").picker.grep({ search = "TODO|FIXME|HACK" })
end, { desc = "TODOs (grep)" })
vim.keymap.set("n", "<leader>u", function()
  vim.cmd.packadd("nvim.undotree")
  require("undotree").open()
end, { desc = "Undo tree" })
