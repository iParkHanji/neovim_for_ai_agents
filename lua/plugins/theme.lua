-- Prefer the author's local checkout of the colorscheme (works offline);
-- fall back to cloning the colorscheme monorepo from GitHub when the checkout is
-- absent. The plugin lives in its nvim-hanji/ folder, so that folder goes on the runtimepath.
local checkout = vim.fn.expand("~/workspace/colorscheme/nvim-hanji")
if vim.uv.fs_stat(checkout) then
  vim.opt.rtp:prepend(checkout)
else
  vim.pack.add({
    "https://github.com/iParkHanji/colorscheme-hanji",
  }, {
    load = function(p)
      vim.opt.rtp:prepend(p.path .. "/nvim-hanji")
    end,
    confirm = false,
  })
end

-- Follow the terminal instead of pinning a palette. Neovim asks the terminal
-- for its background before user config loads and sets 'background'; Rex/Ghostty
-- follows macOS appearance, so light mode gets the light palette rather than
-- dark foregrounds over a transparent ivory background.
-- `theme` is synced inside load() so Neovim's own reload on :set bg=... also
-- picks the matching palette. Setting it once in setup() is not enough:
-- load() would force 'background' back, and Neovim then drops the scheme.
local hanji = require("hanji")
hanji.setup({ transparent = true })
local load = hanji.load
hanji.load = function()
  hanji.config.theme = vim.o.background
  load()
end
vim.cmd.colorscheme("hanji")
