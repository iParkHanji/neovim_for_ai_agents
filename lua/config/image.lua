-- Native Neovim 0.13 PNG preview for Markdown and Org links via vim.ui.img
-- and vim.net.request (no plugin required; Kitty graphics protocol, PNG only).

local M = {}

local PNG_SIG = "\137PNG\r\n\026\n"
local active_id = nil
local active_buf = nil
local active_line = nil

--- Extract a local path or http(s) URL from a Markdown image or Org image link.
--- @param line string
--- @return string|nil
function M.extract_target(line)
  if type(line) ~= "string" then
    return nil
  end
  local md = line:match("!%[[^%]]-%]%((.-)%)")
  if md then
    md = vim.trim(md)
    local angled = md:match("^<(.-)>")
    if angled then
      md = angled
    else
      md = md:gsub("%s+[\"'].*$", "")
    end
    md = vim.trim(md)
    return md ~= "" and md or nil
  end

  local org_file = line:match("%[%[file:([^%]]+)%]")
  if org_file then
    return vim.trim(org_file)
  end

  local org_url = line:match("%[%[(https?://[^%]]+)%]")
  if org_url then
    return vim.trim(org_url)
  end

  local org_png = line:match("%[%[([^%]]+%.[Pp][Nn][Gg])%]")
  if org_png then
    return vim.trim(org_png)
  end

  return nil
end

function M.clear()
  if active_id and vim.ui and vim.ui.img then
    pcall(vim.ui.img.del, active_id)
  end
  active_id = nil
  active_buf = nil
  active_line = nil
end

local function is_png(data)
  return type(data) == "string" and #data >= 8 and data:sub(1, 8) == PNG_SIG
end

local function display_png(data, bufnr, lnum)
  if not (vim.ui and vim.ui.img) then
    return
  end
  if not is_png(data) then
    vim.notify("Native preview supports PNG images only", vim.log.levels.WARN)
    return
  end
  M.clear()
  local win = vim.api.nvim_get_current_win()
  local pos = vim.api.nvim_win_get_position(win)
  local w_width = vim.api.nvim_win_get_width(win)
  local w_height = vim.api.nvim_win_get_height(win)
  local cursor_row = vim.fn.winline()
  local width = math.max(10, math.min(50, w_width - 4))
  local height = math.max(6, math.min(20, w_height - 4))
  local row = math.min(math.max(1, pos[1] + cursor_row + 1), math.max(1, vim.o.lines - height))
  local col = math.min(math.max(1, pos[2] + 3), math.max(1, vim.o.columns - width))

  local ok, id_or_err = pcall(vim.ui.img.set, data, {
    row = row,
    col = col,
    width = width,
    height = height,
    zindex = 50,
  })
  if not ok then
    vim.notify("Image preview unavailable in this terminal: " .. tostring(id_or_err), vim.log.levels.WARN)
    return
  end
  active_id = id_or_err
  active_buf = bufnr
  active_line = lnum
end

local function resolve_local_path(target, bufnr)
  if target:match("^~") then
    return vim.fs.normalize(target)
  end
  if target:match("^/") then
    return target
  end
  local buf_name = vim.api.nvim_buf_get_name(bufnr)
  local base = buf_name ~= "" and vim.fs.dirname(buf_name) or (vim.uv.cwd() or ".")
  return vim.fs.normalize(base .. "/" .. target)
end

function M.toggle_preview()
  if not (vim.ui and vim.ui.img) then
    vim.notify("vim.ui.img requires Neovim 0.13+", vim.log.levels.WARN)
    return
  end
  local bufnr = vim.api.nvim_get_current_buf()
  local lnum = vim.api.nvim_win_get_cursor(0)[1]
  if active_id and active_buf == bufnr and active_line == lnum then
    M.clear()
    return
  end

  local line = vim.api.nvim_get_current_line()
  local target = M.extract_target(line)
  if not target then
    vim.notify("No Markdown or Org image link on the current line", vim.log.levels.INFO)
    return
  end

  if target:match("^https?://") then
    if not (vim.net and vim.net.request) then
      vim.notify("vim.net.request requires Neovim 0.13+", vim.log.levels.WARN)
      return
    end
    vim.net.request(target, {}, function(err, res)
      vim.schedule(function()
        if err then
          vim.notify("Image download failed: " .. tostring(err), vim.log.levels.WARN)
          return
        end
        if not res or (res.status and res.status ~= 200) or not res.body then
          vim.notify("Image download returned status " .. tostring(res and res.status or "unknown"), vim.log.levels.WARN)
          return
        end
        if vim.api.nvim_buf_is_valid(bufnr) and vim.api.nvim_get_current_buf() == bufnr then
          display_png(res.body, bufnr, lnum)
        end
      end)
    end)
    return
  end

  local path = resolve_local_path(target, bufnr)
  if vim.fn.filereadable(path) ~= 1 then
    vim.notify("Image file not found: " .. path, vim.log.levels.WARN)
    return
  end
  local data = vim.fn.readblob(path)
  if type(data) ~= "string" then
    -- Convert vim.Blob userdata/list to string if needed
    data = tostring(data)
  end
  display_png(data, bufnr, lnum)
end

if vim.ui and vim.ui.img then
  vim.keymap.set("n", "<leader>ip", M.toggle_preview, { desc = "Preview PNG image on line" })
  vim.keymap.set("n", "<leader>ix", M.clear, { desc = "Dismiss image preview" })

  local group = vim.api.nvim_create_augroup("native_image_preview", { clear = true })
  vim.api.nvim_create_autocmd({ "BufLeave", "WinScrolled", "InsertEnter", "VimLeavePre" }, {
    group = group,
    callback = M.clear,
  })
end

return M
