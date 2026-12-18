-- No plugin here is a remote plugin, so skip the Node, Perl, Python and Ruby hosts.
-- This also quiets their "provider missing" warnings in :checkhealth.
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0

-- Leader keys (must be set before plugins load)
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Disable legacy built-in plugins unused in this setup
for _, plugin in ipairs({ "gzip", "netrw", "netrwPlugin", "tarPlugin", "tohtml", "tutor", "zipPlugin" }) do
  vim.g["loaded_" .. plugin] = 1
end

-- Disable markdown recommended style (overrides shiftwidth in md files)
vim.g.markdown_recommended_style = 0

local opt = vim.opt

-- Appearance
opt.cursorline = true
opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes"
opt.showmode = false
opt.showcmd = true
opt.cmdheight = 0
vim.o.showcmdloc = "statusline"
opt.termguicolors = true
opt.list = true
opt.wrap = false
opt.linebreak = true
opt.laststatus = 3
opt.pumheight = 10
opt.smoothscroll = true
opt.conceallevel = 2

-- Editing
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.shiftround = true
opt.smartindent = true
opt.formatoptions:append("r")
opt.virtualedit = "block"

-- Search
opt.ignorecase = true
opt.smartcase = true
opt.inccommand = "split"
opt.grepprg = "rg --vimgrep"
opt.grepformat = "%f:%l:%c:%m"

-- Windows
opt.splitbelow = true
opt.splitright = true
opt.splitkeep = "cursor"
opt.winminwidth = 5
opt.scrolloff = 10
opt.sidescrolloff = 8

-- Folds
opt.foldlevel = 20
opt.foldmethod = "expr"
opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"

-- Files & undo
opt.autowrite = true
opt.confirm = true
opt.undofile = true
opt.undolevels = 10000
opt.updatetime = 200

-- Clipboard
opt.clipboard = "unnamedplus"
-- Over SSH, copy to the local clipboard with OSC 52. Reading the terminal's clipboard
-- blocks until it answers (or not at all), so paste returns what Neovim last copied.
if vim.env.SSH_TTY or vim.env.SSH_CONNECTION then
  local osc52 = require("vim.ui.clipboard.osc52")
  local last = {}
  local function copy(reg)
    local send = osc52.copy(reg)
    return function(lines, regtype)
      last[reg] = { lines, regtype }
      send(lines)
    end
  end
  local function paste(reg)
    return function()
      return last[reg] or { { "" }, "v" }
    end
  end
  vim.g.clipboard = {
    name = "OSC 52",
    copy = { ["+"] = copy("+"), ["*"] = copy("*") },
    paste = { ["+"] = paste("+"), ["*"] = paste("*") },
  }
end

-- Completion
opt.completeopt = "menu,menuone,noselect,popup"
opt.wildmode = "longest:full,full"

-- Session
opt.sessionoptions = "buffers,curdir,tabpages,winsize,help,globals,skiprtp,folds"

-- Shell
opt.shell = "zsh"

-- Mouse
opt.mouse = "a"

-- Timing
opt.timeoutlen = 300
opt.jumpoptions = "view"
