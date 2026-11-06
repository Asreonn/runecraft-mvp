#!/usr/bin/env bash
set -euo pipefail
repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_dir"
mkdir -p tests/artifacts/balance_p2/step5

echo "Starting Step 5 sandbox single-kind runs under godot.lock..."

flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 1200 nice -n 10 \
  bash tools/sandbox.sh tests/artifacts/balance_p2/step5/exp_no_mage.json tests/artifacts/balance_p2/step5/out_no_mage.json

flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 1200 nice -n 10 \
  bash tools/sandbox.sh tests/artifacts/balance_p2/step5/exp_with_mage.json tests/artifacts/balance_p2/step5/out_with_mage.json

flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 1200 nice -n 10 \
  bash tools/sandbox.sh tests/artifacts/balance_p2/step5/exp_threat_normal.json tests/artifacts/balance_p2/step5/out_threat_normal.json

flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 1200 nice -n 10 \
  bash tools/sandbox.sh tests/artifacts/balance_p2/step5/exp_threat_shielded_fire.json tests/artifacts/balance_p2/step5/out_threat_shielded_fire.json

flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 1200 nice -n 10 \
  bash tools/sandbox.sh tests/artifacts/balance_p2/step5/exp_threat_shielded_stone.json tests/artifacts/balance_p2/step5/out_threat_shielded_stone.json

echo "Running analysis..."
python3 tools/analyze_step5_results.py
echo "Step 5 single-kind sandbox complete."
