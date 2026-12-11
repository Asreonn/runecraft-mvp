#!/usr/bin/env bash
# Run one opencode free-model call inside a bubblewrap cage (user 10 Dec 2026: free models only in isolation).
#   tools/oc_cage.sh CAGE_DIR CONFIG_DIR MODEL "PROMPT" [FILE ...]
# Only CAGE_DIR is visible and writable (as ~/sandbox/repo); the home folder and this project are hidden; the opencode
# config comes from CONFIG_DIR (no MCP servers). --standalone keeps the server inside the cage: plain `opencode run`
# hands the job to the background service OUTSIDE any sandbox. FILE paths are relative to CAGE_DIR (attachments).
set -euo pipefail
CAGE="$(cd "$1" && pwd)"; CFG="$(cd "$2" && pwd)"; MODEL="$3"; PROMPT="$4"; shift 4
H="$HOME"
ATT=()
for f in "$@"; do ATT+=(-f "$f"); done
exec bwrap --ro-bind / / --dev /dev --proc /proc --tmpfs /tmp --tmpfs "$H" \
  --ro-bind "$H/.opencode" "$H/.opencode" \
  --bind "$H/.local/share/opencode" "$H/.local/share/opencode" \
  --bind "$H/.local/state/opencode" "$H/.local/state/opencode" \
  --bind "$H/.cache/opencode" "$H/.cache/opencode" \
  --ro-bind "$CFG" "$H/.config/opencode" \
  --bind "$CAGE" "$H/sandbox/repo" --chdir "$H/sandbox/repo" --setenv PWD "$H/sandbox/repo" --setenv HOME "$H" \
  --unshare-pid --die-with-parent \
  "$H/.opencode/bin/opencode" run --standalone -m "$MODEL" --auto "${ATT[@]}" -- "$PROMPT"
