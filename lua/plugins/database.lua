return {
  {
    "kristijanhusak/vim-dadbod-ui",
    dependencies = {
      {
        "tpope/vim-dadbod",
        -- Default: sqlplus (fast). Set to sqlcl-legacy for advanced features:
        -- vim.g.dbext_default_ORA_bin = vim.fn.expand("~/.config/bin/sqlcl-legacy")
      },
      {
        "kristijanhusak/vim-dadbod-completion",
        ft = { "sql", "mysql", "plsql" },
        config = function()
          vim.api.nvim_create_autocmd("FileType", {
            pattern = { "sql", "mysql", "plsql" },
            callback = function()
              vim.bo.omnifunc = "vim_dadbod_completion#omni"
            end,
          })
        end,
      },
    },
    cmd = {
      "DBUI",
      "DBUIToggle",
      "DBUIAddConnection",
      "DBUIFindBuffer",
    },
    init = function()
      vim.g.db_ui_use_nerd_fonts = 1
      vim.g.db_ui_save_location = "~/workspace/sql/dadbod_queries"
      vim.g.dbs = {}
      -- Oracle connections come from the environment (direnv/Keychain), and no name is kept here.
      -- Any prefix with all four of <PREFIX>_USER, _PASS, _HOST and _SERVICE set becomes a
      -- connection named after the prefix in lower case (FOO_DB_* gives "foo_db").
      local env, dbs = vim.fn.environ(), {}
      for key, svc in pairs(env) do
        local prefix = key:match("^(.+)_SERVICE$")
        local u, p, h = env[(prefix or "") .. "_USER"], env[(prefix or "") .. "_PASS"], env[(prefix or "") .. "_HOST"]
        if prefix and u and p and h then
          table.insert(dbs, { name = prefix:lower(), url = "oracle://" .. u .. ":" .. p .. "@" .. h .. ":1521/" .. svc })
        end
      end
      table.sort(dbs, function(a, b)
        return a.name < b.name
      end)
      vim.g.dbs = dbs
    end,
  },
}
