#!/usr/bin/env bash
# work/<task>/<task>.diff = git binary diff repo_base → repo, without derived files (.godot, artifacts, caches, logs,
# copy-only .gdignore, Godot .import files under production/ (ignored in main)). CODEMAP is part of delivery.
#   tools/agents/orch/mkdiff.sh TASK
source "$(dirname "$0")/lib.sh"
task="${1:?TASK}"; dir="$ROOT/work/$task"
cd "$dir" || exit 1
git -c core.quotepath=off diff --no-index --binary --no-color repo_base repo 2>/dev/null \
  | awk 'BEGIN{skip=0}
         /^diff --git /{skip=($0 ~ /\/(\.git|\.godot|tests\/artifacts|__pycache__)\// || $0 ~ /\.(log|pyc)( |$)/ || $0 ~ /\.gdignore( |$)/ || $0 ~ / b\/repo\/production\/.*\.import( |$)/)}
         !skip' > "$task.diff"
exit 0
