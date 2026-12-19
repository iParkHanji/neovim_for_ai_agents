require("org").setup({
  org_directory = "~/org",
  agenda_files = { "~/org/*.org", "~/org/notes/**/*.org" },
  default_notes_file = "~/org/notes.org",
  picker = "snacks",
  todo_keywords = { "PLANNED(p) TODO(t) PROG(g) REVIEW(r) | DONE(d) CANCEL(c)" },
  ui = {
    todo_keyword_faces = {
      PLANNED = ":background #000000 :foreground #6b7280",
      TODO = ":background #000000 :foreground #2563eb",
      PROG = ":background #000000 :foreground #d97706",
      REVIEW = ":background #000000 :foreground #ea580c",
      DONE = ":background #000000 :foreground #16a34a",
      CANCEL = ":background #000000 :foreground #94a3b8",
    },
  },
  capture = {
    templates = {
      T = {
        description = "Todo",
        template = "* TODO %?\n %u",
        target = "~/org/todo.org",
      },
      n = {
        description = "Notes",
        template = "\n*** %<%Y-%m-%d> %<%A>\n**** %U\n\n%?",
        target = "~/org/notes.org",
      },
    },
  },
})

-- Keep ]h/[h, ]s/[s, ]u aliases alongside org.nvim's native ]]/[[, ][/[] and g{
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("org_headings", { clear = true }),
  pattern = "org",
  callback = function(ev)
    local opts = { buffer = ev.buf, remap = true }
    vim.keymap.set("n", "]h", "]]", vim.tbl_extend("force", opts, { desc = "Next heading" }))
    vim.keymap.set("n", "[h", "[[", vim.tbl_extend("force", opts, { desc = "Prev heading" }))
    vim.keymap.set("n", "]s", "][", vim.tbl_extend("force", opts, { desc = "Next same-level heading" }))
    vim.keymap.set("n", "[s", "[]", vim.tbl_extend("force", opts, { desc = "Prev same-level heading" }))
    vim.keymap.set("n", "]u", "g{", vim.tbl_extend("force", opts, { desc = "Parent heading" }))
  end,
})
