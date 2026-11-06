#!/usr/bin/env bash
set -euo pipefail
repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_dir"
mkdir -p tests/artifacts/balance_p2/step5

echo "Starting Step 5 targeted matrix sandbox runs under godot.lock..."

run_exp() {
  local exp="$1"
  local out="$2"
  flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 1200 nice -n 10 \
    bash tools/sandbox.sh "$exp" "$out"
}

# 1. Base Single-Kinds (from earlier)
run_exp tests/artifacts/balance_p2/step5/exp_no_mage.json tests/artifacts/balance_p2/step5/out_no_mage.json
run_exp tests/artifacts/balance_p2/step5/exp_with_mage.json tests/artifacts/balance_p2/step5/out_with_mage.json
run_exp tests/artifacts/balance_p2/step5/exp_threat_normal.json tests/artifacts/balance_p2/step5/out_threat_normal.json
run_exp tests/artifacts/balance_p2/step5/exp_threat_shielded_fire.json tests/artifacts/balance_p2/step5/out_threat_shielded_fire.json
run_exp tests/artifacts/balance_p2/step5/exp_threat_shielded_stone.json tests/artifacts/balance_p2/step5/out_threat_shielded_stone.json

# 2. Armoured Brute: Stone vs Fire
run_exp tests/artifacts/balance_p2/step5/exp_fire_vs_brute.json tests/artifacts/balance_p2/step5/out_fire_vs_brute.json
run_exp tests/artifacts/balance_p2/step5/exp_stone_vs_brute.json tests/artifacts/balance_p2/step5/out_stone_vs_brute.json

# 3. Support Healing: Fire vs Poison
run_exp tests/artifacts/balance_p2/step5/exp_support_fire.json tests/artifacts/balance_p2/step5/out_support_fire.json
run_exp tests/artifacts/balance_p2/step5/exp_support_poison.json tests/artifacts/balance_p2/step5/out_support_poison.json

# 4. Mixed Pairs
run_exp tests/artifacts/balance_p2/step5/exp_pair_mage_shielded.json tests/artifacts/balance_p2/step5/out_pair_mage_shielded.json
run_exp tests/artifacts/balance_p2/step5/exp_pair_mage_support.json tests/artifacts/balance_p2/step5/out_pair_mage_support.json
run_exp tests/artifacts/balance_p2/step5/exp_pair_shielded_support.json tests/artifacts/balance_p2/step5/out_pair_shielded_support.json

# 5. Mixed Triples (Right combo vs Wrong combo)
run_exp tests/artifacts/balance_p2/step5/exp_triple_wrong.json tests/artifacts/balance_p2/step5/out_triple_wrong.json
run_exp tests/artifacts/balance_p2/step5/exp_triple_right.json tests/artifacts/balance_p2/step5/out_triple_right.json

echo "Running full matrix analysis..."
python3 tools/analyze_step5_results.py
echo "Step 5 full matrix complete."
