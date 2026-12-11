#!/usr/bin/env bash
# Progression-aware measurement queue (Claude, 2026-12-02). Each step resumes if stopped (--resume).
# Run order (reordered 2026-12-03 01:35 for the user's priority, tower prices first): q4 economy/artifact variants,
# q2 account matrix, q1b advanced persistent, q3 legacy vs improved policy, q1 remaining persistent seeds (resumes).
cd "$(dirname "$0")/../.."
X="python3 tools/progression/experiment.py"
OV=tools/progression_queue/overrides_phase2.json
set -x
# 4. Economy + artifact-access variants with the REVISED bot (C1 final, 3 Dec ~02:20); supporter and developed profiles so
#    split counters and outpost relic rolls can actually trigger. (q4_economy = pre-revision bot, kept as history.)
$X --output q4b_economy --overrides $OV --resume matrix --accounts fresh/balanced developing/supporters advanced/supporters \
   --tiers advanced --policies adaptive_generalist support_architect --versions improved
# 2. Account-state matrix on held-out seeds: every level × 4 directions, competent+advanced, 4 policies, improved.
$X --output q2_accounts --resume matrix --accounts fresh/balanced early/balanced developing/balanced intermediate/balanced advanced/balanced fully_developed/balanced developing/families developing/supporters developing/bodies developing/artifacts advanced/supporters advanced/grades \
   --tiers competent advanced --policies adaptive_generalist multi_front_defender support_architect artifact_adapter --versions improved
# 1b. The same progression with the advanced tier for two directions (competence vs progression separation).
$X --output q1b_persistent20_adv --resume persistent --runs 20 --spending balanced grades --tier advanced
# 3. Current vs improved policies (same seeds), all tiers.
$X --output q3_policy --resume matrix --accounts fresh/balanced developing/balanced --tiers novice competent advanced \
   --policies adaptive_generalist concentrated_builder multi_front_defender explorer --versions legacy improved
# 1. Persistent progression: 8 spending directions × 20 runs + deliberate-loss control (fresh accounts, varied seeds).
$X --output q1_persistent20 --resume persistent --runs 20 --spending families grades bodies supporters artifacts economy balanced mechanics --tier competent --deliberate-loss
