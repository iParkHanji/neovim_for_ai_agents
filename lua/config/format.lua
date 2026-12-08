-- <leader>cf formats the buffer: through the language server when it can format,
-- else through the command for the filetype below. No formatter plugin is needed.
-- "%" stands for the buffer's file name. The buffer changes only when the command
-- succeeds. The SQL entry keeps the Oracle dialect for sqlfluff; install sqlfluff to use it.
local formatters = {
  sh = { "shfmt", "-i", "2" },
  bash = { "shfmt", "-i", "2" },
  python = { "ruff", "format", "--stdin-filename", "%", "-" },
  sql = { "sqlfluff", "format", "--dialect", "oracle", "-" },
}

local function format_with(cmd)
  local file = vim.api.nvim_buf_get_name(0)
  cmd = vim.tbl_map(function(arg)
    return arg == "%" and file or arg
  end, cmd)
  if vim.fn.executable(cmd[1]) ~= 1 then
    vim.notify(cmd[1] .. " is not installed", vim.log.levels.WARN)
    return
  end
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local res = vim.system(cmd, { stdin = table.concat(lines, "\n") .. "\n", text = true }):wait()
  if res.code ~= 0 then
    vim.notify(cmd[1] .. ": " .. vim.trim(res.stderr or ""), vim.log.levels.ERROR)
    return
  end
  local out = vim.split(res.stdout, "\n", { plain = true })
  if out[#out] == "" then
    table.remove(out)
  end
  local view = vim.fn.winsaveview()
  vim.api.nvim_buf_set_lines(0, 0, -1, false, out)
  vim.fn.winrestview(view)
end

vim.keymap.set("n", "<leader>cf", function()
  if #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/formatting" }) > 0 then
    vim.lsp.buf.format()
  elseif formatters[vim.bo.filetype] then
    format_with(formatters[vim.bo.filetype])
  else
    vim.notify("No formatter for " .. vim.bo.filetype, vim.log.levels.WARN)
  end
end, { desc = "Format buffer" })
