#!/usr/bin/env bash
# Config linter for neovim_for_ai_agents — run after any config edit:
#   ./tests/check.sh
#
# Runs three checks (exits non-zero on any failure):
#   1. LuaLS diagnostics (lua-language-server --check, zero warnings) + shell/Lua syntax
#   2. Key-binding checks (nvim --headless -c 'luafile tests/keys.lua')
#   3. Headless startup & core options verification

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "1. Syntax & LuaLS diagnostics"
bash -n bin/jdtls-java tests/check.sh
if command -v luac >/dev/null 2>&1; then
  for f in init.lua lua/config/*.lua lua/plugins/*.lua ftplugin/*.lua tests/*.lua; do
    [ -f "$f" ] && luac -p "$f"
  done
  echo "  luac + bash syntax: OK"
else
  echo "  bash syntax: OK (luac not installed; Lua syntax checked by LuaLS)"
fi

if ! command -v lua-language-server >/dev/null 2>&1; then
  echo "  FAIL: lua-language-server not found on PATH" >&2
  exit 1
fi

VIMRUNTIME="$(nvim --headless -u NONE --cmd 'lua io.write(vim.env.VIMRUNTIME); vim.cmd("qa!")')"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cat > "$TMP_DIR/luarc.json" <<EOF
{
  "runtime.version": "LuaJIT",
  "runtime.path": ["lua/?.lua", "lua/?/init.lua"],
  "workspace.checkThirdParty": false,
  "workspace.library": ["$VIMRUNTIME"]
}
EOF

OUT_JSON="$TMP_DIR/check.json"
LUALS_RC=0
lua-language-server \
  --check "$ROOT" \
  --configpath="$TMP_DIR/luarc.json" \
  --check_out_path="$OUT_JSON" \
  --checklevel=Warning >/dev/null 2>&1 || LUALS_RC=$?

if [ "$LUALS_RC" -ne 0 ]; then
  echo "  FAIL: lua-language-server reported diagnostics:" >&2
  python3 - "$OUT_JSON" "$ROOT" <<'PY' >&2
import json, os, sys
path, root = sys.argv[1], sys.argv[2]
data = json.load(open(path)) if os.path.exists(path) else {}
if isinstance(data, dict):
    for uri, diags in sorted(data.items()):
        rel = uri.split(root.rstrip("/") + "/", 1)[-1]
        for d in diags:
            line = d["range"]["start"]["line"] + 1
            msg = d["message"].splitlines()[0]
            print(f"    {rel}:{line} [{d.get('code', '')}] {msg}")
PY
  exit 1
fi
echo "  lua-language-server --check: OK (0 warnings)"

echo "2. Key-binding checks (tests/keys.lua)"
nvim --headless -c 'luafile tests/keys.lua'

echo "3. Headless startup & core options"
nvim --headless -c 'lua
  assert(vim.o.cursorline == true, "cursorline not enabled")
  assert(vim.o.shiftwidth == 2, "shiftwidth ~= 2")
  assert(vim.o.laststatus == 3, "laststatus ~= 3")
  assert(vim.o.statusline == "%!v:lua.KpStatusline()", "statusline not wired")
  assert(type(_G.KpStatusline()) == "string", "KpStatusline did not return string")
  assert(vim.opt.formatoptions:get().r == true, "formatoptions missing r")
  print("core options verified")
  vim.cmd("qa!")
'

echo "All nvim config checks passed."
