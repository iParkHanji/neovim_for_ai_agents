vim.filetype.add({
  filename = {
    ["envrc"] = "bash",
  },
})

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
  group = vim.api.nvim_create_augroup("treesitter_install", { clear = true }),
  once = true,
  callback = function()
    -- Highlight/indent are native Neovim 0.12+; nvim-treesitter installs parsers.
    require("nvim-treesitter").install({
      "bash", "c", "cpp", "fish", "html", "java",
      "javascript", "json", "lua", "kdl",
      "markdown", "markdown_inline", "mermaid",
      "python", "query", "regex", "rust", "sql",
      "svelte", "toml", "tsx", "typescript",
      "vim", "vimdoc", "yaml",
    })
  end,
})
