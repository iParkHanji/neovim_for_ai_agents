-- Key-binding checks for the whole config: cancelling a prompt, the agent leader keys,
-- and keys the config must not break. Run from the repository root:
--   nvim --headless -c 'luafile tests/keys.lua'
-- It exits 0 when every check passes and 1 otherwise, listing what failed.

local function run()
local failures = {}
local function check(ok, message)
  if not ok then
    table.insert(failures, message)
  end
end

-- The prompt is snacks.input (vim.ui.input). A headless run has no UI to open it in,
-- so check the keys it will be built with: Esc and Ctrl-c must cancel from insert mode.
local keys = (require("snacks").config.get("input", {}).win or {}).keys or {}
local function cancels(key, mode)
  for _, spec in pairs(keys) do
    if type(spec) == "table" and spec[1] == key then
      local modes = type(spec.mode) == "table" and spec.mode or { spec.mode }
      local action = type(spec[2]) == "table" and spec[2] or { spec[2] }
      if vim.tbl_contains(modes, mode) and vim.tbl_contains(action, "cancel") then
        return true
      end
    end
  end
  return false
end
check(cancels("<esc>", "i"), "one <Esc> in insert mode does not cancel the input prompt")
check(cancels("<c-c>", "i"), "<C-c> in insert mode does not cancel the input prompt")

-- The agent and git keys exist, each on its own.
local leader = vim.g.mapleader or " "
local seen = {}
for _, spec in ipairs({
  { "aa", "n" }, { "ar", "n" }, { "ar", "x" }, { "as", "x" }, { "ax", "n" }, { "ax", "x" },
  { "ah", "n" }, { "ad", "n" }, { "aw", "n" }, { "ac", "n" }, { "am", "n" },
}) do
  local lhs, mode = leader .. spec[1], spec[2]
  local map = vim.fn.maparg(lhs, mode, false, true)
  check(map.lhs ~= nil, "no " .. mode .. "-mode mapping for " .. lhs)
  if map.lhs ~= nil then
    local id = mode .. (map.rhs or tostring(map.callback))
    check(not seen[id], lhs .. " duplicates another agent key")
    seen[id] = true
  end
end

-- Standard keys the config relies on keep working.
check(vim.fn.maparg("<Esc>", "n") == "" or vim.fn.maparg("<Esc>", "n"):find("nohl"),
  "<Esc> in normal mode is mapped to something other than clearing the search highlight")

if #failures > 0 then
  io.stderr:write("key checks failed:\n  " .. table.concat(failures, "\n  ") .. "\n")
  vim.cmd("cquit 1")
else
  print("key checks passed")
  vim.cmd("qa!")
end
end

-- Plugins such as snacks install vim.ui.input once start-up is done, which is after -c.
if vim.v.vim_did_enter == 1 then
  run()
else
  vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = function() vim.schedule(run) end })
end
