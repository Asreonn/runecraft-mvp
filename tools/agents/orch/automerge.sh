#!/usr/bin/env bash
# Apply an APPROVED task's diff to the main tree (user 2026-11-22: work continues while Claude may be out of quota).
#   tools/agents/orch/automerge.sh TASK
# Clean apply → MERGED (+ copies removed, diff/reports kept). Conflict → MERGE_CONFLICT for Claude.
# Serialised with work/locks/merge.lock so two lanes never patch the tree at once.
# Wrapped in a function so bash parses the whole file before running it: editing the script while a lane runs it
# can no longer make the running copy read shifted text (2026-11-22). Replace it with an atomic mv, not in place.
__orch_main() {
source "$(dirname "$0")/lib.sh"
task="${1:?TASK}"; dir="$ROOT/work/$task"; LOGFILE="$dir/LOOP_STATUS"
bash "$ROOT/tools/agents/orch/mkdiff.sh" "$task"
exec 9>"$LOCKS/merge.lock"; flock 9
cd "$ROOT"
if [ ! -s "$dir/$task.diff" ]; then echo MERGED_EMPTY > "$dir/STATUS"; touch "$dir/MERGED"; log "$task: empty diff"; exit 0; fi
# TODO.md drifts constantly (every agent logs into it): apply the code without it; if the TODO hunk no longer fits,
# append the agent's added TODO lines under the task's own heading instead of failing the merge (2026-11-22).
if git apply -p2 --check --whitespace=nowarn --exclude=TODO.md "$dir/$task.diff" 2>"$dir/merge_check.log"; then
  git apply -p2 --whitespace=nowarn --exclude=TODO.md "$dir/$task.diff"
  if ! git apply -p2 --whitespace=nowarn --include=TODO.md "$dir/$task.diff" 2>/dev/null; then
    added="$(awk '/^diff --git .*TODO\.md/{p=1;next} /^diff --git/{p=0} p && /^\+[^+]/{print substr($0,2)}' "$dir/$task.diff")"
    [ -n "$added" ] && printf '\n## Ajan kaydı — %s (%s, otomatik birleştirme)\n%s\n' "$task" "$(date +%F)" "$added" >> "$ROOT/TODO.md"
  fi
  python3 "$ROOT/tools/code_map.py" >/dev/null 2>&1 || true
  touch "$dir/MERGED"; echo MERGED > "$dir/STATUS"
  printf '%s %s merged (%s lines)\n' "$(date +%F_%T)" "$task" "$(wc -l < "$dir/$task.diff")" >> "$ORCH/MERGE_LOG.md"
  rm -rf "$dir/repo" "$dir/repo_base"
  log "$task: merged into main"
else
  touch "$dir/MERGE_CONFLICT"; echo MERGE_CONFLICT > "$dir/STATUS"
  printf '%s %s CONFLICT (see %s)\n' "$(date +%F_%T)" "$task" "work/$task/merge_check.log" >> "$ORCH/MERGE_LOG.md"
  log "$task: merge conflict — left for Claude"
fi
}
__orch_main "$@"
exit $?
