#!/usr/bin/env bash
# Start the headless Penpot tab (tools/ui/penpot_headless_connect.js) with the user's Zen Penpot session cookie.
# The cookie is read into the environment only, never printed or written into the project.
#   tools/bg.sh start penpot_tab 28800 -- bash tools/ui/penpot_headless_connect.sh [--shots DIR]
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp="$(mktemp -p "${XDG_RUNTIME_DIR:-$HOME/.cache}" pp.XXXXXX)"
trap 'rm -f "$tmp"' EXIT
for prof in "$HOME"/.config/zen/*/cookies.sqlite; do
  cp "$prof" "$tmp"
  v="$(sqlite3 "$tmp" "select value from moz_cookies where name='auth-token' and host='localhost' order by expiry desc limit 1;")"
  [ -n "$v" ] && break
done
[ -n "${v:-}" ] || { echo "no Penpot auth-token cookie in the Zen profiles"; exit 1; }
rm -f "$tmp"
PENPOT_AUTH="$v" exec node tools/ui/penpot_headless_connect.js "$@"
