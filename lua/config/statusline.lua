-- Zero-dependency native statusline matching Emacs `kp-modeline.el' + `kp-icons.el'.
-- Uses only live Vim/Neovim state (`gitsigns_head`, `vim.lsp`, `vim.diagnostic`) with
-- zero shell forks and Hanji-adaptive highlight groups refreshed on ColorScheme.

local mode_map = {
  n = { " N ", "KpStNormal" },
  no = { " O ", "KpStOperator" },
  nov = { " O ", "KpStOperator" },
  noV = { " O ", "KpStOperator" },
  ["no\22"] = { " O ", "KpStOperator" },
  i = { " I ", "KpStInsert" },
  ic = { " I ", "KpStInsert" },
  v = { " V ", "KpStVisual" },
  V = { " V ", "KpStVisual" },
  ["\22"] = { " V ", "KpStVisual" },
  s = { " S ", "KpStVisual" },
  S = { " S ", "KpStVisual" },
  ["\19"] = { " S ", "KpStVisual" },
  R = { " R ", "KpStReplace" },
  Rc = { " R ", "KpStReplace" },
  Rv = { " R ", "KpStReplace" },
  c = { " C ", "KpStCommand" },
  t = { " T ", "KpStTerminal" },
  nt = { " N ", "KpStNormal" },
}

local ft_icon_map = {
  lua = "ƒ",
  python = "ƒ",
  rust = "ƒ",
  c = "ƒ",
  cpp = "ƒ",
  java = "ƒ",
  javascript = "ƒ",
  typescript = "ƒ",
  go = "ƒ",
  sh = "ƒ",
  bash = "ƒ",
  zsh = "ƒ",
  r = "ƒ",
  sql = "ƒ",
  org = "¶",
  markdown = "¶",
  tex = "¶",
  plaintex = "¶",
  text = "¶",
  json = "⚙",
  jsonc = "⚙",
  yaml = "⚙",
  toml = "⚙",
  conf = "⚙",
  diff = "⇄",
  git = "⇄",
  gitcommit = "⇄",
  fugitive = "⇄",
  snacks_picker_list = "▸",
  help = "▤",
  qf = "▤",
  man = "▤",
  terminal = "›",
}

local function setup_highlights()
  local sl = vim.api.nvim_get_hl(0, { name = "StatusLine", link = false })
  local cl = vim.api.nvim_get_hl(0, { name = "CursorLine", link = false })
  local cm = vim.api.nvim_get_hl(0, { name = "Comment", link = false })
  local err = vim.api.nvim_get_hl(0, { name = "DiagnosticError", link = false })
  local warn = vim.api.nvim_get_hl(0, { name = "DiagnosticWarn", link = false })
  local info = vim.api.nvim_get_hl(0, { name = "DiagnosticInfo", link = false })
  local hint = vim.api.nvim_get_hl(0, { name = "DiagnosticHint", link = false })
  local diff_add = vim.api.nvim_get_hl(0, { name = "DiffAdd", link = false })
  local diff_chg = vim.api.nvim_get_hl(0, { name = "DiffChange", link = false })
  local diff_del = vim.api.nvim_get_hl(0, { name = "DiffDelete", link = false })
  local bg = sl.bg
  local fg = sl.fg

  vim.api.nvim_set_hl(0, "KpStNormal", { fg = fg, bg = cl.bg or bg, bold = true })
  vim.api.nvim_set_hl(0, "KpStInsert", { fg = fg, bg = diff_add.bg or bg, bold = true })
  vim.api.nvim_set_hl(0, "KpStVisual", { fg = fg, bg = diff_chg.bg or bg, bold = true })
  vim.api.nvim_set_hl(0, "KpStReplace", { fg = fg, bg = diff_del.bg or bg, bold = true })
  vim.api.nvim_set_hl(0, "KpStOperator", { fg = fg, bg = diff_chg.bg or bg, bold = true })
  vim.api.nvim_set_hl(0, "KpStCommand", { fg = fg, bg = diff_chg.bg or bg, bold = true })
  vim.api.nvim_set_hl(0, "KpStTerminal", { fg = fg, bg = diff_add.bg or bg, bold = true })
  vim.api.nvim_set_hl(0, "KpStDim", { fg = cm.fg or fg, bg = bg })
  vim.api.nvim_set_hl(0, "KpStBuf", { fg = fg, bg = bg, bold = true })
  vim.api.nvim_set_hl(0, "KpStModified", { fg = fg, bg = bg, bold = true, italic = true })
  vim.api.nvim_set_hl(0, "KpStReadonly", { fg = err.fg or fg, bg = bg, bold = true })
  vim.api.nvim_set_hl(0, "KpStErr", { fg = err.fg or fg, bg = bg, bold = true })
  vim.api.nvim_set_hl(0, "KpStWarn", { fg = warn.fg or fg, bg = bg, bold = true })
  vim.api.nvim_set_hl(0, "KpStHint", { fg = hint.fg or info.fg or fg, bg = bg, bold = true })
end

local function hl(group, text)
  return "%#" .. group .. "#" .. text .. "%#StatusLine#"
end

local function mode_segment()
  local m = vim.api.nvim_get_mode().mode
  local spec = mode_map[m] or { " " .. m:sub(1, 1):upper() .. " ", "KpStNormal" }
  return hl(spec[2], spec[1])
end

local function buffer_segment()
  local name = vim.api.nvim_buf_get_name(0)
  local label = name == "" and "[No Name]" or vim.fn.fnamemodify(name, ":~:.")
  if #label > 40 then
    label = vim.fn.pathshorten(label)
  end
  local ro = (vim.bo.readonly or not vim.bo.modifiable) and (hl("KpStReadonly", "") .. " ") or ""
  local group = vim.bo.modified and "KpStModified" or "KpStBuf"
  return ro .. hl(group, label)
end

local function filetype_segment()
  local ft = vim.bo.filetype
  if ft == "" then
    return ""
  end
  local glyph = ft_icon_map[ft] or "·"
  return "  " .. hl("KpStDim", glyph) .. " " .. ft
end

local function git_segment()
  local head = vim.b.gitsigns_head
  if not head or head == "" then
    return ""
  end
  if #head > 22 then
    head = head:sub(1, 21) .. "…"
  end
  return "  " .. hl("KpStDim", "") .. " " .. head
end

local function lsp_segment()
  local clients = vim.lsp.get_clients({ bufnr = 0 })
  if #clients == 0 then
    return ""
  end
  local names = {}
  for _, c in ipairs(clients) do
    names[#names + 1] = c.name
  end
  return "  " .. hl("KpStDim", "[" .. table.concat(names, ",") .. "]")
end

local function diag_segment()
  local counts = vim.diagnostic.count(0)
  local parts = {}
  local e = counts[vim.diagnostic.severity.ERROR] or 0
  local w = counts[vim.diagnostic.severity.WARN] or 0
  local h = (counts[vim.diagnostic.severity.INFO] or 0) + (counts[vim.diagnostic.severity.HINT] or 0)
  if e > 0 then
    parts[#parts + 1] = hl("KpStDim", "×") .. hl("KpStErr", tostring(e))
  end
  if w > 0 then
    parts[#parts + 1] = hl("KpStDim", "!") .. hl("KpStWarn", tostring(w))
  end
  if h > 0 then
    parts[#parts + 1] = hl("KpStDim", "·") .. hl("KpStHint", tostring(h))
  end
  return #parts > 0 and ("  " .. table.concat(parts, " ")) or ""
end

---@return string
function _G.KpStatusline()
  return table.concat({
    " ",
    mode_segment(),
    "  ",
    buffer_segment(),
    filetype_segment(),
    "%<",
    git_segment(),
    lsp_segment(),
    diag_segment(),
    "%=",
    hl("KpStDim", "%S"),
    "  ",
    hl("KpStDim", "%l:%c  %p%%  "),
  })
end

setup_highlights()
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("kp_statusline_hl", { clear = true }),
  callback = setup_highlights,
})

vim.o.statusline = "%!v:lua.KpStatusline()"
