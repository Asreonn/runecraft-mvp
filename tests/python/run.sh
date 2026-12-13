#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/../.."
mkdir -p tests/artifacts/python-userdata/{data,config,cache}
export XDG_DATA_HOME="$PWD/tests/artifacts/python-userdata/data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/python-userdata/config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/python-userdata/cache"
export TMPDIR="$PWD/tests/artifacts"
export PYTHONDONTWRITEBYTECODE=1
python3 tests/python/test_balance_calc.py 2>&1 | tee tests/artifacts/python-balance-calc.log
python3 -m unittest discover -s tools/asset_factory_2d/tests -t tools 2>&1 | tee tests/artifacts/python-factory2d.log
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
python3 tests/python/test_enemies_v3.py 2>&1 | tee tests/artifacts/python-enemies-v3.log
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
python3 tools/vnext/build_spec.py --check 2>&1 | tee tests/artifacts/python-spec-check.log
python3 tools/crafting_v4/build_130_fixtures.py --check 2>&1 | tee tests/artifacts/python-v4-fixtures-check.log
python3 tests/python/test_wind.py 2>&1 | tee tests/artifacts/python-wind.log
python3 tests/python/test_v4_geometry.py 2>&1 | tee tests/artifacts/python-v4-geometry.log
python3 tests/python/test_crafting_v4.py 2>&1 | tee tests/artifacts/python-crafting-v4.log
python3 tests/python/test_crafting_v4_130_matrix.py 2>&1 | tee tests/artifacts/python-crafting-v4-130-matrix.log
python3 tests/python/test_crafting_v3.py 2>&1 | tee tests/artifacts/python-crafting-v3.log
python3 tests/python/test_mechanics.py | tee tests/artifacts/python-mechanics.log
python3 tests/python/test_summon_decay.py 2>&1 | tee tests/artifacts/python-summon-decay.log
python3 tests/python/test_golem_defense.py 2>&1 | tee tests/artifacts/python-golem-defense.log
python3 tests/python/test_meteor_graft.py 2>&1 | tee tests/artifacts/python-meteor-graft.log
python3 tests/python/test_mechanics_v3.py 2>&1 | tee tests/artifacts/python-mechanics-v3.log
python3 tests/python/test_vnext_sim.py 2>&1 | tee tests/artifacts/python-vnext-sim.log
python3 tests/python/test_water_rework.py 2>&1 | tee tests/artifacts/python-water-rework.log
python3 tests/python/test_vn3_odds.py 2>&1 | tee tests/artifacts/python-vn3-odds.log
python3 tools/vn3/quality_parity_fixture.py --check 2>&1 | tee tests/artifacts/python-vn3-quality-fixture.log
python3 tests/python/test_field_events.py 2>&1 | tee tests/artifacts/python-field-events.log
python3 tests/python/test_monotone_v2.py | tee tests/artifacts/python-monotone.log
# Compiler parity inherits this lock. Other engine-backed tests take the lock themselves.
flock work/locks/godot.lock timeout 1200 nice -n 10 python3 tests/python/compiler_parity.py | tee tests/artifacts/python-parity.log
python3 tests/python/test_faith_tree.py 2>&1 | tee tests/artifacts/python-faith-tree.log

python3 tests/python/test_graft_modes.py 2>&1 | tee tests/artifacts/python-graft-modes.log
python3 tests/python/test_family_identity.py 2>&1 | tee tests/artifacts/python-family-identity.log

python3 tests/python/test_artifacts.py 2>&1 | tee tests/artifacts/python-artifacts.log
python3 tests/python/test_trees_v3.py 2>&1 | tee tests/artifacts/python-trees-v3.log
python3 tests/python/test_crit_v3.py 2>&1 | tee tests/artifacts/python-crit-v3.log
python3 tests/python/test_meta_targeting.py 2>&1 | tee tests/artifacts/python-meta-targeting.log
python3 tests/python/test_meta_chain.py 2>&1 | tee tests/artifacts/python-meta-chain.log
python3 tests/python/test_meta_fire.py 2>&1 | tee tests/artifacts/python-meta-fire.log
python3 tests/python/test_meta_poison.py 2>&1 | tee tests/artifacts/python-meta-poison.log
python3 tests/python/test_meta_craft.py 2>&1 | tee tests/artifacts/python-meta-craft.log
python3 tests/python/test_meta_artifacts.py 2>&1 | tee tests/artifacts/python-meta-artifacts.log
python3 tests/python/test_v3_stats.py 2>&1 | tee tests/artifacts/python-v3-stats.log
python3 tests/python/test_playtest_1209.py 2>&1 | tee tests/artifacts/python-playtest-1209.log
python3 tests/python/test_vfx_capture.py 2>&1 | tee tests/artifacts/python-vfx-capture.log
python3 tests/python/test_vfx_sheets.py 2>&1 | tee tests/artifacts/python-vfx-sheets.log
python3 tests/python/test_vfx_clock_runtime.py 2>&1 | tee tests/artifacts/python-vfx-clock-runtime.log

python3 tests/python/test_vfx_status_atlas.py 2>&1 | tee tests/artifacts/python-vfx-status-atlas.log
python3 tests/python/test_vfx_kits.py 2>&1 | tee tests/artifacts/python-vfx-kits.log
python3 tests/python/test_vfx_cli_selection.py 2>&1 | tee tests/artifacts/python-vfx-cli-selection.log
python3 tests/python/test_text_book.py 2>&1 | tee tests/artifacts/python-text-book.log
