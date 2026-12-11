# RuneCraft — Leftovers Cleanup Plan (work/ copies, root/docs strays, _build/ + production/ leftovers)

Scope: (1) `work/` task copies, (2) stray files in project root and `docs/`, (3) `_build/` and
`production/` leftovers. Binding rules: `game/AGENTS.md:22-23` (work copies are disposable and
deleted after review/merge; `_build/` holds only migration/sync receipts and
handoff evidence, `game/export_presets.cfg:10` excludes `work/*,_build/*` from exports).
`game/docs/DECISIONS.md:5-7`: this file wins over older documents; older documents are kept for
history and marked superseded rather than deleted. Never touch `production/vox/user/`,
`production/vox/final/`, `production/approved_models/` (also byte-checked at
`game/tools/verify_layout.py:39-45`).

**Method / honesty note.** The sandbox copy of the game contains no `work/`, no `_build/`, no
`assets/`, no `docs/asset_factory/`, and no binary trees under `production/` (`exports/`, `vox/`,
`approved_models/`, `mesh_originals/`). Those areas are assessed from `inventory/*` plus in-copy
references. Every item touching them therefore carries a mandatory on-machine gate (exact commands
in §0) that the implementer must run before deleting; anything I could not verify in-copy is
marked **UNVERIFIED**. Total inventory under `work/`: 101 entries
(`inventory/work_copies.txt:2-102`); 96 are delete-after-gate, 5 are holds (§W10).

## Summary table

| id | category | title | risk | batch |
|---|---|---|---|---|
| W1 | delete | 10 MERGED-marker work copies | low (gate) | 1 |
| W2 | delete | 27 DONE-marker + superseded neon iteration copies | low (gate) | 1 |
| W3 | delete | 6 NEEDS_CLAUDE Nov-22 copies (read resolution first) | medium | 2 |
| W4 | delete | 4 Nov-22 diff-loop copies + 1 FAILED copy | medium | 2 |
| W5 | delete | 4 TASK-only stubs + 1 empty dir | low | 2 |
| W6 | delete | 14 big repo copies Nov 19–30 (~12 GB) | medium | 3a/3b |
| W7 | delete | 15 medium design/vfx/world copies Nov 24–30 | medium | 4 |
| W8 | delete | 5 f2d/chest copies Nov 29–30 | medium | 4 |
| W9 | delete | 9 recent Dec 3–10 copies (two already proven merged) | medium | 5 |
| W10 | — (hold) | 5 do-not-delete-active entries | high if deleted | — |
| D1 | delete | root session dump `session-288590ed-*.md` | low | 6 |
| D2 | delete | 7 `.orig`/`.bak` merge-conflict backups | low | 6 |
| D3 | move | `docs/tartisma.md` → `docs/research/` | low | 7 |
| D4 | move | Gameplay Overhaul v1/v2 → `docs/research/` + banner | low | 7 |
| D5 | move | `docs/NAMES_PROPOSALS_gpt6luna.md` → `docs/research/names_v1/` | low | 7 |
| D6 | simplify | banner on `docs/reports/REFACTOR_PLAN_2026-11-29.md` (keep) | low | 7 |
| D7 | delete | `concept_tests/kenney_decor/out/` captures (keep user folder) | low | 8 |
| D8 | delete | `docs/research/desc_audit_run*.out` raw logs | low | 6 |
| D9 | delete | root `.agent-cache/` tool cache | low (gate) | 6 |
| D10 | simplify | `.gitignore` the two untracked `.claude/skills/` trees | low | 6 |
| B1 | delete | `_build/snapshots/pre_orch_2026-11-22/` (233.8 MB) | low (gate) | 9 |
| B2 | delete | `_build/public-repo.git/` nested bare repo | low | 9 |
| B3 | delete | `_build/stray_2026-11-21/` + 7 stale `*_backup/` dirs (2 holds) | medium | 9 |
| P1 | delete | `production/validation/<timestamp>-test_*` ×20 dirs | low | 10 |
| P2 | delete | superseded `production/exports/claude_*` generations (per-folder table) | medium | 11 |
| P3 | delete | all `__pycache__/` under `production/ rules/ tests/ tools/` | low | 10 |

Verified-keep list (do not delete — §K): `docs/asset_factory/review/`, `docs/images/readme/`,
`docs/perf/`, `docs/ui_overhaul/STYLE_V8.md`, `docs/reports/BUILD_ANALYSIS_2026-11-30.md`,
`docs/reports/2026-11-25_27/`, `_build/sync_latest.sh` + `REPORT.md`, `production/ui_design/_superseded_assets/`,
`production/references/`, `production/kenney/`, `production/exports/{structures,tower_forge,opt_v3_v*,world/v12}`.

---

## 0. Mandatory gates (run on the real machine before any `rm`)

Work copies are git-ignored (`game/AGENTS.md:22-23`; `game/README.md:33` "Agent copies belong in
the ignored `work/` folder") and `game/CLAUDE.md:10-11` already orders: review/merge bounded work
from `work/<task>/`, **then remove that copy**. Precedent executed: `game/TODO.md:324` records
"text_v2/refactor_save/refactor_plan/refactor_scan kopyaları silindi".

**GATE-R — copies containing `repo/` + `repo_base/`** (the standard layout, `game/CLAUDE.md:34-35`):

```bash
cd <game-root>
T=<task>
# 1) what did the agent change vs the untouched base?
diff -rq --exclude=.godot work/$T/repo_base work/$T/repo | head -50
# 2) for every differing path F from (1): is it already in the game?
diff -q work/$T/repo/F F          # identical => merged; differing => list it, STOP, report
# 3) files only in repo/ (new files) not in (1): check each exists in game /
comm -23 <(cd work/$T/repo && find . -type f | sort) <(cd . && find . -type f | sort) # eyeball only
```

If step 2 reports any differing file, that copy holds unmerged work: do not delete; attach the
diff list to the batch report. Sizes/dates/markers below are from `inventory/work_copies.txt`
(line cited per group).

**GATE-D — copies with only a `.diff` file** (no `repo/`):

```bash
git apply --check work/<task>/<task>.diff        # fails => probably already applied
git apply --reverse --check work/<task>/<task>.diff  # succeeds => definitely applied
head -3 work/<task>/BASE_TIME                    # base snapshot date
```

**GATE-N — copies with only notes** (`REPORT.md`/`CHANGES.md`/`TASK.md`): read the report's
"installed/applied" lines, then confirm the named deliverable exists in the game
(`grep -rn <deliverable> scripts/ ui/ tests/` or the named output path). No deliverable ⇒ abandoned.

After every batch: `python3 tools/verify_layout.py` (it lists `active_work_tasks`,
`game/tools/verify_layout.py:32-33,95`) and `bash tests/python/run.sh`.

---

## W1 — MERGED-marker work copies (delete, 10 copies, ~19 MB)

Evidence: `MERGED` marker file in the copy (`inventory/work_copies.txt` lines below).
Risk: **low** — merge already recorded; GATE-R/D still mandatory (cheap). What could break:
nothing at runtime (work/ is ignored by Git and Godot); only loss of the local rollback copy.

| copy | size/date | inv. line | gate |
|---|---|---|---|
| `audit_fixes` | 588K 2026-11-22 | `work_copies.txt:4` | GATE-D (`audit_fixes.diff`) |
| `autosave_ui` | 940K 2026-11-22 | `work_copies.txt:5` | GATE-D |
| `inspector_graph` | 784K 2026-11-22 | `work_copies.txt:37` | GATE-D |
| `tower_slot_overlap` | 4,6M 2026-11-22 | `work_copies.txt:81` | GATE-D |
| `ui_motion` | 1,9M 2026-11-22 | `work_copies.txt:83` | GATE-D |
| `v8_leftovers` | 2,1M 2026-11-22 | `work_copies.txt:86` | GATE-D; outputs verified present: `ui/arena_slot_v8.gd` (`game/docs/CODEMAP.md:270`) |
| `vfx_element_flow` | 4,2M 2026-11-22 | `work_copies.txt:89` | GATE-D |
| `wind_icons_penpot` | 2,3M 2026-11-22 | `work_copies.txt:97` | GATE-D |
| `wind_rune_model` | 6,7M 2026-11-22 | `work_copies.txt:99` | GATE-D |
| `st3_level_ui` | 912K 2026-11-23 | `work_copies.txt:71` | GATE-D (`MERGED` + `merge_bak` present) |

Change: `rm -rf work/<each>` after its gate passes.
Verify: `python3 tools/verify_layout.py`; `bash tests/run.sh -- --only ui_motion`, `--only autosave`
(spot-check two names), `bash tests/python/run.sh`.

## W2 — DONE-marker copies + superseded neon iterations (delete, 27 copies)

Evidence: `DONE` marker or `STATUS: DONE` (`inventory/work_copies.txt` lines). `balance_calc_polish`
is the only copy with an explicit `STATUS: DONE` line (2026-12-10, line 6); its deliverable
`tools/balance_calc/` exists in the game (`inventory/dir_summary.txt:382`, newest 2026-12-10) and
`tests/python/test_balance_calc.py` is present but untracked (`inventory/git_status.txt:1666`) —
GATE-R before deleting, since the polish landed today.
`run_v3_neon_a,a2,a3,a4,b,b2,b3,b3b` (lines 53-56,61-64) have no DONE marker: they are the earlier
iterations of the same neon series whose later rounds (a5–a8, b4–b5) carry `DONE`; read the latest
round's `CHANGES.md` first (GATE-N), then delete the whole series.
Risk: **low** (gate). Special case: `final_polish_2026_11_27` contains `game.before_v2.gd` — a
pre-v2 backup of the game root (line 32). Delete only after GATE-D; the backup is 13 days old and
`DONE`-marked.

Copies: `claude_st3` (:18), `f2d_factory` (:28, watchdog state only, 32K), `final_polish_2026_11_27`
(:32), `quality_pass_2026_11_27` (:45), `r_leftover_work` (:49), `r_todo_triage` (:50), `r_ui_map`
(:51), `r_vfx_map` (:67), `run_v3` (:52, watchdog state), `run_v3_neon_a5` (:57), `a6` (:58),
`a7` (:59), `a8` (:60), `b4` (:65), `b5` (:66), `run_v3_neon_a` (:53), `a2` (:54), `a3` (:55),
`a4` (:56), `b` (:61), `b2` (:62), `b3` (:63), `b3b` (:64), `skill_tree_v2` (:68, also `FAILED`
marker — gate decides), `spec_web_redesign` (:70), `wind_design` (:96), `balance_calc_polish` (:6).
Change: `rm -rf work/<each>` after gate. Verify: `python3 tools/verify_layout.py`,
`bash tests/python/run.sh`, `bash tests/python/test_balance_calc.py`.

## W3 — NEEDS_CLAUDE copies from 2026-11-22 (delete after reading resolution, 6 copies)

Evidence: `NEEDS_CLAUDE` + `CLAUDE_RESOLUTION.md` present (`inventory/work_copies.txt:13-16,19,84`):
`claude_c11_towers` (44K), `claude_c12_slots` (488K), `claude_c9_vfx` (44K), `claude_c9b_vfx`
(600K), `claude_ui_pass1` (52K), `ui_orphans` (6,4M). These are 18 days old and claim "awaiting
Claude" — **UNVERIFIED** whether Claude applied them (the copies themselves are not in the sandbox
copy). Per copy, in order: (1) read `work/<task>/CLAUDE_RESOLUTION.md` — if it records the
resolution as applied, delete; (2) if it lists open items, run GATE-D/R/Diff and list any literal
unmerged delta in the batch report instead of deleting; (3) `ui_orphans` also has `merge_bak/` —
same rule.
Risk: **medium** — the one group where "NEEDS_CLAUDE" might still mean genuinely unreviewed.
Verify: use the task-named suites if the resolution names them; minimum
`bash tests/run.sh -- --only vfx` spot check + `python3 tools/verify_layout.py`.

## W4 — Nov-22 diff-loop copies without markers (delete after GATE-D, 5 copies)

`camera_zoomout` 2,3M (:10), `camp_spread` 2,8M (:11), `export_ready` 3,6M (:24, has `merge_bak`),
`v4_finish` 144K (:85, contains `cge_main_backup.gd` + `cge_merged.gd` — a combat-geometry
experiment; `scripts/combat_geometry.gd` is live per `game/docs/CODEMAP.md:31`, so GATE-D decides),
`wind_impl` 4,4M (:98, `FAILED` marker, no diff file listed — GATE-N: read `impl_1_*.log` tail; a
failed loop with no applied diff is abandoned by definition, delete and note the failure line).
Risk: **medium** until GATE-D passes; then low. Verify: `python3 tools/verify_layout.py`,
`bash tests/run.sh -- --only camp_spread` spot check.

## W5 — TASK-only stubs and empty dir (delete, 5 entries)

`bench_v1` (:9), `claude_playtest24` (:17), `desc_audit` (:21), `merchant_inv_craft` (:39) — each
contains only `TASK.md` (4,0K); `hy_probe` (:36) is 0 bytes/empty.
Change: `grep -il <task-keywords> TODO.md` first (one line each: bench, playtest24, desc,
merchant_inv); if the TODO line is `[x]`/done or absent, `rm -rf` the stub. `desc_audit`'s
deliverable exists in the game (`docs/research/desc_audit/`, `inventory/dir_summary.txt:124`), so
the stub is spent. `rmdir work/hy_probe` unconditionally (empty).
Risk: **low**. Verify: none beyond `python3 tools/verify_layout.py`.

## W6 — Big repo copies, 2026-11-19…30 (delete after GATE-R, 14 copies, ~12 GB)

All are full-game copies (`repo/` and usually `repo_base/`). Oldest first:
`balance_final` 674M 2026-11-05 (:7) — oldest copy in work/, predates everything;
`vn3_damage_audit` 557M 2026-11-19 (:92, `LOOP_DONE`), `vn3_mech_research` 552M (:93,
`LOOP_DONE`), `vn3_ui_polish` 1,9G (:94, `LOOP_DONE`), `vn3_ui_redesign` 211M 2026-11-20 (:95);
`hg_desc` 518M 2026-11-25 (:34, `REPORT.md`), `hg_towers` 249M (:35); `code_audit` 14M 2026-11-26
(:20) — its `reports/` were distilled into `docs/reports/2026-11-25_27/04_kod_denetimi_ve_performans.md`
(per that folder's own index `game/docs/reports/2026-11-25_27/00_INDEX.md:4-5`), so GATE-N passes
by construction; `vfx_render` 11M 2026-11-22 (:91) — a standalone mini-project with its own
`project.godot` (nested-project hazard for `verify_layout` if work/ were ever un-ignored;
`game/tools/verify_layout.py:14-25`); `audio_infra` 3,2G 2026-11-30 (:2, has `audio_infra.diff` +
`repo`), `audio_research` 172M (:3), `f2d_baseline` 2,2G 2026-11-29 (:25, `REPORT.md`),
`research_2d` 904M (:47), `test_refresh` 2,7G 2026-11-30 (:79).
Change: GATE-R per copy; any differing file ⇒ stop that copy, report path list. Then `rm -rf`.
Split into two sessions: W6a = `audio_infra, audio_research, balance_final, f2d_baseline,
test_refresh` (~7,8 GB); W6b = the rest (~4,5 GB). Note `audio_infra` also holds the only other
copy of `audio_candidates.tar.gz` — if GATE-R passes, the tarball is spent (runtime reads
`data/audio/audio_candidates_dev.json`, `game/scripts/audio/audio_director.gd:5,113`).
Risk: **medium** — size makes mistakes expensive to undo; gate is the mitigation.
Verify per half: `python3 tools/verify_layout.py`, `bash tests/python/run.sh`.

## W7 — Medium design/vfx/world copies, 2026-11-24…30 (delete after gate, 15 copies)

`enemy_feel` 24K (:23, GATE-N via `CHANGES.md`), `orch` 6,6M (:44 — the live version is
`tools/agents/orch/` in the game; this is its task copy), `relic_text` 48K (:46, GATE-N: outputs
`current.json/short.json` vs `scripts/locale/`), `structure_forge` 115M (:74), `structure_ui_review`
5,4M (:75), `structure_ui_v2` 33M (:76), `structure_ui_v3` 45M (:77 — v2→v3 sequence; the period
report records "v3 bitti", `game/docs/reports/2026-11-25_27/00_INDEX.md:16`), `fm_reports` 4,7M
(:33), `model_opt` 58M (:41), `tr_loop` 760K (:82 — live twin `tools/tr_loop.py`), `vfx_critic`
87M (:88), `vfx_rebuild` 53M (:90), `world_forge` 242M (:100), `world_perf` 107M (:101),
`world_v3_accept` 135M (:102, `REPORT.md`).
Change: GATE-R where `repo/` exists, else GATE-N; then `rm -rf`.
Risk: **medium** (visual-experiment copies; rendered suites are the only safety net, and these
copies are not inputs to them). Verify: `bash tests/python/run.sh`, `python3 tools/verify_layout.py`;
`bash tests/rendered.sh` once at batch end (host GPU gate — missing GPU is a host gate, not a pass).

## W8 — f2d / chest copies, 2026-11-29…30 (delete after gate, 5 copies)

`chest_v3_backup` 1,1M (:12 — a *backup*, outputs `assets/ui/chest_*.png` are untracked-but-present,
`inventory/git_status.txt:801-818`; GATE: `diff -rq work/chest_v3_backup/ui assets/ui` names only),
`f2d_critic` 15M (:26, comparison PNGs only), `f2d_directions` 133M (:27, generator scripts +
`bg_clean.png`), `f2d_fonts` 3,0M (:29 — font files; compare hashes against `fonts/`:
`inventory/dir_summary.txt:196` shows 12 files/3,4 MB, and Eczar/Nunito are untracked-new,
`inventory/git_status.txt:1488-1491`; delete only files whose hash matches one already in `fonts/`),
`f2d_sheet_dev` 9,6M (:30 — design-system sources; live twin is `tools/asset_factory_2d/design_system/`,
`inventory/dir_summary.txt:357`; GATE-R on the md/json files).
Risk: **medium** for `f2d_sheet_dev` (design source of truth risk) — if the diff shows a token/file
missing from `tools/asset_factory_2d/design_system/`, copy it there first, then delete.
Verify: `bash tests/run.sh -- --only f2d`, `python3 tools/verify_layout.py`.

## W9 — Recent copies, 2026-12-03…10 (verify-then-delete, 9 copies)

- `summon_crowd` 1,5G (:78): **merged evidence in the game** — the MultiMesh crowd path its TODO
  entry describes (`game/TODO.md:176`) is live: `game/scripts/vfx.gd:62` preloads
  `scripts/vfx/crowd_batch.gd`, instantiated at `:1143`. GATE-R, then delete.
- `models_cleanup` 29M (:42): TODO entry marked done with installed generations
  (`game/TODO.md:526`); its outputs are the `opt_v3` inputs kept under P2. GATE-R, then delete.
- `struct_review` 93M 2026-12-10 (:73) and `struct_edit` 14M 2026-12-10 (:72): TODO records
  82/82 reviews finished and 42 GLBs installed to `assets/props/v2/` (`game/TODO.md:22-23`);
  those GLBs are present-but-untracked (`inventory/git_status.txt:664-742`). GATE: confirm
  `work/struct_edit/out/` GLBs hash-match `assets/props/v2/` names, then delete both copies.
- `model_loop` 54M 2026-12-09 (:40): loop closed 10 Dec (`game/TODO.md:63` "10 Ara: kapandı");
  candidates live in `work/model_loop/glb/` per `game/TODO.md:64` — rejected ones are meant to be
  discarded, accepted ones were re-done by Claude (`game/TODO.md:58-59`). GATE-N via its
  `state.json`/`log.jsonl`, then delete.
- `faith_tree_v2` 92K 2026-12-08 (:31): contains only `*.before.json` backups — diff each against
  the live `data/meta/faith_tree_v1.json` / `data/artifacts_v3.json`; if live ⊇ before, delete.
- `design_coalition` 28M 2026-12-06 (:22): has `main_status_before.txt`/`main_status_after.txt` —
  read both; GATE-R on `repo/`.
- `tower_forge` 228M 2026-12-09 (:80): forge tooling + `claude/` designs; outputs exported to
  `production/exports/tower_forge/claude_v3/` (`game/TODO.md:620`) and bodies frozen
  (`game/TODO.md:619`). GATE-R against that exports dir **before** P2 touches exports. Delete the
  work copy only; the exports stay (P2 keep-list).
- `skill_tree_v4` 8,0K 2026-12-03 (:69): `run.sh`+`TASK.md` only; GATE-N (its design twin
  `docs/design/SKILL_TREE_V4.md` exists in the game).
Risk: **medium**. Verify: `bash tests/run.sh -- --only faith`, `--only struct`, `bash tests/python/run.sh`,
`python3 tools/verify_layout.py`.

## W10 — HOLDS: never delete in these batches (5 entries)

- `work/review_fixes` 669M (:48), `work/muse_jobs` 2,9G (:43), `work/locks` 96K (:38) — active by
  scope rule (locks are the shared flock dir, `game/CLAUDE.md:20-21`).
- `work/balance_free` 18M 2026-12-10 (:8, `oc_config pipeline.sh review_fix.sh`): dated today, no
  STATUS; **UNVERIFIED** whether live. Gate: `pgrep`-free check via `tools/bg.sh` job list /
  lock files under `work/locks/`; if idle ≥1 day and no lock held, reclassify to W9. Until then: hold.
- `work/vfx_abilities` 3,5G 2026-12-03 (:87, `REPORT.md` + `STATUS` + `sheets/`): TODO marks the C2
  application pending and conditional on GPU permission (`game/TODO.md:237` "[~] … uygulama C2
  `work/vfx_abilities`"). **UNVERIFIED** merged. Risk **high** if deleted with unmerged sheets.
  Action: Claude confirms C2 merged (or explicitly abandons), then GATE-R and delete in Batch 5 tail.

---

## D1 — Root session dump (delete)

File: `session-288590ed-88a2-477c-8e45-0a2b766d691e.md` (project root, 0,6 MB,
`inventory/dir_summary.txt:330`; untracked, `inventory/git_status.txt:1608`). It is a raw chat
session export — header "Session ID / Created / Updated: 12/10/2026" at
`game/session-288590ed-88a2-477c-8e45-0a2b766d691e.md:1-11` — and embeds a full copy of
`docs/DECISIONS.md` inside it (duplicated content, e.g. its lines 72-76 repeat DECISIONS rows).
References: grep `288590ed` across `game/scripts game/ui game/tests game/tools game/docs` — no
hits outside the file itself; `inventory/git_tracked.txt` has no entry. Change: `rm` the file.
Risk: **low** (nothing loads it; it even duplicates DECISIONS). Verify: `python3 tools/verify_layout.py`.

## D2 — `.orig` / `.bak` conflict backups (delete, 7 files)

`TODO.md.orig`, `data/rune_mechanics_v1.json.orig`, `rules/python/sim.py.orig`,
`scripts/game.gd.orig`, `scripts/tower.gd.orig`, `scripts/vfx.gd.orig`
(`inventory/git_status.txt:660,1435,1516,1532,1560,1569`), plus
`production/units/pipeline/enemies_v3_old_cells2.py.bak` (`git_status.txt:1508`).
References: grep `\.orig[^i]` over `game/scripts/` and `game/tools/` — **no matches** (ran; the
naive pattern also matches `.origin`, hence `[^i]`). All untracked (`??`), none in
`git_tracked.txt`. Change: `rm` all seven. Risk: **low** — classic merge-conflict residue; the
live files are the un-suffixed ones. Verify: `bash tests/python/run.sh` (sim.py.orig removal),
`bash tests/run.sh -- --only save` spot check.

## D3 — `docs/tartisma.md` → `docs/research/tartisma.md` (move)

Tracked (`inventory/git_tracked.txt:2369`), 0,0 MB at docs root (`inventory/dir_summary.txt:80`
docs/ line). It is a dated balance critique ("Son denge değerlendirmem…", `game/docs/tartisma.md:1-3`),
i.e. historical research — the home AGENTS.md assigns is `docs/research/`. References:
`game/docs/research/map_debate_2026-12-06/r1_kosu_yapisi.md:133,228,230,272` already cite it as
`docs/research/tartisma.md` (wrong today, correct after the move);
`game/docs/research/design_coalition_2026-12-06/r1_ilerleme_tasarimcisi.md:35` cites
`docs/tartisma.md` — update that one line. Change: `git mv docs/tartisma.md docs/research/tartisma.md`
+ fix the one citing line. No code/test references (grep `tartisma` in scripts/tools/tests: none
outside docs/ and the agent cache). Risk: **low**. Verify: `grep -rn "docs/tartisma" docs/ scripts/`
returns only the updated line; `python3 tools/verify_layout.py`.

## D4 — Gameplay Overhaul v1/v2 → `docs/research/gameplay_overhaul_2026-11/` (move + banner)

Files: `docs/RuneCraft_Gameplay_Overhaul_v1.md`, `docs/RuneCraft_Gameplay_Overhaul_v2.md`.
Superseded by binding record: `game/docs/DECISIONS.md:2750` (V2 + 1-Dec entries win) and
`game/docs/gameplay_v2/DECISION_LOG.md:60-61` ("4–5 Nov proposals are history; gameplay_v2/
contracts and DECISIONS from 1 Dec win"). Both still sit at docs root posing as current design.
References: `game/docs/DECISIONS.md:2750`, `game/docs/PLAN_BALANCE_V1.md:5`,
`game/docs/gameplay_v2/DECISION_LOG.md:60`. Change: `git mv` both into
`docs/research/gameplay_overhaul_2026-11/`; prepend to each:
`> SUPERSEDED 2026-12-10: history only. Binding: docs/DECISIONS.md + docs/gameplay_v2/.` (per
`game/docs/DECISIONS.md:5-7` "marked superseded rather than deleted"); update the three referring
lines to the new path (DECISIONS:2750 is a path-only edit). Risk: **low**. Verify:
`grep -rn RuneCraft_Gameplay_Overhaul scripts/ ui/ tests/ tools/` → no hits;
`python3 tools/verify_layout.py` (its stale-path scan covers DECISIONS, `verify_layout.py:89-92`).

## D5 — `docs/NAMES_PROPOSALS_gpt6luna.md` → `docs/research/names_v1/` (move)

The chosen names are already applied: `game/docs/TOWERS_AND_PASSIVES.md:154` ("Display names
(chosen 2026-11-02 from gpt-6-luna proposals…)"). The proposals file is provenance, i.e. research;
`docs/research/names_v1/` already exists (3 files, `inventory/dir_summary.txt:152`).
References: `game/docs/TOWERS_AND_PASSIVES.md:154`, `game/TODO.md:938` (historical, leave).
Change: `git mv` + update `TOWERS_AND_PASSIVES.md:154` path. Risk: **low**. Verify: grep old path
→ only TODO.md:938 remains (historical, acceptable); `python3 tools/verify_layout.py`.

## D6 — `docs/reports/REFACTOR_PLAN_2026-11-29.md`: keep, add status banner (simplify)

Why keep: it is the adopted plan whose early stages are recorded done in TODO
(`game/TODO.md:324`: save-candidate validation + delivery scheduler landed, plan moved here
2026-11-29), and later audits cite it (`game/docs/research/game_review_2026-12-10/tests_quality__muse.md:67,197`).
Defects: links point into a long-gone task snapshot — "The audit uses the 29 November 2026 task
snapshot in [repo/](repo/)" (`:3`) and `repo/*.gd` links throughout (`:9-14`), all dead in the
main tree. Change (no move, no link rewrite): prepend after line 3:
`> STATUS 2026-12-10: snapshot plan of 2026-11-29. Budget stages S1/L4 done (TODO.md 2026-11-29 entry); remaining stages are tracked in TODO.md, not here. repo/ links refer to the deleted task snapshot.`
Risk: **low**. Verify: none (docs only).

## D7 — `concept_tests/kenney_decor/out/` captures (delete captures, keep user folder)

Root `concept_tests/` is untracked (`inventory/git_status.txt:1423`) and absent from AGENTS.md's
folder contract, **but** it is a user-requested sandbox: `game/TODO.md:593` ("bir konsept test
klasörü aç, bundan sonra istediklerimi oraya koy"). So: keep `concept_tests/README.md` + shot
script; delete only generated captures — `concept_tests/kenney_decor/out/` (10 files, 20,2 MB,
`inventory/dir_summary.txt:74`). References: grep `concept_tests` finds only `game/TODO.md:593`,
the duplicated digest (`game/docs/reports/2026-11-25_27/01_kule_ve_yapi_ocagi.md:43` is the TODO
copy) and agent-cache indexes; no doc/test loads the PNGs. The 51 model files
(`dir_summary.txt:73`, 0,6 MB) duplicate the canonical Kenney pack at `production/kenney/nk_iso/`
(329 files, `dir_summary.txt:237`; inventoried by `game/tools/kenney_inventory.py:2,14`) —
optional dedupe: point `kenney_decor_shot.gd` at `production/kenney/nk_iso/` and delete the
copies; **UNVERIFIED** script internals (file absent from sandbox copy) — if unsure, keep models
(0,6 MB) and delete only `out/`.
Risk: **low** for `out/`; medium for the models dedupe (user folder). Verify: `grep -rn "kenney_decor/out" docs/ tests/ tools/` → no hits; `python3 tools/verify_layout.py`.

## D8 — `docs/research/desc_audit_run.out` + `desc_audit_run2.out` (delete)

Untracked (`inventory/git_status.txt:1467-1468`). References: grep `desc_audit_run` over the whole
game — **no matches** (ran). The durable artifact is `docs/research/desc_audit/report.json`
(`game/TODO.md:71`). Change: `rm` both `.out` logs. Risk: **low**. Verify: none.

## D9 — Root `.agent-cache/` (delete, gated)

Untracked tool cache at repo root (top level 5,7 MB plus a 70,8 MB single-file task packet,
`inventory/dir_summary.txt:2-10`); not in AGENTS.md's folder list and not tracked
(`git_tracked.txt`: no hits). Tools already treat it as disposable: excluded from copies at
`game/tools/model_polish_handoff.py:21` and `game/tools/agents/vfx_delivery.py:14`.
Change: gate first — `grep -rn "agent-cache" tools/ scripts/ tests/` must return only those two
exclusion lines (true in the sandbox copy; re-run on the real machine) — then `rm -rf .agent-cache`.
Risk: **low** (regenerable index/cache; worst case the next agent run rebuilds it).
Verify: `python3 tools/verify_layout.py`; `bash tools/import_check.sh`.

## D10 — Untracked `.claude/skills/{music-production,sound-effects}/` (gitignore, keep on disk)

359 files / 13,4 MB untracked (`inventory/git_status.txt:658-659`; `inventory/dir_summary.txt:68-69`).
`game/tools/verify_layout.py:67-70` mandates only the `rune-voxel-factory` skill link; these two
are Claude-side audio skills — deleting them breaks local Claude workflows, committing them bloats
the repo. Change: append to `.gitignore`:
```
.claude/skills/music-production/
.claude/skills/sound-effects/
```
**UNVERIFIED**: `.gitignore` is absent from the sandbox copy (`inventory/dir_summary.txt:197`
confirms it exists on disk) — check first with `git check-ignore .claude/skills/music-production`
and don't double-add. Risk: **low**. Verify: `git status --short` no longer lists them.

---

## B1 — `_build/snapshots/pre_orch_2026-11-22/` (delete, 233,8 MB)

A full-tree snapshot ("Yedek `_build/snapshots/pre_orch_2026-11-22/`", `game/TODO.md:1847`) taken
before the orch tooling landed Nov 22. 4343 files / 233,8 MB (`inventory/dir_summary.txt:54`).
AGENTS.md reserves `_build/` for "migration/sync receipts and handoff evidence"
(`game/AGENTS.md:24`, and its acceptance step uses only `sync_latest.sh`+`REPORT.md`, `:95`) — a
whole second game tree is neither. References: grep `pre_orch` over the game → only `TODO.md:1847`
(ran). Change: gate `grep -rn pre_orch scripts/ tools/ tests/ docs/` (expect TODO only), then
`rm -rf _build/snapshots/`. Risk: **low** — rollback value expired 2026-11-22→12-10; orch is live
in `tools/agents/orch/`. Verify: `python3 tools/verify_layout.py` (it excludes `_build` from its
live-project scan, `verify_layout.py:14-16`, so additionally `test ! -d _build/snapshots`).

## B2 — `_build/public-repo.git/` (delete)

Bare nested git repo (objects 24,4 MB, `inventory/dir_summary.txt:46-51`). Obsolete by contract:
"There is no `release/` copy" and the public repo "uses this root directly"
(`game/README.md:43-45`). References: grep `public-repo` → none in scripts/tools (ran; only
AGENTS/sync contexts mention `_build` generally). Change: `rm -rf _build/public-repo.git`.
Risk: **low** (the real `.git` is the project root; this bare copy mirrors a Nov-02 state).
Verify: `git -C . status --short | head` unchanged; `python3 tools/verify_layout.py`.

## B3 — `_build/stray_2026-11-21/` + stale `*_backup/` dirs (delete 8, hold 2)

Delete after per-dir gate (`diff -rq` backup vs the live counterpart; live ⊇ backup ⇒ delete):
`stray_2026-11-21/` (211 files, `dir_summary.txt:55-57` — stray production copies from a bad sync),
`camp4_v5_backup/` (:37), `castle4_vcol_backup/` (:38), `enemy_v12_atlas_backup/` (:40),
`enemy_vcol_backup/` (:41), `pre_enemies_v3/` (:43), `summons_v1_backup/` (:58 — old summon GLBs
backed up when v2 variants replaced them, `game/docs/DECISIONS.md:2907`, `game/TODO.md:235`;
current variants are untracked-present at `inventory/git_status.txt:779-798`), `vfx_merge_backup/` (:60-64).
**HOLD**: `enemy_icons_backup/` (:39, newest 2026-12-06 — enemy icons just re-rendered,
`inventory/git_status.txt:136-142`; revisit after the icon pass settles) and
`profile_backup_2026-12-04/` (:44-45, contains `autosave/` — player save data; risk **high**, do
not delete without explicit user confirmation that the profile is superseded).
Risk: **medium** (backups are rollback points; the gate is the mitigation).
Verify: `python3 tools/verify_layout.py`; `bash tools/import_check.sh`.

## B4 — KEEP in `_build/` (do not touch)

`_build/sync_latest.sh` + `_build/REPORT.md` (the acceptance/handoff path,
`game/AGENTS.md:24,95`), `handoff/` (:42), `templates/` (:59). **UNVERIFIED** presence — the
sandbox copy has no `_build/` at all; implementer confirms with `ls _build` before Batch 9 and
keeps anything named `sync*`/`REPORT*`/`handoff*`.

---

## P1 — `production/validation/<timestamp>-test_*` ×20 (delete)

Twenty timestamped output dirs repeating the same four validation tests in five batches
(2026-11-01…02, `inventory/dir_summary.txt:283-303`) — generated test receipts, not pipeline
sources. References: grep `production/validation` over `game/tools/` — **no matches** (ran);
`production/` keeps `.gdignore` (`verify_layout.py:26-28`) so Godot never loads them.
Change: `rm -rf production/validation/2026*` (keep `production/validation/mcp/` if present,
`:303`, until its owner objects — it is 0,0 MB in one file). Risk: **low**.
Verify: `python3 -m pytest production/tools/validation` if that test root is used (**UNVERIFIED**
test entry — else `bash tests/python/run.sh`); `python3 tools/verify_layout.py`.

## P2 — `production/exports/` superseded generations (per-folder verdicts)

`production/exports/` is a legitimate location (AGENTS.md lists exports under `production/`), and
three subtrees are **live inputs** — keep, do not delete:
`structures/` (481,7 MB, newest 2026-12-10, `dir_summary.txt:226`; read as `.vox` source by
`game/tools/opt_v3_models.py:360`, protected list `:12-13`), `tower_forge/claude_v3/` (read at
`opt_v3_models.py:439`, bodies installed per `game/TODO.md:620`), `world/v12/` (protected at
`opt_v3_models.py:13`), and generated `opt_v3_v<N>/` output (`opt_v3_models.py:344-346`).

Delete after the per-folder grep gate (`grep -rn "<folder>" scripts/ ui/ tests/ tools/ rules/` —
expect hits only in docs/handoff skip-lists). Folder → evidence:

| folder | size/newest (dir_summary) | verdict |
|---|---|---|
| `claude_mvp_v1/` | 2,3 MB 2026-11-02 (:208) | delete — only in handoff skip-list `tools/model_polish_handoff.py:41` |
| `claude_mvp_v3/` | 2,6 MB 2026-11-03 (:209) | delete — only doc-example paths `tools/model_polish_generate.py:6-7` |
| `claude_runes_v4/` | 34,0 MB 2026-11-02 (:210) | delete — skip-list only (`model_polish_handoff.py:41`) |
| `claude_runes_v6/` | 0,2 MB (:211) | delete (gate) |
| `claude_runes_v8/` | 0,3 MB (:212) | **hold one file**: `tools/meteor_rock_v2.py:27` reads `…/claude_runes_v8/sources/summons/meteor_rock.vox` as OLD input — delete the rest, keep `sources/summons/meteor_rock.vox` or repoint the tool to `mesh_originals/` first |
| `claude_runes_wind_v1/` + `v2` | 3,1+3,0 MB 2026-11-22 (:213-214) | delete (gate) |
| `claude_terrain_v13/` | 22,5 MB (:216) | delete — skip-list only |
| `claude_terrain_v14_poi/` +drivers | 4,2 MB (:217-218) | delete (gate) |
| `claude_towers_v2/` | 162,4 MB (:220) | delete (gate) — superseded by `tower_forge/claude_v3` |
| `claude_towers_v3_functional/` | 247,4 MB (:221) | delete (gate) |
| `claude_towers_v4_towerlike/` | 144,3 MB (:222) | delete (gate) |
| `claude_towers_base_plus_top/` | 108,4 MB (:219) | delete (gate) |
| `tower_forge/` (other versions) | 472,5 MB total (:228) | keep `claude_v3/`; delete `claude_v1/`,`claude_v2/` after gate (v3 is the installed generation, `game/TODO.md:617-620`); **UNVERIFIED** subfolder list — `ls` first |
| `world/` (other versions) | 596,9 MB (:233) | keep `v12/`; delete older versions after gate (**UNVERIFIED** subfolder list) |
| `claude_units_v2/` | 3,5 MB (:223) | delete — only a doc comment `tools/render_enemy_icons.gd:7` |

Change: per folder, run the grep gate, then `rm -rf`. Reclaim ≈ 1,3–1,9 GB depending on
`tower_forge`/`world` subfolder contents.
Risk: **medium** — these are `.vox` sources; deleting loses regeneration ability for generations
the game no longer ships (installed GLBs live in `assets/`). Never touch `structures/`,
`opt_v3_v*`, `chests_v1|v2` (gate: `chests_v2` newest 2026-12-09 `:207` is current — keep),
`summons_v2/` (:227, pipeline `summons_v2.py` **UNVERIFIED** — grep before deciding; default keep),
`v3_biomes_*` (:229-232, current Dec-08 pipeline — keep), `meteor_rock_v2/` (live BATCH dir,
`tools/meteor_rock_v2.py:26` — keep).
Verify: `bash tools/import_check.sh`, `bash tests/run.sh -- --only v3_models`,
`python3 tools/verify_layout.py`, and one rendered world run (`bash tests/rendered.sh`, host gate).

## P3 — `__pycache__/` sweep (delete everywhere)

Bytecode caches under `production/ rules/ tests/ tools/` (`inventory/dir_summary.txt:52,266,320,343,365,383,388,393,396,399`):
`rm -rf` every `__pycache__` dir (they regenerate). References: none — Python imports source, and
`tools/model_polish_handoff.py:21` already excludes `__pycache__` from copies.
**UNVERIFIED**: whether `.gitignore` already covers them (absent in sandbox copy) — check
`git check-ignore rules/python/__pycache__` and add `__pycache__/` if missing.
Risk: **low**. Verify: `bash tests/python/run.sh`, `python3 tools/verify_layout.py`.

---

## K. Verified-keep list (implementer: do not delete these in any batch)

- `docs/asset_factory/review/` (216,6 MB, `dir_summary.txt:87`) — **live tool output**, not a
  leftover: preview generators write there (`game/tools/asset_factory_2d/preview_batch_b.py:14`,
  `preview_batch_c.py:12-13`, `preview_batch_d.py:12`, `preview_batch_e.py:10`,
  `preview_f.py:12`, `preview_craft.py:14-15` reads APPROVED variants from it,
  `previews/design_sheet.py:273,546`), and a test reads it
  (`tools/asset_factory_2d/tests/test_batch_d.py:24`). Deleting breaks the factory previews.
- `docs/images/readme/` — used by `game/README.md:23,27`.
- `docs/perf/` — cited as raw evidence by `game/docs/PERF.md:33,52,95,127,178`.
- `docs/ui_overhaul/STYLE_V8.md` — decision source `game/docs/DECISIONS.md:346`; the folder's PNGs
  are TODO-cited evidence shots — keep whole folder this round.
- `docs/world/fog_rings.gif` — cited `game/docs/WORLD_FOG.md:167`.
- `docs/reports/BUILD_ANALYSIS_2026-11-30.md` — one-off session analysis but still cited evidence
  (`game/docs/gameplay_v2/RUNE_IDENTITY_AUDIT.md:3`); keep.
- `docs/reports/2026-11-25_27/` — consolidated dated digest with its own provenance index
  (`00_INDEX.md:3-5`); duplicative of TODO by construction but is the period record — keep.
- `production/ui_design/_superseded_assets/` — deliberate quarantine destination of
  `game/tools/ui_texture_orphan_archive.py:13` (collision-guarded at `:59-61`); deleting it only
  forces those orphans back into `assets/ui/` on the next archive run. Keep.
- `production/references/` — read by `game/tools/model_loop.py:83-84` and written by
  `game/tools/ref_crop.py:21`. Keep. `production/kenney/` — canonical Kenney pack
  (`game/tools/kenney_inventory.py:2,14`). Keep (D7 dedupes the *copy* in concept_tests, not this).
- `_build/sync_latest.sh`, `_build/REPORT.md`, `_build/handoff/` — B4 above.
- `tools/audio_factory/` (~13 GB generated trees, `dir_summary.txt:371-381`) and
  `assets/audio/candidates/` (487 files): **adjacent, out of this scope, UNVERIFIED.** Runtime
  reads only `data/audio/audio_candidates_dev.json` (`game/scripts/audio/audio_director.gd:5,113`)
  and exports exclude candidates (`game/export_presets.cfg:9-10`). Recommend a separate decision
  with the audio-factory owner; do not delete in these batches.

## Recommended batch order (one implementer session each)

1. **Batch 1 — W1 + W2** (37 marker-confirmed copies). Gates GATE-D/R; `rm -rf`; verify_layout +
   python tests. Independent, do first.
2. **Batch 2 — W3 + W4 + W5** (16 copies). Read resolutions/diffs first; any unmerged delta stops
   that copy only.
3. **Batch 3a — W6a** (`audio_infra, audio_research, balance_final, f2d_baseline, test_refresh`).
   **Batch 3b — W6b** (remaining 9). Depends on nothing.
4. **Batch 4 — W7 + W8** (20 copies). Ends with one `bash tests/rendered.sh` host-gate run.
5. **Batch 5 — W9** (9 recent copies; `vfx_abilities` only if Claude confirms per W10).
   Do **after** Batch 11's tower_forge gate decision is recorded (same evidence base), or run the
   W9 tower_forge gate inside this batch and note it for P2.
6. **Batch 6 — D1 + D2 + D8 + D9 + D10** (root strays, gates as written).
7. **Batch 7 — D3 + D4 + D5 + D6** (doc moves + banner; D4's DECISIONS:2750 path edit rides here).
8. **Batch 8 — D7** (concept_tests `out/` only; models dedupe only if script confirms).
9. **Batch 9 — B1 + B2 + B3** (holds: `enemy_icons_backup`, `profile_backup_2026-12-04` stay).
10. **Batch 10 — P1 + P3** (validation dirs + pycache sweep).
11. **Batch 11 — P2** (exports, folder by folder, largest blast radius — last, with
    `import_check` + `--only v3_models` + rendered gate).

Cross-batch dependencies: none hard except W9↔P2 on `tower_forge/claude_v3` evidence; D4 must land
in one commit-batch (move + 3 link fixes together). Every batch ends with
`python3 tools/verify_layout.py` and `bash tests/python/run.sh`; full acceptance
(`bash tests/run.sh`, `bash tests/rendered.sh`, sandbox smoke, `bash tools/import_check.sh`)
is required only after Batches 4, 5 and 11, per `game/AGENTS.md` acceptance list.

REPORT COMPLETE
