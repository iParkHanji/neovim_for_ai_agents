-- Agent bridge: hand code to an agent (Claude Code, Codex, a local model) and read its
-- screen back. The target is found in priority order Rex > tmux > T3 Code > clipboard:
--   Rex pane      inside Rex ($REX_BLOCK and `rex` installed)
--   tmux pane     inside tmux ($TMUX and `tmux` installed)
--   T3 thread     inside T3 Code ($T3CODE_THREAD_ID and `t3` installed): this project's threads
--   clipboard     everywhere else: paste with Cmd+V
-- Rex, tmux and the clipboard never submit: you press Enter in the agent's prompt.
-- A T3 thread is the exception: `t3 thread send` submits the text as its next turn
-- (a busy thread queues it).
--   <leader>aa  choose the target (clipboard, a Rex pane, a tmux pane or a T3 thread)
--   <leader>ar  send a reference: @file, plus the selected lines in visual mode
--   <leader>as  send the selected lines as a fenced code block (visual mode)
--   <leader>ax  send diagnostics: the buffer's, or those on the selected lines
--   <leader>ah  send the git hunk under the cursor
--   <leader>ad  pick changed files (git status)
--   <leader>aw  switch to another git worktree
--   <leader>ac  show the agent pane's screen and scrollback in a scratch buffer
--   <leader>am  toggle live tailing of that scratch buffer
local M = {}

local function run(cmd, stdin, quiet)
  local ok, res = pcall(function()
    return vim.system(cmd, { text = true, stdin = stdin }):wait()
  end)
  if not ok or res.code ~= 0 then
    if not quiet then
      local msg = ok and vim.trim(res.stderr ~= "" and res.stderr or res.stdout or "") or tostring(res)
      vim.notify(cmd[1] .. " " .. (cmd[2] or "") .. ": " .. msg, vim.log.levels.ERROR)
    end
    return nil
  end
  return res.stdout
end

local function last_line(text)
  local lines = vim.split(vim.trim(text or ""), "\n", { plain = true })
  return vim.trim(lines[#lines] or "")
end

local function decode(text)
  local ok, data = pcall(vim.json.decode, text or "", { luanil = { object = true } })
  return ok and type(data) == "table" and data or {}
end

local CLIPBOARD = { kind = "clipboard", label = "Clipboard (T3 Code)" }

-- The kind of target to use when none has been chosen.
function M.auto_kind()
  if vim.env.REX_BLOCK and vim.fn.executable("rex") == 1 then
    return "rex"
  elseif vim.env.TMUX and vim.fn.executable("tmux") == 1 then
    return "tmux"
  elseif vim.env.T3CODE_THREAD_ID and vim.fn.executable("t3") == 1 then
    return "t3"
  end
  return "clipboard"
end

function M.default_target()
  return vim.g.agent_target or (M.auto_kind() == "clipboard" and CLIPBOARD or nil)
end

-- Every other block of every Rex session, this session first, with its last line.
local function rex_panes()
  if vim.fn.executable("rex") ~= 1 then
    return {}
  end
  local here = decode(run({ "rex", "whoami", "--json" }, nil, true))
  local first, rest = {}, {}
  for _, sess in ipairs(decode(run({ "rex", "ls", "--json" }, nil, true)).sessions or {}) do
    table.insert(sess.session_id == here.session_id and first or rest, sess)
  end
  local items = {}
  for _, sess in ipairs(vim.list_extend(first, rest)) do
    local data = decode(run({ "rex", "block", "ls", "-s", sess.session_id, "--json" }, nil, true))
    for _, b in ipairs(data.blocks or {}) do
      if b.block_id ~= vim.env.REX_BLOCK then
        local screen = run({ "rex", "capture", "-s", b.block_id, "-b", b.block_id, "--trim" }, nil, true)
        table.insert(items, {
          kind = "rex",
          id = b.block_id,
          here = sess.session_id == here.session_id,
          label = string.format("Rex %s %s %s", (sess.label or ""):sub(1, 18), b.label or "", b.block_id:sub(-6)),
          last = last_line(screen),
        })
      end
    end
  end
  return items
end

-- Every other tmux pane, this session first, with its last line.
local function tmux_panes()
  if not vim.env.TMUX or vim.fn.executable("tmux") ~= 1 then
    return {}
  end
  local current = { "tmux", "display-message", "-p", "-t", vim.env.TMUX_PANE or "", "#{session_name}" }
  local here = vim.trim(run(current, nil, true) or "")
  local fmt = "#{pane_id}\t#{session_name}\t#{window_index}.#{pane_index}\t#{pane_current_command}"
  local first, rest = {}, {}
  for _, line in ipairs(vim.split(run({ "tmux", "list-panes", "-a", "-F", fmt }, nil, true) or "", "\n")) do
    local id, sess, pos, cmd = line:match("^(%S+)\t(.-)\t(%S+)\t(.*)$")
    if id and id ~= vim.env.TMUX_PANE then
      table.insert(sess == here and first or rest, {
        kind = "tmux",
        id = id,
        here = sess == here,
        label = string.format("tmux %s:%s %s", sess:sub(1, 18), pos, cmd),
        last = last_line(run({ "tmux", "capture-pane", "-p", "-t", id }, nil, true)),
      })
    end
  end
  return vim.list_extend(first, rest)
end

-- This project's T3 Code threads, this one first. Neovim usually runs in the terminal
-- drawer of the thread whose agent made the change, so that thread is a target too.
local function t3_threads()
  if vim.fn.executable("t3") ~= 1 then
    return {}
  end
  local root = vim.fs.root(0, ".git") or vim.uv.cwd()
  local threads = decode(run({ "t3", "thread", "list", "--json", "--project", root }, nil, true))
  local first, rest = {}, {}
  for _, th in ipairs(threads) do
    local here = th.threadId == vim.env.T3CODE_THREAD_ID
    table.insert(here and first or rest, {
      kind = "t3",
      id = th.threadId,
      here = here,
      label = "T3 " .. (th.title or ""):sub(1, 34),
      last = string.format("%s %s", th.status or "", th.model or ""),
    })
  end
  return vim.list_slice(vim.list_extend(first, rest), 1, 15)
end

local function panes(kind)
  if kind == "rex" then
    return rex_panes()
  elseif kind == "tmux" then
    return tmux_panes()
  elseif kind == "t3" then
    return t3_threads()
  end
  return vim.list_extend(vim.list_extend(rex_panes(), tmux_panes()), t3_threads())
end

local function pick(on_pick, items)
  items = items or panes()
  table.insert(items, 1, CLIPBOARD)
  vim.ui.select(items, {
    prompt = "Agent target",
    format_item = function(it)
      if it.kind == "clipboard" then
        return "  " .. it.label
      end
      return string.format("%s %-34s %s", it.here and "●" or " ", it.label, (it.last or ""):sub(1, 50))
    end,
  }, function(choice)
    if choice then
      vim.g.agent_target = { kind = choice.kind, id = choice.id, label = choice.label }
      if on_pick then
        on_pick(vim.g.agent_target)
      end
    end
  end)
end

local function with_target(fn)
  local target = M.default_target()
  if target then
    return fn(target)
  end
  local items = panes(M.auto_kind())
  if #items == 0 then
    return fn(CLIPBOARD) -- no agent pane yet: copy, and ask again next time
  end
  pick(fn, items)
end

local function deliver(target, text)
  if target.kind == "clipboard" then
    vim.fn.setreg("+", text)
    local first = vim.split(vim.trim(text), "\n", { plain = true })[1] or ""
    vim.notify("Copied for T3 Code (paste with Cmd+V): " .. first:sub(1, 60))
    return
  end
  local ok
  if target.kind == "t3" then
    -- Unlike the panes, this submits: the thread takes it as its next turn. The text is a
    -- fragment such as a file reference, so ask for the instruction that goes with it;
    -- an empty note cancels.
    vim.ui.input({ prompt = "Message to " .. target.label .. ": " }, function(note)
      note = vim.trim(note or "")
      if note == "" then
        vim.notify("Not sent: no message")
      elseif run({ "t3", "thread", "send", target.id, "-" }, note .. "\n\n" .. text) then
        vim.notify("Sent to " .. target.label)
      else
        vim.g.agent_target = nil -- the thread is gone; ask again next time
      end
    end)
    return
  elseif target.kind == "rex" then
    -- Bracketed paste, so the agent takes newlines as text and does not submit.
    local body = text:find("\n") and ("\27[200~" .. text .. "\27[201~") or text
    ok = run({ "rex", "send", "-s", target.id, "-b", target.id }, body)
  else
    ok = run({ "tmux", "load-buffer", "-b", "agent", "-" }, text)
      and run({ "tmux", "paste-buffer", "-p", "-d", "-b", "agent", "-t", target.id })
  end
  if not ok then
    vim.g.agent_target = nil -- the pane is gone; ask again next time
  end
end

local function send(text)
  with_target(function(target)
    deliver(target, text)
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
  if name == "" or vim.bo.buftype ~= "" then
    vim.notify("This buffer has no file", vim.log.levels.WARN)
    return nil
  end
  -- The full path, with ~ for home: the agent runs in its own working directory,
  -- so a path relative to Neovim's could name a different file there.
  return vim.fn.fnamemodify(name, ":p:~")
end

local function range_label(a, b)
  return a == b and ("line " .. a) or ("lines " .. a .. "-" .. b)
end

function M.reference(file, a, b)
  return "@" .. file .. " " .. (a and (range_label(a, b) .. " ") or "")
end

local SEVERITY = { "ERROR", "WARN", "INFO", "HINT" }

function M.format_diagnostics(file, diags)
  diags = vim.deepcopy(diags)
  table.sort(diags, function(x, y)
    if x.lnum ~= y.lnum then
      return x.lnum < y.lnum
    elseif x.col ~= y.col then
      return x.col < y.col
    end
    return (x.severity or 9) < (y.severity or 9)
  end)
  local out = {}
  for _, d in ipairs(diags) do
    local origin = vim.tbl_filter(function(s)
      return s ~= nil and s ~= ""
    end, { d.source, d.code and tostring(d.code) })
    table.insert(
      out,
      string.format(
        "@%s:%d [%s] %s%s",
        file,
        d.lnum + 1,
        SEVERITY[d.severity] or "INFO",
        (d.message:gsub("%s*\n%s*", " ")),
        #origin > 0 and (" (" .. table.concat(origin, " ") .. ")") or ""
      )
    )
  end
  return table.concat(out, "\n")
end

local function send_reference(visual)
  local file = file_name()
  if file then
    if visual then
      send(M.reference(file, selected_lines()))
    else
      send(M.reference(file))
    end
  end
end

local function send_selection()
  local file = file_name()
  if not file then
    return
  end
  local a, b = selected_lines()
  local body = table.concat(vim.api.nvim_buf_get_lines(0, a - 1, b, false), "\n")
  send(string.format("@%s %s:\n```%s\n%s\n```\n", file, range_label(a, b), vim.bo.filetype, body))
end

local function send_diagnostics(visual)
  local file = file_name()
  if not file then
    return
  end
  local diags = vim.diagnostic.get(0)
  if visual then
    local a, b = selected_lines()
    diags = vim.tbl_filter(function(d)
      return d.lnum + 1 <= b and (d.end_lnum or d.lnum) + 1 >= a
    end, diags)
  end
  if #diags == 0 then
    vim.notify("No diagnostics here", vim.log.levels.WARN)
    return
  end
  send(M.format_diagnostics(file, diags) .. "\n")
end

-- Hunks of the current file as { a, b, head, lines }: from gitsigns when it is
-- attached, else from `git diff -U0` against the file on disk.
local function hunks()
  local ok, gitsigns = pcall(require, "gitsigns")
  local list = ok and gitsigns.get_hunks(0)
  if list then
    return vim.tbl_map(function(h)
      local start = math.max(h.added.start, 1)
      return { a = start, b = start + math.max(h.added.count, 1) - 1, head = h.head, lines = h.lines }
    end, list)
  end
  local path = vim.api.nvim_buf_get_name(0)
  local diff = run({ "git", "-C", vim.fs.dirname(path), "diff", "-U0", "--", path }, nil, true) or ""
  local out = {}
  for _, line in ipairs(vim.split(diff, "\n", { plain = true })) do
    local start, count = line:match("^@@ %-%S+ %+(%d+),?(%d*) @@")
    if start then
      start, count = math.max(tonumber(start) or 1, 1), tonumber(count) or 1
      table.insert(out, { a = start, b = start + math.max(count, 1) - 1, head = line, lines = {} })
    elseif out[1] and line:match("^[-+ ]") then
      table.insert(out[#out].lines, line)
    end
  end
  return out
end

local function send_hunk()
  local file = file_name()
  if not file then
    return
  end
  local row = vim.fn.line(".")
  for _, h in ipairs(hunks()) do
    if row >= h.a and row <= h.b then
      local diff = table.concat(vim.list_extend({ h.head }, h.lines), "\n")
      return send(string.format("@%s %s\n```diff\n%s\n```\n", file, range_label(h.a, h.b), diff))
    end
  end
  vim.notify("The cursor is not on a changed hunk", vim.log.levels.WARN)
end

local function git_root()
  local name = vim.api.nvim_buf_get_name(0)
  local dir = (name ~= "" and vim.bo.buftype == "") and vim.fs.dirname(name) or vim.fn.getcwd()
  return vim.trim(run({ "git", "-C", dir, "rev-parse", "--show-toplevel" }, nil, true) or "")
end

local function pick_worktree()
  local root = git_root()
  if root == "" then
    vim.notify("Not inside a git repository", vim.log.levels.WARN)
    return
  end
  local trees = {}
  for _, line in ipairs(vim.split(run({ "git", "-C", root, "worktree", "list", "--porcelain" }) or "", "\n")) do
    local path = line:match("^worktree (.+)$")
    if path then
      table.insert(trees, { path = path, branch = "(detached)", here = path == root })
    elseif trees[1] then
      local branch = line:match("^branch refs/heads/(.+)$")
      trees[#trees].branch = branch or (line == "bare" and "(bare)") or trees[#trees].branch
    end
  end
  vim.ui.select(trees, {
    prompt = "Worktree",
    format_item = function(t)
      return string.format("%s %-28s %s", t.here and "●" or " ", t.branch, vim.fn.fnamemodify(t.path, ":~"))
    end,
  }, function(choice)
    if not choice then
      return
    end
    vim.cmd.tcd(choice.path)
    vim.notify("Worktree: " .. choice.branch .. "  " .. vim.fn.fnamemodify(choice.path, ":~"))
    if vim.trim(run({ "git", "-C", choice.path, "status", "--porcelain" }, nil, true) or "") ~= "" then
      require("snacks").picker.git_status()
    end
  end)
end

-- The command that prints a pane's screen and scrollback.
local function capture_cmd(target)
  if target.kind == "rex" then
    return { "rex", "capture", "-s", target.id, "-b", target.id, "--trim" }
  elseif target.kind == "t3" then
    return { "t3", "thread", "show", target.id, "--messages", "8" }
  end
  return { "tmux", "capture-pane", "-p", "-J", "-S", "-2000", "-t", target.id }
end

local MONITOR = "agent://monitor"

local function set_monitor(buf, out)
  local lines = vim.split(out:gsub("%s+$", ""), "\n", { plain = true })
  local win = vim.fn.bufwinid(buf)
  local follow = win == -1
    or win ~= vim.api.nvim_get_current_win()
    or vim.api.nvim_win_get_cursor(win)[1] == vim.api.nvim_buf_line_count(buf)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  if win ~= -1 and follow then
    vim.api.nvim_win_set_cursor(win, { #lines, 0 })
  end
end

local function monitor_buf()
  local buf = vim.fn.bufnr(MONITOR)
  if buf == -1 then
    buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_name(buf, MONITOR)
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "hide"
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, silent = true, desc = "Close monitor" })
  end
  return buf
end

local function pane_target(fn)
  with_target(function(target)
    if target.kind == "clipboard" then
      vim.notify("Capture needs a Rex pane, tmux pane or T3 thread: choose one with <leader>aa", vim.log.levels.WARN)
      return
    end
    fn(target)
  end)
end

local function show_capture(target)
  local out = run(capture_cmd(target))
  if not out then
    vim.g.agent_target = nil
    return false
  end
  local buf = monitor_buf()
  local win = vim.fn.bufwinid(buf)
  if win == -1 then
    vim.cmd("botright vsplit")
    win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(win, buf)
  end
  vim.api.nvim_set_current_win(win)
  set_monitor(buf, out)
  vim.cmd("normal! G")
  return true
end

-- Live tail: a timer refreshes the monitor while its window is visible. It exists
-- only while tailing, so the clipboard (T3 Code) target never runs one.
local tail = nil

local function stop_tail()
  if tail then
    tail.timer:stop()
    tail.timer:close()
    pcall(vim.api.nvim_del_augroup_by_id, tail.group)
    tail = nil
  end
end

local function start_tail(target)
  if not show_capture(target) then
    return
  end
  local buf = monitor_buf()
  local cmd = capture_cmd(target)
  local busy = false
  tail = { timer = vim.uv.new_timer(), group = vim.api.nvim_create_augroup("agent_monitor", { clear = true }) }
  vim.api.nvim_create_autocmd("BufWinLeave", { group = tail.group, buffer = buf, callback = stop_tail })
  vim.api.nvim_create_autocmd("WinClosed", {
    group = tail.group,
    pattern = tostring(vim.fn.bufwinid(buf)),
    callback = stop_tail,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", { group = tail.group, callback = stop_tail })
  tail.timer:start(
    1500,
    1500,
    vim.schedule_wrap(function()
      if not tail or busy then
        return
      end
      if vim.fn.bufwinid(buf) == -1 then
        return stop_tail()
      end
      busy = true
      vim.system(cmd, { text = true }, function(res)
        vim.schedule(function()
          busy = false
          if tail and res.code == 0 and vim.api.nvim_buf_is_valid(buf) then
            set_monitor(buf, res.stdout or "")
          end
        end)
      end)
    end)
  )
  vim.notify("Agent monitor: live")
end

local function toggle_tail()
  if tail then
    stop_tail()
    vim.notify("Agent monitor: paused")
    return
  end
  pane_target(start_tail)
end

local map = vim.keymap.set
map("n", "<leader>aa", function()
  pick()
end, { desc = "Choose agent target" })
map("n", "<leader>ar", function()
  send_reference(false)
end, { desc = "Send file reference to agent" })
map("x", "<leader>ar", function()
  send_reference(true)
end, { desc = "Send line reference to agent" })
map("x", "<leader>as", send_selection, { desc = "Send selection to agent" })
map("n", "<leader>ax", function()
  send_diagnostics(false)
end, { desc = "Send diagnostics to agent" })
map("x", "<leader>ax", function()
  send_diagnostics(true)
end, { desc = "Send range diagnostics to agent" })
map("n", "<leader>ah", send_hunk, { desc = "Send git hunk to agent" })
map("n", "<leader>ad", function()
  require("snacks").picker.git_status()
end, { desc = "Agent-changed files" })
map("n", "<leader>aw", pick_worktree, { desc = "Switch git worktree" })
map("n", "<leader>ac", function()
  pane_target(show_capture)
end, { desc = "Show agent pane" })
map("n", "<leader>am", toggle_tail, { desc = "Toggle agent monitor" })

return M
