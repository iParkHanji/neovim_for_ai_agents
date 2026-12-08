# Databases (vim-dadbod-ui, Oracle)

`:DBUI` opens vim-dadbod-ui. Oracle queries run through `sqlplus` (Oracle Instant
Client is enough). `<leader>cf` formats SQL with `sqlfluff` in its Oracle dialect.

## Connections come from the environment

`lua/plugins/database.lua` builds the connection list when Neovim starts. Any prefix
with all four variables set becomes a connection named after the prefix in lower case,
so `MY_DB_*` gives a connection called `my_db`. Nothing about a connection is stored in
this repository.

| Variable           | Holds                          |
|--------------------|--------------------------------|
| `<PREFIX>_USER`    | user name                      |
| `<PREFIX>_PASS`    | password                       |
| `<PREFIX>_HOST`    | host name                      |
| `<PREFIX>_SERVICE` | service name (port 1521)       |

### Keep the values in the macOS Keychain

```sh
security add-generic-password -a "$USER" -s MY_DB_USER    -w "your_username"
security add-generic-password -a "$USER" -s MY_DB_HOST    -w "db.example.com"
security add-generic-password -a "$USER" -s MY_DB_SERVICE -w "your_service_name"
# Ends with -w and no value, so security asks for the password
# and it stays out of the shell history:
security add-generic-password -a "$USER" -s MY_DB_PASS -w
```

### Export them when the shell starts

In your shell profile, or in an `.envrc` if you use direnv:

```sh
for v in MY_DB_USER MY_DB_PASS MY_DB_HOST MY_DB_SERVICE; do
  if val="$(security find-generic-password -a "$USER" -s "$v" -w 2>/dev/null)"; then
    export "$v=$val"
  fi
done
unset v val
```

Start Neovim from that shell and `:DBUI` lists `my_db`. Repeat with another prefix
(`STAGING_DB_*`, `DEV_DB_*`) for more connections.

To change a value, delete it and add it again:

```sh
security delete-generic-password -a "$USER" -s MY_DB_PASS
security add-generic-password -a "$USER" -s MY_DB_PASS -w
```

## Output formatting

The `sqlplus` that vim-dadbod starts does not see a `login.sql` in your project folder.
Put settings that should always apply in `glogin.sql` (with Instant Client:
`$ORACLE_HOME/glogin.sql`), for example:

```sql
SET LINESIZE 200
SET PAGESIZE 50000
SET TRIMSPOOL ON
SET TAB OFF
SET WRAP OFF
SET COLSEP ' | '
SET NUMWIDTH 15
```

For a wide `VARCHAR2` column, `COLUMN name FORMAT A40 TRUNCATE` keeps rows on one line.

## SQLcl instead of sqlplus

vim-dadbod runs the program named in `vim.g.dbext_default_ORA_bin` (default `sqlplus`).
To use SQLcl, whose command is `sql`, set it in `lua/plugins/database.lua`:

```lua
vim.g.dbext_default_ORA_bin = "sql"
```

SQLcl runs on Java; if your default `java` is too old for it, name a small wrapper
script here that sets `JAVA_HOME` first. SQLcl adds `SET SQLFORMAT`: `table` gives
plain aligned output that reads well in the result buffer; `ansiconsole` can leave
escape codes there.

## DBUI quick reference

| Key          | Action           |
|--------------|------------------|
| `:DBUI`      | Open database UI |
| `o` / Enter  | Open/expand item |
| `A`          | Add connection   |
| `d`          | Delete connection|
| `R`          | Redraw           |
| `<leader>S`  | Execute query    |
| `<leader>W`  | Save query       |

Saved queries go to `~/.local/share/nvim/dadbod_queries` (Neovim's data directory).
