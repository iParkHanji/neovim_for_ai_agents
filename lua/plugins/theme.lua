-- Prefer the author's local checkout of the colorscheme (works offline);
-- fall back to cloning the colorscheme monorepo from GitHub when the checkout is
-- absent. The plugin lives in its nvim-hanji/ folder, so that folder goes on the runtimepath.
local checkout = vim.fn.expand("~/workspace/colorscheme/nvim-hanji")
local source = vim.uv.fs_stat(checkout) and { dir = checkout }
  or {
    url = "https://github.com/iParkHanji/colorscheme-hanji.git",
    init = function(plugin)
      vim.opt.rtp:append(plugin.dir .. "/nvim-hanji")
    end,
  }

return {
  vim.tbl_extend("force", source, {
    name = "hanji",
    lazy = false,
    priority = 1000,
    opts = {
      transparent = true,
    },
    -- Follow the terminal instead of pinning a palette. Neovim asks the terminal
    -- for its background before user config loads and sets 'background'; cmux
    -- follows macOS appearance, so light mode gets the light palette rather than
    -- dark foregrounds over a transparent ivory background.
    -- `theme` is synced inside load() so Neovim's own reload on :set bg=... also
    -- picks the matching palette. Setting it once in setup() is not enough:
    -- load() would force 'background' back, and Neovim then drops the scheme.
    config = function(_, opts)
      local hanji = require("hanji")
      hanji.setup(opts)
      local load = hanji.load
      hanji.load = function()
        hanji.config.theme = vim.o.background
        load()
      end
      vim.cmd.colorscheme("hanji")
    end,
  }),
}
