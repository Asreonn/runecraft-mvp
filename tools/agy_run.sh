#!/usr/bin/env bash
# Run the Antigravity CLI (agy) non-interactively from inside a Claude Code shell.
# agy print mode hangs when it inherits Claude Code's environment (CLAUDECODE, CLAUDE_CODE_*) or an open stdin,
# so both are cleared here. It also hangs when started inside this project (it loads the project's MCP configs), so it
# runs from a neutral folder outside the project and gets the project through --add-dir.
#   tools/agy_run.sh [--model gemini-3.8-flash-high] [--timeout 1800] -- "prompt"   (extra agy flags after --model)
model="gemini-3.8-flash-high"; secs=1800
while [ $# -gt 0 ]; do
  case "$1" in
    --model) model="$2"; shift 2;;
    --timeout) secs="$2"; shift 2;;
    --) shift; break;;
    *) break;;
  esac
done
unset_args=()
for v in $(env | grep -oE '^CLAUDE[A-Z_]*' ); do unset_args+=(-u "$v"); done
project="$(cd "$(dirname "$0")/.." && pwd)"
neutral="${XDG_CACHE_HOME:-$HOME/.cache}/agy_cwd"; mkdir -p "$neutral"; cd "$neutral"
exec env "${unset_args[@]}" timeout $((secs + 30)) agy -p "$1" --model "$model" --print-timeout "${secs}s" --add-dir "$project" "${@:2}" </dev/null
