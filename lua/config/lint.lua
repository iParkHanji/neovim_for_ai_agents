-- Native async shellcheck linting via vim.system() -> vim.diagnostic.set().
-- Replaces nvim-lint when shellcheck on sh/bash is the only linter in use.

local ns = vim.api.nvim_create_namespace("shellcheck")

local severities = {
  error = vim.diagnostic.severity.ERROR,
  warning = vim.diagnostic.severity.WARN,
  info = vim.diagnostic.severity.INFO,
  style = vim.diagnostic.severity.HINT,
}

local function lint_buffer(bufnr)
  if vim.fn.executable("shellcheck") ~= 1 then
    return
  end
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  local ft = vim.bo[bufnr].filetype
  if ft ~= "sh" and ft ~= "bash" then
    return
  end

  local name = vim.api.nvim_buf_get_name(bufnr)
  local cwd = name ~= "" and vim.fs.dirname(name) or nil
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local stdin = table.concat(lines, "\n") .. "\n"

  vim.system(
    { "shellcheck", "-f", "json1", "--external-sources", "-" },
    { stdin = stdin, text = true, cwd = cwd },
    vim.schedule_wrap(function(res)
      if not vim.api.nvim_buf_is_valid(bufnr) then
        return
      end
      if not res.stdout or res.stdout == "" then
        return
      end
      local ok, decoded = pcall(vim.json.decode, res.stdout)
      if not ok or type(decoded) ~= "table" or type(decoded.comments) ~= "table" then
        return
      end
      local diags = {}
      for _, c in ipairs(decoded.comments) do
        diags[#diags + 1] = {
          lnum = math.max(0, (c.line or 1) - 1),
          col = math.max(0, (c.column or 1) - 1),
          end_lnum = math.max(0, (c.endLine or c.line or 1) - 1),
          end_col = math.max(0, (c.endColumn or c.column or 1) - 1),
          severity = severities[c.level] or vim.diagnostic.severity.WARN,
          source = "shellcheck",
          code = c.code and ("SC" .. tostring(c.code)) or nil,
          message = c.message or "",
        }
      end
      vim.diagnostic.set(ns, bufnr, diags)
    end)
  )
end

vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "InsertLeave" }, {
  group = vim.api.nvim_create_augroup("native_shellcheck", { clear = true }),
  callback = function(args)
    lint_buffer(args.buf)
  end,
})
