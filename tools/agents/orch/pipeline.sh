#!/usr/bin/env bash
# Implement → QA review loop for one task, then automatic merge into the main tree.
#   tools/agents/orch/pipeline.sh TASK IMPL REVIEWER [MAX_ROUNDS] [MODE]
# MODE: code (default; work copy + diff + merge) | research (agent reads the main tree, writes only its report;
#       no copy, no merge; review still runs).
# work/<task>/TASK.md is the task (Turkish). Per round the implementer writes ROUND_<n>.md, the loop writes
# <task>.diff (git binary diff repo_base → repo), the reviewer writes REVIEW_<n>.md whose first line is
# "VERDICT: APPROVED" or "VERDICT: CHANGES". APPROVED → automerge.sh. Quota failures (no ROUND file) wait 30 min and
# retry (8×). State files: STATUS (one word), LOOP_STATUS (log).
# Wrapped in a function so bash parses the whole file before running it: editing the script while a lane runs it
# can no longer make the running copy read shifted text (2026-11-22). Replace it with an atomic mv, not in place.
__orch_main() {
source "$(dirname "$0")/lib.sh"
task="$1"; impl="$2"; rev="$3"; max="${4:-4}"; mode="${5:-code}"
dir="$ROOT/work/$task"; LOGFILE="$dir/LOOP_STATUS"
[ -f "$dir/TASK.md" ] || { log "$task: no TASK.md"; exit 2; }
for s in MERGED DONE; do [ -f "$dir/$s" ] && { log "$task: already $s"; exit 0; }; done
status() { echo "$1" > "$dir/STATUS"; log "$task: $1"; }
if [ "$mode" = code ]; then bash "$ROOT/tools/agents/orch/mkcopy.sh" "$task"; wd="$dir/repo"; else wd="$ROOT"; fi

impl_prompt() {
  local r="$1" prev=""
  [ -f "$dir/REVIEW_$((r - 1)).md" ] && prev="FIRST read $dir/REVIEW_$((r - 1)).md (the QA reviewer's findings on your previous round) and fix every point."
  if [ "$mode" = code ]; then
    echo "You are a RuneCraft (Godot 4.7) worker, round $r. Read $ROOT/work/orch/COMMON.md (binding rules) and $dir/TASK.md (your task, Turkish) and follow them exactly. $prev Work ONLY inside $wd (your copy; $dir/repo_base is the untouched base). Never touch the main tree $ROOT except reading work/orch/COMMON.md. At the end write $dir/ROUND_$r.md (Turkish): what you changed (files), test commands with exact pass totals, what is left. Write the word DONE as the last line of ROUND_$r.md only if every acceptance item of TASK.md is met."
  else
    echo "You are a RuneCraft research/mapping worker, round $r. Read $ROOT/work/orch/COMMON.md and $dir/TASK.md (Turkish) and follow them. $prev READ-ONLY: do not edit any file in $ROOT except the report file(s) TASK.md names. Do not run Godot. At the end write $dir/ROUND_$r.md (short Turkish summary + path of the report)."
  fi
}
rev_prompt() {
  local r="$1"
  echo "You are the strict QA reviewer of a RuneCraft (Godot 4.7) task, round $r. Read $ROOT/work/orch/COMMON.md, $dir/TASK.md (Turkish), $dir/ROUND_$r.md (the worker's report)$( [ "$mode" = code ] && echo " and the diff $dir/$task.diff (repo_base → repo; the copy is $dir/repo)"). You may read files and run read-only checks; Godot only headless, under the shared lock as COMMON.md says, targeted tests only — UNLESS TASK.md explicitly grants more (e.g. GPU stage renders under the lock, writing only into tests/artifacts/): then follow TASK.md and look at the rendered images yourself. Do NOT edit anything except $dir/REVIEW_$r.md (and render outputs TASK.md allows). Judge: every acceptance item met? correct? breaks anything (tests, EN/TR parity, Penpot-only UI art, the user's preferences in COMMON.md)? missing or clearly improvable? Write $dir/REVIEW_$r.md in Turkish; FIRST line exactly 'VERDICT: APPROVED' (nothing important left) or 'VERDICT: CHANGES', then a numbered list of concrete findings with file:line."
}

start=1; while [ -f "$dir/REVIEW_$start.md" ]; do
  head -1 "$dir/REVIEW_$start.md" | grep -q 'VERDICT: APPROVED' && break; start=$((start + 1)); done
for r in $(seq "$start" "$max"); do
  if [ ! -f "$dir/ROUND_$r.md" ]; then
    for try in 1 2 3 4 5 6 7 8; do
      status "IMPL_r${r}_try$try"
      bash "$ROOT/tools/agents/orch/run_agent.sh" "$impl" "$wd" "$dir/impl_${r}_$try.log" 10800 "$(impl_prompt "$r")"
      log "$task: impl exit $?"
      [ -f "$dir/ROUND_$r.md" ] && break
      status "WAIT_QUOTA_impl"; sleep 1800
    done
    [ -f "$dir/ROUND_$r.md" ] || { status "FAILED_IMPL"; exit 1; }
  fi
  if [ "$mode" = code ]; then
    bash "$ROOT/tools/agents/orch/mkdiff.sh" "$task"
    log "$task: diff $(wc -l < "$dir/$task.diff") lines"
  fi
  # Optional per-task hook outside the Codex sandbox (e.g. GPU renders the sandbox cannot make, 23 Kas): runs once per
  # round before the review; its output is for the reviewer and the next implementer.
  if [ -f "$dir/after_impl.sh" ] && [ ! -f "$dir/after_impl_$r.done" ]; then
    status "HOOK_r$r"; bash "$dir/after_impl.sh" "$r" > "$dir/after_impl_$r.log" 2>&1 && touch "$dir/after_impl_$r.done"
  fi
  if [ ! -f "$dir/REVIEW_$r.md" ]; then
    for try in 1 2 3 4 5 6; do
      status "QA_r${r}_try$try"
      rv="$rev"; [ "$try" -ge 3 ] && rv="codex2:gpt-6-luna"; [ "$try" -ge 5 ] && rv="codex1:gpt-6-luna"     # reviewer fallback when the reviewer's quota is out (free opencode quota is often empty too)
      bash "$ROOT/tools/agents/orch/run_agent.sh" "$rv" "$( [ "$mode" = code ] && echo "$wd" || echo "$ROOT")" "$dir/review_${r}_$try.log" 3600 "$(rev_prompt "$r")"
      [ -f "$dir/REVIEW_$r.md" ] && break
      status "WAIT_QUOTA_qa"; sleep 1200
    done
  fi
  if [ -f "$dir/REVIEW_$r.md" ] && head -1 "$dir/REVIEW_$r.md" | grep -q 'VERDICT: APPROVED'; then
    status "APPROVED_r$r"
    if [ "$mode" = code ]; then bash "$ROOT/tools/agents/orch/automerge.sh" "$task"; else touch "$dir/DONE"; status DONE; fi
    exit 0
  fi
done
# Out of rounds: merge anyway only if the worker claims DONE in its last round; Claude re-checks NEEDS_CLAUDE tasks.
status "NEEDS_CLAUDE"
touch "$dir/NEEDS_CLAUDE"
exit 0
}
__orch_main "$@"
exit $?
