#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
mkdir -p tests/artifacts/persona-acceptance
commands=("bash tests/run.sh" "bash tests/python/run.sh" "bash tests/rendered.sh" "bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json" "bash tools/import_check.sh" "python3 tools/verify_layout.py")
names=(invariants python rendered sandbox import layout)
failed=0
: > tests/artifacts/persona-acceptance/status.txt
for i in "${!commands[@]}"; do
  timeout --kill-after=10 600 bash -c "${commands[$i]}" >"tests/artifacts/persona-acceptance/${names[$i]}.log" 2>&1
  rc=$?
  printf '%s %s\n' "${names[$i]}" "$rc" | tee -a tests/artifacts/persona-acceptance/status.txt
  if [ "$rc" -ne 0 ]; then failed=1; fi
done
exit "$failed"
