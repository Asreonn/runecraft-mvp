#!/usr/bin/env bash
# Implement → review loop between two opencode models (user 2026-11-19: "GLM 5.3 does the work, DeepSeek reviews it, so
# they polish in a loop on their own until it is as good as it gets").
#   tools/agents/glm_ds_loop.sh TASK_DIR [MAX_ROUNDS] [IMPL_MODEL] [REVIEW_MODEL]
# TASK_DIR (e.g. work/vn3_ui_polish) holds TASK.md, repo/ (the work copy) and repo_base/ (untouched copy). Each round:
#   1. the implementer works in repo/ following TASK.md (+ the previous REVIEW) and writes ROUND_<n>.md;
#   2. the loop writes <name>.diff (repo_base → repo);
#   3. the reviewer reads TASK.md, ROUND_<n>.md and the diff and writes REVIEW_<n>.md, first line
#      "VERDICT: APPROVED" or "VERDICT: CHANGES".
# Stops on APPROVED or after MAX_ROUNDS; writes LOOP_STATUS. Claude reviews and merges afterwards; nothing here touches
# the main project tree.
set -uo pipefail
dir="$(cd "${1:?TASK_DIR}" && pwd)"
max="${2:-6}"
impl="${3:-opencode-go/glm-5.3}"
rev="${4:-opencode-go/deepseek-v4-pro}"
name="$(basename "$dir")"
log() { printf '%s %s\n' "$(date +%F_%T)" "$*" | tee -a "$dir/LOOP_STATUS"; }
log "loop start: impl=$impl review=$rev max=$max"
for r in $(seq 1 "$max"); do
  prev=""
  if [ -f "$dir/REVIEW_$((r - 1)).md" ]; then
    prev="Before anything else read $dir/REVIEW_$((r - 1)).md (the reviewer's findings on your previous round) and fix every point it raises."
  fi
  log "round $r: implement"
  (cd "$dir/repo" && timeout 7200 opencode run -m "$impl" \
    "You are the implementer in round $r of an implement/review loop. Read $dir/TASK.md and follow it exactly (it is in Turkish; write your reports in Turkish). $prev Work only inside $dir/repo. At the end of the round write $dir/ROUND_$r.md as TASK.md describes." \
    > "$dir/impl_$r.log" 2>&1)
  log "round $r: implement exit $?"
  (cd "$dir" && diff -ruN --exclude=.godot --exclude=__pycache__ --exclude=artifacts --exclude='*.import' --exclude='*.uid' repo_base repo > "$name.diff")
  log "round $r: diff $(wc -l < "$dir/$name.diff") lines"
  log "round $r: review"
  (cd "$dir/repo" && timeout 3600 opencode run -m "$rev" \
    "You are the strict reviewer in round $r of an implement/review loop. Read $dir/TASK.md (the task, in Turkish), $dir/ROUND_$r.md (the implementer's report) and the diff $dir/$name.diff (repo_base -> repo). You may read files under $dir/repo and run read-only checks or targeted headless tests exactly as TASK.md allows (shared lock, timeouts). Do NOT edit any file except the review. Judge: does the work meet every point of TASK.md, is it correct, does it break anything (tests, EN/TR parity, Penpot-only art, the user's design preferences), what is missing, what could be clearly better. If TASK.md says it is a research-only task, also flag ANY change to game code, tests, data or locale as a violation, and judge the report's evidence and completeness. Write $dir/REVIEW_$r.md in Turkish. Its FIRST line must be exactly 'VERDICT: APPROVED' (only when nothing important is left) or 'VERDICT: CHANGES', followed by a numbered list of concrete, actionable findings (file:line where possible)." \
    > "$dir/review_$r.log" 2>&1)
  log "round $r: review exit $?"
  if [ -f "$dir/REVIEW_$r.md" ] && head -1 "$dir/REVIEW_$r.md" | grep -q "VERDICT: APPROVED"; then
    log "round $r: APPROVED"
    break
  fi
done
log "loop end"
touch "$dir/LOOP_DONE"
