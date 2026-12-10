-- Rex bridge: hand code to an agent (Claude Code, Codex, a local model) running in
-- another Rex pane, and read the agent's screen back here. Text is pasted into the
-- agent's prompt and never submitted: you press Enter in the agent pane.
--   <leader>aa  choose the agent pane (asked once, then remembered)
--   <leader>ar  send a reference: @file, plus the selected lines in visual mode
--   <leader>as  send the selected lines as a fenced code block (visual mode)
--   <leader>ac  show the agent pane's screen and scrollback in a scratch buffer
if vim.fn.executable("rex") ~= 1 then
  return
end

local function rex(args, stdin)
  local res = vim.system(vim.list_extend({ "rex" }, args), { text = true, stdin = stdin }):wait()
  if res.code ~= 0 then
    local msg = vim.trim(res.stderr ~= "" and res.stderr or res.stdout or "")
    vim.notify("rex " .. args[1] .. ": " .. msg, vim.log.levels.ERROR)
    return nil
  end
  return res.stdout
end

local function last_line(text)
  local lines = vim.split(vim.trim(text or ""), "\n", { plain = true })
  return vim.trim(lines[#lines] or "")
end

-- Offer every other block of every Rex session, with the last line on its screen.
local function pick(on_pick)
  local sessions = vim.json.decode(rex({ "ls", "--json" }) or "{}", { luanil = { object = true } })
  local items = {}
  -- This session first, then the rest in Rex's order.
  local here = vim.json.decode(rex({ "whoami", "--json" }) or "{}", { luanil = { object = true } }) or {}
  local list, rest = {}, {}
  for _, sess in ipairs((sessions and sessions.sessions) or {}) do
    table.insert(sess.session_id == here.session_id and list or rest, sess)
  end
  vim.list_extend(list, rest)
  for _, sess in ipairs(list) do
    local out = rex({ "block", "ls", "-s", sess.session_id, "--json" })
    local ok, data = pcall(vim.json.decode, out or "")
    if ok and type(data) == "table" then
      for _, b in ipairs(data.blocks or {}) do
        if b.block_id ~= vim.env.REX_BLOCK then
          local screen = rex({ "capture", "-s", b.block_id, "-b", b.block_id, "--trim" })
          table.insert(items, {
            id = b.block_id,
            session = sess.label or "",
            here = sess.session_id == here.session_id,
            label = b.label or "",
            last = last_line(screen),
          })
        end
      end
    end
  end
  if #items == 0 then
    vim.notify("No other pane in any Rex session", vim.log.levels.WARN)
    return
  end
  vim.ui.select(items, {
    prompt = "Agent pane",
    format_item = function(it)
      return string.format("%s %-18s %-8s %s  %s", it.here and "●" or " ", it.session:sub(1, 18), it.label, it.id:sub(-6), it.last:sub(1, 50))
    end,
  }, function(choice)
    if choice then
      vim.g.rex_agent_block = choice.id
      if on_pick then
        on_pick(choice.id)
      end
    end
  end)
end

local function with_agent(fn)
  if vim.g.rex_agent_block then
    fn(vim.g.rex_agent_block)
  else
    pick(fn)
  end
end

local function send(text)
  with_agent(function(id)
    if not rex({ "send", "-s", id, "-b", id }, text) then
      vim.g.rex_agent_block = nil -- the pane is gone; ask again next time
    end
  end)
end

-- The selected line range in visual mode, then back to normal mode.
local function selected_lines()
  local a, b = vim.fn.line("v"), vim.fn.line(".")
  if a > b then
    a, b = b, a
  end
  vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
  return a, b
end

local function file_name()
  local name = vim.api.nvim_buf_get_name(0)
  if name == "" then
    vim.notify("This buffer has no file", vim.log.levels.WARN)
    return nil
  end
  -- The full path, with ~ for home: the agent runs in its own working directory,
  -- so a path relative to Neovim's could name a different file there.
  return vim.fn.fnamemodify(name, ":p:~")
end

local function send_reference(visual)
  local file = file_name()
  if not file then
    return
  end
  local text = "@" .. file .. " "
  if visual then
    local a, b = selected_lines()
    text = text .. (a == b and ("line " .. a) or ("lines " .. a .. "-" .. b)) .. " "
  end
  send(text)
end

local function send_selection()
  local file = file_name()
  if not file then
    return
  end
  local a, b = selected_lines()
  local body = table.concat(vim.api.nvim_buf_get_lines(0, a - 1, b, false), "\n")
  local text = string.format("%s lines %d-%d:\n```%s\n%s\n```\n", file, a, b, vim.bo.filetype, body)
  -- Bracketed paste, so the agent takes the newlines as text and does not submit.
  send("\27[200~" .. text .. "\27[201~")
end

local function show_capture()
  with_agent(function(id)
    local out = rex({ "capture", "-s", id, "-b", id, "--trim" })
    if not out then
      vim.g.rex_agent_block = nil
      return
    end
    local buf = vim.fn.bufnr("rex://agent")
    if buf == -1 then
      buf = vim.api.nvim_create_buf(false, true)
      vim.api.nvim_buf_set_name(buf, "rex://agent")
      vim.bo[buf].bufhidden = "hide"
    end
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(out, "\n", { plain = true }))
    local win = vim.fn.bufwinid(buf)
    if win == -1 then
      vim.cmd("botright vsplit")
      win = vim.api.nvim_get_current_win()
      vim.api.nvim_win_set_buf(win, buf)
    end
    vim.api.nvim_set_current_win(win)
    vim.cmd("normal! G")
  end)
end

vim.keymap.set("n", "<leader>aa", function()
  pick()
end, { desc = "Choose agent pane" })
vim.keymap.set("n", "<leader>ar", function()
  send_reference(false)
end, { desc = "Send file reference to agent" })
vim.keymap.set("x", "<leader>ar", function()
  send_reference(true)
end, { desc = "Send line reference to agent" })
vim.keymap.set("x", "<leader>as", send_selection, { desc = "Send selection to agent" })
vim.keymap.set("n", "<leader>ac", show_capture, { desc = "Show agent pane" })
