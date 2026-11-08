#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/../.."
mkdir -p tests/artifacts
export PYTHONDONTWRITEBYTECODE=1
python3 tests/python/test_penpot_pipeline.py 2>&1 | tee tests/artifacts/python-penpot-pipeline.log
python3 tests/python/test_phase2_runner.py 2>&1 | tee tests/artifacts/python-phase2-runner.log
python3 tests/python/test_phase2_interactions.py 2>&1 | tee tests/artifacts/python-phase2-interactions.log
python3 tests/python/test_phase2_counter_deliveries.py 2>&1 | tee tests/artifacts/python-phase2-counter-deliveries.log
python3 tests/python/test_phase2_counter_tools.py 2>&1 | tee tests/artifacts/python-phase2-counter-tools.log
python3 tests/python/test_enemy_support.py 2>&1 | tee tests/artifacts/python-enemy-support.log
python3 tests/python/test_phase2_camp_contract.py 2>&1 | tee tests/artifacts/python-phase2-camp-contract.log
python3 tests/python/test_phase2_v2_scaling.py 2>&1 | tee tests/artifacts/python-phase2-v2-scaling.log
python3 tests/python/test_host_grade_scale.py 2>&1 | tee tests/artifacts/python-host-grade-scale.log
python3 tests/python/test_phase2_shield_events.py 2>&1 | tee tests/artifacts/python-phase2-shield-events.log
python3 tests/python/test_enemy_v2.py 2>&1 | tee tests/artifacts/python-enemy-v2.log
python3 tests/python/test_phase2_counters.py 2>&1 | tee tests/artifacts/python-phase2-counters.log
python3 tests/python/test_phase2_control.py 2>&1 | tee tests/artifacts/python-phase2-control.log
python3 tests/python/test_phase2_policy.py 2>&1 | tee tests/artifacts/python-phase2-policy.log
python3 tests/python/test_phase2_craft.py 2>&1 | tee tests/artifacts/python-phase2-craft.log
python3 tests/python/test_structure_value.py 2>&1 | tee tests/artifacts/python-structure-value.log
python3 tests/python/test_balance_tools.py 2>&1 | tee tests/artifacts/python-balance-tools.log
python3 tests/python/test_profile15.py 2>&1 | tee tests/artifacts/python-profile15.log
python3 tests/python/test_craft15.py 2>&1 | tee tests/artifacts/python-craft15.log
python3 tests/python/test_phase15_metrics.py 2>&1 | tee tests/artifacts/python-phase15-metrics.log
python3 tests/python/test_profile_bot.py 2>&1 | tee tests/artifacts/python-profile-bot.log
python3 tests/python/test_player_transport.py 2>&1 | tee tests/artifacts/python-player-transport.log
python3 tests/python/test_army_feel.py 2>&1 | tee tests/artifacts/python-army-feel.log
python3 tests/python/test_army_balance.py 2>&1 | tee tests/artifacts/python-army-balance.log
python3 tests/python/test_altar_blessing.py 2>&1 | tee tests/artifacts/python-altar-blessing.log
python3 tests/python/test_crafting_v3.py 2>&1 | tee tests/artifacts/python-crafting-v3.log
python3 tests/python/test_mechanics.py | tee tests/artifacts/python-mechanics.log
python3 tests/python/test_golem_defense.py 2>&1 | tee tests/artifacts/python-golem-defense.log
python3 tests/python/test_mechanics_v3.py 2>&1 | tee tests/artifacts/python-mechanics-v3.log
python3 tests/python/test_field_events.py 2>&1 | tee tests/artifacts/python-field-events.log
python3 tests/python/test_monotone_v2.py | tee tests/artifacts/python-monotone.log
# This is the only unguarded engine caller in the Python suite. Graft modes below
# already takes this lock itself; wrapping the whole suite would deadlock it.
flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 1200 nice -n 10 python3 tests/python/compiler_parity.py | tee tests/artifacts/python-parity.log

python3 tests/python/test_graft_modes.py 2>&1 | tee tests/artifacts/python-graft-modes.log
python3 tests/python/test_family_identity.py 2>&1 | tee tests/artifacts/python-family-identity.log

python3 tests/python/test_artifacts.py 2>&1 | tee tests/artifacts/python-artifacts.log
