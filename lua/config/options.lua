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

local o = vim.o

-- Appearance
o.cursorline = true
o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.showmode = false
o.showcmd = true
o.cmdheight = 0
o.showcmdloc = "statusline"
o.termguicolors = true
o.list = true
o.wrap = false
o.linebreak = true
o.laststatus = 3
o.pumheight = 10
o.smoothscroll = true
o.conceallevel = 2

-- Editing
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.shiftround = true
o.smartindent = true
vim.opt.formatoptions:append("r")
o.virtualedit = "block"
--outside nvim edit
o.autoread = true

-- Search
o.ignorecase = true
o.smartcase = true
o.inccommand = "split"
o.grepprg = "rg --vimgrep"
o.grepformat = "%f:%l:%c:%m"

-- Windows
o.splitbelow = true
o.splitright = true
o.splitkeep = "cursor"
o.winminwidth = 5
o.scrolloff = 10
o.sidescrolloff = 8

-- Folds
o.foldlevel = 20
o.foldmethod = "expr"
o.foldexpr = "v:lua.vim.treesitter.foldexpr()"

-- Files & undo
o.autowrite = true
o.confirm = true
o.undofile = true
o.undolevels = 10000
o.updatetime = 200

-- Clipboard
o.clipboard = "unnamedplus"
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
o.completeopt = "menu,menuone,noselect,popup"
o.wildmode = "longest:full,full"

-- Session
o.sessionoptions = "buffers,curdir,tabpages,winsize,help,globals,skiprtp,folds"

-- Shell
o.shell = "zsh"

-- Mouse
o.mouse = "a"

-- Timing
o.timeoutlen = 300
o.jumpoptions = "view"
