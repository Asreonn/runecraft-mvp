# Batch 1 (polish) — re-verified against the current tree, implementation-ready

| Item | Original plan ID(s) | Verdict today | Action | Risk |
|---|---|---|---|---|
| B1-00 | (new gate) | Inventories disagree; text copy lacks `work/`,`_build/` | Re-inventory on disk + baseline tests first | — |
| B1-01 | L-W1, L-W3, L-W4 | Already done (21 copies deleted) | Verify absence, record | Low |
| B1-02 | L-W2/W5/W6/W7/W8/W9 subsets | Already done (57 more deleted; 78 total) | Verify absence, record | Low |
| B1-03 | was HOLD: `balance_free` | Task finished + merged | Gated delete | Medium |
| B1-04 | (new) `effect_muse` cage | Results applied | Gated delete | Medium |
| B1-05 | (new) `muse_r3` cage | Round finished 11/11 | Gated delete | Medium |
| B1-06 | was NEVER-DELETE: `review_fixes` | Merged patch | Gated delete | Medium |
| B1-07 | was NEVER-DELETE: `refactor_plan` | Delivered | Gated delete | Low |
| B1-08 | L-W9 `struct_edit` / `struct_review` | struct_edit done; struct_review KEEP (tools hardcode it) | Hash gate + gated delete (edit); no deletion (review) | Medium / High |
| B1-09 | L-W8 `chest_v3_backup` | KEEP, hash gate unproven | Hash gate, then gated delete | Medium |
| B1-10 | L-W6 `vn3_damage_audit`, `vn3_mech_research` | KEEP; unique research only in copy | Preserve to `docs/research/`, then gated delete | Medium |
| B1-11 | L-W6 `audio_research` | KEEP (no evidence either way) | HOLD, inventory gate defined | Medium |
| B1-12 | L-W9 `design_coalition` | Open TODO `[~]` | HOLD | — |
| B1-13 | L-W9 `summon_crowd` | Open TODO `[~]` | HOLD | — |
| B1-14 | HOLD `vfx_abilities` | Open TODO `[~]` | HOLD | High if deleted |
| B1-15 | L-W9 `tower_forge`, L-W7 `structure_forge` | KEEP: live generator sources | No deletion (Batch 3 must vendor first) | High if deleted |
| B1-16 | L-W7 `world_forge`, L-W8 `f2d_directions` | Decisions DELETE **overridden to KEEP** by Claude (TODO) | No deletion | High if deleted |
| B1-17 | L-W7 `orch` | Open `[ ]` final acceptance | HOLD | — |
| B1-18 | L-W7/W5/W2 open-TODO copies | All still open in TODO | HOLD (5 copies, gates defined) | — |
| B1-19 | (new Dec-11 copies) | `trail_fixes`,`effect_fixes` open; others UNVERIFIED | HOLD all | — |
| B1-20 | L-D1 session dump | Still present | Delete file | Low |
| B1-21 | L-D2 `.orig`/`.bak` ×7 | Absent in text copy today | Verify on disk; delete if present | Low |
| B1-22 | L-D8 `desc_audit_run*.out` ×2 | Not in text copy (tree absent) | Verify on disk; delete if present | Low |
| B1-23 | L-D7 `concept_tests/.../out/` | Present per size inventory | Delete `out/` only | Low |
| B1-24 | L-D9 `.agent-cache/` | Present | Delete after re-running gate greps | Low |
| B1-25 | L-D10 `.claude/skills/*` | Present per inventory; `.gitignore` UNVERIFIED | Gitignore only, NEEDS-CLAUDE | Low |
| B1-26 | L-B1 `pre_orch` snapshot | Present per inventory (~234 MB) | Delete snapshot | Low |
| B1-27 | L-B2 `public-repo.git` | Present per inventory | Delete bare repo | Low |
| B1-28 | L-B3 `_build` backups ×8 (+2 holds) | Present per ls inventory | Per-dir diff gate, then delete | Medium |
| B1-29 | (missed) `_build/vnext`, `work_scripts_archive`, root receipts | KEEP / HOLD-inventory | No deletion in Batch 1 | High if deleted |
| B1-30 | L-P1 `production/validation/*-test_*` | **15 dirs today (plan said 20)** | Delete 15 timestamp dirs | Low |
| B1-31 | L-P3 `__pycache__` sweep | Present per size inventory | Sweep (exclude `.venv`, `.claude`) | Low |
| B1-32 | L-P2 `production/exports/*` (gated) | Candidates present; 3 already absent | Per-folder gated delete, largest last | Medium |
| B1-33 | (missed) `kenney/render/out`, `vfx/packs/removed_demo` | Present per size inventory, no live refs found | Gated delete | Low |
| B1-34 | DROP/KEEP list (plan §Batch 1) | All re-verified still consumed | No action | — |

## Method, evidence limits, and global rules (read before B1-00)

**What changed since the plan.** The plan (`inputs/REFACTOR_PLAN.md:33-64`, Batch 1 =
L-W1…W9, L-D1/D2/D7/D8/D9, L-B1/B2/B3, L-P1/P3, gated L-P2, L-D10) predates: (a) the
11 Dec deletion wave — Muse judged 96 copies (81 DELETE / 15 KEEP), Claude converted
3 DELETEs to KEEP, 78 copies were deleted and their scripts/reports archived to
`_build/work_scripts_archive/` (`game/TODO.md:15`, opened today); (b) the two merged
bug-fix patches — `review_fixes` applied to the main tree 11 Dec 00:05, 55 files, new
`tests/test_review_fixes.gd` (`game/TODO.md:11-12`), and Claude's effect-audit fixes
(`tests/test_effect_fixes.gd`, `game/TODO.md:26,31`). New work copies from those
patches (`trail_fixes`, `effect_fixes`, `effect_muse`, `gate_muse`, `muse_r3`,
`muse_r4`, `effect_audit`) therefore exist that the plan never saw.

**Evidence hierarchy used here.** (1) Files opened in `./game` today (all `game/...`
citations). (2) `inventory/work_copies_now.txt:1-31` (opened whole) for `work/`
contents — the text copy has **no** `work/`, `_build/`, `assets/`, `fonts/`,
`concept_tests/`, `.claude/`, `docs/research/` or `docs/asset_factory/` trees
(`game/` root listing opened today: 24 entries, none of those present), so anything
in those trees is cited from inventories and marked **UNVERIFIED on disk** until
B1-00's `ls`. (3) `inputs/decisions_01.md`…`decisions_10.md` (each opened whole) for
the 11 Dec per-copy verdicts. (4) `inventory/dir_sizes_kb.txt` and
`inventory/build_dir.txt` for `_build`/`production` sizes — these two **disagree**
(see B1-00), so no `_build` subdir verdict rests on only one of them.

**Binding constraints.** `game/docs/DECISIONS.md:5-7` wins over older documents.
Saves regenerate maps from seed + `campaign.run.modifiers`; generator changes must
be opt-in flags (`game/CLAUDE.md:53-55`). **No item in this report touches generator
code, flags, save format, or runtime code** — the only code edits are two comment/
list updates in B1-32. Save-compatibility impact is therefore **None** for every
deletion, with three explicit exceptions where data loss (not save format) is the
risk: the player profile backup (B1-28, HOLD), the two live generator-source copies
(B1-15, KEEP), and unique research/provenance copies (B1-08, B1-10, preserve-first).

**Deletion gates (use the shipped tool, not memory).** `tools/work_gate.py:1-8`
produces per-copy evidence (repo_base↔repo changed files with live-equality,
`patch -R --dry-run` for `.diff` files); usage `python3 tools/work_gate.py OUT_DIR`.
Its protected set today is `tools/work_gate.py:16-17`:
`locks, review_fixes, trail_fixes, refactor_plan, muse_jobs, effect_muse,
effect_audit, rejected_models_2026-12-10, struct_edit, merchants_v4, balance_free,
gate_muse`. For protected copies deleted in B1-03…B1-08 the implementer runs the
equivalent manual diffs given per item (the tool skips them). `work/<task>/` copies
are disposable and deleted after review/merge (`game/AGENTS.md:22-23`); `_build/`
holds only migration/sync receipts (`game/AGENTS.md:24`) — but **never delete the
`work/` or `_build/` folders themselves or their `.gdignore` files**:
`tools/verify_layout.py:26-28` fails if any of `production, docs, rules, work,
assets, fonts, _build, tests/artifacts` lacks `.gdignore`. Godot runs go through
the lock (`game/CLAUDE.md:20-21`, opened at audit start).

**Test ritual after every item** (from project root `game/`): the item's targeted
commands, then always `python3 tools/verify_layout.py` and
`python3 tools/code_map.py` with **empty CODEMAP diff expected** (Batch 1 adds/
removes/renames no mapped file; `game/CLAUDE.md:14-16` requires regen only then).
If `docs/CODEMAP.md` changes after `code_map.py`, stop — a header/API was touched.
Full acceptance only at the end (B1-34 note): `bash tests/run.sh`,
`bash tests/python/run.sh`, `bash tools/import_check.sh`,
`python3 tools/verify_layout.py`; `bash tests/rendered.sh` is a host-GPU gate
(missing GPU = NOT TESTED, never a pass, `game/AGENTS.md:92-94`).

---

## B1-00 — Re-inventory everything (new prerequisite item)

- **Verdict:** Plan inventories are stale in three provable ways: (i)
  `inventory/build_dir.txt:1-40` (top-level `_build/` ls) ends at `REPORT.md` and
  lists `enemy_icons_backup` (:18), `enemy_v12_atlas_backup` (:19),
  `enemy_vcol_backup` (:20), `pre_enemies_v3` (:35), `profile_backup_2026-12-04`
  (:37), `handoff` (:26), `__pycache__` (:39) — none of which appear in
  `inventory/dir_sizes_kb.txt`'s `_build` section (:47-129, grep `_build/` opened),
  while dir_sizes lists `snapshots` (:55), `stray_2026-11-21` (:121),
  `vfx_merge_backup` (:125), `vnext` (:126), `work_scripts_archive` (:127) absent
  from build_dir. (ii) `production/validation/`: dir_sizes (:491-495) shows 5
  timestamp dirs; the text copy today shows 15 (B1-30). (iii) `claude_runes_v6`,
  `claude_runes_v8`, `exports/meteor_rock_v2` have **no rows** in dir_sizes
  (search `claude_runes_v6|claude_runes_v8|claude_terrain_camp|v14_poi|meteor_rock_v2|chests_v1`
  in `inventory/dir_sizes_kb.txt` → only chests_v1 :259-265 and terrain rows).
- **Exact change (read-only, before any `rm`):**
  ```bash
  cd <game-root>
  ls -la . work _build production/validation production/exports | tee tests/artifacts/b1-inventory.txt
  python3 tools/work_gate.py tests/artifacts/work_gate
  python3 tools/verify_layout.py
  python3 tools/code_map.py && git diff --stat docs/CODEMAP.md   # must be empty
  ```
  Reconcile the `ls` output against the tables in B1-01…B1-34. **Any path the
  tables call "present" but `ls` shows absent = record DONE, delete nothing. Any
  path present but called "gone" = stop that item, re-gate per copy.**
- **Save impact:** None (read-only; outputs stay in `tests/artifacts/`,
  `game/AGENTS.md:12-13`). **Risk:** Low.
- **Tests:** `python3 tools/verify_layout.py`; `bash tests/python/run.sh` (baseline).

## B1-01 — DONE groups L-W1 (10), L-W3 (6), L-W4 (5): verify absence only

- **Verdict: already done.** None of the 21 names appear in
  `inventory/work_copies_now.txt:1-31` (file opened whole). Decisions verdicts for
  all 21 were DELETE: L-W1 — `audit_fixes` (`inputs/decisions_01.md:5`),
  `autosave_ui` (:6), `inspector_graph` (`decisions_04.md:7`), `tower_slot_overlap`
  (`decisions_08.md:7`), `ui_motion` (:9), `v8_leftovers` (:12),
  `vfx_element_flow` (`decisions_09.md:5`), `wind_icons_penpot`
  (`decisions_10.md:3`), `wind_rune_model` (:5), `st3_level_ui`
  (`decisions_07.md:8`); L-W3 — `claude_c11_towers`, `claude_c12_slots`,
  `claude_c9_vfx`, `claude_c9b_vfx` (`decisions_02.md:3-6`), `claude_ui_pass1` (:9),
  `ui_orphans` (`decisions_08.md:10`); L-W4 — `camera_zoomout`, `camp_spread`
  (`decisions_01.md:10-11`), `export_ready` (`decisions_03.md:4`), `v4_finish`
  (`decisions_08.md:11`), `wind_impl` (`decisions_10.md:4`).
- **Exact change:** none. Confirm with `ls work/` (B1-00 output): each of the 21
  must be absent. Their scripts/reports were archived by the deletion wave itself
  to `_build/work_scripts_archive/` (`game/TODO.md:15`) — that archive is B1-29
  (KEEP), not part of this item.
- **Save impact:** None (already deleted; no code path reads `work/`,
  `game/export_presets.cfg:10` excludes `work/*`). **Risk:** Low.
- **Tests:** `python3 tools/verify_layout.py`; `python3 tools/code_map.py` (empty
  diff). Spot regression (cheap, proves no live reader): `bash tests/run.sh -- --only ui_motion`
  is **not** prescribed — instead use the plan's own spot checks only if a name
  reappears; otherwise layout+codemap suffices for an absence-only item.

## B1-02 — DONE subsets of L-W2/W5/W6/W7/W8/W9 (57 copies); 78-copy reconciliation

- **Verdict: already done for the deleted subset.** Present today (opened
  `inventory/work_copies_now.txt`) and therefore **not** in this item:
  `run_v3_neon_a4` (:18), `run_v3_neon_a7` (:19), `claude_playtest24` (:4),
  `audio_research` (:1), `vn3_damage_audit` (:28), `vn3_mech_research` (:29),
  `orch` (:15), `structure_forge` (:22), `structure_ui_v3` (:23), `world_forge`
  (:30), `world_perf` (:31), `chest_v3_backup` (:3), `f2d_directions` (:9),
  `struct_review` (:21), `struct_edit` (:20), `design_coalition` (:5),
  `summon_crowd` (:24), `tower_forge` (:25) = 18 original gated copies still
  present. 96 gated − 18 present = **78 deleted**, matching the wave record
  (`game/TODO.md:15`: "Silinen 78 kopya…"). Gone subsets: L-W2 minus a4/a7 (25,
  incl. all other `run_v3_neon_*` rounds), L-W5 minus `claude_playtest24`
  (`bench_v1`, `desc_audit`, `merchant_inv_craft`, `hy_probe` — DELETE verdicts
  `decisions_01.md:9`, `decisions_02.md:11`, `decisions_04.md:6,8`), L-W6 minus the
  3 keepers (11), L-W7 minus the 5 present (10), L-W8 minus chest/f2d_directions
  (3: `f2d_critic`, `f2d_fonts`, `f2d_sheet_dev`), L-W9 minus the 5 present (4:
  `models_cleanup`, `model_loop`, `faith_tree_v2`, `skill_tree_v4`).
- **Exact change:** none beyond B1-00's `ls work/` absence check for each name.
- **Save impact:** None. **Risk:** Low.
- **Tests:** `python3 tools/verify_layout.py`; `bash tests/python/run.sh`;
  `python3 tools/code_map.py` (empty diff).

## B1-03 — `balance_free`: HOLD is stale, gated delete

- **Verdict: plan changed.** Plan held it (`inputs/REFACTOR_PLAN.md:62`); the
  deletion wave protected it (`game/TODO.md:14`). Today it is finished:
  "`work/balance_free/` … **10 Ara akşam: bitti.** … Codex C1 ile denetlenip v2
  olarak birleşti" (`game/TODO.md:44`, opened :40-59). Live twin exists:
  `game/tools/balance_calc/` listing opened today (`model.py`, `run_calc.py`, …)
  and `game/tests/python/test_balance_calc.py` present (glob today).
- **Exact change:** gate, then delete only the copy:
  ```bash
  ls work/balance_free work/balance_free/repo            # own-git isolated copy (TODO:44)
  git -C work/balance_free/repo log --oneline -3        # record head in batch report
  diff -rq --exclude=.godot work/balance_free/repo/tools/balance_calc tools/balance_calc | head
  rm -rf work/balance_free
  ```
  Any `tools/balance_calc` diff beyond later live edits ⇒ stop, list paths, keep copy.
- **References to update:** none (nothing reads `work/balance_free/`; protected
  only in `tools/work_gate.py:17` at audit time).
- **Save impact:** None. **Risk:** Medium (rollback copy of a just-merged tool).
- **Tests:** `python3 tests/python/test_balance_calc.py`; `bash tests/python/run.sh`;
  `python3 tools/verify_layout.py`; `python3 tools/code_map.py` (empty diff).

## B1-04 — `effect_muse` cage: gated delete (new copy)

- **Verdict:** Not in the plan. `inventory/work_copies_now.txt:8` (35M, 2026-12-10,
  `cage cfg log.jsonl transcripts`). Its audit result is applied:
  `game/TODO.md:24` (cage sessions), `:25` (215/215 judged, report in
  `docs/research/effect_audit_2026-12-11/`), `:26` (Claude verified + fixed,
  `tests/test_effect_fixes.gd` 10/10 — file present, glob today).
- **Exact change:** R-gate the cage against live (cage is a frozen copy of the
  game; expect diffs = the `:26` fixes — every diff must be a fix named there):
  ```bash
  diff -rq --exclude=.godot --exclude=artifacts work/effect_muse/cage scripts | head -50
  diff -rq --exclude=.godot --exclude=artifacts work/effect_muse/cage ui | head -50
  rm -rf work/effect_muse   # only if every diff is accounted for by TODO:26
  ```
- **Save impact:** None. **Risk:** Medium (cage is the audit's evidence snapshot;
  the report under `docs/research/effect_audit_2026-12-11/` is the durable record —
  confirm it exists in B1-00 `ls`, that tree is absent from the text copy).
- **Tests:** `bash tests/run.sh -- --only effect_fixes`; `bash tests/python/run.sh`;
  `python3 tools/verify_layout.py`; `python3 tools/code_map.py` (empty diff).

## B1-05 — `muse_r3` cage: gated delete (new copy)

- **Verdict:** Not in the plan. `inventory/work_copies_now.txt:13` (34M,
  2026-12-11, `cage …`). Round finished: "`11 Ara 01:29 bitti (11/11)` … reports
  `docs/research/game_review_2026-12-10/round3/`" (`game/TODO.md:30-31`); remaining
  findings were queued into `effect_fixes` (`game/TODO.md:31`).
- **Exact change:** confirm round3 reports exist (B1-00 `ls
  docs/research/game_review_2026-12-10/round3/`), R-gate cage diffs are only
  review-read artifacts (reports live in docs, code fixes in B1-06's patch), then
  `rm -rf work/muse_r3`.
- **Save impact:** None. **Risk:** Medium.
- **Tests:** `bash tests/run.sh -- --only effect_fixes`; `python3 tools/verify_layout.py`;
  `python3 tools/code_map.py` (empty diff).

## B1-06 — `review_fixes`: NEVER-DELETE hold is stale, gated delete

- **Verdict: plan changed.** Plan: "Never delete the first four" incl.
  `review_fixes` (`inputs/REFACTOR_PLAN.md:62`); wave protected it
  (`game/TODO.md:14`). Today: merged — "11 Ara ~00:05 Claude ana ağaca uyguladı
  (TODO hariç, 55 dosya, çakışma yok; yeni `tests/test_review_fixes.gd`)"
  (`game/TODO.md:12`, file present glob today). Copy still present:
  `inventory/work_copies_now.txt:17` (762M, 2026-12-11, `repo repo_base
  review_fixes.diff REPORT.md …`).
- **Exact change:**
  ```bash
  python3 tools/work_gate.py tests/artifacts/work_gate   # skips it (tools/work_gate.py:16) — manual gate:
  diff -rq --exclude=.godot work/review_fixes/repo_base work/review_fixes/repo | head -50
  # for every changed path F: diff -q work/review_fixes/repo/F F   (differing => STOP, list, keep copy)
  git apply --reverse --check work/review_fixes/review_fixes.diff   # succeeds => applied
  rm -rf work/review_fixes
  ```
- **Save impact:** None (deleting the patch copy; merged code stays). **Risk:**
  Medium — largest gated copy; the reverse-check is the proof, do not skip it.
- **Tests:** `bash tests/run.sh -- --only review_fixes`; `bash tests/python/run.sh`;
  `python3 tools/verify_layout.py`; `python3 tools/code_map.py` (empty diff).

## B1-07 — `refactor_plan`: gated delete (delivered)

- **Verdict: plan changed.** Protected in wave (`game/TODO.md:14`); delivered:
  "Codex `work/refactor_plan/` … `REFACTOR_PLAN.md` (5 parti…) + `TRAIL_VERIFIED.md`"
  marked `[x]` (`game/TODO.md:13`). Present: `inventory/work_copies_now.txt:16`
  (1,9M, `REFACTOR_PLAN.md …`).
- **Exact change:** `diff -q work/refactor_plan/REFACTOR_PLAN.md` vs the plan
  source the implementer was given (`inputs/REFACTOR_PLAN.md` in the audit
  workspace; on the game machine compare against its recorded hash in B1-00
  inventory) — if identical, the copy holds nothing unique:
  `rm -rf work/refactor_plan`. If it differs, keep and list the diff for Claude.
- **Save impact:** None. **Risk:** Low.
- **Tests:** `python3 tools/verify_layout.py`; `python3 tools/code_map.py` (empty diff).

## B1-08 — `struct_edit`: hash gate, then gated delete; `struct_review`: KEEP

- **Verdict:** `struct_edit` (present `:20`, 14M) has **no verdict in any
  `decisions_*.md`** (search `struct_edit|balance_free|effect_|trail_fixes|gate_muse|muse_r|review_fixes`
  in `inputs/` → struct_edit only in `REFACTOR_PLAN.md:47` and
  `refactor_leftovers__muse.md:237,240`). It was protected in the wave
  (`game/TODO.md:14`) and finished: "42 GLB `assets/props/v2/`'ye kuruldu …
  çıktı `work/struct_edit/out/`" (`game/TODO.md:49`); live edit scripts in
  `production/units/pipeline/struct_edits/` (dir listing opened today, present).
  `struct_review` (present `:21`, 93M): Claude **converted DELETE→KEEP** because
  it is the tools' working folder (`game/TODO.md:15`), confirmed in code today:
  `game/tools/struct_review.py:25` `W = ROOT / "work/struct_review"` and
  `game/tools/struct_apply.py:27` same (grep `work/struct_review` in `game/tools`
  → exactly those hits + doc lines :10-11/:4).
- **Exact change:**
  ```bash
  # struct_edit provenance gate (all on game machine; assets/ absent from text copy):
  for f in work/struct_edit/out/*.glb; do n=$(basename "$f"); cmp -s "$f" "assets/props/v2/$n" || echo "DIFF $n"; done
  # structs base lives outside work/: production/exports/structures/pre_review_2026-12-10 (TODO:49) — untouched.
  rm -rf work/struct_edit        # only if the loop prints nothing
  # struct_review: NO deletion. (If a future batch moves W, edit struct_review.py:25 + struct_apply.py:27 together.)
  ```
- **Save impact:** None. **Risk:** Medium for struct_edit (GLB provenance);
  **High if struct_review is deleted** (live tools write there).
- **Tests:** `bash tests/run.sh -- --only structures`; `python3 tools/verify_layout.py`;
  `python3 tools/code_map.py` (empty diff).

## B1-09 — `chest_v3_backup`: hash gate, then gated delete

- **Verdict:** Still present (`inventory/work_copies_now.txt:3`, 1,1M, 2026-11-29,
  contents `chests … ui …`). Decisions: KEEP — "lists only chests, ui and render
  logs with no GLB/PNG hash comparison against live assets" (`inputs/decisions_01.md:12`).
  No TODO mention today (search `audio_research|chest_v3|_build/vnext|work_scripts_archive`
  in `game/TODO.md` → only :15 and :1691 hit).
- **Exact change:**
  ```bash
  diff -rq work/chest_v3_backup/ui assets/ui | head -50
  cd work/chest_v3_backup && find chests -type f -exec sha256sum {} +
  # compare each hash/name against assets/props/chests (inventory/dir_sizes_kb.txt:19-20 today)
  # missing-from-live source => cp it to the live twin FIRST, then rm -rf work/chest_v3_backup
  ```
- **Save impact:** None. **Risk:** Medium (only-copy risk until hashes recorded).
- **Tests:** `bash tests/run.sh -- --only f2d_fonts`; `python3 tools/verify_layout.py`;
  `python3 tools/code_map.py` (empty diff).

## B1-10 — `vn3_damage_audit` + `vn3_mech_research`: preserve research, then gated delete

- **Verdict:** Both KEEP (`inputs/decisions_09.md:8-9`): repo files
  `tools/vn3/audit_*.gd` (6) / `tools/vn3/research_*` (7) are NOT in the live tree
  — confirmed today: `game/tools/vn3/` listing (12 entries opened) contains
  neither prefix. `AUDIT.md`/`FINDINGS.md` exist only in the copies (present
  `:28-29`). GLM code diffs were explicitly **not** applied (`game/TODO.md:1774`
  grep-opened; Claude rewrote fixes himself `:1776`).
- **Exact change:** preserve the unique research first, then gate-delete:
  ```bash
  mkdir -p docs/research/vn3_damage_audit docs/research/vn3_mech_research
  cp work/vn3_damage_audit/AUDIT.md docs/research/vn3_damage_audit/
  cp work/vn3_damage_audit/repo/tools/vn3/audit_*.gd docs/research/vn3_damage_audit/   # adjust if ls differs (UNVERIFIED layout)
  cp work/vn3_mech_research/FINDINGS.md docs/research/vn3_mech_research/
  cp work/vn3_mech_research/repo/tools/vn3/research_*.gd docs/research/vn3_mech_research/
  python3 tools/work_gate.py tests/artifacts/work_gate   # attach per-copy evidence to batch report
  rm -rf work/vn3_damage_audit work/vn3_mech_research    # only after gate shows no unmerged code diff
  ```
  (Contents are UNVERIFIED — `work/` absent from text copy; B1-00 `ls` fixes exact
  source paths before the `cp`.)
- **Save impact:** None. **Risk:** Medium (unique findings; preservation step is
  the mitigation — do not delete before the copies land in `docs/research/`).
- **Tests:** `bash tests/run.sh -- --only vn3_bodies`; `bash tests/python/run.sh`;
  `python3 tools/verify_layout.py`; `python3 tools/code_map.py` (empty diff —
  preserved `.gd` files under `docs/` are not mapped live code, `docs/` has
  `.gdignore` per `tools/verify_layout.py:26-28`).

## B1-11 — `audio_research`: HOLD (gate defined, no deletion)

- **Verdict:** KEEP (`inputs/decisions_01.md:4`): "lists only .gdignore + repos,
  with no REPORT/diff/hash/R comparison … match to the pinned `.claude/skills`
  copies cannot be told". Still present (`inventory/work_copies_now.txt:1`, 172M,
  top-level only `repos`). No TODO mention today (search in B1-09).
- **Exact change:** none in Batch 1. Future gate (Claude decides): inventory
  `work/audio_research/repos/` (git log/status per repo), compare against the
  pinned copies named in the decisions evidence; only then delete.
- **Save impact:** None today. **Risk:** Medium if deleted now (unproven
  uniqueness). **Tests:** `python3 tools/verify_layout.py` only (no-op item).

## B1-12 — `design_coalition`: HOLD (`[~]` open)

- **Verdict:** KEEP (`inputs/decisions_02.md:12`: repo without `repo_base`, R-gate
  impossible; TODO open). Today still open: `[~]` coalition task, tool
  `tools/coalition_debate.py`, isolated copy `work/design_coalition/repo`,
  output `docs/research/design_coalition_2026-12-06/` (`game/TODO.md:177`,
  grep-opened).
- **Exact change:** none. Future gate: TODO item closed + outputs present in
  `docs/research/design_coalition_2026-12-06/` (absent from text copy, B1-00 `ls`),
  then N-gate delete.
- **Save impact:** None. **Tests:** `python3 tools/verify_layout.py` only.

## B1-13 — `summon_crowd`: HOLD (`[~]` open)

- **Verdict:** KEEP (`inputs/decisions_08.md:4`: acceptance continuing,
  reverse-apply fails on `minis.gd`/`vfx.gd` hunks). Today still `[~]`:
  "`C1 work/summon_crowd` … MultiMesh kalabalık yolu" (`game/TODO.md:202`).
  Present `:24` (1,5G, has `merge.diff repo repo_base REPORT.md`).
- **Exact change:** none. Future gate: TODO closed, then
  `git apply --reverse --check work/summon_crowd/merge.diff` (D-gate) + R-gate,
  then delete.
- **Save impact:** None today. **Tests:** `python3 tools/verify_layout.py` only.

## B1-14 — `vfx_abilities`: HOLD (`[~]` open, high risk)

- **Verdict:** KEEP/HOLD (`inputs/decisions_09.md:3`; plan `REFACTOR_PLAN.md:62`).
  Today: "`uygulama C2 work/vfx_abilities` (ağaç eleştirisi bitince otomatik;
  yalnız çekim aracı için GPU izni)" still `[~]` (`game/TODO.md:263`). Present
  `:27` (3,5G, `sheets/ STATUS`).
- **Exact change:** none. Future gate: Claude confirms C2 merged or abandons it,
  then R-gate + delete. **Do not touch in Batch 1.**
- **Save impact:** None today. **Tests:** `python3 tools/verify_layout.py` only.

## B1-15 — `tower_forge` + `structure_forge`: KEEP (live generator sources)

- **Verdict:** Both KEEP. `tower_forge` (`decisions_08.md:6`): live tools import
  it — `game/tools/desc_audit.py:14` `sys.path.insert(0, str(ROOT /
  "work/tower_forge"))` + `:3-5` (opened today); TODO still anchors work there
  (`game/TODO.md:96` forge.py RLock note; `:624-646` forge loop records,
  grep-opened). `structure_forge` (`decisions_07.md:10`): generator sources
  `sforge.py/camp5.py/sdesigns.py/kit.py` cited only under the copy
  (`game/TODO.md:598-608`, opened via grep; `[~]` polish round open at `:608`).
  Present `:25` (228M) and `:22` (115M).
- **Exact change:** **none in Batch 1.** Deleting either breaks live tools
  (`desc_audit.py:14`) and strands the only generator sources. Batch 3 (T-16 in
  the old plan) must vendor `forge.py` et al. into the project first; only then
  do these copies become deletable. Note the cross-batch dependency explicitly
  in the batch report.
- **Save impact:** None today; **High if deleted** (tooling breaks, exports
  cannot be regenerated). **Tests:** `python3 tools/verify_layout.py`;
  `bash tests/python/run.sh` (baseline only).

## B1-16 — `world_forge` + `f2d_directions`: KEEP (Claude override of DELETE)

- **Verdict: decisions stale.** Both were DELETE in decisions
  (`decisions_10.md:6` world_forge; `decisions_03.md:7` f2d_directions) but Claude
  converted them to KEEP in the wave: "`world_forge` (`wcritic.py`/`wforge.py`
  yalnız orada), `f2d_directions` (sunak varyasyonları + sigil üreticileri;
  kullanıcı seçimi açık)" (`game/TODO.md:15`). Uniqueness re-verified today:
  glob `tools/wforge*` → no files; glob `tools/wcritic*` → no files.
  `f2d_directions` scripts are still cited by open TODO work
  (`game/TODO.md:394,417,418` `[~]` items naming `work/f2d_directions/*.py`,
  grep-opened). Present `:30` (242M) and `:9` (133M).
- **Exact change:** **none in Batch 1.** Future gate: `wforge.py`/`wcritic.py`
  and the f2d generator scripts vendored into the project (Batch 3), TODO items
  at `:394/:417/:418` closed, then R/N-gate delete.
- **Save impact:** None today; High if deleted (sole generator sources).
  **Tests:** `python3 tools/verify_layout.py` only.

## B1-17 — `orch`: HOLD (final acceptance open)

- **Verdict:** KEEP (`inputs/decisions_04.md:12`). Today the ORCH section still
  ends with "`[ ] Tam kabul + son rapor — Claude`" (`game/TODO.md:1885`, opened
  :1871-1910) and plans in `work/orch/PLAN.md` (`game/TODO.md:1871`).
  Present `:15` (6,6M). Distinct from the **live** `game/tools/agents/orch/`
  (9 files listed today: `pipeline.sh`, `lane.sh`, …) — Batch 3/T-15 territory,
  do not conflate.
- **Exact change:** none. Future gate: TODO:1885 closed, then delete copy only.
- **Save impact:** None today. **Tests:** `python3 tools/verify_layout.py` only.

## B1-18 — Open-TODO holds: `structure_ui_v3`, `world_perf`, `claude_playtest24`, `run_v3_neon_a4`, `run_v3_neon_a7`

- **Verdict:** All KEEP/HOLD with current TODO proof (line numbers **moved** vs
  decisions audit): `structure_ui_v3` `[~]` (`game/TODO.md:543`; decisions cited
  :535); `world_perf` `[~]` seam/perf (`game/TODO.md:544`; was :536);
  `claude_playtest24` `[ ]` waiting (`game/TODO.md:678`; was :670);
  `run_v3_neon_a4` — "Kalan: B3b/A4 incelemesi + tam suit" (`game/TODO.md:193`);
  `run_v3_neon_a7` `[~] Neon A7…` (`game/TODO.md:196`). Present at
  `inventory/work_copies_now.txt:23,31,4,18,19` respectively.
- **Exact change:** none now. Per-copy future gates: TODO item → `[x]`, then
  N-gate (named deliverable exists in game) + delete.
- **Save impact:** None today. **Tests:** `python3 tools/verify_layout.py` only.

## B1-19 — New Dec-11 copies: HOLD all five (`trail_fixes`, `effect_fixes`, `effect_audit`, `gate_muse`, `muse_r4`)

- **Verdict:** None existed at plan time. `trail_fixes` `[~]` Codex C1, 93
  findings (`game/TODO.md:16`); `effect_fixes` `[~]` Codex, starts after trail
  pack (`game/TODO.md:27`); `effect_audit` `[ ]` optional task
  (`game/TODO.md:29`). All three are also in `tools/work_gate.py:16-17`
  PROTECTED. `gate_muse` (`:10`) and `muse_r4` (`:14`): **UNVERIFIED** — searches
  `effect_fixes|trail_fixes|effect_muse|gate_muse|muse_r3|muse_r4|effect_audit`
  in `game/TODO.md` return no lines for gate_muse/muse_r4 (hits were for the
  other names, :16/:24-31); contents absent from text copy. `muse_jobs` (`:12`,
  79M now, was 2,9G) stays HOLD per plan (`REFACTOR_PLAN.md:62`) and
  `game/TODO.md:18` `[~]`; `locks` (`:11`) **never delete** (shared flock dir,
  `game/CLAUDE.md:20-21`).
- **Exact change:** none. When each TODO item closes, apply the same
  R/D/N gate as B1-06. `rejected_models_2026-12-10` and `merchants_v4` are
  protected in `tools/work_gate.py:17` and `game/TODO.md:14` but **absent** from
  `work_copies_now.txt:1-31` — UNVERIFIED disappearance; B1-00 `ls` decides: if
  present on disk, KEEP (they are the rollback reference for `assets/props`,
  `game/TODO.md:38-39`); if absent, record DONE.
- **Save impact:** None today. **Tests:** `python3 tools/verify_layout.py` only.

## B1-20 — L-D1: delete root session dump

- **Verdict: still true.** File present in text copy root; opened
  `game/session-288590ed-88a2-477c-8e45-0a2b766d691e.md:1-5` (chat export,
  Session ID/Created/Updated). Reference search run today: pattern `288590ed`
  in `game/` (whole tree) → **no matches** (content search; the string occurs
  only in the filename). Untracked: search
  `session-288|\.orig$|agent-cache|concept_tests|summons_v1_backup` in
  `inventory/git_tracked.txt` → no matches.
- **Exact change:** `rm game/session-288590ed-88a2-477c-8e45-0a2b766d691e.md`
  (game-root relative: `rm session-288590ed-88a2-477c-8e45-0a2b766d691e.md`).
- **References to update:** none. **Save impact:** None. **Risk:** Low.
- **Tests:** `python3 tools/verify_layout.py`; `python3 tools/code_map.py` (empty diff).

## B1-21 — L-D2: `.orig`/`.bak` backups ×7 — verify absent, delete if present

- **Verdict: changed — absent in today's text copy.** Glob `**/*.orig` in `game/`
  → no files; glob `**/*.bak` in `game/` → no files (both run today). The older
  inventory still lists them untracked: `inventory/git_status.txt:664`
  (`TODO.md.orig`), :1439 (`data/rune_mechanics_v1.json.orig`), :1513
  (`production/units/pipeline/enemies_v3_old_cells2.py.bak`), :1521
  (`rules/python/sim.py.orig`), :1537 (`scripts/game.gd.orig`), :1565
  (`scripts/tower.gd.orig`), :1574 (`scripts/vfx.gd.orig`) — grep `\.orig|\.bak`
  in that file, 7 matches, opened today.
- **Exact change:** B1-00 `ls` decides. If present on the game machine:
  ```bash
  ls -l TODO.md.orig data/rune_mechanics_v1.json.orig rules/python/sim.py.orig \
        scripts/game.gd.orig scripts/tower.gd.orig scripts/vfx.gd.orig \
        production/units/pipeline/enemies_v3_old_cells2.py.bak
  rm TODO.md.orig data/rune_mechanics_v1.json.orig rules/python/sim.py.orig \
     scripts/game.gd.orig scripts/tower.gd.orig scripts/vfx.gd.orig \
     production/units/pipeline/enemies_v3_old_cells2.py.bak
  ```
  (Un-suffixed live twins stay untouched.) If absent: record DONE, delete nothing.
- **Save impact:** None. **Risk:** Low.
- **Tests:** `bash tests/python/run.sh`; `bash tests/run.sh -- --only save`;
  `python3 tools/verify_layout.py`; `python3 tools/code_map.py` (empty diff).

## B1-22 — L-D8: `docs/research/desc_audit_run.out` + `desc_audit_run2.out`

- **Verdict: still true, presence UNVERIFIED in text copy** (`docs/research/`
  absent from text copy; glob `**/*.out` in `game/` → no files today). Durable
  artifact is the report, not the raw logs: `game/tools/desc_audit.py:5`
  ("findings go to docs/research/desc_audit/report.json") and `:17`
  `OUT = ROOT / "docs/research/desc_audit"` (opened today); TODO cites the same
  report path (`game/TODO.md:97`, grep-opened). Reference search today: pattern
  `desc_audit` in `game/` → hits only in `tools/desc_audit.py:5,7,17`,
  `tools/vnext/text_overrides.json:2`, TODO and the session dump — **no hit for
  `desc_audit_run`** in any live consumer.
- **Exact change:** `rm docs/research/desc_audit_run.out docs/research/desc_audit_run2.out`
  if B1-00 `ls` shows them; keep `docs/research/desc_audit/report.json`.
- **Save impact:** None. **Risk:** Low. **Tests:** `python3 tools/verify_layout.py`;
  `python3 tools/code_map.py` (empty diff).

## B1-23 — L-D7: delete `concept_tests/kenney_decor/out/` captures only

- **Verdict: still true.** Size inventory: `inventory/dir_sizes_kb.txt:143-146`
  (`concept_tests` 20376 KB; `kenney_decor` 20372 KB; `models` 632 KB;
  `out` 19724 KB, 10 files). User folder must stay: "`concept_tests/` … bundan
  sonra istediklerimi oraya koy" (`game/TODO.md:619` today; was :593 — line moved).
  Reference search today: pattern `kenney_decor` in `game/tools` → no matches;
  `concept_tests` hits in live trees are TODO + the (deleted-in-B1-24) agent cache.
- **Exact change:** `rm -rf concept_tests/kenney_decor/out` — nothing else under
  `concept_tests/` (keep `README.md`, `kenney_decor_shot.gd`, `run.sh`, `models/`).
- **Save impact:** None. **Risk:** Low. **Tests:** `python3 tools/verify_layout.py`;
  `python3 tools/code_map.py` (empty diff).

## B1-24 — L-D9: delete root `.agent-cache/`

- **Verdict: still true.** Present in text copy (8 entries opened:
  `architecture/ logs/ tasks/ dependencies.json repo-index.json state.json
  symbols.json tests.json`); size per `inventory/dir_sizes_kb.txt:2` (75088 KB).
  Gate searches run today: pattern `agent-cache` in `game/tools` → exactly 2
  matches, both exclusions (`game/tools/model_polish_handoff.py:21`,
  `game/tools/agents/vfx_delivery.py:14` SKIP set, both opened); in `game/scripts`
  → no matches; in `game/tests` → no matches.
- **Exact change:** re-run those three greps on the game machine (must return
  only the two exclusion lines), then `rm -rf .agent-cache`.
- **Save impact:** None (regenerable index). **Risk:** Low.
- **Tests:** `python3 tools/verify_layout.py`; `bash tools/import_check.sh`;
  `python3 tools/code_map.py` (empty diff).

## B1-25 — L-D10: `.claude/skills/{music-production,sound-effects}` — gitignore only

- **Verdict: still true, NEEDS-CLAUDE.** Present per
  `inventory/dir_sizes_kb.txt:130-142` (13768 KB skills tree). Absent from text
  copy root (no `.claude/` entry); glob `**/.gitignore` in `game/` → no files, so
  whether the real `.gitignore` already covers them is **UNVERIFIED**.
- **Exact change (no on-disk deletion):**
  ```bash
  git check-ignore .claude/skills/music-production .claude/skills/sound-effects   # if silent, append:
  # .gitignore +=  .claude/skills/music-production/   and   .claude/skills/sound-effects/
  ```
  Claude confirms the workflow decision; do not delete the skill trees.
- **Save impact:** None. **Risk:** Low. **Tests:** `python3 tools/verify_layout.py`;
  `git status --short` no longer lists the two trees.

## B1-26 — L-B1: delete `_build/snapshots/pre_orch_2026-11-22/`

- **Verdict: still true.** `inventory/dir_sizes_kb.txt:55-56` (`snapshots`
  246588 KB; `pre_orch_2026-11-22` 239312 KB ≈ 234 MB). Only live-tree citation:
  "`Yedek _build/snapshots/pre_orch_2026-11-22/`" (`game/TODO.md:1873` today; was
  :1847). Search today: pattern `pre_orch|public-repo|sync_latest` in `game/tools`
  → no matches.
- **Exact change:** `rm -rf _build/snapshots/pre_orch_2026-11-22` (and
  `rmdir _build/snapshots` only if B1-00 `ls` shows it then empty). Keep
  `_build/.gdignore` (required by `tools/verify_layout.py:26-28`).
- **Save impact:** None (no code path reads it; rollback value expired).
  **Risk:** Low. **Tests:** `test ! -d _build/snapshots/pre_orch_2026-11-22`;
  `python3 tools/verify_layout.py`; `python3 tools/code_map.py` (empty diff).

## B1-27 — L-B2: delete `_build/public-repo.git/`

- **Verdict: still true.** `inventory/build_dir.txt:38` (`public-repo.git` dir);
  `inventory/dir_sizes_kb.txt:50-54` (25416 KB; objects 25256 KB). Search pattern
  `pre_orch|public-repo|sync_latest` in `game/tools` → no matches (today).
- **Exact change:** `rm -rf _build/public-repo.git` (touch nothing else in
  `_build/`; the real `.git` is the project root).
- **Save impact:** None. **Risk:** Low.
- **Tests:** `git -C . status --short` unchanged vs B1-00 baseline;
  `python3 tools/verify_layout.py`; `python3 tools/code_map.py` (empty diff).

## B1-28 — L-B3: stale `_build` backups (8 gated deletes, 2 holds)

- **Verdict: still true, presence per ls inventory** (`inventory/build_dir.txt`
  lines). Gated-delete set (per-dir gate: `diff -rq` backup vs live counterpart;
  live ⊇ backup ⇒ delete; any backup-only file ⇒ copy it live first or keep):
  `camp4_v5_backup` (:9; size `dir_sizes:48`, 2640 KB),
  `castle4_vcol_backup` (:10; `dir_sizes:49`, 4812 KB),
  `enemy_v12_atlas_backup` (:19), `enemy_vcol_backup` (:20),
  `pre_enemies_v3` (:35), `vfx_merge_backup` (`dir_sizes:125`, 1296 KB),
  `stray_2026-11-21` (`dir_sizes:121-124`, 3636 KB; stray production copies).
  `summons_v1_backup`: cited as the old-GLB backup (`game/docs/DECISIONS.md:2907`,
  opened :2900-2914; `game/TODO.md:261`, opened :258-267) but **absent from both**
  build_dir top-level and dir_sizes `_build` section — UNVERIFIED presence;
  live counterparts are `production/exports/summons_v2` (`dir_sizes:364-366`) and
  `assets/summons` (`dir_sizes:22`). Gate:
  `diff -rq _build/summons_v1_backup assets/summons` + vs `production/exports/summons_v2`;
  record result either way.
- **HOLDS (no deletion):** `enemy_icons_backup` (build_dir:18, newest 2026-12-06 —
  fresh icon work); `profile_backup_2026-12-04` (build_dir:37) — **player save
  data**: "kullanıcının oyun profili sıfırlandı … yedek
  `_build/profile_backup_2026-12-04/`" (`game/TODO.md:2193`, opened :2188-2199).
  Deleting it destroys the only copy of the pre-reset profile. High risk.
- **Save impact:** None for the 8 gated (no runtime path reads `_build/`,
  `export_presets.cfg:10`); **player-data risk** for profile_backup (HOLD).
  **Risk:** Medium (rollback points — gate is the mitigation).
- **Tests (per dir):** `bash tools/import_check.sh`; `python3 tools/verify_layout.py`;
  `python3 tools/code_map.py` (empty diff).

## B1-29 — (Missed) `_build` keeps + root receipts: no deletion

- **Verdict: plan missed these.** `game/AGENTS.md:24` reserves `_build/` for
  migration/sync receipts; acceptance uses `sync_latest.sh` + `REPORT.md`
  (`game/AGENTS.md:94-95`, opened today). Keep untouched: `_build/sync_latest.sh`
  (referenced `game/AGENTS.md:95`, `game/TODO.md:1004,1020,1023` grep-opened),
  `_build/REPORT.md` (`inventory/build_dir.txt:40`), `_build/handoff/`
  (build_dir:26), `_build/.gdignore` (build_dir:23; required,
  `tools/verify_layout.py:26-28`). `templates/` presence: **UNVERIFIED** (in
  neither inventory's `_build` listing opened) — B1-00 `ls` decides; if present, keep.
- **KEEP (missed by plan):** `_build/vnext/` — "Başlangıç durumu yedeği:
  `_build/vnext/` (commit edilmemiş BE/M işleri dahil)" (`game/TODO.md:1691`,
  grep-opened; size `dir_sizes:126`, 540 KB): contains uncommitted work, do not delete.
  `_build/work_scripts_archive/` — created by the 78-copy wave with the deleted
  copies' scripts/reports incl. Muse decision tables (`game/TODO.md:15`;
  `dir_sizes:127-129`, 5596 KB, subdirs `research_2d`, `vn3_ui_redesign`): keep as
  the wave's receipt.
- **HOLD-inventory (missed by plan):** `_build/` root loose files from the Nov-2
  migration (`inventory/build_dir.txt:4-40`: `ACCEPTANCE.json`, `acceptance.py`,
  `account_states_pre_curve.json`, `ARCHIVE_MEMBERS.json`, `audit_scan.py`,
  `check_source.py`, `codex_final.md`, `codex_run.log`, `COPY_MANIFEST.json`,
  `DISK_USAGE.json`, `DOC_LINK_AUDIT.txt`, `DUPLICATES.json`,
  `finalize_metadata.py`, `FINAL_VERIFICATION.json`, `git-fsck.log`,
  `git-status.txt`, `IDEMPOTENCE.json`, `IMAGE_DEDUP.json`, `MEMORY_PATHS.md`,
  `memory_paths.py`, `migrate.py`, `modelA_tests.sh`, `PATH_AUDIT.json`,
  `PATH_MAP.json`, `pre_fm_ideas.sha1`): these are the migration receipts
  `_build/` exists for. **No deletion in Batch 1.** If Claude later prunes,
  first grep each name in `game/docs game/TODO.md _build/REPORT.md` (contents
  UNVERIFIED — `_build/` absent from text copy) and keep anything `REPORT.md`
  cites. Only `_build/__pycache__` (build_dir:39) is deletable — via B1-31.
- **Save impact:** None (no deletion). **Tests:** `python3 tools/verify_layout.py` only.

## B1-30 — L-P1: delete `production/validation/<timestamp>-test_*` (15 dirs today)

- **Verdict: count changed.** Plan said 20 dirs; text copy today lists **15**
  (`game/production/validation/` directory opened: 5 batches × 3 tests —
  `test_asymmetric_orientation_and_culling`, `test_selected_scene_and_deterministic_export`,
  `test_terrain_surface_pivot`, timestamps 20261101T232159…233558). No `mcp/`
  subdir today (plan said keep it if present — it is not). Test sources stay:
  `game/production/tools/validation/` exists (listing opened). Reference searches
  today: pattern `production/validation` in `game/tools` → no matches; in
  `game/scripts` → no matches; in `game/tests` → no matches; in `game/ui` → no
  matches. `production/` is `.gdignore`d (required by `tools/verify_layout.py:26-28`),
  so Godot never loads these outputs.
- **Exact change:** `rm -rf production/validation/2026*` (all 15 timestamp dirs;
  nothing else under `production/validation/`).
- **Save impact:** None. **Risk:** Low.
- **Tests:** `bash tests/python/run.sh`; `python3 tools/verify_layout.py`;
  `python3 tools/code_map.py` (empty diff).

## B1-31 — L-P3: `__pycache__` sweep (extended scope, exact exclusions)

- **Verdict: still true, scope corrected.** Size-inventory evidence today
  (search `__pycache__` in `inventory/dir_sizes_kb.txt` → 41 matches): in-plan
  trees — `production/ui_design/rune_lang/__pycache__` (:474, 580 KB),
  `rules/python/__pycache__` (:629, 792 KB), `tools/__pycache__` (:1206);
  **no** `tests/**/__pycache__` rows (plan listed tests/ — UNVERIFIED there).
  Missed trees: `_build/__pycache__` (build_dir:39) → sweep; `.claude/skills/...`
  (:137, :142) → **exclude** (B1-25 NEEDS-CLAUDE tree); `tools/audio_factory/.venv/...`
  (36 rows, e.g. :1054-1200) → **exclude** (interpreter venv, not project bytecode);
  `_build/snapshots/.../rules/python/__pycache__` (:114) dies with B1-26.
  Text-copy glob `**/__pycache__/**` in `game/` → no files (bytecode stripped) —
  real-disk presence UNVERIFIED until B1-00 `find`.
- **Exact change:**
  ```bash
  find production rules tests tools -type d -name __pycache__ -not -path '*/.venv/*' -exec rm -rf {} +
  rm -rf _build/__pycache__
  git check-ignore rules/python/__pycache__ || echo '__pycache__/' >> .gitignore   # only if missing (see B1-25)
  ```
- **Save impact:** None (regenerated on import). **Risk:** Low.
- **Tests:** `bash tests/python/run.sh`; `python3 tools/verify_layout.py`;
  `python3 tools/code_map.py` (empty diff).

## B1-32 — L-P2: `production/exports/` gated deletions (per folder, largest last)

- **Verdict: mostly still true; three folders already absent; two downgraded to HOLD.**
  Keep-list (live inputs, verified today): `structures/` whole incl. `v11` and
  `pre_review_2026-12-10` (read by `tools/opt_v3_models.py:360`, protected
  `tools/opt_v3_models.py:12-13`; struct_edits base `game/TODO.md:49`),
  `tower_forge/claude_v3/` (read `tools/opt_v3_models.py:439`),
  `world/v12/` (protected `opt_v3_models.py:13`), generated `opt_v3_v<N>/`
  (`opt_v3_models.py:344-346`). Runtime never reads exports
  (`export_presets.cfg:10` excludes `production/*`).
- **Reference edits required (exact):**
  1. `game/tools/model_polish_handoff.py:40-42` protected list still names
     `claude_mvp_v1/`, `claude_runes_v4/`, `claude_terrain_v13/` (opened today).
     Before deleting those folders, remove exactly those three strings → new
     list keeps `production/vox/user/`, `production/vox/final/`,
     `production/approved_models/`, `production/mesh_originals/`, `data/`,
     `rules/`, `assets/units/tower.glb`. (The tool is a completed one-off; its
     assertion at :44-49 would otherwise fail on any reuse.)
  2. `game/tools/render_enemy_icons.gd:7` comment claims output
     `production/exports/claude_units_v2/enemy_icons_sheet.png`, but code at
     :122 writes `res://tests/artifacts/enemy_icons_sheet.png` (grep-opened).
     Change line 7's tail to `tests/artifacts/enemy_icons_sheet.png` when
     deleting `claude_units_v2/`.
- **Gated-delete table** (gate per folder: `grep -rn "<folder>" scripts ui tests tools`
  on the game machine — expect only docs/handoff hits — then `rm -rf`; sizes =
  `inventory/dir_sizes_kb.txt` KB):
  | folder | size (KB, line) | extra gate |
  |---|---|---|
  | `claude_terrain_camp_v1/` (NEW, missed by plan) | 972 (:295) | grep `claude_terrain_camp` in `game/scripts` today → no matches; re-run broader |
  | `claude_terrain_v14_poi_b/` (NEW, missed) | 1140 (:298) | grep `terrain_v14_poi` in `game/scripts` today → no matches |
  | `claude_mvp_v1/` | 2300 (:273) | ref-edit (1) first |
  | `claude_mvp_v3/` | 2548 (:274) | **HOLD in Batch 1** — `tools/model_polish_generate.py:6-7,32` still batches it; archive that tool in Batch 3 first |
  | `claude_runes_wind_v1/` | 3088 (:285) | confirm wind `.vox` sources in `production/mesh_originals/runes` (`dir_sizes:435`) by hash; provenance receipts `game/TODO.md:1901` |
  | `claude_runes_wind_v2/` | 2980 (:290) | same |
  | `claude_terrain_v13/` | 22372 (:296) | ref-edit (1) first |
  | `claude_runes_v4/` | 33868 (:279) | ref-edit (1) first |
  | `claude_towers_base_plus_top/` | 107776 (:299) | — |
  | `claude_units_v2/` | 3576 (:350) | ref-edit (2) first |
  | `claude_towers_v4_towerlike/` | 142432 (:343) | — |
  | `claude_towers_v2/` | 160148 (:325) | — |
  | `tower_forge/claude_v1/` | 153752 (:368) | keep `claude_v3/` (:370) |
  | `tower_forge/claude_v2/` | 155308 (:369) | keep `claude_v3/` |
  | `claude_towers_v3_functional/` | 244016 (:332) | largest — last |
  | `world/v1,v2,…,v11` | 43824–55316 each (:390-425) | keep `v12/` (:397); grep `exports/world/` in `game/tools` + `game/scripts` today → no matches (both searched) |
  | `claude_runes_v6/`, `claude_runes_v8/`, `meteor_rock_v2/` | **no dir_sizes rows** | **UNVERIFIED/absent:** if `ls` (B1-00) shows them: v8 keep `sources/summons/meteor_rock.vox` (`tools/meteor_rock_v2.py:27` OLD input, opened) — copy it to `production/mesh_originals/summons/` and repoint :27 before deleting the rest; v6/meteor_rock_v2 gated-delete. If absent: record DONE + note `meteor_rock_v2.py:26-27` input already missing (Batch 3 restore item, do not delete the tool here) |
- **KEEP (no deletion, not in table):** `chests_v1/` (:259-265) + `chests_v2/`
  (:266-272, current), `summons_v2/` (:364-366), `v3_biomes_v2/` + `_opt` + `v3`
  (:371-388), `opt_v3_v1/` (:354-355, generated output), `structures/` (:356-363).
- **Save impact:** None (export sources only; installed GLBs live in `assets/`).
  **Risk:** Medium (regeneration ability for shipped generations is lost per
  folder — that is the accepted cost; the gates above are the mitigation).
- **Tests (per folder, then full P2 end):** `bash tools/import_check.sh`;
  `bash tests/run.sh -- --only v3_models`; `python3 tools/verify_layout.py`;
  `python3 tools/code_map.py` (empty diff); `bash tests/python/run.sh` after the
  two reference edits. One `bash tests/rendered.sh` at P2 end = host-GPU gate,
  NOT TESTED if no GPU.

## B1-33 — (Missed) production leftovers: `kenney/render/out`, `vfx/packs/removed_demo`

- **Verdict: missed by the plan.** `production/kenney/render/out/` (2064 KB,
  `inventory/dir_sizes_kb.txt:430-431`) — render captures beside the canonical
  pack (`tools/kenney_inventory.py:2,14` reads packs only, opened today).
  `production/vfx/packs/removed_demo/` (1500 KB, `dir_sizes:570-571`).
  Reference searches today: pattern `removed_demo|kenney/render|claude_terrain_camp|v14_poi_b`
  in `game/tools` → no matches; `removed_demo` in `game/scripts` → no matches;
  `removed_demo|kenney/render/out` in `game/tests` → no matches;
  `kenney/render|removed_demo` in `game/ui` → no matches.
- **Exact change (gated):** `rm -rf production/kenney/render/out production/vfx/packs/removed_demo`
  after re-running the four greps on the game machine (expect no live hits).
  Keep `production/kenney/nk_iso/` and all other `production/vfx/packs/` trees.
- **Save impact:** None. **Risk:** Low. **Tests:** `python3 tools/verify_layout.py`;
  `bash tests/python/run.sh`; `python3 tools/code_map.py` (empty diff).

## B1-34 — DROP/KEEP re-verification (no action) + root keeps

- **Verdict: plan's DROP-delete list still correct — delete nothing here.**
  Consumers re-verified today: `docs/asset_factory/review/` — writers/readers
  `tools/asset_factory_2d/preview_batch_b.py:14`, `preview_batch_c.py:12-13`,
  `preview_batch_d.py:12`, `preview_batch_e.py:10`, `preview_f.py:12`,
  `preview_craft.py:14-15`, `previews/design_sheet.py:273,546`,
  `tests/test_batch_d.py:24` (grep `docs/asset_factory/review` in
  `game/tools/asset_factory_2d`, 15 matches, lines unchanged from leftovers audit);
  `docs/images/readme/` — `game/README.md:23,27`; `docs/perf/` —
  `game/docs/PERF.md:33,52,95,127,178`; `docs/ui_overhaul/STYLE_V8.md` —
  `game/docs/DECISIONS.md:346`; `docs/reports/BUILD_ANALYSIS_2026-11-30.md` —
  `game/docs/gameplay_v2/RUNE_IDENTITY_AUDIT.md:3`; `docs/world/fog_rings.gif` —
  `game/docs/WORLD_FOG.md:167`; `production/ui_design/_superseded_assets/` —
  `tools/ui_texture_orphan_archive.py:13` (quarantine destination, keep);
  `production/references/` — `tools/model_loop.py:83-84`, `tools/ref_crop.py:21`
  (grep-opened, lines unchanged); `production/kenney/` — `tools/kenney_inventory.py:2,14`;
  `docs/reports/2026-11-25_27/` — dated digest with own index (kept per plan;
  presence in text copy confirmed by `game/docs/reports/` listing contents today).
- **Root keeps (searched, not strays):** `run.sh` is the live PRIME launcher
  (`game/run.sh:1-10`, opened); `.mcp.json`/`opencode.json`/`.cursor/mcp.json`
  are validated by `tools/verify_layout.py:71-75`; `.codex/config.toml` and
  `addons/runtime_assets/` exist (listings opened) — tooling/config, not Batch 1
  deletions. `docs/source_package/` stays as history (`game/docs/DECISIONS.md:5-7`).
- **Save impact:** None. **Tests:** none (no-op item); final acceptance below.

### Final Batch 1 acceptance (after B1-34, from game root)

```bash
bash tests/run.sh
bash tests/python/run.sh
bash tools/import_check.sh
python3 tools/verify_layout.py
python3 tools/code_map.py        # CODEMAP diff must be empty
git status --short | head        # compare against B1-00 baseline
```

`bash tests/rendered.sh` only as host-GPU gate (NOT TESTED without GPU,
`game/AGENTS.md:92-94`). Record exact totals in the batch report; a missing GPU
is a host gate, never a pass. Expected reclaim if all gated deletes pass:
~78-copy wave already banked; Batch 1 remainder ≈ B1-06/08/10 work copies
(~1.7 GB by `work_copies_now` sizes) + B1-26 (~234 MB) + B1-27 (~25 MB) +
B1-32 exports (~1.3–1.9 GB per leftovers estimate, minus HOLD folders) +
B1-23/24/30/31/33 small trees (~120 MB). All sizes UNVERIFIED until B1-00 `ls`/`du`.

REPORT COMPLETE
