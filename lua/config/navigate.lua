-- C-h/j/k/l move between Neovim windows. At the edge of Neovim they move on to the
-- neighbouring terminal pane: the tmux pane when Neovim runs inside tmux, else the
-- Rex block when it runs in Rex. A-h/j/k/l resize the current window.
-- tmux needs the matching is_vim bindings in tmux.conf to come back into Neovim.

local wincmd = { left = "h", down = "j", up = "k", right = "l" }
local tmux_flag = { left = "L", down = "D", up = "U", right = "R" }
local tmux_edge = { left = "left", down = "bottom", up = "top", right = "right" }

local function navigate(dir)
  local win = vim.api.nvim_get_current_win()
  vim.cmd.wincmd(wincmd[dir])
  if vim.api.nvim_get_current_win() ~= win then
    return
  end
  if vim.env.TMUX then
    -- Stop at the tmux edge instead of wrapping to the far side.
    vim.system({ "tmux", "if-shell", "-F", "#{pane_at_" .. tmux_edge[dir] .. "}", "", "select-pane -" .. tmux_flag[dir] })
  elseif vim.env.REX_BLOCK and vim.fn.executable("rex") == 1 then
    vim.system({ "rex", "focus", dir })
  end
end

for dir, key in pairs(wincmd) do
  vim.keymap.set("n", "<C-" .. key .. ">", function()
    navigate(dir)
  end, { desc = "Go to " .. dir .. " window or pane" })
end

vim.keymap.set("n", "<A-h>", "<cmd>vertical resize -3<cr>", { desc = "Narrower window" })
vim.keymap.set("n", "<A-l>", "<cmd>vertical resize +3<cr>", { desc = "Wider window" })
vim.keymap.set("n", "<A-j>", "<cmd>resize -3<cr>", { desc = "Shorter window" })
vim.keymap.set("n", "<A-k>", "<cmd>resize +3<cr>", { desc = "Taller window" })
