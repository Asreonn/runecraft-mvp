#!/usr/bin/env bash
# VN3-8 (2026-11-20): balance-sim determinism check. The same build must give the same rows
#   (a) alone, (b) after other builds in the same process, (c) in a second separate process.
# Usage (from the project root, under the Godot lock):
#   flock work/locks/godot.lock timeout 1800 nice -n 10 bash tools/vnext/determinism_check.sh [BUILD] [BEFORE]
#   … [BUILD] [BEFORE] --legacy-carry   reproduces the pre-fix drift (expected FAIL)
# Defaults: BUILD=golem5 (summons + fast enemies drifted 100.9 vs 144.7 in VN2), BEFORE="fire3,meteor3".
# Floats are compared to 1e-9 relative (summation order in a long run differs in the last bits only).
# Output: tests/artifacts/vnext/determinism/{alone,after,alone2}.json and a PASS/FAIL line per comparison.
set -euo pipefail
cd "$(dirname "$0")/../.."
BUILD="${1:-golem5}"
BEFORE="${2:-fire3,meteor3}"
EXTRA="${3:-}"            # "--legacy-carry" reproduces the pre-fix drift
OUT=tests/artifacts/vnext/determinism${EXTRA:+_legacy}
mkdir -p "$OUT"
run() {
  godot --headless --path . --script res://tools/vnext/balance_sims.gd -- --no-economy $EXTRA --only "$2" --out "res://$OUT/$1.json" \
    > "$OUT/$1.log" 2>&1
}
run alone "$BUILD"
run after "$BEFORE,$BUILD"
run alone2 "$BUILD"
python3 - "$OUT" "$BUILD" <<'EOF'
import json, sys
out, build = sys.argv[1], sys.argv[2]
KEYS = ["real_damage", "kills", "leaks", "control_s", "rune_mana", "stones", "units", "meteors", "fragments", "time"]
def rows(name):
    d = json.load(open(f"{out}/{name}.json"))
    return {r["scenario"]: {k: r.get(k) for k in KEYS} for r in d["rows"] if r["build"] == build}
a, b, c = rows("alone"), rows("after"), rows("alone2")
bad = 0
for other, label in [(b, "alone vs after other builds"), (c, "alone vs second process")]:
    same = lambda x, y: x == y or (isinstance(x, float) and isinstance(y, float) and abs(x - y) <= 1e-9 * max(1.0, abs(x)))
    diff = [(sc, k, a[sc][k], other.get(sc, {}).get(k)) for sc in a for k in KEYS if not same(a[sc][k], other.get(sc, {}).get(k))]
    print(("PASS " if not diff else "FAIL ") + f"{build}: {label} ({len(a)} scenarios)")
    for d in diff[:12]:
        print("   ", d)
    bad += bool(diff)
sys.exit(1 if bad else 0)
EOF
