# Contributing

This is a personal Neovim configuration for reviewing coding agents' work. Issues and
pull requests are welcome, but there is no promise of a response or merge: the config
is tuned to one person's setup.

## Before you open a pull request

- Keep changes small and focused; one topic per pull request.
- Keep the plugin count small: a few lines of Lua beat a new plugin.
- Check what you touched, and start Neovim once to confirm it loads without errors:

  ```bash
  for f in init.lua lua/config/*.lua lua/plugins/*.lua ftplugin/*.lua; do luac -p "$f"; done
  bash -n bin/jdtls-java
  nvim --headless "+checkhealth" "+qa"
  ```

- Update `README.org` when key maps or the workflow change.
- Do not add credentials, hostnames, connection names, personal paths or work material.
- By contributing you agree your work is released under the Apache License 2.0 in
  `LICENSE` (section 5 of the license covers contributions).

## AI assistance

Parts of this configuration and its documentation were written with the help of an AI
coding assistant (Claude Code). Every change was reviewed and committed by the
maintainer, who is accountable for it. Contributions that use AI tools are fine,
provided you have read and understood what you submit.
