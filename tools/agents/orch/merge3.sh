#!/usr/bin/env bash
# Per-file 3-way merge of an agent task into the main tree when `git apply` conflicts (Claude 2026-11-22).
#   tools/agents/orch/merge3.sh TASK      → prints copy/new/merge rc per file; conflicts keep <<<<<<< main / >>>>>>> agent markers
# Backups of every merged main file go to work/TASK/merge_bak/. TODO.md is skipped (append agent lines by hand).
__orch_main() {
cd "$(dirname "$0")/../../.."; t=${1:?TASK}; T=work/$t
mkdir -p "$T/merge_bak"
for f in $(grep '^diff --git' "$T/$t.diff" | awk '{print $3}' | sed -E 's#^(a/)?repo(_base)?/##' | sort -u); do
  [ "$f" = TODO.md ] && { echo "skip TODO.md"; continue; }
  if [ ! -e "$T/repo/$f" ]; then
    if [ -e "$f" ] && cmp -s "$T/repo_base/$f" "$f"; then rm -f "$f"; echo "deleted $f"; else echo "DELETE? $f (main changed or missing)"; fi; continue
  fi
  if [ ! -e "$T/repo_base/$f" ]; then
    if [ -e "$f" ]; then cmp -s "$T/repo/$f" "$f" && echo "same $f" || echo "EXISTS-DIFF $f"; else mkdir -p "$(dirname "$f")"; cp "$T/repo/$f" "$f"; echo "new $f"; fi; continue
  fi
  if cmp -s "$T/repo_base/$f" "$f"; then cp "$T/repo/$f" "$f"; echo "copy $f"; continue; fi
  mkdir -p "$T/merge_bak/$(dirname "$f")"; cp "$f" "$T/merge_bak/$f"
  git merge-file -L main -L base -L agent "$f" "$T/repo_base/$f" "$T/repo/$f"; echo "merge $f rc=$?"
done
}
__orch_main "$@"
exit $?
