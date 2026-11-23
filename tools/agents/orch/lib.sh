#!/usr/bin/env bash
# Shared helpers for the RuneCraft agent orchestration (user 2026-11-22: "simple jobs to Codex, medium to Neon, free
# opencode models for research/mapping, another agent QA-checks every finished step, keep going while I am away").
# Everything lives in the project: tasks in work/<task>/, state in work/orch/, logs next to the task.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ORCH="$ROOT/work/orch"
LOCKS="$ROOT/work/locks"
mkdir -p "$ORCH/lanes" "$LOCKS"
log() { printf '%s %s\n' "$(date +%F_%T)" "$*" | tee -a "${LOGFILE:-$ORCH/orch.log}" >&2; }

# Environment without Claude Code variables (agy/opencode hang or misbehave when they inherit them).
clean_env() {
  local a=()
  for v in $(env | grep -oE '^CLAUDE[A-Z_]*'); do a+=(-u "$v"); done
  [ ${#a[@]} -gt 0 ] && printf "%s\n" "${a[@]}"; return 0
}
