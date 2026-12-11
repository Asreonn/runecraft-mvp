#!/usr/bin/env bash
# Trimmed tail of the measurement queue (Claude, 3 Dec 02:15): the full queue was ~13 h of compute. Phase 1 already
# measured legacy vs revised policies, so q3 and the legacy-bot q1 seeds are dropped. Keeps: q4b (prices / counters /
# outpost relics, revised bot), q2 trimmed (12 account states × advanced × 2 policies × 3 held-out seeds), q1b trimmed
# (revised-bot persistent 20-run series, 2 directions, one seed) for the biome-2 plateau question.
cd "$(dirname "$0")/../.."
X="python3 tools/progression/experiment.py"
OV=tools/progression_queue/overrides_phase2.json
WAIT_PID="${1:-}"
if [ -n "$WAIT_PID" ]; then while kill -0 "$WAIT_PID" 2>/dev/null; do sleep 20; done; fi
set -x
$X --output q4b_economy --overrides $OV --resume matrix --accounts fresh/balanced developing/supporters advanced/supporters \
   --tiers advanced --policies adaptive_generalist support_architect --versions improved
$X --output q2_accounts --resume matrix --accounts fresh/balanced early/balanced developing/balanced intermediate/balanced advanced/balanced fully_developed/balanced developing/families developing/supporters developing/bodies developing/artifacts advanced/supporters advanced/grades \
   --tiers advanced --policies adaptive_generalist support_architect --versions improved
$X --split custom --seeds 73013 --output q1n_persistent20 --resume persistent --runs 20 --spending balanced grades --tier advanced --deliberate-loss
