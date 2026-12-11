# Gameplay V2 — system dependency map (baseline, 2026-12-01)

What each V2 change touches, read from the code (not from older reports). `file:line` refers to the baseline
checkpoint `refs/checkpoints/gameplay_v2_baseline`.

## Loop and time

- `scripts/game.gd` owns `wave_state` (`build | spawning | fighting | travel | lost`), `countdown`, `speed`, pause
  (`_player_paused` + `_pause_owners`, `time_mult()`), `_sim_step` (passive mana:
  `mana += effective_mana_regen() * min(dt, countdown)` in build, `* dt` in combat), `_waves` (countdown → `start_wave`,
  spawning, fighting → clear: `camps.finish_wave`, economy/merchants/meta hooks, wave reward, structures.after_camp,
  autosave), `start_wave` (early-call bonus = remaining countdown × regen).
- Countdown/regen readers: `ui/hud.gd` (start button bonus, "remaining" label), `scripts/artifacts.gd`
  (`mana_regen_mult`), `scripts/structures.gd` modifiers `countdown`, `mana_regen` (curses `short_fuse`,
  `dry_spring`), `scripts/save_system.gd`/`save_codec.gd` (`countdown` field), bots (`tools/player_session.gd`,
  `persona_bot.gd`, `econ_bot.gd`, `sandbox.gd` set countdown 1e9), ~20 tests.
- Input: `game._unhandled_input` (Space pause, N start, B shop, 1–5 speed), `world_click` (build/select/structure
  interact/merchant/probe), HUD buttons, drag-drop in `ui/hud_craft_page.gd`, `ui/hud_armory.gd`, `ui/slot.gd`.

## Commands a combat lock must cover

`game.gd`: `try_build`, `sell_tower`, `buy_rune`, `buy_body`, `use_tower_body` (body merge/equip), `set_tower_policy`,
`set_run_policy`, `bulk_set_policy`, `combine`, `socket`, `socket_output`, `unsocket`, `craft_*`, `do_craft`,
`take_output`, `output_to_slot`. `rune_store.gd` (the shared mutation layer; the armory UI calls `combine_armory`
directly). `merchants.gd`: `recruit`, `buy_offer`, `buy_artifact`. `structures.gd`: `interact`. `world_runtime.gd`:
`send_probe`. Inventory reordering (`swap_inventory`, `swap_armory`) stays free.

## Map and route

- `scripts/world/world_gen.gd` `generate()`: one path from an edge spawn to the castle at the path end
  (`_path`/`_path_v2`, `_castle_block`), rivers relative to that path, regions/POIs, structures via
  `_replace_structures`. Layout flags `layout_v2..v4` in `campaign.run.modifiers` (saves regenerate the map).
- `scripts/world_builder.gd` builds the single `Curve3D` (`wb.curve`). Readers: `game.path_point`, `_sim_step` leak
  test (`baked_end`), `enemy.setup(curve)` (each enemy already stores its own `path`), `enemy_lanes.gd` (single curve
  lanes/crowd), `combat_routes.gd` (`curve_of(cb, target)`), `summon_runtime.gd`, `minis.gd`, `tower.gd`, `vfx.gd`,
  `camp_dressing.gd`, `meta/spec_towers.gd`, dev lab.
- Camps: `scripts/enemy_camps.gd` — `WAVES_PER_CAMP = 5`, `owner(n) = (n-1)/5`, `last_wave = camps × 5`, camps placed
  by `world_rules.camp_indices` along the one path (`equal_route`), champion gate in `finish_wave`, fog visibility.
- `scripts/world/campaign.gd`: per-wave/camp/map ramps (`WAVES_PER_CAMP` again), map seed chain, carry.
- Wave content: `game.wave_schedule` → `_wave_schedule_v2` → `scripts/camp_threat.gd` templates (6 camp templates,
  `threat_per_wave[5]`, caps), `mix_release_plan`, HP via `enemy.scaled_stats(camp, wave_in_camp, map)`.

## Economy

`scripts/economy.gd` (rune price growth/decay, tower price, refund, rune-mana income budgets), spec `economy` in
`data/rune_mechanics_v1.json` (start 80 mana / 20 stones, regen 2.0/s, kill 6 mana, wave clear 50+5n, combine fee
10×input grade, rune G1 40 / summon 60). `artifacts.merchant_price` applies merchant discounts to the castle shop too
(must change: V2 brief 8.3).

## Structures, merchants, artifacts, meta

`scripts/structures.gd` (+ `ui/structure_decision.gd`), `scripts/merchants.gd` (+ `merchant_offers.gd`,
`merchant_pools.gd`), `scripts/artifacts.gd` + `artifact_effects.gd` + `data/artifacts_v1.json`, curses
(`docs/design/CURSES_V1.md`), `scripts/meta/` (Grace / Specialization trees `data/meta/spec_v3.json`), `unlocks.gd`
(grade caps, families, features such as `speed5`).

## Fog

`scripts/world/visibility.gd` (cell discovery), `fog_view.gd` (slab), `enemy_camps.update_visibility` hides camp nodes
outside discovered cells; structures/merchants hide likewise — the D23 change is to render them and let the fog slab
cover all but their tall parts.

## Save

`scripts/save_system.gd` + `save_codec.gd` (v1–v13 migrations, transactional same-map load). Saves happen between
waves only; the map regenerates from seed + modifiers, so new world/camp features must be seed-derived or stored.

## Telemetry

`scripts/run_log.gd` (JSONL per session: snapshots, wave rows with per-tower ledger, actions) +
`tools/run_log_report.py`; bots `tools/profile_bot.gd/.py` (novice/average/expert policies), `econ_bot.gd`,
`balance_model.py`.
