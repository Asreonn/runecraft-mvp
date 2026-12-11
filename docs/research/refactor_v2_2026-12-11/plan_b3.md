# RuneCraft polish batch 3 — implementation-ready rewrite (re-verified against ./game, 11 Dec 2026 tree)

## Summary table

| Order | ID (source) | Verdict today | Exact change in one line | Save impact | Risk | Test after this item only |
|---|---|---|---|---|---|---|
| 1 | T-12 | TRUE | Delete step5 trio (2 sh + analyzer) | None | Low | `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json` |
| 2 | M4 (missed) | NEW | Archive `tools/vfx/build_*_sheets.py` ×3 (write outside project / hardcode deleted work copy) | None | Low | `python3 tools/verify_layout.py` |
| 3 | T-03 | TRUE | Keep only `tools/craft_golden_dump.gd`; new `tools/merge_golden.py`; delete 3 producers + old merge | None | Low | `bash tests/run.sh -- --only craft_explain` |
| 4 | T-05 (+M10 dedupe) | TRUE, list grew | Replace every `/home/asreonn/uwu/…` lock/path with script-derived root; single-source `LOCK` in `balance_common.py` | None | Medium | `bash tests/python/run.sh` |
| 5 | T-01 | TRUE | Register `test_unity_mesh_to_obj.py`, `test_faith_tree.py`; `test_model_audit.py` conditional | None | Low–Med | `bash tests/python/run.sh` |
| 6 | T-02 (+M1) | TRUE | Fix `v3_run_smoke` exit code, guard `player_cli.sh`, create `tests/standalone.sh` incl. `strip_gen_probe --gen 1/2/3`, `fog_demo --verify-only`, `validate_recipes.gd` | None | Low | `bash tests/standalone.sh` |
| 7 | T-26 | REVERSED (register, do not archive) | Register both save probes in `standalone.sh`; fix `v1_save_check.gd` unconditional `quit()` | None (probes only read/write fixtures) | Medium | `bash tests/run.sh -- --only save` + standalone save lines |
| 8 | M2 (missed) | NEW | Move/register 3 test suites living in `tools/test_*.gd`; archive 1 dated UI capture | None | Low | standalone lines for the 3 suites |
| 9 | T-04 | TRUE | Delete 4 single-test wrappers | None | Low | `bash tests/run.sh -- --only crafting_v3` |
| 10 | T-18 | TRUE, list corrected | Archive vnext/vn3 one-offs (incl. `balance_sims.gd`); keep spec/locale/dump inputs | None | Low–Med | `bash tests/python/run.sh` |
| 11 | T-10 | TRUE, GATE-Claude | Delete `passive_v2_acceptance.py` (writes outside project, never fails); archive other 7 passive files | None; pre-v12 passive migration in `scripts/towers.gd` untouched | Medium | `bash tools/persona_acceptance.sh` |
| 12 | T-08 | TRUE, list grew 24→29, 2 corrections | Move `ObservedWorld` into its test first, rename `army_cpu_lanes→crowd_cpu_lanes`, delete other 28 `army_*` + `crowd_cpu_boot.gd`; keep fixtures | None (fixture JSON kept) | Medium | `bash tests/run.sh -- --only crowd_cpu,army` + `bash tests/python/run.sh` |
| 13 | T-09 | TRUE, +1 doc ref | Delete 5 done probes; repoint 4 doc lines | None | Low | `bash tests/run.sh -- --only vfx_sizes,perf` |
| 14 | T-27 | TRUE | Delete 6 superseded captures + `tools/meta/menu_shot.gd`; keep `menu_shot.gd`/`menu_shots.gd` | None | Low | `python3 tools/verify_layout.py` (+ rendered on GPU host) |
| 15 | T-07 | TRUE, list grew | Extend `code_map.py` SECTIONS; regen CODEMAP | None | Low | `python3 tools/code_map.py` + `python3 tools/verify_layout.py` |
| 16 | T-06 | TRUE | `compile_all.gd` default dirs = scripts,ui,tools,tests | None | Low | headless compile_all both forms (item text) |
| 17 | T-11 | TRUE | Delete `verify_ui_slices.py`, `clean_world_shot.gd` | None | Low | `bash tests/python/run.sh` |
| 18 | T-13 | TRUE | Archive 11 `critic_r*_fixes.py` + `critic.sh` to existing `production/vfx/styles_history/` | None | Low | `bash tools/vfx_packs/rebuild_all.sh` (empty diff) + `--only vfx` |
| 19 | T-14 | TRUE | Archive 6 debate/freemodel/`tr_loop` harnesses | None | Medium | grep only (item text) |
| 20 | M3 (missed) | NEW | Archive completed Dec cage drivers (`muse_jobs`, `muse_round3`, `game_review`, `effect_review`+`effect_items`); keep `oc_cage.sh`, keep `work_gate*` until remaining copies resolved | None | Low | `python3 tools/verify_layout.py` |
| 21 | T-15 | GATE-Claude/host | Delete exact duplicate `.glm_ds_loop.running.sh` now; archive loops only after systemd-unit check | None | Medium (High if `orch/pipeline.sh` run as-is) | grep only; do not run pipeline |
| 22 | M6+M7 (missed) | NEW | Archive 3 hard-coded delivery helpers + `passive_v2_delivery` already in T-10; archive `model_polish_generate.py` | None | Low | `python3 tools/verify_layout.py` |
| 23 | T-16+T-23 merged | TRUE and WORSE | Vendor `forge.py`/`sforge.py`/`kit.py`/`vox_opt.py`/`install_all.py` to `production/tools/forge_lib/`; repoint 12 importer files; create `production/.gdignore` if missing | None (production generators only; runtime GLBs untouched) | Medium–High | AST/import checks + `--only vn3_bodies`/`v3_models` spot checks (item text) |
| 24 | M5 (missed) | NEW | Vendor factory concept scripts from `work/f2d_directions` into `tools/asset_factory_2d/concepts/`; repoint 4 preview modules | None | Medium | `bash tests/python/run.sh` (factory step) |
| 25 | T-17 | TRUE | Delete `spec_artifacts_v2.py`, `registry_src.py`, `revisions.py`; decide `meta_en.json` by grep gate | None | Low | `bash tests/run.sh -- --only trees_v3` + `bash tests/python/run.sh` |
| 26 | T-19 | TRUE | Delete `run_queue.sh`+`overrides_phase3.json`; archive R-1 trio + orphan mover; keep `w4/` | None | Low | `bash tools/ui_baseline/run.sh --plan` |
| 27 | T-20 | TRUE with corrections | Delete 8 superseded generators; archive `anim_preview.py`; **KEEP `castle4.py`**; fix `render_simple.py` paths | None (installed GLBs stay; regeneration source for castle4 kept) | Medium | greps + `python3 tools/verify_layout.py` |
| 28 | T-24 | TRUE, bigger | Fix stale Penpot pointers (3 READMEs/workflow), move orphan penpot fixtures with their archived test, delete `sigils_v2_rejected.py` | None | Low | `bash tests/python/run.sh` + `python3 tools/verify_layout.py` |
| 29 | T-21 | TRUE, inputs now present | Register 3 production tests in `tests/python/run.sh` (own runner section) | None | Medium | the 3 commands + `bash tests/python/run.sh` |
| 30 | T-22 | TRUE, evidence corrected | Fix 4 MCP configs to relative paths, `check_mcp.py` rebase, `magicavoxel_preserve.py` upstream override; delete `probe_scene.gd`+`verify_preservation.py` | None | Medium | `python3 tools/verify_layout.py` + config check (item text) |
| 31 | T-25 | TRUE | Archive `rules/python/balance.py`+`measure_v2.py`; fix `report.py` printed paths | None to saves; `--fit` spec-write risk removed | Medium | `bash tests/python/run.sh` |
| 32 | T-28 | TRUE, keep-list is load-bearing | Archive phase2/phase15/craft-value probes as one family **except** test-imported modules (named) | None | Medium–High | `bash tests/python/run.sh` + `--only phase2,craft` |
| — | T-23 (standalone) | DROP as separate item | Folded into Order 23 above (its `voxel_scale.json`/`palette.json` inputs now exist; only forge libs + `.gdignore` remain) | — | — | — |

M-IDs are missed items found by this re-audit (M1 is folded into Order 6, M10 into Order 4). "Test after" is the minimum gate for that single item; full acceptance is item 33 below.

## How this rewrite was verified (read first)

- Every T-item in `inputs/REFACTOR_PLAN.md:76-109` (Batch 3) and its source detail in `inputs/refactor_tools__muse.md` T-01…T-28 was re-opened in `./game` today. Line numbers below are today's. Where the plan's line numbers moved, the new ones are given; where a claim is now false, the item says **WRONG-PART** and gives the live evidence.
- Post-plan changes accounted for: (a) the `review_fixes` patch merged 11 Dec ~00:05 (`game/TODO.md:12`, new `game/tests/test_review_fixes.gd:1-266`); (b) the effect-audit fixes (`game/TODO.md:26,31`, new `game/tests/test_effect_fixes.gd:1-77`, DECISIONS `game/docs/DECISIONS.md:3147-3164`); (c) gen-3 strip maps (`game/TODO.md:19`, `game/docs/DECISIONS.md:3129-3145`); (d) 78 work copies deleted (`game/TODO.md:15`), current state `inventory/work_copies_now.txt:1-31` (31 copies remain). Items (a)/(b) are runtime fixes and touch almost no Batch 3 file — their Batch-3-visible effects are called out per item (new discovered tests are top-level `tests/test_*.gd`, so `tests/run_all.gd:341-343` picks them up with no runner change; `data/merchants_v4.json` now exists but is missing from CODEMAP's Data section at `game/docs/CODEMAP.md:1021-1022`, which Order 15's regen fixes automatically via `game/tools/code_map.py:96-103`).
- **Save-compatibility guard (binding):** no item deletes `layout_v2`–`layout_v5`, `roads_rev`, map-size growth, `v3_map.gen` 1/2/3 handling, classic `map_gen.gd`, save-codec legacy validation, or any generator flag. Saves regenerate maps from seed + `campaign.run.modifiers` (`game/CLAUDE.md:53-55`; gen rule `game/docs/DECISIONS.md:3144-3145`: gen 1/2 byte-identical, new runs gen 3). Every item below was checked against that list; save impact is "None" unless stated.
- **Stripped-copy caveat:** this `./game` text copy has no `assets/`, `fonts/`, `work/`, `_build/`, `production/exports/`, `production/vox/`, `production/approved_models/`, `production/archive/`, `tools/audio_factory/` trees (cf. `game/docs/CODEMAP.md` generated from headers only; `inventory/dir_sizes_kb.txt:257,259-390` shows them on the host). Any "file absent" claim about those trees is marked **UNVERIFIED (host)** and the item starts with the host `ls` gate. Absence inside `tools/`, `tests/`, `rules/`, `production/` text trees was verified by reading/globbing `./game`.
- Conventions: all commands run from the game root (`./game` on the host). Godot commands go under the shared lock exactly as documented per file. After any add/move/delete of a mapped `.gd/.py/.sh` file: `python3 tools/code_map.py`. After every item: its "Test after" line. Full gates are Order 33.
- **DEPS/DO-NOT-RUN:** never run `tools/agents/orch/pipeline.sh` (auto-merge, `game/tools/agents/orch/pipeline.sh:2,8,68`), never run `tools/army_round2_candidate.py` or `army_apply_candidate.py` (they overwrite `data/rune_mechanics_v1.json`, `game/tools/army_round2_candidate.py:29`, `game/tools/army_apply_candidate.py:6-29`), never run `critic_r*_fixes.py` in place (they mutate `data/vfx_styles_v1.json`, `game/tools/vfx_packs/critic_r1_fixes.py:4-6`).

---

## Order 1 — T-12: delete the step5 trio

Verdict: **TRUE, unchanged.** `game/tools/run_step5_single_kinds.sh:9,12,15,18,21` (5 hard-coded locks, verified), `game/tools/run_step5_matrix.sh:12` (superset, `:17-38`), `game/tools/analyze_step5_results.py:5-11` (silent no-op `load()` returning `None` when the artifacts dir is absent at `:9-10`).

Exact change: delete all three files. No replacement code — callers use `bash tools/sandbox.sh` directly (acceptance usage at `game/tools/sandbox.sh:20-21`).

References to update: none outside the trio. Search run: `grep -rn "step5" game/tools` → only the three files themselves (`run_step5_single_kinds.sh:25` calls the analyzer; `run_step5_matrix.sh:41` calls it). `grep step5 game/tests` was not run — run it as step 0; expected: no hits (the trio is run manually). CODEMAP entries disappear on regen (Order 15).

Save impact: none. Risk: low.

Test after: `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json`; then `python3 tools/verify_layout.py`.

## Order 2 — M4 (missed): archive the VFX sheet builders that write outside the project

Verdict: **NEW.** `game/tools/vfx/build_fire_sheets.py:11` hard-codes `WORK_DIR = Path("/home/asreonn/uwu/…/work/vfx_v3")` and `:17` creates it; `game/tools/vfx/build_family_sheet.py:19-22` sets `WORK_DIR = REPO_DIR.parent` (the parent of the game root — outside the project, against `game/AGENTS.md:26-28`); `game/tools/vfx/build_phase_c_sheets.py:18-24` does the same and `:21` imports `build_family_sheet`. `work/vfx_v3` is not in `inventory/work_copies_now.txt:1-31` (search `vfx_v3` there → no matches), so the fire builder's input tree is gone on the host too.

Searches: `grep -rn "build_fire_sheets|build_family_sheet|build_phase_c_sheets" game/tools` → only self-references (`build_phase_c_sheets.py:21`, header usage lines) and `author_vfx_v3.py` is **not** in this group (live generator, `game/tools/vfx/author_vfx_v3.py:2` writes `data/vfx_styles_v1.json` — keep). `grep … game/tests` → no matches. `grep … game/docs` → one historical line, `game/docs/design/vfx/reports/VFX_V3_PHASE_B_NEON.md:18`.

Exact change: move the three files to `tools/archive/vfx_sheets_2026-11/` (new folder, keep filenames; fix nothing inside — they are archived as-is, with a one-line README in the archive folder: "Review-sheet builders for the shipped VFX v3 pass; inputs were the deleted work/vfx_v3 tree."). Update `game/docs/design/vfx/reports/VFX_V3_PHASE_B_NEON.md:18` path `tools/vfx/build_family_sheet.py` → `tools/archive/vfx_sheets_2026-11/build_family_sheet.py`. Do **not** touch `game/tools/vfx/author_vfx_v3.py`, `unity_mesh_to_obj.py`, `mesh_kit.py`, `texture_kit.py`, `import_gatekeeper_assets.py`.

Save impact: none. Risk: low (archived, not deleted).

Test after: `python3 tools/verify_layout.py`; `bash tests/run.sh -- --only vfx_sizes` (proves the kept VFX measurement path still works).

## Order 3 — T-03: golden-dump producers 4 → 1 (+ merge step)

Verdict: **TRUE.** All four producers still exist with the exact divergences the plan recorded: `game/tests/manual/dump_golden.gd:14-18` (compiled form + error dict `:15-17`, writes `tests/artifacts/army_balance/golden-dump.json` `:19`); `game/tests/manual/craft_explain_dump.gd:11,13` (string form, no `load_lang`); `game/tools/craft_golden_dump.gd:17,21` (parameterised `--out`, `T.load_lang`, compiled — the keeper); `game/tools/graft_golden_dump.gd:12-13` (string form, no `load_lang`, writes `tests/artifacts/meteor_graft/golden-candidate.json`). Old merge: `game/tests/manual/merge_golden.py:2` hard-coded root in a deleted work copy. Consumer: `game/tests/test_craft_explain.gd:41,57`.

Search run: `grep -rn "craft_golden_dump|graft_golden_dump|dump_golden" game/tests game/tools` — re-run as step 0 on the host (expected: no runner references any of them; only CODEMAP). **UNVERIFIED:** whether any current recipe hits `dump_golden.gd:15-17`'s compile-error branch — the keeper has no error branch, so step 1 below is mandatory.

Exact change, in order:
1. Gate: run the keeper once and diff against the fixture before deleting anything:
   `godot --headless --path . --script res://tools/craft_golden_dump.gd -- --out tests/artifacts/golden-new.json` (under lock), then compare `tests/artifacts/golden-new.json` with `tests/fixtures/craft_explain/golden.json`. If any recipe is missing/error-shaped in the keeper output, STOP this item and report (do not delete `dump_golden.gd`).
2. Create `game/tools/merge_golden.py` with exactly this content (same merge logic as the old file `game/tests/manual/merge_golden.py:6-15`, root derived, argv paths):

```python
#!/usr/bin/env python3
"""Merge a regenerated craft-explain golden dump into the reviewed fixture.
Usage: python3 tools/merge_golden.py [DUMP_JSON] [GOLDEN_JSON]
Defaults: tests/artifacts/golden-new.json -> tests/fixtures/craft_explain/golden.json"""
import json, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
dump_path = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "tests/artifacts/golden-new.json"
golden_path = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "tests/fixtures/craft_explain/golden.json"
dump = json.loads(dump_path.read_text())
golden = json.loads(golden_path.read_text())
changed = 0
for lang in ("en", "tr"):
    for recipe, text in dump[lang].items():
        if isinstance(text, dict):
            continue
        if golden.get(lang, {}).get(recipe) != text:
            golden.setdefault(lang, {})[recipe] = text
            changed += 1
golden_path.write_text(json.dumps(golden, indent=1, ensure_ascii=False) + "\n")
print("changed", changed)
```

3. Delete `game/tests/manual/dump_golden.gd`, `game/tests/manual/craft_explain_dump.gd`, `game/tools/graft_golden_dump.gd`, `game/tests/manual/merge_golden.py` (and their `.gd.uid` sidecars if present on the host — `glob tests/manual/*.uid` in this copy → none).
4. Regenerate golden, merge, re-run the test (below). With no balance change since the Dec golden renewal (`game/TODO.md:95`), `changed` must be 0 and `golden.json` byte-identical.

Save impact: none (recipe text fixtures only). Risk: low.

Test after: `bash tests/run.sh -- --only craft_explain`; then `python3 tools/code_map.py` (entries for the 3 deleted producers disappear).

## Order 4 — T-05 (+M10): root-relative lock paths, then single-source `LOCK`

Verdict: **TRUE, and the list grew by 3 sites.** Searches run today: `grep -rn "/home/asreonn/uwu" game/tools` → 16 matches in 11 files (below); `grep -rn "/home/asreonn/uwu" game/tests` → 8 matches in 7 files; `grep -rn "/home/asreonn/uwu" game/production --include=*.py` → 1 match (`render_simple.py:45`, handled in Order 27). Canonical form: `game/CLAUDE.md:21` (`flock work/locks/godot.lock …`), correct in-tree pattern `game/tools/sandbox.sh:4,10-14`.

Exact change — mechanical, per file (do the step5 trio first: Order 1 already removed its 6 sites; `merge_golden.py` done in Order 3; `render_simple.py` excluded here, Order 27; `build_fire_sheets.py` archived in Order 2):

Python (each file already defines `ROOT = Path(__file__).resolve().parents[1]` for `tools/*.py`, `parents[2]` for `tests/python/*.py` — verified per file below):
- `game/tools/balance_common.py:14` → `LOCK = ROOT / "work/locks/godot.lock"` (ROOT at `:10`)
- `game/tools/balance_combat.py:11` → same (ROOT at `:10`)
- `game/tools/phase2_model.py:30` → same (ROOT at `:26`)
- `game/tools/summon_decay_bench.py:16` → same (ROOT at `:15`)
- `game/tools/profile_bot.py:20` → same (ROOT at `:19`)
- `game/tools/player_transport.py:17` → `GODOT_LOCK = ROOT / "work/locks/godot.lock"` (ROOT at `:16`; name kept, used at `:153`)
- `game/tests/python/test_vfx_clock_runtime.py:8` → `LOCK = str(ROOT / 'work/locks/godot.lock')` (ROOT at `:7`; string kept because `:20` passes it in an argv list)
- `game/tests/python/test_vfx_cli_selection.py:17` → same (ROOT at `:16`)
- `game/tests/python/test_graft_modes.py:37` → `lock = ROOT / 'work/locks/godot.lock'` (ROOT at `:11`)
- `game/tests/python/test_artifacts.py:222` → replace the literal in the argv list with `str(ROOT / 'work/locks/godot.lock')` (ROOT is defined in that file — verify its line on the host before editing; the surrounding code at `:216-225` uses `ROOT`)

Shell:
- `game/tools/play_turn.sh:21` → `flock "$PWD/work/locks/godot.lock"` (script `cd`s to root at `:4`, exports XDG from `$PWD` at `:13-15`)
- `game/tools/vfx_stage.sh:20` → `lock="$PWD/work/locks/godot.lock"` (script `cd`s at `:7`; used at `:25`)
- `game/tests/python/run.sh:56` → `flock work/locks/godot.lock …` (cwd is root via `:3`)

Docs:
- `game/tests/README.md:178` and `:256` → `flock work/locks/godot.lock …`
- `game/tools/export_filter_probe/README.md:12` → `flock -w 280 work/locks/godot.lock …` (**missed by the original plan** — found by today's grep of `game/tools`)

Before running anything: `mkdir -p work/locks` on the host (flock needs the directory).

M10 dedupe (second half, same item, after the mechanical pass): `LOCK` is already imported from `balance_common` (`game/tools/run_personas.py:11`, `game/tools/balance_suite.py:12` imports siblings) and from `balance_combat` (`game/tools/craft_target.py:27`, `phase2_counters.py:17`, `phase2_enemy_matrix.py:8`, `phase2_altar.py:8` — all verified by grep of `game/tools` for `from balance_combat import`). Make `balance_common.LOCK` the single definition: in `game/tools/balance_combat.py` replace its `:11` line with `from balance_common import LOCK  # noqa: E402  (single definition; re-exported for existing importers)`. Leave `profile_bot.py`, `phase2_model.py`, `summon_decay_bench.py`, `player_transport.py` with their own `ROOT / "work/locks/godot.lock"` line (they are standalone entry points; importing `balance_common` would drag its `rules/python` path insert at `game/tools/balance_common.py:11-12` into `player_transport`'s import graph, which `game/tests/python/test_player_transport.py:16` imports). Do not merge `project_output`/`output_dir` (`game/tools/balance_common.py:17-22` vs `game/tools/balance_combat.py:14-19` vs `game/tools/profile_bot.py:24-28`): the mkdir semantics differ (common creates, combat creates, profile_bot does not) — merging changes behavior; noted, not done.

References: `game/tools/balance_combat.py` importers listed above keep working via the re-export. No other file names the constant.

Save impact: none. Risk: medium — a wrong `parents[N]` fails loudly at import; a wrong lock path silently loses mutual exclusion (hence the grep gate).

Test after: `grep -rn "uwu/Scripts" game/tools game/tests` → only historical docs under `game/docs/` remain (out of scope); `bash -n` every changed `.sh`; `python3 -c "import ast; ast.parse(open('<f>').read())"` per changed `.py`; then `bash tests/python/run.sh` (exercises `run.sh:56`, `test_player_transport`, `test_balance_tools`, `test_graft_modes`, `test_artifacts`).

## Order 5 — T-01: register the 3 orphan Python tests

Verdict: **TRUE.** `game/tests/python/run.sh:10-78` (read in full) contains none of the three names. Search run: `grep -rn "test_unity_mesh_to_obj|test_model_audit|test_faith_tree" game/tests/python/run.sh` → no matches (verify again at step 0).

Inputs today: `test_unity_mesh_to_obj.py:14-17` imports `tools/vfx/unity_mesh_to_obj.py` (exists, `game/tools/vfx/unity_mesh_to_obj.py` in the `game/tools/vfx` listing) and `:20-23,239-251` needs `production/vfx_sources/gatekeeper/RECEIPTS.json` (exists in this copy) plus its `meshes/` tree and converted dest files (**UNVERIFIED (host)** — the `meshes/` dir is absent from this text copy's `game/production/vfx_sources/gatekeeper/` listing, which shows only `README.md`+`RECEIPTS.json`). `test_faith_tree.py:13-18` reads only text JSON + `tools/tree_layout_check.py` (exists). `test_model_audit.py:12,21` needs `assets/summons/golem.glb` and `:37` needs `production/vox/final/standartTower.vox` (both absent in this text copy — no `assets/` tree here at all; **UNVERIFIED (host)**, host presence is required by `game/tools/verify_layout.py:39-43` for the tower source).

Exact change: append to `game/tests/python/run.sh` after `:78`, same tee pattern:
```
python3 tests/python/test_unity_mesh_to_obj.py 2>&1 | tee tests/artifacts/python-unity-mesh.log
python3 tests/python/test_faith_tree.py 2>&1 | tee tests/artifacts/python-faith-tree.log
```
For `test_model_audit.py`: run it standalone on the host first. Register the same way (`python-unity-mesh` → `python-model-audit.log`) only if both inputs exist and it passes; otherwise add `# NOT RUN: tests/python/test_model_audit.py needs assets/summons/golem.glb + production/vox/final/standartTower.vox (absent on this host)` — never silently skip, and never register a test known to fail for a missing binary input. Same gate for `test_unity_mesh_to_obj.py`: if it fails only on the missing gatekeeper meshes, add the analogous NOT RUN comment instead of the line, and report it.

Save impact: none. Risk: low (faith), medium (the two binary-dependent tests).

Test after: `python3 tests/python/test_faith_tree.py`; `python3 tests/python/test_unity_mesh_to_obj.py` (record result); then `bash tests/python/run.sh`.

## Order 6 — T-02 (+M1): standalone runner, `v3_run_smoke` exit code, `player_cli` guard

Verdict: **TRUE.** `game/tests/v3_run_smoke.gd:109` breaks on `lost`/`run_won`, then `:133-134` unconditionally `quit(0)` — a wave-1 loss exits 0 today. `game/tests/player_cli.sh:34` loads `tests/artifacts/player-smoke-native.json` with no guard (hidden order dependency on `game/tests/player_smoke.gd:150`). No `tests/standalone.sh` exists (`glob tests/standalone.sh` → none). Discovery: `game/tests/run_all.gd:341-343` finds only top-level `tests/test_*.gd`; `game/tests/rendered.sh:28` runs only `run_ui.gd`+`run_world.gd`.

**M1 (missed):** gen-2/gen-3 coverage lives only in `game/tools/strip_gen_probe.gd:3,14-17,25` (`--gen` argument) — `game/tests/world/validate_strip.gd` has no `--gen` handling (search `--gen` in that file → no matches; the file's only `gen` hit is a comment at `:433`). Gen 3 is the default for new runs (`game/docs/DECISIONS.md:3144-3145`), gen 1/2 must stay byte-identical — so the probe must be registered for all three gens, and no item may change generator defaults. Also `game/tools/fog_demo.gd:5,33-37` `--verify-only` is the only batching/reveal check of its kind (search `fog_demo` in `game/tests` + `game/tools` → only self-references) and is registered nowhere.

Exact change:
1. `game/tests/v3_run_smoke.gd:134`: replace `quit(0)` with:
   `quit(0 if s.game.wave_state == "run_won" or waves >= wave_cap else 1)`
   Keep the `:109` break and the `:131-132` row writes. (A run that neither wins nor reaches the cap is a failed smoke.)
2. `game/tests/player_cli.sh`: insert before `:34`:
   ```bash
   if [[ ! -f tests/artifacts/player-smoke-native.json ]]; then
     echo "missing tests/artifacts/player-smoke-native.json — run tests/player_smoke.gd first (see tests/standalone.sh)" >&2
     exit 2
   fi
   ```
3. Create `game/tests/standalone.sh` (`set -euo pipefail`, project-local XDG copied from `game/tests/run.sh:5-9`, every Godot call under `flock work/locks/godot.lock timeout 1200 nice -n 10` per `game/CLAUDE.md:21`) running in this order:
   - `godot --headless --path . --script res://tests/world/validate_worlds.gd -- --seeds 300 --w 64 --h 64 --layout 2` (documented at `game/CLAUDE.md:29-30`; also run `--layout 1` — old saves need v1)
   - `godot --headless --path . --script res://tests/world/validate_strip.gd -- --seeds 300`
   - `godot --headless --path . --script res://tools/strip_gen_probe.gd -- --seeds 300 --gen 1`, then `--gen 2`, then `--gen 3` (M1)
   - `godot --headless --path . --script res://tools/fog_demo.gd -- --verify-only` (M1; header `game/tools/fog_demo.gd:5`)
   - `godot --headless --path . --script res://tests/fixtures/validate_recipes.gd` (already documented as optional at `game/tests/README.md:63-65` — registration completes that intent; full text at Order 7 context)
   - `godot --headless --path . --script res://tests/world/world_pool_regression.gd` (documented `game/tests/README.md:39-47`)
   - `godot --headless --path . --script res://tests/player_smoke.gd`
   - `bash tests/player_cli.sh`
   - `godot --headless --path . --audio-driver Dummy --script res://tests/v3_run_smoke.gd -- --seed 3 --waves 40` (usage line `game/tests/v3_run_smoke.gd:5`)
   - the two save probes and the M2 suites from Orders 7–8 (added when those orders land — write the script with a marked section `# --- Orders 7-8 entries appended by those items ---` so each later item adds its own lines)
   `tests/player_server.py` stays manual per `game/tests/README.md:149-162` (bg.sh-managed, needs its own timeouts) — cite it as a comment in the script, do not invoke it.
4. `game/tests/README.md`: add a "Standalone (not in run.sh)" subsection listing the commands above. Its coverage table (`game/tests/README.md:53-65`) lists only 7 files — do not expand the table in this item.

References: `game/tests/run_all.gd:345` comment mentions `--only passive_v2` example only. No code references the new script yet.

Save impact: none (all generators run read-only; v1 layout line is a validation run, not a default change). Risk: low — only behavior change is `v3_run_smoke` now failing on loss/short runs, intended.

Test after: `bash tests/standalone.sh`; spot-check `bash tests/run.sh -- --only v3` still green.

## Order 7 — T-26 (reversed): register the save probes, do not archive them

Verdict: **REVERSED — the original "archive" default is wrong today.** `game/tests/manual/v1_save_check.gd:2,11-14` is the only full-shape **v1** save load in the tree: discovered tests cover v2 (`game/tests/test_review_fixes.gd:36-37` `restore_run` v2), v6/v7 (`game/tests/test_save.gd:198-224`), v12 (`game/tests/test_save.gd:247-254`), but no v1, v3–v5, v8–v11, or v13-craft shape. `game/tests/manual/save_fixture_probe.gd:101-108,144-149` builds versioned dumps for versions 1–13 (loop `range(3, 14)` for large at `:144`, base blob version 13 at `:133`). Current format is still v14 (`game/scripts/save_codec.gd:52`, re-exported at `game/scripts/save_system.gd:26`), and `check` accepts 1..14 (`game/scripts/save_codec.gd:61-63`) — so both probes test live compatibility paths. Searches: `grep -rn "v1_save_check|save_fixture_probe" game/tests` → no matches except the files themselves (re-run at step 0); `grep … game/tools` → no matches. `game.load_game` still exists (`game/scripts/game.gd:3068`), which `v1_save_check.gd:19` calls.

Exact change:
1. `game/tests/manual/v1_save_check.gd:26-27`: replace
   `print("V1SAVE ", checks, " -> ", "PASS" if not false in checks else "FAIL")` + `quit()`
   with `print("V1SAVE ", checks, " -> ", "PASS" if not false in checks else "FAIL")` + `quit(0 if not false in checks else 1)` (today it exits 0 even on FAIL — same bug class as `v3_run_smoke`).
2. Register both in `tests/standalone.sh` (Order 6 section), before `player_cli.sh`:
   `godot --headless --path . --script res://tests/manual/v1_save_check.gd` and `godot --headless --path . --script res://tests/manual/save_fixture_probe.gd -- tests/artifacts/save_fixture_probe` (first user arg is the output dir, `game/tests/manual/save_fixture_probe.gd:2-3,112`).
3. `game/tests/README.md`: one paragraph under the standalone subsection: version-matrix probes, why they are not in `run.sh` (they write `user://v1_check.json` / dump JSONs, `game/tests/manual/v1_save_check.gd:15-18`).

Keep untouched: `game/tests/manual/compile_dump.gd` + `graft_modes_dump.gd` (driven by `game/tests/python/compiler_parity.py:67,96,133,159` and `game/tests/python/test_graft_modes.py:40` — verified by grep), and all `game/tests/fixtures/*_probe.gd` preloaded by discovered/Python tests (e.g. `phase2_policy_v5/v6/v7_probe.gd` via `game/tests/python/test_phase2_policy.py:55,138,187,198`).

Save impact: none (fixtures only). Risk: medium in one direction only — if either probe fails on the host today, that is a real compat finding: report it, do not silence it by archiving.

Test after: `bash tests/run.sh -- --only save`; the two standalone lines; `bash tests/python/run.sh` (parity step exercises `compile_dump.gd`).

## Order 8 — M2 (missed): three test suites living in `tools/`, one dated UI capture

Verdict: **NEW.** `game/tools/test_craft_graph_fixtures.gd:2-12` (GPU/gamescope craft-graph QA, preloads `ui_boundary_audit.gd` at `:14`), `game/tools/test_ui_boundary_audit_negative.gd:2-9` (headless negative suite for `ui_boundary_audit.gd`, preloads at `:11`), `game/tools/test_ux_flows.gd:2-15` (headless end-to-end UX suite). None is discovered: `game/tests/run_all.gd:341-343` scans only `res://tests`, and `:370-371` requires `RefCounted.run(game,t)` — these are `SceneTree` scripts, so moving them into `tests/` top level would break discovery (they would be loaded and failed as "expected RefCounted.run"). Searches: `grep -rn "test_craft_graph_fixtures|test_ui_boundary_audit_negative|test_ux_flows" game/tests` → no matches; same grep in `game/tools` → only the three files' own usage lines (`test_ux_flows.gd:15`, `test_ui_boundary_audit_negative.gd:9`, `test_craft_graph_fixtures.gd:12`).

Exact change:
1. Move the three files to `game/tests/manual/` (same filenames; update each file's header usage path `res://tools/test_…` → `res://tests/manual/test_…` — the three header lines cited above; their preloads are absolute `res://` and unaffected). `tests/manual/` is not discovered by `run_all.gd` (top-level only, `:341`), so no interface change is needed.
2. Register in `tests/standalone.sh` (Order 6 section), under the lock:
   - `godot --headless --path . --script res://tests/manual/test_ui_boundary_audit_negative.gd`
   - `godot --headless --path . --script res://tests/manual/test_ux_flows.gd`
   - GPU line (host gate: exit 77 / skip-with-message when no DRM, mirroring `game/tests/rendered.sh:12-16`): `gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tests/manual/test_craft_graph_fixtures.gd -- --lang tr --out tests/artifacts/craft_fixtures/1920x1080_tr` (flags from `game/tools/test_craft_graph_fixtures.gd:10-12`).
3. Archive the dated capture `game/tests/ui/capture_playtest_1209.gd:2-3` ("Playtest 9 Dec UI overhaul", one-off) to `game/tests/archive/capture_playtest_1209.gd` with a 2-line README ("Superseded by tests/ui/run_ui.gd + tests/rendered.sh playtest_1209 captures; kept as the 9 Dec evidence generator."). Keep `game/tests/ui/spec_tree_shot.gd` where it is (still cited as a review capture at `game/docs/design/skill_tree_v2.md:32` and CODEMAP `game/docs/CODEMAP.md:997`) — but add its command to `game/tests/README.md`'s standalone subsection as a manual GPU step, since nothing registers it today (search `spec_tree_shot|capture_playtest_1209` in `game/tests` → only self-references).

Save impact: none. Risk: low.

Test after: the two headless standalone lines; `bash tests/run.sh -- --only ui_text_audit` (audit path unchanged); GPU line only on a DRM host (77 = host gate, not pass).

## Order 9 — T-04: delete four single-test wrappers

Verdict: **TRUE.** `game/tests/manual/crafting_v3_minis_runner.gd:5,11` (loads `test_crafting_v3_minis.gd`), `game/tests/manual/run_crafting_v3_runtime.gd:7,14`, `game/tests/ui/run_crafting_v3.gd:7,14` (still CODEMAP-listed at `game/docs/CODEMAP.md:995`), `game/tests/manual/crafting_v3_compiler.gd:14` (reads `res://tests/artifacts/crafting-v3-legacy-original.json`, an artifact input absent in a clean copy, and `:15-41` duplicates the discovered compiler test's checks).

Exact change: delete all four files (+ `.uid` sidecars if present on host). Replacement: `bash tests/run.sh -- --only crafting_v3_minis` / `crafting_v3_runtime` / `crafting_v3_ui` / `crafting_v3_compiler` (discovery+filter `game/tests/run_all.gd:341-349`, comma substrings supported at `:348-349`). For the UI test, `game/tests/rendered.sh` also covers it via `run_ui.gd`.

References: search run — `grep -rn "crafting_v3_minis_runner|run_crafting_v3_runtime|run_crafting_v3\.gd|crafting_v3_compiler\.gd" game/tests game/tools` (re-run at step 0; expected: no runner references). Note `test_crafting_v3_compiler.gd` (the discovered test) stays — only the manual wrapper goes.

Save impact: none. Risk: low.

Test after: `bash tests/run.sh -- --only crafting_v3_minis,crafting_v3_runtime,crafting_v3_ui,crafting_v3_compiler`; then `python3 tools/code_map.py` (Order 15 regen may be deferred to there, but the `run_crafting_v3.gd` CODEMAP line must not survive Order 15).

## Order 10 — T-18: archive vnext/vn3 one-offs (corrected list)

Verdict: **TRUE with corrections.** Directory listings verified: `game/tools/vnext/` has `archive/` (pre-existing, `game/tools/vnext/archive/README.md:1-3`), and `game/tools/vn3/` has 12 files. Registered keepers: `game/tools/vnext/build_spec.py:8-9` (`--check`, run at `game/tests/python/run.sh:37`), `game/tools/vn3/quality_parity_fixture.py:5,51-54` (`--check`, run at `game/tests/python/run.sh:52`), `game/tools/vnext/locale_vnext.py` (reads `text_overrides.json` at `game/tools/vnext/locale_vnext.py:924-925` — keep both together).

Corrections to the original list: (a) add `game/tools/vnext/balance_sims.gd` — it is the generator behind `balance_report.py` (`game/tools/vnext/balance_sims.gd:6`) and `tools/vn3/body_balance.py` (`:54`), and `game/tools/vnext/determinism_check.sh:18` drives it; archive all four together or the archived set is unusable. (b) `game/tools/vn3/odds_mc.py:15-17` self-declares a placeholder pool ("4 open runes (fire/water/electric/ice)") — archive it too; its only test-namesake `game/tests/python/test_vn3_odds.py:21-23` imports `rules/python/quality.py`, not this script (search `odds_mc` in `game/tests` → no matches), so archiving breaks nothing. (c) Root `game/tools/vnext/extra_*.json` (4 files) duplicate `game/tools/vnext/archive/extra_*.json` (3 files, no `extra_s3`) and no file in `game/tools` reads them (search `extra_s1|extra_s2|extra_s3|extra_vn2_all` in `game/tools/vnext/build_spec.py` + `game/tools` → no matches): step-0 gate is a host `diff` of root vs archive copies — identical → delete root copies; differing (replacement Water IDs per `game/tools/vnext/archive/README.md:3`) → replace the archive copies with the root ones, then delete root copies. **UNVERIFIED** which case holds in this text copy (files not diffed here).

Exact change: move to `tools/archive/vnext_vn3/` (new): `vnext/write_report.py`, `vnext/vn2_targets.py`, `vnext/balance_report.py`, `vnext/balance_diff.py`, `vnext/balance_sims.gd`, `vnext/determinism_check.sh`, `vnext/dev_lab_shot.gd`, `vn3/recover_run_strings.py`, `vn3/recovered_build_probe.gd`, `vn3/body_balance.py`, `vn3/odds_mc.py`, `vn3/cc_details_shot.gd`, `vn3/coord_probe.gd`, `vn3/die_card_probe.gd`, `vn3/menu_fit_probe.gd`, `vn3/vn3_ui_shot.gd`, `vn3/wave_mix.gd`, `vn3/early_craft_probe.gd`. Keep in place: `vnext/build_spec.py`, `vnext/locale_vnext.py`, `vnext/text_overrides.json`, `vnext/dump_compile.gd` (parity-style dump, header `game/tools/vnext/dump_compile.gd:4`), `vnext/extra_*.json` handled per (c), `vn3/quality_parity_fixture.py`.

Dependency (important): `game/tools/vn3/recovered_build_probe.gd:30` loads `res://tools/army_balance_game.gd` and `:29` sets `Bodies.legacy_body_hit` — archiving it here is what makes Order 12's `army_balance_game.gd` deletion safe. Do not let Order 10 slip after Order 12.

Save impact: none. Risk: low–medium (research reproducibility preserved by the archive move).

Test after: `bash tests/python/run.sh` (steps `:37,52` unchanged); `bash tests/run.sh -- --only vnext` spot check.

## Order 11 — T-10: passive v1/v2 family (GATE: Claude confirms archive destination)

Verdict: **TRUE.** Live system removed: `game/scripts/towers.gd:3-5` (VN3-2b, read in full), `game/tests/test_towers.gd:5` ("lived in test_passive_v1/v2.gd (deleted with the system)"). `game/tools/passive_v2_combat.gd:2-5` self-declares "ARCHIVED research adapter… Nothing in the shipped scene loads this script." `game/tools/passive_v2_acceptance.py:21-23,43-47` never exits non-zero (no `SystemExit` on failure; `main()` just returns) and writes to `ROOT.parent / "runs/acceptance"` (`:22`) — outside the project, violating `game/AGENTS.md:26-28`. Its replacement `game/tools/persona_acceptance.sh:5,15` runs the same six gates and `exit "$failed"`. Searches: `grep -rn "passive_v" game/tools` → only intra-family references (`passive_v2_sandbox.gd:3`, `passive_v2_experiments.py:33,87-88`); glob `tests/test_*passive*` → none.

Exact change (after Claude confirms `tools/archive/passive/` as destination — this is the original NEEDS-CLAUDE gate, keep it):
1. Delete `game/tools/passive_v2_acceptance.py` outright (its output dir is outside the project; nothing imports it).
2. Move to `tools/archive/passive/`: `passive_v1_experiments.py`, `passive_v1_analyze.py`, `passive_v2_experiments.py`, `passive_v2_analyze.py`, `passive_v2_delivery.py`, `passive_v2_combat.gd`, `passive_v2_sandbox.gd` (keep filenames; internal `res://tools/passive_v2_…` strings at `game/tools/passive_v2_experiments.py:33` become stale inside the archive — acceptable for archived code, note it in the archive README).
3. `game/docs/TOWERS_AND_PASSIVES.md:191-192` cites nonexistent `tests/test_passive_v1.gd` + `tools/passive_v1_controlled.gd`: replace those two lines with: "Evidence tools archived 2026-12 (passive system removed VN3-2b; live migration path: `scripts/towers.gd` `is_passive`/`passive_ok`): `tools/archive/passive/`."

Save impact: none — `Towers.is_passive/passive_ok` (`game/scripts/towers.gd:52-62`) and the v12 migration stay exactly as they are. Risk: medium for research reproducibility (mitigated by archive, not delete).

Test after: `bash tools/persona_acceptance.sh`; `bash tests/run.sh -- --only towers` (passive migration checks in `game/tests/test_towers.gd:10-15`).

## Order 12 — T-08: retire the `army_*` AP family (list grew; one test import must move first)

Verdict: **TRUE, with two corrections.** Today there are **29** `tools/army_*` files (glob `tools/army_*` in `./game`, verified list in Order-12 step 3), not the original 24. Job-done evidence: BA18 lock `game/docs/DECISIONS.md:945-949,964`; replacement regression path is `game/tests/fixtures/pre_ba18.gd:2-4` + `game/tests/test_crowd_cpu.gd:4` (preloads `tests/fixtures/crowd_scan_lanes.gd`).

Correction 1 (load-bearing): `game/tests/python/test_army_feel.py:9` imports `ObservedWorld` from `tools/army_ap6_probe.py` (`class ObservedWorld` at `game/tools/army_ap6_probe.py:33-52`), and `test_army_feel` is registered (`game/tests/python/run.sh:34`). Deleting `army_ap6_probe.py` as listed would break the Python suite. Move the class first (step 0 below).

Correction 2: fixture consumers are wider than the plan stated. `grep -rn "army_balance_before" game/tools game/tests` (excluding `.agent-cache`) → `game/tools/army_balance_game.gd:17,36`, `game/tools/army_graft_measure.py:206-207` (also missed by the original list), `game/tools/enemy_lane_probe.gd:10`, `game/tests/test_army_ranks.gd:32`, `game/tests/test_army_feel.gd:20`. The fixture file itself stays (Order-12 keep list).

Exact change, in order:
0. In `game/tests/python/test_army_feel.py`, delete line 9 (`from army_ap6_probe import ObservedWorld`) and the now-unused `sys.path.insert` at `:8` only if nothing else in the file needs `tools/` on the path (it does not — `:5-7` sets `rules/python`). Insert this class verbatim (from `game/tools/army_ap6_probe.py:33-52`, re-indented to the file's 1-space style) before `class ArmyFeel`:

```python
class ObservedWorld(sim.World):
 def __init__(self, *args, **kwargs):
  super().__init__(*args, **kwargs)
  self.frozen_seconds = 0.0
  self.prevented_walk_seconds = 0.0
  self.alive_seconds = 0.0
 def step(self):
  for enemy in self.alive():
   self.alive_seconds += self.dt
   if self.t < max(enemy.frozen_until, enemy.stun_until):
    self.prevented_walk_seconds += self.dt
    if self.t < enemy.frozen_until:
     self.frozen_seconds += self.dt
   else:
    slow = max([item["pct"] for item in enemy.get("slow")] + [0.0])
    self.prevented_walk_seconds += min(0.8, slow) * self.dt
  super().step()
```

   (`sim` is already imported at `game/tests/python/test_army_feel.py:7`.)
1. Rename: copy `game/tools/army_cpu_lanes.gd` → `game/tools/crowd_cpu_lanes.gd` (content unchanged, `game/tools/army_cpu_lanes.gd:1-22`), then edit `game/tools/crowd_cpu_probe.gd:48`: `"res://tools/army_cpu_lanes.gd"` → `"res://tools/crowd_cpu_lanes.gd"` (the `RUNE_CROWD_SCAN=1` branch using `crowd_cpu_scan.gd` at the same line is untouched).
2. Delete `game/tools/crowd_cpu_boot.gd` (header `:2` "headless diagnostic only", loads `crowd_cpu_game.gd` at `:9`).
3. Delete the other 28 `army_*` files (glob-verified today): `army_ap6_probe.py`, `army_apply_candidate.py`, `army_balance_capture.gd` (refuses to run while the fixture exists, `game/tools/army_balance_capture.gd:5-7` — one-shot by construction), `army_balance_game.gd` (safe only because Order 10 archived `recovered_build_probe.gd`; its other loaders `army_persona_bot.gd:4`, `army_hits_probe.gd:33`, `army_econ_bot.gd:4`, `army_damage_measure.gd:17` are in this delete set), `army_balance_report.py`, `army_balance_run.sh`, `army_combo_probe.gd`, `army_combo_probe.sh`, `army_combo_recipes.py`, `army_cpu_baseline_lanes.gd`, `army_cpu_baseline_profile.gd`, `army_cpu_combat.gd`, `army_cpu_probe.gd`, `army_damage_audit.gd`, `army_damage_measure.gd`, `army_econ_bot.gd`, `army_feel_audit.gd`, `army_feel_gate.py`, `army_feel_probe.gd`, `army_feel_probe.sh`, `army_feel_report.py`, `army_formation_measure.gd`, `army_formation_probe.gd`, `army_graft_measure.py`, `army_hits_probe.gd`, `army_legacy_lanes.gd`, `army_persona_bot.gd`, `army_round2_candidate.py`. **Never run** `army_round2_candidate.py`/`army_apply_candidate.py` before deleting (they overwrite the mechanics spec, see header warning).
4. Keep untouched: `game/tools/crowd_cpu_probe.gd/.sh` (`.sh:8` needs the lock held by caller — documented at `game/tools/crowd_cpu_probe.sh:2`), `game/tools/crowd_cpu_scan.gd`, `game/tools/crowd_cpu_combat.gd`, `game/tools/crowd_cpu_game.gd`, `game/tools/crowd_cpu_membership.gd`, `game/tools/crowd_cpu_tower.gd`, `game/tools/crowd_cpu_compare.py`, `game/tools/crowd_cpu_report.py`, `game/tests/fixtures/crowd_scan_lanes.gd`, `game/tests/fixtures/army_balance_before.json`, `game/tools/econ_bot_game.gd` (base class of the deleted `army_balance_game.gd` at `game/tools/army_balance_game.gd:1`, but live: `game/tools/econ_bot.gd:182` preloads it).
5. `game/docs/PLAN_BALANCE_V1.md:72`: annotate the `army_econ_bot.gd` mention as retired ("(army_* AP probes retired; see tests/test_army_feel.gd + tools/crowd_cpu_probe.gd)").

References to re-grep after deletion: `grep -rn "army_cpu\|army_balance_capture\|army_ap6" game/tools game/tests` → only historical docs + the fixture name itself.

Save impact: none. Risk: medium (family must move together; steps 0–1 are the load-bearing parts).

Test after: `bash tests/run.sh -- --only crowd_cpu,army`; `python3 tests/python/test_army_feel.py`; `bash tests/python/run.sh`; one row of the probe under lock: `flock work/locks/godot.lock timeout 600 nice -n 10 env RUNE_CROWD_BUILD=single RUNE_CROWD_WAVE=1 bash tools/crowd_cpu_probe.sh tests/artifacts/cpu_crowd/smoke.json`.

## Order 13 — T-09: delete completed fog/perf probes

Verdict: **TRUE, +1 doc reference.** `game/tools/fog_cost_probe.gd:1-5` (extends `perf_ablation.gd`), `game/tools/perf_probe.gd:2-5` (header still claims GL Compatibility + 64×64 framing; Forward+ is default per `game/docs/DECISIONS.md` — the probe's premise is stale), `game/tools/perf_v2_hud_probe.gd:2`, `game/tools/perf_v2_sandbox_trace.gd:2-3` (also reads legacy `tower.traps` at `:54` — a field the Batch-4 LC-07 item removes from `tower.gd`; deleting the probe now removes that coupling), `game/tools/vfx_idle_probe.gd:1-40` (no header; its invariants are covered by `game/tests/test_perf_vfx.gd` per `game/tests/README.md:36-37`).

Searches: `grep -rn "perf_v2_sandbox_trace|vfx_idle_probe|perf_v2_hud_probe|fog_cost_probe" game/tools` → only self-references; same grep in `game/tests` → no matches. `grep -rn "perf_probe" game/docs` → `game/docs/WORLD_FOG.md:19,120`, `game/docs/PERF.md:4`, and `game/docs/PROJECT_OVERVIEW.md:39` (**missed by the original plan**).

Exact change: delete the five files. Edit the four doc lines to point at living tools: `game/docs/WORLD_FOG.md:19` → `` `tools/fog_demo.gd` `` only (drop `perf_probe.gd` from the cell); `game/docs/WORLD_FOG.md:120` → append "(historical measurement; probe retired, see `tools/perf_ablation.gd`)"; `game/docs/PERF.md:4` → same historical note; `game/docs/PROJECT_OVERVIEW.md:39` → replace the perf_probe command line with the `fog_demo.gd --verify-only` command from Order 6. Keep `game/tools/perf_ablation.gd` and `game/tools/fog_demo.gd` (now registered, Order 6).

Save impact: none. Risk: low.

Test after: `bash tests/run.sh -- --only vfx_sizes,perf`; `grep -rn "perf_probe\|fog_cost_probe" game/docs game/tools game/tests` → historical mentions only; `python3 tools/verify_layout.py`.

## Order 14 — T-27: delete superseded `*_shot.gd` captures

Verdict: **TRUE.** Verified headers: `game/tools/hud_shot_probe.gd:2-3` (pre-HUDv3 top-bar/craft/merchant), `game/tools/freeze_read_shot.gd:2-5` (T01 readability, closed), `game/tools/camp_shot.gd:2-4` (AQ10 dressing; superseded by `camp_ruin_shot.gd` — Dec-era keeper), `game/tools/poi_shot.gd:2-4` (BA5; retire note at `game/docs/reports/2026-11-25_27/07_modeller_kurulum.md:401`, re-verified), `game/tools/crafting_v3_example.gd:2-6` (one-off 2026-11-02 user validation), `game/tools/phase2_stall_probe.gd:7` (hard-coded `map_index==2 and wave==30` snapshot trigger), `game/tools/meta/menu_shot.gd:2-4` (plain main-menu capture) vs `game/tools/menu_shot.gd:9-10` (unique `--corners`/`--castle` modes — **keep**; `--corners` was used for the rounded-tiles validation, `game/TODO.md:40`) and `game/tools/menu_shots.gd:2-5` (6 Dec overhaul superset — keep).

Searches: `grep -rn "hud_shot_probe|freeze_read_shot|camp_shot\.gd|poi_shot|crafting_v3_example|phase2_stall_probe" game/tests` → no matches; same grep in `game/tools` → only self-references (usage lines). `grep -rn "menu_shot" game/docs game/tools game/tests` — re-run at step 0; if `--corners` is referenced anywhere (it is, `game/TODO.md:40`), keep `tools/menu_shot.gd` exactly as planned.

Exact change: delete `tools/hud_shot_probe.gd`, `tools/freeze_read_shot.gd`, `tools/camp_shot.gd`, `tools/poi_shot.gd`, `tools/crafting_v3_example.gd`, `tools/phase2_stall_probe.gd`, and `tools/clean_world_shot.gd` is **not** here (Order 17 owns it — do not double-delete; if Order 17 already ran, skip). Keep the Dec-era keepers: `faith_tree_shot`, `meta_v3_shots`, `court_shot`, `v3_ui_shot`, `v3_bases_shot`, `menu_shots`, `camp_ruin_shot`, `map_overview_shot` (documented `game/CLAUDE.md:32`), `world_accept_shots`, `enemy_model_shot`, `tutorial_shot`. Delete `tools/meta/menu_shot.gd` only (the `tools/meta/` folder then contains no shot; leave the folder if other files remain — it also holds registries handled in Order 25).

Save impact: none. Risk: low.

Test after: `python3 tools/verify_layout.py`; `bash tools/import_check.sh`; on a GPU host `bash tests/rendered.sh` (exit 77 = HOST_GATE per `game/tests/rendered.sh:12-16`, not a pass).

## Order 15 — T-07: CODEMAP coverage

Verdict: **TRUE, list grew.** `game/tools/code_map.py:16-28` SECTIONS verified today (Tools = top-level only at `:25`; Test harness at `:27` = `tests/*.sh, run_all.gd, world/*.gd, ui/*.gd, fixtures/*.gd`). Unmapped today: `tools/meta/*`, `tools/vnext/*`, `tools/vn3/*`, `tools/balance_calc/*`, `tools/progression/*`, `tools/agents/*.py` (except the two vfx_critic files at `:26`), `tools/vfx/*.py` (10 files incl. the M4-archived three — after Order 2 only 7 remain), `tools/crafting_v4/*.py` (its sole file is registered in the Python suite at `game/tests/python/run.sh:38` yet unmapped), `tools/asset_factory_2d/*.py` (10 top-level files), `tests/manual/*`, `tests/python/*.py`, `tests/visual/*.gd` (except the two at `:26`), `tests/*.gd` (~240 files, glob-verified), `tests/player_smoke.gd`, `tests/v3_run_smoke.gd`. `production/**` stays unmapped (`.gdignore`d asset pipeline; mapping it would add hundreds of generated entries — original rationale stands).

Exact change: replace `game/tools/code_map.py:25-27` and the preamble at `:73-76` with:

```python
    ("Tools", ["tools/*.gd", "tools/*.py", "tools/*.sh"]),
    ("Tools (subdirectories)", ["tools/meta/*.py", "tools/meta/*.gd", "tools/vnext/*.py", "tools/vnext/*.gd", "tools/vn3/*.py", "tools/vn3/*.gd", "tools/balance_calc/*.py", "tools/progression/*.py", "tools/progression/*.gd", "tools/agents/*.py", "tools/vfx/*.py", "tools/crafting_v4/*.py", "tools/asset_factory_2d/*.py"]),
    ("VFX authoring and capture acceptance", ["tools/vfx_packs/*.py", "tools/agents/vfx_critic/*.py", "tools/agents/vfx_delivery.py", "tests/visual/vfx_showcase.gd", "tests/visual/vfx_stage.gd"]),
    ("Test harness", ["tests/*.sh", "tests/run_all.gd", "tests/world/*.gd", "tests/ui/*.gd", "tests/fixtures/*.gd"]),
    ("Test subdirs & Python tests", ["tests/manual/*.gd", "tests/manual/*.py", "tests/python/*.py", "tests/visual/*.gd", "tests/*.gd"]),
```

and preamble sentence 3 becomes: "Tests (`tests/test_*.gd`) are named after the system they cover and are listed by name only, without API." (API suppression for `tests/` already exists at `game/tools/code_map.py:91`, so the ~240 test lines carry no API dump.) Then `python3 tools/code_map.py`. Expected diff: additions only, plus the Data section gaining `data/merchants_v4.json` automatically (`game/tools/code_map.py:97`) and losing nothing. Run this order **after** Orders 1–14 so the regen reflects deletions/moves; orders after 15 that move mapped files must re-run `python3 tools/code_map.py` themselves (each such item says so).

Save impact: none (docs). Risk: low.

Test after: `python3 tools/code_map.py`; `python3 tools/verify_layout.py`; inspect `git diff docs/CODEMAP.md` — additions only (plus regenerated line counts).

## Order 16 — T-06: `compile_all.gd` defaults

Verdict: **TRUE.** `game/tools/compile_all.gd:2-3` header claims `scripts/, ui/, tools/, tests/`; `:6` defaults to `["res://scripts", "res://ui"]`; `--dirs` override at `:9-10`.

Exact change: `:6` → `var dirs := ["res://scripts", "res://ui", "res://tools", "res://tests"]`. Keep `--dirs` handling unchanged. Sequence constraint stands: do this only after Orders 12/14 (army/shots deletions) and Order 8 (files moved out of `tools/`), otherwise the wider default surfaces failures in files slated for deletion — if it still fails after those orders, list the failures in the batch report instead of widening `tests/` silently (fallback: default `scripts,ui,tools` and keep `tests` behind `--dirs`).

Save impact: none. Risk: low.

Test after: `godot --headless --path . --script res://tools/compile_all.gd` → `0 failed`; `godot --headless --path . --script res://tools/compile_all.gd -- --dirs scripts,ui` still works; `python3 tools/verify_layout.py`.

## Order 17 — T-11: delete retired Penpot tools in `tools/`

Verdict: **TRUE.** `game/tools/verify_ui_slices.py:2,10` reads `production/ui_design/repair9_media.receipt.json` + `stretch10_media.receipt.json` (glob `**/repair9_media.receipt.json` in `./game` → none; **UNVERIFIED (host)** re-check before deleting); `game/tools/clean_world_shot.gd:2-4` backdrop for Penpot mock-ups. Penpot retired: `game/docs/DECISIONS.md:2366-2367`, `game/CLAUDE.md:65-67`, `game/AGENTS.md:42-44`.

Searches: `grep -rn "verify_ui_slices|clean_world_shot" game/tools` → only `clean_world_shot.gd:4` self-reference; same grep in `game/tests` → no matches. Archive exemption: `production/archive/penpot_2026-11-29/` references (host inventory `inventory/git_tracked.txt:2418-2444`) are historical and exempt.

Exact change: delete both files. No replacement (factory validation is `tools/asset_factory_2d/tests/`, discovered by `game/tests/python/run.sh:11`). Regen CODEMAP.

Save impact: none. Risk: low.

Test after: `bash tests/python/run.sh`; `python3 tools/code_map.py`; `python3 tools/verify_layout.py`.

## Order 18 — T-13: archive VFX critic-fix rounds

Verdict: **TRUE.** Glob `tools/vfx_packs/critic_r*.py` → exactly the 11 files in the plan (r1,r2,r4,r6,r8,r10–r15); `game/tools/vfx_packs/critic_r1_fixes.py:4-6` mutates live `data/vfx_styles_v1.json` in place — the concrete hazard of leaving them in `tools/`. `game/tools/vfx_packs/rebuild_all.sh:2-9` runs only `build_flipbooks → make_packfx_registry → author_from_packs` and `:4` already names `production/vfx/styles_history/` as the archive. That folder exists in this copy (`game/production/vfx/` listing: `styles_history/` present).

Search run: `grep -rn "critic_r[0-9]*_fixes|vfx_critic/critic\.sh" game/tools` → only `critic_r2_fixes.py:53` (a comment naming r6) and `critic.sh:3` self-reference (verified today). Keep untouched: `game/tools/agents/vfx_critic/validate_capture.py` + `make_sheets.py` (called by `game/tools/vfx_stage.sh:30-31`), and the `rebuild_all.sh` chain (`build_flipbooks.py`, `make_packfx_registry.py`, `author_from_packs.py`, `action_recipes.py`, `area_recipes.py`, `build_pack_map.py`, `status_recipes.py`).

Exact change: move the 11 `critic_r*_fixes.py` + `game/tools/agents/vfx_critic/critic.sh` into `production/vfx/styles_history/critic_rounds_2026-11/` (new subfolder; `critic.sh:9-10` writes to `work/vfx_critic/…` and calls `make_sheets.py` by its old relative path — inside the archive it is inert history, do not "fix" it). Regen CODEMAP (the `tools/agents/vfx_critic/*.py` section entry at `game/tools/code_map.py:26` keeps `validate_capture.py`/`make_sheets.py`).

Save impact: none (VFX data files untouched). Risk: low.

Test after: `bash tools/vfx_packs/rebuild_all.sh` then `git diff --stat data/vfx_styles_v1.json` must be empty; `bash tests/run.sh -- --only vfx`.

## Order 19 — T-14: archive debate/freemodel harnesses

Verdict: **TRUE.** `game/tools/design_debate.py:10`, `game/tools/tree_debate.py:2,10` (usage line still says `design_debate.py` — wrong file name in its own header), `game/tools/coalition_debate.py:13`, `game/tools/fm_ideas.py:8`, `game/tools/fm_critique.py:4`, `game/tools/tr_loop.py:14,26-28` (`CRITIC = "opencode-go/hungerg-free"`). Outputs already live under `game/docs/research/` (design_debate_2026-11-30, tree_debate_2026-12-03, design_coalition_2026-12-06, gameplay_v2_ideas, gameplay_v2_critique, tr_loop — directory names from the files' own `--out` examples above).

Search run: `grep -rn "design_debate|tree_debate|coalition_debate|fm_ideas|fm_critique|tr_loop" game/tools` → only the six files' own usage lines (verified today).

Exact change: move all six to `tools/archive/debates/` (new, keep filenames). Before moving, fix the one wrong usage string so the archive is not misleading: `game/tools/tree_debate.py:10` `python3 tools/design_debate.py … --out docs/research/design_debate_2026-11-30` → `python3 tools/tree_debate.py --repo work/fm_reports/repo --out docs/research/tree_debate_2026-12-03`. Replacement for `tr_loop.py`: `game/tools/locale_put.py` (locked locale writer, header `game/tools/locale_put.py:2-3`) + manual review. Regen CODEMAP.

Save impact: none. Risk: medium only in the "generic reuse lost" sense — archiving preserves the code.

Test after: `grep -rn "tr_loop\|design_debate" game/tools game/tests` → archive paths only; `python3 tools/verify_layout.py`.

## Order 20 — M3 (missed): archive completed Dec cage drivers

Verdict: **NEW.** Four drivers were added after the plan was written and their runs are finished: `game/tools/muse_jobs.py:1-11` (second-pass review, cage `work/muse_jobs/cage/` `:25-26`; done per `game/TODO.md:18,30-31`), `game/tools/muse_round3.py:1-9` (TODO records 11/11 done, `game/TODO.md:31`), `game/tools/game_review.py:1-11` (12-area whole-game review, `game/TODO.md:65` records completion), `game/tools/effect_review.py:1-11` + its generator `game/tools/effect_items.py:1-6` (audit complete per `game/TODO.md:25`, DECISIONS `game/docs/DECISIONS.md:3149`). Each hard-codes its cage under `work/<pass>/` (`muse_jobs.py:25`, `muse_round3.py:19`, `game_review.py:25`, `effect_review.py:25`), and `effect_review.py:36-37` still treats `pending/review_fixes.diff` as "NOT in ./game yet" — stale since the patch merged (`game/TODO.md:12`).

Searches: `grep -rn "muse_jobs\.py|muse_round3\.py|game_review\.py|effect_review\.py|effect_items\.py" game/tools` → only self-references (incl. `effect_review.py:3` naming `effect_items.py`); same grep in `game/tests` → no matches.

Exact change: move `muse_jobs.py`, `muse_round3.py`, `game_review.py`, `effect_review.py`, `effect_items.py` to `tools/archive/cage_drivers_2026-12/` (keep filenames; add archive README: "One-off cage drivers for the completed 10–11 Dec review rounds; generic cage runner remains tools/oc_cage.sh."). **Keep** `game/tools/oc_cage.sh` in place (generic, `game/tools/oc_cage.sh:2-6` — future cage jobs need it) and **keep** `game/tools/work_gate.py` + `game/tools/work_gate_review.py` for now: 31 work copies remain on the host (`inventory/work_copies_now.txt:1-31`) whose DELETE/KEEP decisions are not all executed; archive those two only in a follow-up once `ls work/` shows only protected/active copies (their PROTECTED set is at `game/tools/work_gate.py:16-17`). Regen CODEMAP.

Save impact: none. Risk: low.

Test after: `python3 tools/verify_layout.py`; `grep -rn "oc_cage" game/tools` still finds the keeper + any live callers.

## Order 21 — T-15: agent loop scripts (GATE: host systemd check first)

Verdict: **TRUE, still gated.** Files verified today: `game/tools/agents/.glm_ds_loop.running.sh:4` (usage line names `glm_ds_loop.sh`; body identical to `game/tools/agents/glm_ds_loop.sh:1-43` — read both in full, same 43 lines), `game/tools/agents/glm_ds_loop.sh`, `game/tools/agents/glm_ds_loop2.sh` (live callers at `game/tools/agents/switch_ui_loop.sh:15` and `game/tools/agents/pause_resume_loop.sh:18`), `game/tools/agents/switch_ui_loop.sh:2-3` ("One-off (2026-11-19)"), `game/tools/agents/pause_resume_loop.sh`, `game/tools/agents/stop_after_review.sh`, and `game/tools/agents/orch/` (9 files: `automerge.sh lane.sh lib.sh merge3.sh mkcopy.sh mkdiff.sh pipeline.sh run_agent.sh watchdog.sh`). Hazard verified: `game/tools/agents/orch/pipeline.sh:2,8` auto-merge on APPROVED, `:68` calls `automerge.sh`, `:32` reviewer prompt still demands "Penpot-only UI art" — conflicts with `game/CLAUDE.md:10-11` (Claude merges) and Penpot retirement (`game/docs/DECISIONS.md:2366`). `game/tools/agents/orch/lane.sh:29` invokes the pipeline. The `work/orch` copy is still KEEP on the host (`inventory/work_copies_now.txt:15`, decision `inputs/decisions_04.md:12`).

Searches: `grep -rn "glm_ds_loop|orch/pipeline|switch_ui_loop|pause_resume_loop|stop_after_review" game/tools` → only the files above + `lane.sh:29`; same grep in `game/tests` → no matches. Host systemd state is **UNVERIFIED** from this copy.

Exact change:
1. Host check first (Claude/operator, not the implementer): `systemctl --user list-units 'rc-*'` and `grep -r glm_ds_loop ~/.config/systemd/user/` — record output in the batch report.
2. Unconditional: delete `game/tools/agents/.glm_ds_loop.running.sh` (exact duplicate by full read).
3. Only if step 1 shows no unit referencing them: move `glm_ds_loop.sh`, `glm_ds_loop2.sh`, `switch_ui_loop.sh`, `pause_resume_loop.sh`, `stop_after_review.sh`, and all of `tools/agents/orch/` to `tools/archive/agents/`. If any unit references them: stop after step 2, file a follow-up to migrate the units, and change nothing else. **Never invoke `orch/pipeline.sh` in this batch** (testing it would auto-merge).

Save impact: none. Risk: medium after the unit check; high if the pipeline is run as-is (pre-existing, not introduced by the move).

Test after: `grep -rn "glm_ds_loop\|orch/pipeline" game/tools game/tests game/docs` → archive/history only; `bash tests/run.sh -- --only api` spot check (proves no runtime coupling); `python3 tools/code_map.py` regen if step 3 ran.

## Order 22 — M6+M7 (missed): duplicated task-local delivery helpers + the one-off polish generator

Verdict: **NEW.** Five files implement near-identical "walk two trees, hash, unified-diff, assert protected paths unchanged" logic, each hard-coded to run inside a task copy: `game/tools/bot_v3_delivery.py:10-11,16-28` (`ROOT.parent/'repo_base'`), `game/tools/model_polish_handoff.py:15-16,20-23` (same assumption, protected list at `:40-42`), `game/tools/audit_graft_targeted.py:8,23,36-38` (`parents[2]` + `repo_base`/`repo`), `game/tools/passive_v2_delivery.py:11-23` (handled in Order 11 — do not redo), and the parameterized keeper `game/tools/agents/vfx_delivery.py:3,17-32` (`--base/--out`, replay proof; mapped at `game/tools/code_map.py:26`). `game/tools/visual_v1_receipt.py:15-28,31-35` is also parameterized (`--base/--patch`) with its own protected prefixes (`:12`) — **keep it** (distinct contract, not task-local). Searches: `grep -rn "bot_v3_delivery|model_polish_handoff|audit_graft_targeted|vfx_delivery" game/tools` → only self-references + `code_map.py:26`; same grep in `game/tests` → no matches.

M7 (same item): `game/tools/model_polish_generate.py:32-37` is a completed one-off polish batch targeting `production/exports/claude_mvp_v3` + `claude_runes_v8`; `:51` refuses to run if the folder exists and `:63-64` hashes `assets/<rel>` (castle/meteor GLBs since removed from the shipped set — host `git status` in `inventory/git_status.txt` shows `assets/units/castle.glb` and `assets/summons/meteor_rock.glb` deleted, **UNVERIFIED** against today's host tree). Search `model_polish_generate` in `game/tools`/`game/tests` → only self-references. Its sibling `game/tools/model_polish_preview.py` is live (`game/tools/meteor_rock_v2.py:24` imports `render, sheet` from it) — keep preview.

Exact change: move `game/tools/bot_v3_delivery.py`, `game/tools/model_polish_handoff.py`, `game/tools/audit_graft_targeted.py`, `game/tools/model_polish_generate.py` to `tools/archive/delivery_2026-11/` (new; archive README names `tools/agents/vfx_delivery.py` + `tools/visual_v1_receipt.py` as the surviving generic tools). Do not move `passive_v2_delivery.py` here (Order 11). Regen CODEMAP.

Save impact: none. Risk: low.

Test after: `python3 tools/verify_layout.py`; `python3 -c "import ast; [ast.parse(open(f).read()) for f in ['tools/agents/vfx_delivery.py','tools/visual_v1_receipt.py']]"`; `grep -rn "model_polish_generate" game/tools game/tests` → archive only.

## Order 23 — T-16+T-23 merged: vendor the forge libraries out of disposable `work/`

Verdict: **TRUE and worse than planned.** The original T-16 named 4 `tools/` importers of `work/tower_forge/forge.py`. Today the importer set is 12 files (+1 indirect via castle5, below), and one source tree is **already gone**: `work/models_cleanup` is absent from `inventory/work_copies_now.txt:1-31` (deleted in the 78-copy sweep, `game/TODO.md:15`; decision `inputs/decisions_04.md:11` DELETE), yet `vox_opt` and `install_all` — which lived only there (`game/docs/reports/2026-11-25_27/07_modeller_kurulum.md:40`) — are imported by 6 live files. `work/tower_forge` (KEEP, `inventory/work_copies_now.txt:25`) and `work/structure_forge` (KEEP, `:22`) still exist on the host. `forge.py`/`sforge.py`/`vox_opt.py`/`install_all.py` are absent everywhere in `./game` (glob `**/forge.py`, `**/sforge*.py`, `**/vox_opt*.py`, `**/install_all.py` → no files found). `game/TODO.md:15` records that the deleted copies' own scripts were archived to `_build/work_scripts_archive/` on the host — **UNVERIFIED from this copy** (no `_build/` here), and that is the first place to look for `vox_opt.py`/`install_all.py`.

T-23 corrections: its "missing input" claims are partly stale — `game/production/specs/voxel_scale.json` **exists** (read in full, 46 lines), `game/production/tileset/design/palette.json` **exists** (directory listing verified; reads at `game/production/tileset/pipeline/cli.py:32,35` therefore succeed), and `game/production/ui_design/tools/support_rune_glyphs.py:54` reads `tower_rune_glyphs.json` in its own folder which **exists** (glob verified). What remains genuinely missing: the forge libraries (above), `production/vox/user/runeG1Template.vox` for `game/production/runes/pipeline/template_kit.py:33` (**UNVERIFIED (host)** — no `production/vox/` tree in this copy; `game/tools/verify_layout.py:39-43` requires it on the host), and `production/.gdignore` (glob → none in this copy; required by `game/tools/verify_layout.py:26-28`).

Exact change:
0. Source hunt (host, mandatory, in this order): `ls _build/work_scripts_archive/` for `vox_opt.py`/`install_all.py`; then `work/tower_forge/forge.py`, `work/structure_forge/{sforge,kit}.py`. If any of the five files cannot be found in either place, STOP this item and report which — do not stub them, do not rewrite them from memory.
1. Create `game/production/tools/forge_lib/` and copy in `forge.py`, `sforge.py`, `kit.py`, `vox_opt.py`, `install_all.py` plus any local modules they import (follow each file's imports until closure; record the list in `forge_lib/README.md` with source path + SHA-256 per file).
2. Repoint every importer. In each file, replace the `sys.path.insert(0, str(… / "work/…"))` line(s) with the forge_lib path and delete the work inserts. Per file (`ROOT`/`PROJECT` already defined in each — verified):
   - `game/tools/desc_audit.py:14` → `sys.path.insert(0, str(ROOT / "production/tools/forge_lib"))`
   - `game/tools/ui_rules_audit.py:18` → same
   - `game/tools/model_loop.py:44` → same; **and** inside its two embedded runner templates add the same insert before the sforge imports: template 1 `import sforge` at `game/tools/model_loop.py:201`, template 2 (`EXPORT_RUNNER = r'''` at `:213`) before `:223` — mirror the existing pattern at `:218`: `sys.path.insert(0, str(designs.parents[2] / "production/tools/forge_lib"))`. **UNVERIFIED:** the intended `designs` root for those templates (host-run `model_loop.py setup` + one `check` round is the gate).
   - `game/tools/opt_v3_models.py:32-34` → replace `:32-33` (both work inserts) with the forge_lib insert; keep `:34` (`production/units/pipeline` — still needed? `install_all` will now resolve from forge_lib since it is inserted first at position 0; keep `:34` harmless or delete it after a host import test — decide by test, record choice).
   - `game/production/units/pipeline/vox_preview.py:8` → `sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools' / 'forge_lib'))` (its `parents[3]` today walks to the game root; `parents[2]` = `production/`, so `parents[3]` would also work — use `Path(__file__).resolve().parents[3] / 'production/tools/forge_lib'` to keep the same anchor arithmetic).
   - `game/production/units/pipeline/chests_v1.py:26-27` → one forge_lib insert (PROJECT at `:25`)
   - `game/production/units/pipeline/castle5.py:33-34` → one forge_lib insert (ROOT at `:32`) — this also fixes `castle5_court.py:31` (`from kit import …` resolves via castle5's inserts, `game/production/units/pipeline/castle5_court.py:28-31`; no edit needed there, verify by import test)
   - `game/production/units/pipeline/castle4.py:30-31` → one forge_lib insert (ROOT at `:29`)
   - `game/production/units/pipeline/camp_v6.py:24-25` → one forge_lib insert (ROOT at `:23`)
   - `game/production/units/pipeline/summons_v2.py:24-25` → one forge_lib insert (ROOT at `:23`)
   - `game/production/units/pipeline/enemies_v3.py:22-23` → one forge_lib insert (ROOT at `:21`)
   - `game/production/tileset/pipeline/biomes_v3.py:1383` → `sys.path.insert(0, str(PROJECT / "production/tools/forge_lib"))` (keep `:1382` tools insert; `opt_v3_models` import at `:1384` then finds `vox_opt`/`install_all` in forge_lib)
   Local (function-level) imports need no edit once the path is inserted at module top: `castle5.py:236,247,341,442,445`, `castle4.py:222-223`, `camp_v6.py:431`, `summons_v2.py:192`, `enemies_v3.py:299`, `vox_preview.py:33`.
3. `struct_edits/` (47 files): no forge import — `game/production/units/pipeline/struct_edits/_common.py:14-15` reads `production/exports/structures/pre_review_2026-12-10/` and writes `work/struct_edit/out/` (host copy still KEEP). Leave as-is in this item; note in the batch report that `OUT` is the one remaining production→work write, owned by the still-open struct_edit task, not by Batch 3.
4. Create `game/production/.gdignore` (empty file) **iff** missing on the host (`game/tools/verify_layout.py:26-28` requires it).
5. Do not delete `work/tower_forge` or `work/structure_forge` in this batch — deletion is Batch 1's gated decision (both are KEEP in `inventory/work_copies_now.txt:22,25`). After this item they are merely unreferenced by live code.

References after change: `grep -rn "work/tower_forge\|work/structure_forge\|work/models_cleanup" game/tools game/production --include=*.py` → only comments/docstrings (e.g. `game/tools/desc_audit.py:3`, `game/production/units/pipeline/chests_v1.py:5`, `enemies_v3.py:3`) — update those docstring lines to name `production/tools/forge_lib/` in the same commit so the grep gate is clean.

Save impact: none (production generators and offline tools only; no runtime file imports forge_lib). Risk: medium–high if a vendored file is truncated/stale — mitigated by step 0 + SHA record + import tests.

Test after: `python3 -c "import ast; ast.parse(open(f).read())"` for every touched `.py`; host import smoke per importer module where headless-safe (`python3 -c "import sys; sys.path.insert(0,'tools'); import opt_v3_models"` may execute module-level code — if it has side effects, use `py_compile` instead and record that); `bash tests/run.sh -- --only vn3_bodies,v3_models` (runtime untouched, proves no collateral); `python3 tools/verify_layout.py`.

## Order 24 — M5 (missed): vendor the 2D-factory concept scripts

Verdict: **NEW** — same disease as Order 23, in the factory previews. `game/tools/asset_factory_2d/preview_craft.py:20-21` requires `craft_variants.py` from `ROOT/"work_ref/f2d_directions"` or `ROOT/"work/f2d_directions"`; `game/tools/asset_factory_2d/preview_batch_d.py:26-29` requires `batch_d_fix.py` (and `game/tools/asset_factory_2d/preview_batch_c.py:46-50` imports `batch_c` from the same directory); `game/tools/asset_factory_2d/preview_batch_e.py:23-28` requires `screens_e.py`; `game/tools/asset_factory_2d/preview_f.py:10,52-54` writes comparison PNGs next to a staged `direction_F2.png` under `work_ref/`. Tests only import constants/renderers (`game/tools/asset_factory_2d/tests/test_batch_d.py:16`, `test_craft.py:18`), so the suite passes while preview *regeneration* is broken without the work copy. `work/f2d_directions` still exists on the host (KEEP after Claude's flip, `game/TODO.md:15`; `inventory/work_copies_now.txt:9`) — **UNVERIFIED** content list from this copy.

Exact change: on the host, copy `craft_variants.py`, `batch_d_fix.py`, `batch_c.py`, `screens_e.py` and their transitive local imports into `game/tools/asset_factory_2d/concepts/` (record sources+SHA in `concepts/README.md`). Repoint the four candidates tuples to try `ROOT / "tools/asset_factory_2d/concepts"` **first**, then the work paths (keep the work fallback in this commit; removing it is a follow-up after one green regeneration). `preview_f.py:10`: leave `STAGED_REFERENCE` (write-only comparison sink at `:52-54`); change `REFERENCE` handling only if the host check shows `previews/references/direction_F2.png` missing — **UNVERIFIED** here (binary, stripped copy).

Save impact: none. Risk: medium (transitive-import closure unknown until host copy).

Test after: `bash tests/python/run.sh` (factory step at `game/tests/python/run.sh:11`); host regeneration smoke: `python3 -m tools.asset_factory_2d.preview_batch_d` equivalents noted in each module's `main()` — if a module has no `__main__` guard path, record UNVERIFIED instead of inventing a command.

## Order 25 — T-17: delete meta v1/v2 leftovers

Verdict: **TRUE.** `game/tools/meta/spec_artifacts_v2.py:24` reads `production/archive/skill_trees_v1_v2/specialization_v1.json` and `:25` reads `scripts/locale/meta_en.json`; `game/tools/meta/registry_src.py` (data module) and `game/tools/meta/revisions.py:23-42` (`apply()`) have no live caller — their only callers were `build_registry.py`/`import_gdd.py`, which today exist only inside the host archive (`inventory/git_tracked.txt:2445,2451`, glob in `./game` → none). Searches: `grep -rn "spec_artifacts_v2|registry_src|from revisions|import revisions|meta_en" game/tools` → only `spec_artifacts_v2.py` itself (`:4,25,40`); same grep in `game/scripts` → no matches; `grep -rn "registry_src|revisions" game/tests` → only unrelated English words in test names. Keep `game/tools/meta/tr_terms.py` (imported at `game/tests/python/test_trees_v3.py:167,170`) and current generators `trees_v3.py` family. Note `game/tools/meta/spec_artifacts_v2.py:29-30` deletes `grants_effect` rows and `:45-47` rewrites `data/artifacts_v1.json` + both locales — another reason it must not remain runnable from `tools/meta/`.

Exact change: delete the three files. `scripts/locale/meta_en.json` decision gate: `grep -rn "meta_en" game/scripts game/ui game/tests game/tools game/data` (re-run all five on host; today only `tools/meta/spec_artifacts_v2.py:25` hits in tools, none in scripts) — if zero live readers, move `game/scripts/locale/meta_en.json` to `production/archive/skill_trees_v1_v2/` in the same commit; if any reader exists, keep the file and record the reader. Do not delete it on the tools-only grep.

Save impact: none (offline generators; runtime locale files `en.json`/`tr.json` untouched). Risk: low.

Test after: `bash tests/run.sh -- --only trees_v3`; `bash tests/python/run.sh`; `grep -rn "meta_en" game/scripts game/ui` → recorded result either way.

## Order 26 — T-19: progression queue + UI-baseline R-1 + orphan mover

Verdict: **TRUE.** `game/tools/progression_queue/run_queue.sh:2-5` is the full ~13 h queue; `game/tools/progression_queue/run_queue_tail.sh:2-5` self-describes as its trimmed replacement (both use `overrides_phase2.json` — `run_queue.sh:7`, `run_queue_tail.sh:8`); `overrides_phase3.json` sits in the same folder. R-1 trio: `game/tools/ui_baseline/r1_hud.sh:36,45` (calls `r1_hud.gd` + `r1_contact_sheet.py`), generic replacement `game/tools/ui_baseline/run.sh:9-13` (`--plan` mode). `game/tools/ui_texture_orphan_archive.py:13-14` archive destination `production/ui_design/_superseded_assets/ui_orphans_2026-11-22` (migration executed; keep pair `game/tools/ui_texture_static_scan.py:1-2`). Keep `game/tools/w4/` — `game/docs/PERF.md:195-198` explicitly retains the prototype "for a later attempt" (re-verified today).

Searches: `grep -rn "overrides_phase3" game/tools game/tests` → re-run at step 0 (today: no hits outside the queue folder itself in the tools grep for `overrides_phase3|run_queue\.sh|ui_baseline` — that grep's hits were `run.sh:6,78` internal and `gate1_status.py:65` naming the keeper `run.sh`).

Exact change:
1. Delete `game/tools/progression_queue/run_queue.sh` + `game/tools/progression_queue/overrides_phase3.json` (after the step-0 grep is empty).
2. Move the R-1 trio + `game/tools/ui_texture_orphan_archive.py` to `tools/archive/ui_baseline_r1/`. Path-depth fix required inside the moved shell: `game/tools/ui_baseline/r1_hud.sh:4` computes repo as `../..` from `tools/ui_baseline/`; from `tools/archive/ui_baseline_r1/` it becomes `../../..` — edit that one line in the archived copy and note it in the archive README. `r1_contact_sheet.py` takes its root as argv (`:26`), no edit. Update the one live reference if the step-0 grep finds any outside the trio.

Save impact: none. Risk: low.

Test after: `bash tools/ui_baseline/run.sh --plan` (read-only plan print, `game/tools/ui_baseline/run.sh:9-13` — do **not** run the full baseline or the 13 h queue); `python3 tools/verify_layout.py`.

## Order 27 — T-20: superseded production generators (with corrections)

Verdict: **TRUE with two corrections.** Verified today: `game/production/runes/pipeline/rune_kit.py:2` is v3, `:32` reads `spec/rune_visual_grammar.json` (exists in this copy — the original "missing grammar" claim is stale, but v4.1 supersession stands: `game/production/runes/README.md:3-5,8-10`, `game/production/runes/pipeline/template_kit.py:2,10`); `capture.py:4` is `--glb-version v2`, superseded by `game_scene.py:2-4` (v4); `proto_graft.py:25` imports the v3 `rune_kit`; `anim_preview.py:21-24` imports the **current** `template_kit` and reads `spec/rune_motion_v4.json` — it is not broken, it is a preview of a motion spec nothing in `game/scripts` reads (search `rune_motion|anim_preview` in `game/scripts` → no matches); `tower_designs.py:37`, `tower_designs_v2_simple.py:25`, `tower_designs_v3_clean.py:25` import `model_to_glb` (grep of `game/production --include=*.py` verified — only those three importers); `enemies_v2.py:2-9` writes the superseded `generated_v2`/`claude_units_v2` trees.

Correction 1 (**WRONG-PART in original**): `castle4.py` is **not** superseded. `game/scripts/world_builder.gd:232-234` builds castle4 for every `road_net` map, `:312-315` loads `props/v2/castle4.glb` + quarters/walls (`:336-341`), and `game/docs/DECISIONS.md:2900,2917-2918` names `production/units/pipeline/castle4.py` as its source. Castle5 (`game/production/units/pipeline/castle5.py:5-6`) serves only `v3` strip maps (`world_builder.gd:229-231`). **Keep `castle4.py`** (its forge imports are fixed by Order 23).
Correction 2: `anim_preview.py` is archived, not deleted (it is a working preview of a possibly-future motion spec; deleting loses the only reader of `rune_motion_v4.json`).

Exact change:
1. Delete: `production/runes/pipeline/rune_kit.py`, `production/runes/pipeline/capture.py`, `production/runes/pipeline/proto_graft.py`, `production/units/pipeline/tower_designs.py`, `production/units/pipeline/tower_designs_v2_simple.py`, `production/units/pipeline/tower_designs_v3_clean.py`, `production/units/pipeline/model_to_glb.py`, `production/units/pipeline/enemies_v2.py` (8 files — the original "nine" miscounted; `castle4.py` makes it 9 only if wrongly included).
2. Move `production/runes/pipeline/anim_preview.py` → `production/archive/rune_motion_v4/` together with its spec `production/runes/spec/rune_motion_v4.json` (sole reader is the preview itself, `anim_preview.py:24`).
3. Fix `game/production/units/pipeline/render_simple.py` (kept as a generic standalone renderer; no consumers found — search `render_simple` in `game/production`, `game/tools`, `game/docs` → only self-reference at `:79`): replace `:45`'s hard-coded `.replace('/home/asreonn/uwu/…/project-TD', 'res://assets')` with a root-relative computation. The file's `ROOT` is `Path(__file__).resolve().parents[3]` per its `:9`-style anchor (verify on host: `parents[0]=pipeline, [1]=units, [2]=production, [3]=root`). Replacement for the f-string line:
   `var model = GLB.instance("res://" + "{glb_path.resolve().relative_to(ROOT).as_posix() if glb_path.is_relative_to(ROOT) else 'assets/' + glb_path.name}")`
   — simpler and safer: compute in Python before formatting: `res_path = "res://" + glb_path.resolve().relative_to(ROOT).as_posix()` guarded by `if not glb_path.resolve().is_relative_to(ROOT): raise SystemExit("glb must be under the project (assets/…)")`, then interpolate `{res_path}`. Also fix `:65` `script_path = Path("/tmp/render_single.gd")` → `ROOT / "tests/artifacts/render_single.gd"` with `script_path.parent.mkdir(parents=True, exist_ok=True)` (project-local artifacts rule, `game/AGENTS.md:26-28` — missed by the original plan).
4. Do not touch: `template_kit.py`, `game_scene.py`, `tower_bodies_v2.py`, `structures_v2.py`, `voxcore/**`, `castle4.py`, `castle5.py`, `castle5_court.py`, `camp_v6.py`, `enemies_v3.py`, `summons_v2.py`, `chests_v1.py`, `chests_v3.py`, `chests_v4.py`, `mvp_kit.py`, `tower_bodies_base_plus_top.py`, `tower_bodies_v3_functional.py`, `tower_bodies_v4_towerlike.py` (final-version question stays **UNVERIFIED** — leave all in place).

References: `grep -rn "rune_kit\.py\|tower_designs\|model_to_glb" game/production game/tools game/scripts` (production/tools/scripts verified today for `model_to_glb|tower_designs` in production → only the deleted files themselves). Docs: no live pointer to the deleted generators was found in `game/docs/ASSET_WORKFLOW.md` (read `:1-50` — it names none of them).

Save impact: none (offline generators; shipped GLBs in `assets/` untouched). Risk: medium (provenance/regeneration loss for v3-era exports — accepted by the original plan; castle4 source retained per Correction 1).

Test after: the grep above (empty outside history); `python3 tools/verify_layout.py`; `bash tests/run.sh -- --only v3_models` (proves shipped assets unaffected).

## Order 28 — T-24: production archives keep, stale pointers fixed, one delete

Verdict: **TRUE, pointer list is bigger than planned, and the archive tree itself is UNVERIFIED in this copy.** `production/archive/` does not exist in `./game` (directory read fails; `game/production/` listing has 12 entries, no `archive`) but exists on the host per `inventory/git_tracked.txt:2418-2463` + `inventory/dir_sizes_kb.txt:257` (608K). `game/docs/DECISIONS.md:2366-2367` states Penpot tools are in `production/archive/penpot_2026-11-29/` — on the host that is the destination; in this text copy **UNVERIFIED**.

Exact change:
1. Delete `game/production/ui_design/rune_lang/sigils_v2_rejected.py` (header `:2-9` still says "run sigils_v1.py", `:16` `W = 2.6`; `game/production/ui_design/rune_lang/sigils_v3.py:2-3` calls v2 "the rejected studded variant"). Searches today: `grep -rn "sigils_v2_rejected" game/production` → no matches; same in `game/tools` → no matches (only `.agent-cache` indexes). Keep `kit_v1.py`, `sigils_v1.py`, `sigils_v3.py` as reference spec.
2. Rewrite the Penpot instructions that still pose as live procedure (content, not just paths):
   - `game/production/ui_design/README.md:1-29` → replace with a retired banner: Penpot retired 2026-11-29 (`game/docs/DECISIONS.md:2366-2367`); tools archived at `production/archive/penpot_2026-11-29/`; live UI art source is `tools/asset_factory_2d/`; keep the audit-policy paragraphs (`:19-25`) as historical notes under a "Historical pipeline policy" heading. (Its `:9-14` commands reference `tools/penpot_pipeline.py`, which no longer exists at that path.)
   - `game/docs/ASSET_WORKFLOW.md:27-37` ("UI art comes only from Penpot… pull scripts live in production/ui_design/…") → replace with the factory rule citing `game/AGENTS.md:42-44` + `game/CLAUDE.md:65-67`, and one line pointing at the archive for the retired pipeline.
3. `game/tests/fixtures/penpot/README.md:3` names `test_penpot_pipeline.py` at its old location: move the whole `game/tests/fixtures/penpot/` folder (3 text files: `fixtures.json`, `provenance.json`, `README.md`) next to its archived test on the host (`production/archive/penpot_2026-11-29/tests/fixtures_penpot/`), updating the README's path line to the new location. Search today: `grep -rn "penpot" game/tests` → only that README (the test itself moved out in `inventory/git_status.txt:312`).
4. Keep both archives (`penpot_2026-11-29/`, `skill_trees_v1_v2/`) untouched.

Save impact: none. Risk: low.

Test after: `grep -rn "pull_penpot\|penpot_pipeline" game/docs/ASSET_WORKFLOW.md game/production/ui_design game/tests/fixtures` → archive pointers only; `bash tests/python/run.sh`; `python3 tools/verify_layout.py`.

## Order 29 — T-21: register production tests (inputs verified present today)

Verdict: **TRUE, and the blocking condition is gone.** `game/production/tools/validation/test_vox_export.py:11-14` imports `vox_to_glb`/`validate_glb`/`vox_scene` (all exist); its input `game/production/specs/voxel_scale.json` (read by `game/production/tools/export/vox_to_glb.py:38`) exists in this copy. `game/production/tileset/tests/test_validator_negative.py:1` header gives the wrong run path (`python3 tests/test_validator_negative.py`); its imports resolve (`:5-9` → `production/tileset/pipeline/cli.py`, whose palette/scale inputs at `cli.py:32,35` exist). `game/production/runes/wind_v2/verify.py:9-11` is the sole Wind checker; its README command at `game/production/runes/wind_v2/README.md:62` cites nonexistent `tests/python/test_wind_model_pipeline.py` (glob `tests/python/test_wind*.py` → only `test_wind.py`, registered at `game/tests/python/run.sh:39`). Search `test_vox_export|test_validator_negative|wind_v2/verify` in `game/tests/python/run.sh` → no matches.

Exact change:
1. Fix `game/production/tileset/tests/test_validator_negative.py:1` → `"""Prove the validator FAILS on real defects (run: python3 production/tileset/tests/test_validator_negative.py)."""`
2. Fix `game/production/runes/wind_v2/README.md:62` → `python3 production/runes/wind_v2/verify.py --raw-only` duplicated? No: replace line 62 with a pointer: `# (tests/python/test_wind_model_pipeline.py does not exist; the registered Wind test is tests/python/test_wind.py)` and keep `:63-64` as the two verify commands.
3. Append a production section to `game/tests/python/run.sh` (after `:78`, before Order 5's lines if both append — keep one tail block):
```bash
# Production pipeline checks (binary inputs under production/; fail loudly if absent)
python3 production/tools/validation/test_vox_export.py 2>&1 | tee tests/artifacts/python-vox-export.log
python3 production/tileset/tests/test_validator_negative.py 2>&1 | tee tests/artifacts/python-tile-validator-negative.log
python3 production/runes/wind_v2/verify.py --raw-only 2>&1 | tee tests/artifacts/python-wind-verify.log
```
`test_vox_export.py` writes timestamped fixture dirs under `production/validation/` (`:20-24`) — each run adds one; add a cleanup note comment in run.sh ("fixtures accumulate under production/validation/<stamp>-*; sweep with Batch 1 P-1"). Archived tests (`test_penpot_pipeline.py`, `test_meta_trees.py`, `test_meta_spec.gd` under `production/archive/…`) stay unregistered.

Save impact: none. Risk: medium — these will fail loudly if host binary inputs are missing, which is the point; do not register any of the three until its standalone run passes on the host.

Test after: the three commands individually, then `bash tests/python/run.sh`.

## Order 30 — T-22: broken external voxel deps (evidence corrected)

Verdict: **TRUE with corrections.** Corrections: `production/voxel-tools/Goxel-MCP/package.json` **exists** (`"main": "dist/index.js"` at `:25`, build script `:40`) — the original "package.json missing" claim is stale. `src/` and `dist/` are absent in this text copy (glob → none) but `node_modules/` exists on the host (`inventory/dir_sizes_kb.txt:585-621`), so dist presence is **UNVERIFIED (host)** — step 0 is `ls production/voxel-tools/Goxel-MCP/dist/index.js` on the host. Verified broken regardless: all four MCP configs point at absolute `/home/asreonn/uwu/…/project-TD/…` paths (`game/.mcp.json:7,10,17,20-21`, `game/opencode.json:8,11`, `game/.codex/config.toml:3,6,10,13-14`, `game/.cursor/mcp.json:6,9,16,19-20` — all read today); `game/production/tools/voxel/magicavoxel_preserve.py:14,17-18` hard-codes `UPSTREAM = /home/asreonn/Projects/voxel-tools/magicavoxel-mcp` and imports `vox_utils` at module import (crash if absent); `game/production/tools/validation/check_mcp.py:13` sets `FINAL = ROOT.parent/'project-TD'` and `:41` rebases config paths against it; `game/production/tools/validation/probe_scene.gd:9,22-23` defaults to nonexistent `res://scenes/main.tscn` and casts to `TerrainPreview`/`TowerPlacement` types that no longer exist (search those names in `game/scripts` → no matches); `game/production/tools/validation/verify_preservation.py:1-5` is a 5-line `runpy` wrapper of `tools/verify_layout.py`. Searches: `grep -rn "probe_scene|verify_preservation|check_mcp" game/production --include=*.py` → no matches; same in `game/tools` → no matches. `game/tools/verify_layout.py:71-75` checks only `asset-work/`/`project-TD.new` in configs — it passes today despite the broken Goxel path (that gap is part of this item).

Exact change:
1. Host gate: `ls production/voxel-tools/Goxel-MCP/dist/index.js`. If missing and cannot be built offline (`npm run build` per `package.json:40`, needs `src/` — also check `ls production/voxel-tools/Goxel-MCP/src/`): remove the `goxel` server entries from all four configs and move the incomplete tree to `production/archive/goxel_mcp_incomplete/` (do not leave configs pointing at a missing binary). If present: proceed to step 2 with relative paths.
2. In all four configs, replace the absolute prefix `/home/asreonn/uwu/Scripts/games/godot/project-TD/` with the project-relative path (`production/voxel-tools/Goxel-MCP/dist/index.js`, `production/goxel`, `production/tools/voxel/magicavoxel_preserve.py`, `production/vox/user`, `production/exports` respectively, keeping each file's JSON/TOML shape). Note: MCP clients resolve these relative to the project root / launch cwd — record the assumption in the batch report; the `check_mcp.py` run below is the proof.
3. `game/production/tools/voxel/magicavoxel_preserve.py:14`: `UPSTREAM = Path(os.environ.get("MAGICAVOXEL_MCP", "/home/asreonn/Projects/voxel-tools/magicavoxel-mcp"))` (`os` already imported at `:9`), and wrap the `:17-18` import: if `UPSTREAM` is not a directory, raise `SystemExit("magicavoxel-mcp upstream not found at …; set MAGICAVOXEL_MCP")` instead of a raw ImportError traceback. Do not delete the adapter or the upstream project.
4. `game/production/tools/validation/check_mcp.py:13`: `FINAL = ROOT` (identity rebase — configs are now relative; keep `rebase()` at `:16-23` harmless), and in the `Popen` at `:49` add `cwd=str(ROOT)` so relative config paths resolve. Its fixture read at `:38` (`production/vox/user/standartTower.vox`) is **UNVERIFIED (host)**.
5. Delete `game/production/tools/validation/probe_scene.gd` (replacement: nearest live preview scenes under `game/tools/production_preview/` — `runes/` + `tileset/` subfolders verified) and `game/production/tools/validation/verify_preservation.py` (replacement: `python3 tools/verify_layout.py` directly).
6. Extend `game/tools/verify_layout.py` after `:75` (inside the config loop) to also fail when a configured `.mcp.json`/`opencode.json` points at a `dist/index.js` that does not exist under `ROOT` — minimal code: after the existing obsolete-path check, for each config text, if `"Goxel-MCP/dist/index.js"` in text and not `(ROOT/'production/voxel-tools/Goxel-MCP/dist/index.js').is_file()` and not goxel-archived: append `'Missing Goxel MCP build: '+config`. Keep it inside the existing `for config in […]` loop at `:71`; do not add `.codex/config.toml` to that loop in this item (TOML parsing is out of scope; the relative-path fix in step 2 covers it).

Save impact: none. Risk: medium (MCP clients), low (game runtime — nothing in `game/scripts` imports these; search `magicavoxel_preserve|Goxel` in `game/scripts` at step 0, expected no matches).

Test after: `python3 production/tools/validation/check_mcp.py` (host; needs the vox fixture — record UNVERIFIED if inputs missing); `python3 tools/verify_layout.py`; `ls production/voxel-tools/Goxel-MCP/dist/index.js` **or** configs contain no goxel entry.

## Order 31 — T-25: archive standalone `rules/python` reports

Verdict: **TRUE.** `game/rules/python/balance.py:9-10` (`--fit` writes tuned stats back into the spec via `_reload` at `:56-60`, invoked at `:134-135`) — an accidental run silently rewrites `data/rune_mechanics_v1.json`. `game/rules/python/measure_v2.py:83-86,128` sets `coefficients.model` to `"v1"`/`"v2"`, but `game/rules/python/resolver.py:340-342` `model()` ignores the value ("vNext is the only compiled model") — both labels measure the same compiler. `game/rules/python/report.py:1-4,97` prints `reports/…` while writing `docs/reports/…` (`:72,91` verified) — stale text only; the file is a live generator, **keep it**. `game/rules/python/mana_economy_report.py` keep (input probe still live). Search: `grep -rn "import balance|from balance|balance\.py|measure_v2" game/tests/python` → only unrelated `balance_common`/`balance_combat` imports in `test_balance_tools.py:13-15` and `test_phase2_policy.py:18`, and the `test_army_balance` runner line in `run.sh:35` — no importer of `rules/python/balance.py`. Doc refs verified by grep in `game/docs`: `game/docs/RUNE_MECHANICS.md:13,310`, `game/docs/PROJECT_OVERVIEW.md:30`.

Exact change:
1. Move `game/rules/python/balance.py` + `game/rules/python/measure_v2.py` → `game/rules/python/archive/` (folder exists; `game/rules/python/archive/README.md:1-3` gains two lines naming them and their replacements `tools/balance_calc/` + `tests/python/test_balance_tools.py` (registered `game/tests/python/run.sh:28`) and `tools/rune_report.py` (`game/CLAUDE.md:33`)).
2. `game/rules/python/report.py:1` → `"""Writes docs/reports/mechanics_scenarios.md and docs/reports/rune_cards.md from the spec + scenarios.` and `:97` print → `print("wrote docs/reports/mechanics_scenarios.md, docs/reports/rune_cards.md")`. Also `:78` cites `rules/python/balance.py` in generated card text — update the generated sentence to "`rules/python/archive/balance.py` (archived)" so future regenerations stay truthful.
3. Update `game/docs/RUNE_MECHANICS.md:13,310` and `game/docs/PROJECT_OVERVIEW.md:30` to archive pointers. Historical outputs (`game/docs/reports/mechanics_v2_measure.md:3`, `mechanics_balance.md:3`, `rune_cards.md:3`) stay untouched.

Save impact: none to saves; removing the live `--fit` path eliminates a spec-overwrite footgun (mechanics spec changes would affect compile behavior, not stored maps). Risk: medium-low (someone may run `--fit` manually by muscle memory — archive preserves it).

Test after: `bash tests/python/run.sh`; `python3 tools/code_map.py` (Python reference section loses two entries — expected).

## Order 32 — T-28: phase-2 / craft-value chain, archive last with the keep-list enforced

Verdict: **TRUE with a load-bearing keep-list (original caution confirmed and sharpened).** Chain verified today: `game/tools/craft_value_v2.gd:1` extends `craft_value_ab.gd`; `game/tools/phase2_counter_probe.gd:1` extends `craft_target.gd`; `game/tools/phase2_altar_probe.gd:1` extends `phase2_counter_probe.gd`; `game/tools/phase2_enemy_probe.gd:1` extends it too; `game/tools/phase15_ttk.gd:1` extends `balance_metrics.gd`. Python partners are **test-imported**: `game/tests/python/test_phase2_craft.py:13-16,128,140,147` loads `tools/craft_target.py` and reads `tools/craft_target.gd` text; `game/tests/python/test_craft15.py:14` imports `craft_value_v2` (the `.py`); `game/tests/python/test_phase15_metrics.py:10` imports `summarize` from `phase15_ttk.py`; `game/tests/python/test_phase2_counter_tools.py:6` + `test_phase2_counter_deliveries.py:4` import `phase2_counters`; `game/tests/python/test_phase2_policy.py:17` imports `layout, quote` from `craft_target`. `game/tools/phase2_model.py:52` drives `phase2_waves.gd` by path; `game/tools/balance_model.py:8` documents `phase2_waves.gd` tables as its input (`:34` reads them).

Exact change — archive ONLY this set to `tools/archive/phase2/` (in one commit, after the grep gate below is empty):
`tools/phase2_altar_probe.gd`, `tools/phase2_counter_probe.gd`, `tools/phase2_enemy_probe.gd`, `tools/phase15_ttk.gd`, `tools/phase2_analysis.py` (reads the deleted `work/balance_p2/` tree by its own header), `tools/phase2_receipt.py`, `tools/phase2_summary.py`.
Explicitly **keep in place** (test-imported or chain bases): `tools/craft_target.gd`, `tools/craft_target.py`, `tools/craft_value_ab.gd`, `tools/craft_value_ab.py`, `tools/craft_value_v2.gd`, `tools/craft_value_v2.py`, `tools/phase15_ttk.py`, `tools/phase15_monotone.py`, `tools/phase2_counters.py`, `tools/phase2_enemy_matrix.py`, `tools/phase2_model.py`, `tools/phase2_waves.gd`, `tools/phase2_altar.py`, `tools/balance_model.py`, `tools/balance_metrics.gd`, `tools/meteor_graft_measure.py` (uses `craft_value_ab` actors per its header `game/tools/meteor_graft_measure.py:2` — keep with the chain, revisit only with a dedicated decision), and all `game/tests/fixtures/phase2_*` probes (live via `test_phase2_policy.py`, see Order 7).
Gate (run immediately before moving): `grep -rn "phase2_altar_probe\|phase2_counter_probe\|phase2_enemy_probe\|phase15_ttk\.gd\|phase2_analysis\|phase2_receipt\|phase2_summary" game/tests game/tools` → must show only self-references inside the archive set. If any hit names a kept file, STOP and report that file instead of moving.

Save impact: none. Risk: medium–high if done piecemeal — hence last, one commit, gate first.

Test after: `bash tests/python/run.sh` (phase2 steps `game/tests/python/run.sh:12-31`); `bash tests/run.sh -- --only phase2,craft`; `python3 tools/code_map.py`.

## Order 33 — final gates (after Order 32)

From the game root, in order:
```bash
python3 tools/code_map.py
bash tests/run.sh
bash tests/python/run.sh
bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json
bash tools/import_check.sh
python3 tools/verify_layout.py
```
GPU: `bash tests/rendered.sh` on a DRM host (exit 77 = HOST_GATE, **not a pass** — `game/tests/rendered.sh:12-16`). Report exact totals (`N/M checks passed` last line per `game/CLAUDE.md:24-25`). Before any folder swap: stop old writers, `bash _build/sync_latest.sh`, repeat, follow `_build/REPORT.md` (`game/AGENTS.md:94-95`).

## Appendix A — search log for every "unused/dead" claim above

Each row: exact pattern (as run with the grep tool, path = directory searched under `game/` unless stated), result today. `.agent-cache/` hits are cache indexes and were excluded from verdicts where noted.

| Claim | Pattern + directories | Result |
|---|---|---|
| T-01 orphans unregistered | `test_unity_mesh_to_obj\|test_model_audit\|test_faith_tree` in `tests/python/run.sh` (file read full) | No matches in `:10-78` |
| T-02 wrappers unreferenced | `v1_save_check\|save_fixture_probe\|validate_recipes` in `tests`, `tools` | Only `tests/README.md:63` (validate_recipes doc) |
| T-03 no runner refs | `craft_golden_dump\|graft_golden_dump\|dump_golden` — re-run step 0 (plan-time grep in source report) | Expected CODEMAP/self only; gate in item |
| T-04 wrappers dead | `crafting_v3_minis_runner\|…` in `tests`,`tools` | Step-0 re-run specified; files self-delegate (opened) |
| T-05 lock sites | `/home/asreonn/uwu` in `tools` (16), `tests` (8), `production --include=*.py` (1) | Listed per-file in Order 4/27 |
| T-08 fixture consumers | `army_balance_before` in `game` | `army_balance_game.gd:17,36`, `army_graft_measure.py:206`, `enemy_lane_probe.gd:10`, `test_army_ranks.gd:32`, `test_army_feel.gd:20` (+ `.agent-cache` excluded) |
| T-08 ap6 test link | `army_graft_measure\|army_ap6\|army_apply_candidate\|army_round2` in `tests` | Only `test_army_feel.py:9` (ap6 import) |
| T-08 loaders of balance_game | `army_balance_game` in `tools` | `army_persona_bot:4`, `army_hits_probe:33`, `army_econ_bot:4`, `army_damage_measure:17`, `recovered_build_probe:30` |
| T-09 probes dead | `perf_v2_sandbox_trace\|vfx_idle_probe\|perf_v2_hud_probe\|fog_cost_probe` in `tools` / `tests` | Tools: self only (`fog_cost_probe:5`); tests: no matches |
| T-09 doc refs | `perf_probe` in `docs` | `WORLD_FOG.md:19,120`, `PERF.md:4`, `PROJECT_OVERVIEW.md:39` (+CODEMAP) |
| T-10 passive family | `passive_v` in `tools` | Intra-family only (`passive_v2_sandbox:3`, `experiments:33,87-88`) |
| T-11 Penpot tools dead | `verify_ui_slices\|clean_world_shot` in `tools`, `tests` | Tools: `clean_world_shot:4` self; tests: none |
| T-12 step5 dead | `step5` in `tools` | Only the trio cross-calling |
| T-13 critic fixes dead | `critic_r\d+_fixes\|vfx_critic/critic\.sh` in `tools` | `critic_r2_fixes:53` comment, `critic.sh:3` self |
| T-14 debates dead | `design_debate\|tree_debate\|coalition_debate\|fm_ideas\|fm_critique\|tr_loop` in `tools` | Only own usage lines |
| T-15 loops | `glm_ds_loop\|orch/pipeline\|switch_ui_loop\|pause_resume_loop\|stop_after_review` in `tools` / `tests` | Tools: listed in item; tests: none |
| T-16/T-23 forge importers | `work/tower_forge\|import forge\|…` in `tools`; same + `sforge/vox_opt` in `production --include=*.py` | 4 tools + 8 production files (Order 23 list) |
| T-17 meta dead | `spec_artifacts_v2\|registry_src\|revisions\|meta_en` in `tools`, `scripts`; `registry_src\|revisions` in `tests` | Tools: spec_artifacts_v2 self (`:4,25,40`); scripts: none; tests: unrelated words |
| T-18 vnext/vn3 refs | `write_report\|vn2_targets\|…\|odds_mc` in `tools`; `odds_mc\|balance_sims` in `tests` | Tools: intra-set headers; tests: none |
| T-19 queue/R-1 refs | `overrides_phase3\|run_queue\.sh\|ui_baseline\|ui_texture_orphan` in `tools`; subset in `tests` | Tools: keeper-internal only; tests: none |
| T-20 generator importers | `model_to_glb\|tower_designs` in `production --include=*.py`; `rune_kit\|template_kit` in `production/runes/README.md` | Only the 3 tower_designs import model_to_glb; README names template_kit only |
| T-20 castle4 live | `castle4` in `scripts` | `world_builder.gd:233,299,306-314,336-341` (Order 27) |
| T-21 unregistered | `test_vox_export\|test_validator_negative\|wind_v2/verify` in `tests/python/run.sh`; glob `tests/python/test_wind*.py` | No matches; only `test_wind.py` exists |
| T-22 probe dead | `probe_scene\|verify_preservation\|check_mcp` in `production --include=*.py`, `tools` | No matches |
| T-22 types gone | `TerrainPreview\|TowerPlacement` in `scripts` | No matches |
| T-24 sigils dead | `sigils_v2_rejected` in `production`, `tools` | No matches (`.agent-cache` only) |
| T-24 penpot pointers | `penpot_pipeline\|pull_penpot` in `docs/ASSET_WORKFLOW.md`, `production` | `ASSET_WORKFLOW.md:31-32`; `ui_design/README.md:9-17` |
| T-25 balance dead | `import balance\|from balance\|balance\.py\|measure_v2` in `tests/python` | Only `balance_common/combat` (different modules) + `run.sh:35` runner line |
| T-27 shots dead | `hud_shot_probe\|freeze_read_shot\|camp_shot\.gd\|poi_shot\|crafting_v3_example\|phase2_stall_probe` in `tests`, `tools` | Tests: none; tools: self usage lines only |
| T-28 chain links | `phase2_\|phase15_\|craft_value\|craft_target` in `tests/python` | Test imports listed in Order 32 (keep-list) |
| M1 validate_strip gen | `--gen` in `tests/world/validate_strip.gd` | No matches |
| M2 tools/test_* dead | `test_craft_graph_fixtures\|test_ui_boundary_audit_negative\|test_ux_flows` in `tests`, `tools` | Tests: none; tools: own usage lines only |
| M3 cage drivers dead | `muse_jobs\.py\|muse_round3\.py\|game_review\.py\|effect_review\.py\|effect_items\.py\|work_gate…` in `tools`, `tests` | Tools: self + `work_gate_review:2,5-6`; tests: none |
| M4 sheets dead | `build_fire_sheets\|build_family_sheet\|build_phase_c_sheets` in `tools`, `tests`, `docs` | Tools: `build_phase_c_sheets:21` import; tests: none; docs: `VFX_V3_PHASE_B_NEON.md:18` |
| M5 factory concepts | `preview_craft\|preview_batch_d\|concept_module\|direction_directory` in `tools/asset_factory_2d` | `preview_batch_c:46-48`, `preview_batch_d:25,32-33,104`, `preview_batch_e:22,47`, `preview_craft:19,76` |
| M6 delivery helpers | `bot_v3_delivery\|model_polish_handoff\|audit_graft_targeted\|vfx_delivery` in `tools`, `tests` | Tools: `code_map.py:26` + self; tests: none |
| M7 polish generator | `model_polish_generate` in `tools`, `tests` | Self only (`:4,9`) |
| fog_demo uniqueness | `fog_demo` in `tests`, `tools` | Self only |
| penpot fixtures orphaned | `penpot` in `tests` | Only `tests/fixtures/penpot/README.md:3` |

## Appendix B — UNVERIFIED list (host checks the implementer must run, in order)

1. `ls production/vox/final/standartTower.vox assets/summons/golem.glb` (Order 5 gate); `ls production/vfx_sources/gatekeeper/meshes` (Order 5 gate).
2. `ls _build/work_scripts_archive/` for `vox_opt.py`/`install_all.py`; `ls work/tower_forge/ work/structure_forge/` (Order 23 step 0).
3. `ls production/voxel-tools/Goxel-MCP/dist/index.js production/voxel-tools/Goxel-MCP/src` (Order 30 gate); `ls production/vox/user/standartTower.vox` (Order 30 `check_mcp` fixture).
4. `systemctl --user list-units 'rc-*'` + `grep -r glm_ds_loop ~/.config/systemd/user/` (Order 21 step 1) — cannot be derived from the tree.
5. `ls production/archive/penpot_2026-11-29/tests/` + `production/archive/skill_trees_v1_v2/` (Order 28 destination; present per `inventory/git_tracked.txt:2418-2463`, absent in this text copy).
6. `diff` of root vs archived `tools/vnext/extra_*.json` (Order 10c).
7. `work/f2d_directions` content list + transitive imports of the 4 concept scripts (Order 24).
8. `model_loop.py` embedded-template invocation root for the sforge path insert (Order 23 note) — host `setup` + one check round.
9. Whether any recipe hits `dump_golden.gd:15-17`'s error branch (Order 3 gate — run the keeper and diff, do not assume).
10. Current `work/` contents vs `inventory/work_copies_now.txt:1-31` (Order 20/21 gates; the file is a snapshot, not live state).

REPORT COMPLETE


