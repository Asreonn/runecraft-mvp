#!/usr/bin/env bash
# Every engine stage takes the common lock itself; never wrap this suite in flock.
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
export PYTHONDONTWRITEBYTECODE=1
exec timeout --kill-after=15 14400 nice -n 10 python3 tools/balance_suite.py "$@"
