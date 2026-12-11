# RuneCraft refactor — Batch 2 (documentation moves/banners), re-verified

Paths below are relative to the sandbox root unless prefixed `game/`.
“Game root” = `game/` in this copy; on the real machine it is the project root
(`bash tests/...`, `python3 tools/...` run there). I did not modify `./game`.
No test below was run in this audit; every command is the implementer’s gate.

| Seq | ID (origin) | Item | Verdict today, in this copy | Save impact | Test after item |
|---|---|---|---|---|---|
| B2-01 | L-D5 | Move `NAMES_PROPOSALS_gpt6luna.md` → `docs/research/names_v1/` | Still true; not done. Source still at docs root; one live citation still at old path | None (docs only) | `verify_layout.py` + old-path grep + `code_map.py` diff-check |
| B2-02 | L-D3 | Move `tartisma.md` → `docs/research/tartisma.md` | Still true in this copy; not done. Research citations UNVERIFIED here (no `docs/research/` in copy) | None | Real-tree research grep gate + `verify_layout.py` |
| B2-03 | L-D4 | Move Gameplay Overhaul v1/v2 → `docs/research/gameplay_overhaul_2026-11/` + banner | Still true; not done. All 3 citing lines unchanged | None | Basename grep + `verify_layout.py` + `code_map.py` diff-check |
| B2-04 | L-D6 | Banner on `docs/reports/REFACTOR_PLAN_2026-11-29.md`, keep in place | Still true, but plan’s “S1/L4 done” wording is stale/incomplete | None | Docs review + dead-link grep (no rewrite) |
| B2-05 | M1, missed | Fix stale `design/…` and `runes/reports/…` paths in current docs + `source_package/` banners | Missed by plan; proven broken prefixes today | None | Path grep must be empty outside dated reports |
| B2-06 | M2, missed | Rewrite Penpot-only section in `docs/ASSET_WORKFLOW.md` (lines 27–37) + `README.md:40` | Missed as Batch 2; contradicts binding retirement; pull scripts renamed away | None | `pull_penpot` grep in current docs |
| B2-07 | M3, missed | Historical banner on `docs/PROJECT_OVERVIEW.md` + README label | Missed; file is a pre-v3/passive-live/Penpot snapshot presented as current | None | `verify_layout.py` (file is in its current-doc list) |
| B2-08 | M4, missed | SUPERSEDED banner on `docs/UI_OVERHAUL.md` | Missed; Penpot-only plan “awaiting approval” (2026-11-02), no banner | None | Grep banner; no references to update in copy |
| B2-09 | M5, missed | Banner on `docs/ui_overhaul/STYLE_V8.md`, keep in place | Missed; “Penpot exports only” source-of-truth (lines 30–34) superseded by retirement | None | Grep banner; DECISIONS citation unchanged |
| B2-10 | M6, missed | SUPERSEDED banner on `docs/design/skill_tree_v2.md` | Missed; ST3 explicitly “v2’nin yerini alır” | None | Grep banner; `docs/` citation in DECISIONS unchanged |
| B2-11 | T-14 docs portion | Debate/freemodel/`tr_loop` reports: verify-already-in-`docs/research/` + fix 3 stale tool-header examples | Reports: already done on real tree (UNVERIFIED in copy, absent there). Tools: still in `tools/`, not Batch 2 moves | None | Real-tree `ls` gate + `py_compile` + Python suite |

Final batch gate (after B2-11): `python3 tools/verify_layout.py`,
`python3 tools/code_map.py --out tests/artifacts/codemap-batch2-check.md`
followed by `diff -u docs/CODEMAP.md tests/artifacts/codemap-batch2-check.md`
(pre-existing drift must be reported, not silently committed — see §0.3),
`bash tests/python/run.sh`, `bash tests/run.sh -- --only zz_runtime_assets`.

## 0. Method, evidence limits, global rules

### 0.1 What was re-opened

Binding context: `game/AGENTS.md:4-5` (DECISIONS overrides older docs),
`game/AGENTS.md:17-18` (`docs/`: current design/overview, `reports/`,
historical `research/`), `game/AGENTS.md:42-44` (2D Factory only; Penpot
retired 2026-11-29), `game/docs/DECISIONS.md` precedence at
`game/docs/DECISIONS.md:5-7` (older docs kept, marked superseded),
`game/CLAUDE.md:53-55` (saves regenerate maps from seed + modifiers;
generator flags are save-compat contracts). Batch 2 in the plan is
`inputs/REFACTOR_PLAN.md:66-74` (L-D3, L-D4, L-D5, L-D6, T-14 docs portion).
Background: `inputs/refactor_leftovers__muse.md:295-341` (D3–D6),
`inputs/refactor_tools__muse.md:325-338` (T-14).

### 0.2 Limits of this text copy (why some verdicts are UNVERIFIED)

1. `game/docs/research/` does **not exist in this copy**: reading
   `game/docs` lists 40 entries (dirs `design/`, `gameplay_v2/`, `perf/`,
   `reports/`, `sandbox/`, `source_package/`, `ui_overhaul/` + root `.md`
   files) and no `research/`. Reading `game/docs/research` returns
   “File not found”. The same copy has no `game/work/`, `game/_build/`,
   `game/assets/`, `game/.gitignore` (root listing, 24 entries).
   Therefore: destination folders under `docs/research/`, citations inside
   research files, and files cited only there are **UNVERIFIED in-copy**.
   Inventories prove they existed on the snapshot machine, e.g.
   `inventory/git_status.txt:1474-1491` lists untracked
   `docs/research/design_coalition_2026-12-06/`, `design_debate_2026-11-30/`,
   `freemodel_reports_2026-11-30/`, `gameplay_v2_critique/`,
   `gameplay_v2_ideas/`, `map_debate_2026-12-06/`, `tr_loop/`,
   `tree_debate_2026-12-03/` (opened `inventory/git_status.txt:1465-1492`),
   and `inventory/git_tracked.txt:1640-1642` lists tracked
   `docs/research/names_v1/` files (opened). Every item below therefore
   starts with a real-tree gate; do not skip it because this report cites it.
2. Inventories (`git_tracked.txt`, `git_status.txt`, `dir_sizes_kb.txt`)
   are the pre-patch/pre-deletion snapshot. `inventory/work_copies_now.txt:1-31`
   (opened, whole file) is the current work-copy state given for this task:
   31 entries remain, including `design_coalition` (:5), `locks` (:11),
   `muse_jobs` (:12), `refactor_plan` (:16), `review_fixes` (:17);
   `fm_reports` and `tr_loop` work copies are absent (search
   `fm_reports|tr_loop|design_coalition|refactor_plan|review_fixes` in
   `inventory/work_copies_now.txt` → only lines 5, 16, 17).
   `inputs/decisions_01.md` … `decisions_10.md` (all opened) record the
   DELETE/KEEP decisions behind that state; e.g. `fm_reports` DELETE at
   `inputs/decisions_04.md:3`, `design_coalition` KEEP at
   `inputs/decisions_02.md:12`, `tr_loop` DELETE at
   `inputs/decisions_08.md:8`.
3. `.agent-cache/` is present in this copy and indexes old paths, e.g.
   `game/.agent-cache/state.json:3409` lists `"docs/tartisma.md"`.
   It is a Batch 1 deletion candidate, not docs evidence. **Every grep in
   this report and every implementer grep below excludes `.agent-cache/`,
   `work/`, `_build/`, `.godot/`** unless stated. If a grep is run without
   those excludes, doc-move items will show false hits.
4. No Godot/Python test was executed for this report (read-only audit;
   cf. `inputs/REFACTOR_PLAN.md:9`). Test commands are gates for the
   implementer, with expected results stated from static evidence only.

### 0.3 What the standard checks do and do not prove

- `python3 tools/verify_layout.py`: `game/tools/verify_layout.py:54-64`
  checks `res://` references in `scripts/ui/shaders/tests/tools` only;
  `game/tools/verify_layout.py:76-92` checks stale *old-layout* patterns
  (`asset-work/`, `claude-tileset`, `project-TD.new`, `codex-mvp`, `/mvp/`)
  in code dirs plus a fixed current-doc list including
  `docs/PROJECT_OVERVIEW.md`, `docs/DECISIONS.md`, `docs/RUNE_MECHANICS.md`,
  `docs/SANDBOX.md`, `docs/PERF.md`, `docs/ASSET_WORKFLOW.md` (:89).
  It does **not** validate markdown links. A green run therefore does not
  prove a doc move’s links; the per-item greps below are the link gate.
  (The old leftovers claim that its stale-path scan “covers DECISIONS”
  for the L-D4 move is misleading: the pattern list at :79 cannot match
  `RuneCraft_Gameplay_Overhaul`.)
- `python3 tools/code_map.py`: `game/tools/code_map.py:16-28` SECTIONS map
  `scripts/`, `ui/`, `shaders/`, `rules/python/`, `tools/*.gd|py|sh` top
  level (plus named tool/test subdirs) and `data/*.json` (:96-103);
  `docs/*.md` is not mapped. Doc-only moves/banners therefore require
  **no** CODEMAP regeneration. Gate method (avoids committing drift):
  `python3 tools/code_map.py --out tests/artifacts/codemap-batch2-check.md`
  then `diff -u docs/CODEMAP.md tests/artifacts/codemap-batch2-check.md`.
  Expected for B2-01…B2-10: no diff *caused by Batch 2*. Pre-existing
  drift is already visible statically: the six T-14 tools have docstring
  headers (`game/tools/design_debate.py:2-11`, `game/tools/tr_loop.py:2-15`)
  but CODEMAP shows imports instead (`game/docs/CODEMAP.md:774`,
  `:793`, `:882`, `:884`). If the diff shows that drift, STOP, report it
  as a separate S13/code_map issue; do not bundle it into a docs-move commit.
  Running plain `python3 tools/code_map.py` (default out
  `game/tools/code_map.py:71`) is only correct if a mapped file changed
  intentionally (B2-11 header edits are `.py` docstrings in
  `tools/*.py`, which *are* mapped at :25 — see B2-11).
- Godot `--only`: there is no test file for any Batch 2 basename.
  Evidence: grep `tartisma` in `game/tests` → no matches; grep
  `RuneCraft_Gameplay_Overhaul` in `game/tests` → no matches; grep
  `NAMES_PROPOSALS` in `game/tests` → no matches; grep
  `REFACTOR_PLAN_2026-11-29` in `game/tests` → no matches (full log §Search).
  Do not invent `--only tartisma` etc. Per item: layout + greps +
  code_map diff-check + `bash tests/python/run.sh` smoke. The one Godot
  smoke that is meaningful as a final gate is
  `bash tests/run.sh -- --only zz_runtime_assets`
  (`game/tests/test_zz_runtime_assets.gd:1-16` checks runtime `res://`
  asset resolution, the same class `verify_layout.py:54-64` scans).

### 0.4 Global save-compatibility statement (all Batch 2 items)

No item in Batch 2 touches `scripts/`, `ui/`, `data/`, `rules/`,
`project.godot`, generators, or any `res://` path. Evidence per basename:
grep `tartisma|RuneCraft_Gameplay_Overhaul|NAMES_PROPOSALS|REFACTOR_PLAN_2026`
in `game/production`, `game/data`, `game/rules` → no matches (3 searches);
per-dir searches in `scripts/tests/tools/ui` are logged per item.
**Save impact for every item B2-01…B2-11: NONE**, provided the implementer
touches only the listed files. The protected generator/save surface
(`game/AGENTS.md` acceptance + `game/CLAUDE.md:53-55`; plan guard list
`inputs/REFACTOR_PLAN.md:17`) is not in scope and must not be “cleaned up”
during Batch 2.

### 0.5 Commit hygiene

Use `git mv` for tracked files (tracked today per inventory:
`game/docs/tartisma.md` `inventory/git_tracked.txt:2369`,
`docs/NAMES_PROPOSALS_gpt6luna.md` :978, both Overhaul files :989-990 —
all opened). `docs/reports/REFACTOR_PLAN_2026-11-29.md` was untracked in
the snapshot (`inventory/git_status.txt:1462`, opened) — gate with
`git ls-files --error-unmatch docs/reports/REFACTOR_PLAN_2026-11-29.md`
before choosing `git add` vs plain edit. One item = one commit, test
after each (commands per item). Rollback for moves:
`git mv <new> <old>` + `git checkout -- <edited refs>`; for banners:
`git checkout -- <file>`.

---

## B2-01 — L-D5: move NAMES proposals to research

**Verdict: still true, not done (plan stale only in TODO line number).**
Source still at `game/docs/NAMES_PROPOSALS_gpt6luna.md:1-18` (whole file, a
bare pick-table, no title/banner). Destination folder exists on the
snapshot machine: `inventory/git_tracked.txt:1640-1642` lists
`docs/research/names_v1/names_luna.md`,
`.../opencode_nemotron-3.5-lightning-free.md`,
`.../openrouter_openrouter_free.md` (opened). UNVERIFIED in this copy
(no `docs/research/`).

**Exact change**
```bash
# gate (real tree):
ls docs/research/names_v1/
git mv docs/NAMES_PROPOSALS_gpt6luna.md docs/research/names_v1/NAMES_PROPOSALS_gpt6luna.md
```
Edit exactly one live line — `game/docs/TOWERS_AND_PASSIVES.md:154`
(opened):
- Old: `## Display names (chosen 2026-11-02 from gpt-6-luna proposals, `docs/NAMES_PROPOSALS_gpt6luna.md`; ids unchanged)`
- New: `## Display names (chosen 2026-11-02 from gpt-6-luna proposals, `docs/research/names_v1/NAMES_PROPOSALS_gpt6luna.md`; ids unchanged)`

**References (searches run here)**
- `NAMES_PROPOSALS` in `game/scripts`, `game/tests`, `game/tools`, `game/ui`
  → no matches (4 searches). In `game/docs` → only
  `game/docs/TOWERS_AND_PASSIVES.md:154`. Whole-game grep also found
  `game/TODO.md:964` (opened `game/TODO.md:955-979`):
  `[x] İsimler (gpt-6-luna önerileri, \`docs/NAMES_PROPOSALS_gpt6luna.md\`):`
  — **leave unchanged** (dated TODO record; plan agrees,
  `inputs/REFACTOR_PLAN.md:72`). Note line moved 938 → 964 since the
  leftovers report (`inputs/refactor_leftovers__muse.md:328` cited 938).
- UNVERIFIED: citations inside `docs/research/names_v1/*` themselves
  (absent in copy). Gate on real tree, fix only if found:
  `rg -n 'NAMES_PROPOSALS_gpt6luna' docs/research/names_v1` → expected: only
  the moved file’s own name in listings, no `docs/NAMES_PROPOSALS…` path.

**Save impact:** none. **Risk:** low (one live link).
**Test after item (game root):**
```bash
rg -n --glob '!.agent-cache/**' --glob '!work/**' --glob '!_build/**' 'docs/NAMES_PROPOSALS_gpt6luna' scripts ui tests tools docs data rules production
# expected: ONLY game/TODO.md:964
python3 tools/verify_layout.py
python3 tools/code_map.py --out tests/artifacts/codemap-batch2-check.md && diff -u docs/CODEMAP.md tests/artifacts/codemap-batch2-check.md
# expected: no Batch-2-caused diff (see §0.3 drift warning)
bash tests/python/run.sh
```

## B2-02 — L-D3: move `tartisma.md` to research

**Verdict: still true in this copy; not done. Plan’s research-citation
evidence is UNVERIFIED here and may have moved with the bug-fix patches.**
Source: `game/docs/tartisma.md:1-3` (opened) — dated balance critique
(“Son denge değerlendirmem… aday 24 hâlâ … doğrulanmış değil”); track:
`inventory/git_tracked.txt:2369`. Destination `docs/research/tartisma.md`
does not exist in inventory (search `research/tartisma` in
`inventory/` → no matches) and the folder is absent in this copy.
Plan claim (`inputs/REFACTOR_PLAN.md:70`): one historical citation in
`docs/research/design_coalition_2026-12-06/r1_ilerleme_tasarimcisi.md`
uses the root path; other research refs already use the destination.
Leftovers detail (`inputs/refactor_leftovers__muse.md:300-304`, opened —
this is an *inputs* citation, not a game file I opened):
`map_debate_2026-12-06/r1_kosu_yapisi.md:133,228,230,272` already cite
`docs/research/tartisma.md`; `design_coalition…/r1_ilerleme_tasarimcisi.md:35`
cites `docs/tartisma.md`. Those research dirs are untracked on the
snapshot machine (`inventory/git_status.txt:1474,1482`, opened) and
absent here, so **line numbers are UNVERIFIED today** — the gate below
searches content, not lines. Note `work/design_coalition` still exists
(`inventory/work_copies_now.txt:5`; KEEP per `inputs/decisions_02.md:12`),
but that is a work copy, not the research output; do not edit inside
`work/` in Batch 2.

**Exact change**
```bash
# gate (real tree) — must run before the move:
rg -n 'tartisma' docs/research
mkdir -p docs/research
git mv docs/tartisma.md docs/research/tartisma.md
```
Then: in `docs/research/design_coalition_2026-12-06/r1_ilerleme_tasarimcisi.md`
(whatever line the gate finds), replace `` `docs/tartisma.md` `` with
`` `docs/research/tartisma.md` `` (path token only). Lines already using
`docs/research/tartisma.md` (map_debate per leftovers) need **no** edit —
they become correct. Do not add a banner: the file self-dates in its
first lines (`game/docs/tartisma.md:1-3`) and `docs/research/` is the
historical home per `game/AGENTS.md:17`.

**References (searches run here, this copy)**
- `tartisma` in `game/docs`, `game/scripts`, `game/tests`, `game/tools`,
  `game/ui`, `game/TODO.md` → **no matches in any** (6 searches).
  Whole-game grep found only `.agent-cache` index entries
  (`game/.agent-cache/state.json:3409`, opened) — excluded per §0.2.3.
  So in-copy there is nothing else to update; the real-tree research
  gate above is the only citation work.

**Save impact:** none. **Risk:** low; the only risk is missing a
research citation that cannot be seen in this copy — mitigated by the gate.
**Test after item:**
```bash
rg -n --glob '!.agent-cache/**' --glob '!work/**' --glob '!_build/**' 'docs/tartisma\.md' scripts ui tests tools docs data rules production
# expected on real tree: no hits (research now uses docs/research/tartisma.md)
rg -n 'tartisma' docs/research   # expected: destination path citations only
python3 tools/verify_layout.py
bash tests/python/run.sh
```

## B2-03 — L-D4: move Gameplay Overhaul v1/v2 + SUPERSEDED banner

**Verdict: still true, not done. All three citing lines are exactly
where the plan said (no line drift in this copy).**
Sources: `game/docs/RuneCraft_Gameplay_Overhaul_v1.md:1-7` and
`…_v2.md:1-9` (opened) — dated 4/5 Nov 2026 design docs, “ajan promptu
veya uygulanmış kod raporu değildir”, status “denge rakamları …
oynanış testleriyle kesinleşecektir”, no superseded banner.
Supersession evidence (opened): `game/docs/DECISIONS.md:2749-2750`
(“`docs/gameplay_v2/` sözleşmeleri … (`RuneCraft_Gameplay_Overhaul_v1/v2.md`,
4–5 Kas) önüne geçer”), `game/docs/gameplay_v2/DECISION_LOG.md:60-61`
(“`docs/RuneCraft_Gameplay_Overhaul_v1.md`/`v2.md` … are history; …
DECISIONS entries from 1 Dec win”), binding rule
`game/docs/DECISIONS.md:5-7`. Tracked: `inventory/git_tracked.txt:989-990`.
Destination `docs/research/gameplay_overhaul_2026-11/` does not exist in
inventory (search in `inventory/` → no matches) — create it.

**Exact change**
```bash
mkdir -p docs/research/gameplay_overhaul_2026-11
git mv docs/RuneCraft_Gameplay_Overhaul_v1.md docs/research/gameplay_overhaul_2026-11/RuneCraft_Gameplay_Overhaul_v1.md
git mv docs/RuneCraft_Gameplay_Overhaul_v2.md docs/research/gameplay_overhaul_2026-11/RuneCraft_Gameplay_Overhaul_v2.md
```
Prepend to **each** moved file, before its current line 1 (blank line after):
```
> SUPERSEDED 2026-12-11: history only. Binding: docs/DECISIONS.md + docs/gameplay_v2/.
```
(If applied on another date, change only the date token.)
Update exactly these three lines (paths only, surrounding text unchanged):
1. `game/docs/DECISIONS.md:2750` (opened 2735-2774):
   - Old fragment: `` (`RuneCraft_Gameplay_Overhaul_v1/v2.md`, 4–5 Kas) ``
   - New fragment: `` (`docs/research/gameplay_overhaul_2026-11/RuneCraft_Gameplay_Overhaul_v1.md` / `docs/research/gameplay_overhaul_2026-11/RuneCraft_Gameplay_Overhaul_v2.md`, 4–5 Kas) ``
2. `game/docs/PLAN_BALANCE_V1.md:5` (opened :1-7):
   - Old: `` `docs/RuneCraft_Gameplay_Overhaul_v1.md` (önce v1; v2 ekleri sonra). ``
   - New: `` `docs/research/gameplay_overhaul_2026-11/RuneCraft_Gameplay_Overhaul_v1.md` (önce v1; v2 ekleri sonra). ``
3. `game/docs/gameplay_v2/DECISION_LOG.md:60-61` (opened :50-61):
   - Old: `` `docs/RuneCraft_Gameplay_Overhaul_v1.md`/`v2.md` (4–5 Nov proposals) ``
   - New: `` `docs/research/gameplay_overhaul_2026-11/RuneCraft_Gameplay_Overhaul_v1.md`/`docs/research/gameplay_overhaul_2026-11/RuneCraft_Gameplay_Overhaul_v2.md` (4–5 Nov proposals) ``

**References (searches run here)**
- `RuneCraft_Gameplay_Overhaul` in `game/docs` → exactly the 3 hits above
  (`PLAN_BALANCE_V1.md:5`, `DECISIONS.md:2750`, `DECISION_LOG.md:60`).
  In `game/scripts`, `game/tests`, `game/tools`, `game/ui`,
  `game/production`, `game/data`, `game/rules` → no matches (7 searches).
  Whole-game grep additionally hit only `.agent-cache` indexes.
- UNVERIFIED: citations inside moved files to each other (v2 §-refs to v1
  are in-body text, path unaffected by a same-folder move — verify with
  the post-move grep below; do not rewrite in-body history).

**Save impact:** none (DECISIONS edit is a path token in a historical
sentence; no rule/number changes). **Risk:** low.
**Test after item:**
```bash
rg -n --glob '!.agent-cache/**' --glob '!work/**' --glob '!_build/**' 'RuneCraft_Gameplay_Overhaul' scripts ui tests tools docs data rules production
# expected: only docs/research/gameplay_overhaul_2026-11/ paths (DECISIONS:2750, PLAN_BALANCE_V1:5, DECISION_LOG:60, moved files themselves)
python3 tools/verify_layout.py
python3 tools/code_map.py --out tests/artifacts/codemap-batch2-check.md && diff -u docs/CODEMAP.md tests/artifacts/codemap-batch2-check.md
bash tests/python/run.sh
```

## B2-04 — L-D6: banner on `docs/reports/REFACTOR_PLAN_2026-11-29.md` (keep, no link rewrites)

**Verdict: still true that a banner is needed; plan’s banner text is stale.**
File still opens `game/docs/reports/REFACTOR_PLAN_2026-11-29.md:3`
(opened): “The audit uses the 29 November 2026 task snapshot in
[repo/](repo/)…” — every `repo/…` link (lines 9-14, 22-41, 117+; grep
`\]\(repo/` in `game/docs` hits this file pervasively, first 100 matches
truncated) is dead in the main tree. Also dead in this copy:
`[Acceptance snapshot](REPORT.md)` at :45 (no `docs/reports/REPORT.md`;
glob `docs/reports/REPORT.md` → none), `[game_core.md](scans/game_core.md)`
:113 and `[mechanics.md](scans/mechanics.md)` :134 (glob
`docs/reports/scans/**` → none). UNVERIFIED on real tree: `_build/REPORT.md`
exists per `game/AGENTS.md:95` — but the relative link target from
`docs/reports/` is still absent; banner wording below covers all three
link families without claiming which snapshot files survive elsewhere.

**Stale part of the plan:** `inputs/REFACTOR_PLAN.md:73` /
`inputs/refactor_leftovers__muse.md:340` propose “S1/L4 done”. Today
`game/TODO.md` (opened) records more: S1+L4 at :350; REFACTOR-LOAD
“L1 saf kayıt kodeği → L2 ilk dilim” merged at :340 and :351;
REFACTOR-EVIDENCE “S3, S5, S2, S12, S9 ve S10 tamamlandı” at :2108,
merged at :2119. A banner repeating only “S1/L4” would misstate status.

**Exact change** — insert after line 3 (keep line 3 verbatim; new
paragraph between line 3 and the blank line 4):
```
> STATUS 2026-12-11: snapshot plan of 2026-11-29. Recorded completions in TODO.md include S1/L4, REFACTOR-LOAD (L1 codec + L2 first slice) and REFACTOR-EVIDENCE (S2/S3/S5/S9/S10/S12); remaining stages are tracked in TODO.md, not here. repo/, scans/ and REPORT.md links refer to the deleted task snapshot.
```
No other edits. In particular do **not** rewrite `repo/…` links to
guessed current lines (snapshot line numbers are the historical evidence;
`game/docs/DECISIONS.md:5-7` keeps older docs marked, not rewritten).

**References**
- `REFACTOR_PLAN_2026-11-29` in `game/docs`, `game/scripts`,
  `game/tools`, `game/tests` → no matches (4 searches). Only
  `game/TODO.md:350` (opened) cites it — no update needed there.
- Gate: `git ls-files --error-unmatch docs/reports/REFACTOR_PLAN_2026-11-29.md`
  (untracked in snapshot, §0.5).

**Save impact:** none. **Risk:** low.
**Test after item:**
```bash
head -6 docs/reports/REFACTOR_PLAN_2026-11-29.md   # banner is line 4-5 area, line 3 unchanged
rg -c 'repo/' docs/reports/REFACTOR_PLAN_2026-11-29.md   # count unchanged vs pre-edit (banner only)
python3 tools/verify_layout.py
bash tests/python/run.sh
```

## B2-05 — M1 (missed): fix stale `design/…` / `runes/reports/…` paths in current docs

**Verdict: missed by the plan; broken today in this copy.**
Search `design/DECISIONS|design/RUNE_MECHANICS` in `game/docs` → 10 hits
(opened contexts below). `docs/RUNE_MECHANICS.md` and `docs/DECISIONS.md`
exist at docs root (glob `docs/**/*.md` listing, opened); there is no
`design/DECISIONS.md` or `design/RUNE_MECHANICS.md` (the `design/` folder
holds design docs, and `game/docs/design/` listing via glob shows e.g.
`MERCHANTS_V4.md`, `skill_tree_v2.md` — no DECISIONS/RUNE_MECHANICS).
Same defect class: `runes/reports/…` paths whose real files are
`docs/reports/mechanics_v2_measure.md` and `docs/reports/mana_economy.md`
(both in the `docs/**/*.md` glob listing).

**Exact changes (path token only)**
1. `game/docs/PROJECT_OVERVIEW.md:105` (opened :102-106):
   `` `design/RUNE_MECHANICS.md` `` → `` `docs/RUNE_MECHANICS.md` ``
2. `game/docs/SANDBOX.md:34` (opened :25-40):
   `` (`design/RUNE_MECHANICS.md`) `` → `` (`docs/RUNE_MECHANICS.md`) ``
3. `game/docs/MECHANICS_V2.md:4` (opened :1-7):
   `` `design/RUNE_MECHANICS.md` §5 `` → `` `docs/RUNE_MECHANICS.md` §5 ``
4. `game/docs/MECHANICS_V2.md:25` (opened :1-50):
   `` `runes/reports/mechanics_v2_measure.md` `` → `` `docs/reports/mechanics_v2_measure.md` ``
5. `game/docs/MECHANICS_V2.md:90` (opened :85-94):
   `` `runes/reports/mana_economy.md` `` → `` `docs/reports/mana_economy.md` ``
6. All three `game/docs/source_package/*.md` banners, lines 1-2 (each opened):
   - `RuneCraft_Visual_Design_System_Agent_Prompt.md:1-2`
   - `RuneCraft_Rune_Design_Brief_MVP_v3.md:1-2`
   - `RuneCraft_Rune_Ability_Function_Plan_MVP_v4.md:1-2`
   Replace `` `design/DECISIONS.md` `` → `` `docs/DECISIONS.md` `` and
   `` `design/RUNE_MECHANICS.md` `` → `` `docs/RUNE_MECHANICS.md` ``
   (banner text otherwise unchanged; these files already carry the
   historical status note at :1-3, cf. `game/docs/DECISIONS.md:5-6`
   naming `source_package/` as superseded-kept).

Out of scope for this item (dated historical records, do not rewrite):
`game/docs/reports/parity/PARITY_REPORT.md:71` hit in the same search
(`repo/design/DECISIONS.md:93-97`) — see Checked/no-change §C6.

**Save impact:** none. **Risk:** low (path tokens only).
**Test after item:**
```bash
rg -n 'design/DECISIONS|design/RUNE_MECHANICS|runes/reports/' docs/PROJECT_OVERVIEW.md docs/SANDBOX.md docs/MECHANICS_V2.md docs/source_package
# expected: no matches
python3 tools/verify_layout.py
bash tests/python/run.sh
```

## B2-06 — M2 (missed): `ASSET_WORKFLOW.md` Penpot section is bindingly wrong

**Verdict: missed as Batch 2 (Batch 3 T-24 touches the same lines with a
narrower “repoint to archive” intent — this item supersedes that slice).**
`game/docs/ASSET_WORKFLOW.md:27-37` (opened :1-50) says “UI art comes
only from Penpot”, gives `bash production/ui_design/pull_penpot_exports.sh`
(:31) and `pull_penpot_sheets.sh kit5` (:32) commands, “require the
user’s running Penpot Docker stack” (:35). Binding contrary decisions
(opened): `game/docs/DECISIONS.md:2354-2357` (Factory is the single
source; “UI yalnız Penpot” rule replaced), `:2366-2367` (Penpot fully
removed 2026-11-29, tools archived), `game/AGENTS.md:42-44` (factory
only; Penpot retired). The pull scripts no longer live at the cited
path: snapshot renames them to
`production/archive/penpot_2026-11-29/ui_design/pull_penpot_exports.sh`
(`inventory/git_status.txt:330-331`, opened); glob
`production/ui_design/pull_penpot*` in this copy → none.
`game/docs/ASSET_WORKFLOW.md` is a *current* doc (in
`game/tools/verify_layout.py:89` list; linked from `game/README.md:40`).

**Exact change** — replace `game/docs/ASSET_WORKFLOW.md:27-37` with:
```
UI art comes only from the RuneCraft 2D Factory (`tools/asset_factory_2d/`, JSON specifications; see `docs/asset_factory/`). Penpot is retired (2026-11-29, archive in `production/archive/penpot_2026-11-29/`); legacy exports in `assets/ui/` stay until replaced by factory publications. Do not pull Penpot exports or sheets with the archived scripts for new art.
```
Gate before applying: `ls tools/asset_factory_2d docs/asset_factory`
(factory dir verified in copy at `game/tools/asset_factory_2d`, 25 entries;
`docs/asset_factory/` presence UNVERIFIED in copy — if absent on real
tree, drop the parenthetical `; see …` clause only). Also replace
`game/README.md:40` (opened):
- Old: `- [Asset workflow](docs/ASSET_WORKFLOW.md) explains sources, scale and Penpot.`
- New: `- [Asset workflow](docs/ASSET_WORKFLOW.md) explains sources, scale and the 2D Factory (Penpot retired).`

Do **not** touch `ASSET_WORKFLOW.md:20-22` (“latest terrain source
export is `production/exports/claude_terrain_v13/`”) in this item:
exports are absent in this copy, so “latest” is UNVERIFIED here, and
Batch 1 P2 may delete that folder (`inputs/REFACTOR_PLAN.md:63` lists
`claude_terrain_v13` as gated-delete). Flag for Batch 1/P2, not Batch 2.

**References:** search `pull_penpot` in `game/docs` → 11 hits: current-doc
hits are exactly `ASSET_WORKFLOW.md:31-32` and `PROJECT_OVERVIEW.md:112,114`
(the latter is historical-snapshot content, handled by banner B2-07, not
rewritten); remaining hits are dated/historical
(`DECISIONS.md:386`, `CODEMAP.md:389` generated, `STYLE_V8.md:21,34,105`,
`reports/2026-11-25_27/07…:377`, `RUNE_VNEXT_IMPLEMENTATION_REPORT.md:231`
generated — see §C2). No code references: these are docs strings only.

**Save impact:** none. **Risk:** low (one current-doc section).
**Test after item:**
```bash
rg -n 'pull_penpot|only from Penpot|only in Penpot' docs/ASSET_WORKFLOW.md README.md
# expected: no matches in these two files
python3 tools/verify_layout.py
bash tests/python/run.sh
```

## B2-07 — M3 (missed): historical banner on `PROJECT_OVERVIEW.md`

**Verdict: missed; file presents a superseded snapshot as current.**
Evidence (opened): `game/docs/PROJECT_OVERVIEW.md:70` “Save format v4”,
:83 live passives (“Six classes, rarity / stat / passive-pack rolls”),
:111-112 “Designed **only in Penpot**”, :28-30 commands
`python3 rules/python/test_mechanics.py` / `test_monotone_v2.py` /
`measure_v2.py` (glob `rules/python/test_mechanics.py` → none;
`tests/python/test_mechanics.py` exists), current-state table :124-134
(save v2/v3, 66×7 UI configs). It is still linked as current reading at
`game/README.md:37` (opened) and scanned as a current doc at
`game/tools/verify_layout.py:89`. Search `PROJECT_OVERVIEW` in
`game/docs`, `game/scripts`, `game/tests` → no matches; in `game/tools`
→ only `tools/verify_layout.py:89` (4 searches) — so a banner touches
no inbound links except README (label below).

**Exact change**
1. Insert after `game/docs/PROJECT_OVERVIEW.md:1` (keep :2 blank, :3 on):
```
> HISTORICAL SNAPSHOT: dated overview, not current architecture. Binding: docs/DECISIONS.md; current file map: docs/CODEMAP.md (regenerate with python3 tools/code_map.py); current rules: AGENTS.md + CLAUDE.md. Architecture/save/Penpot/passive statements below are superseded where they conflict.
```
2. `game/README.md:37`: `[Project overview](docs/PROJECT_OVERVIEW.md)` →
   `[Project overview, historical](docs/PROJECT_OVERVIEW.md)` (label only).
Do not rewrite the body (B2-05 fixes only its :105 path token).

**Save impact:** none. **Risk:** low.
**Test after item:**
```bash
head -4 docs/PROJECT_OVERVIEW.md
python3 tools/verify_layout.py
bash tests/python/run.sh
```

## B2-08 — M4 (missed): SUPERSEDED banner on `UI_OVERHAUL.md`

**Verdict: missed; Penpot-only plan with no superseded marking.**
`game/docs/UI_OVERHAUL.md:1-8` (opened): “UI overhaul in Penpot — plan
(2026-11-02, awaiting the user’s approval)”, “Penpot is used regularly
from now on”, “UI art comes only from Penpot (pull scripts)”. Contradicts
`game/docs/DECISIONS.md:2356-2357,2366-2367` and `game/AGENTS.md:42-44`
(opened). Search `UI_OVERHAUL` in `game/docs`, `game/tools`,
`game/scripts` → no matches (3 searches; filename itself not counted):
banner-only, no link updates, no move (a move would still need a banner
and gains nothing; cf. B2-04 pattern).

**Exact change** — insert after `game/docs/UI_OVERHAUL.md:1`:
```
> SUPERSEDED 2026-12-11: Penpot plan of 2026-11-02, awaiting approval at the time. Penpot was retired 2026-11-29 (docs/DECISIONS.md, 29 Nov factory decision; AGENTS.md UI rule). Binding UI art source: tools/asset_factory_2d/ JSON specs. History only.
```

**Save impact:** none. **Risk:** low.
**Test after item:**
```bash
head -4 docs/UI_OVERHAUL.md
python3 tools/verify_layout.py
```

## B2-09 — M5 (missed): banner on `ui_overhaul/STYLE_V8.md` (keep in place)

**Verdict: missed; keep-file whose Penpot source-of-truth lines are superseded.**
`game/docs/ui_overhaul/STYLE_V8.md:30-34` (opened :1-45): “Source of
truth: the Penpot file…”, “The game uses Penpot exports only…”.
Superseded by `game/docs/DECISIONS.md:2354-2367` (opened). Keep in place:
`inputs/REFACTOR_PLAN.md:61` lists `docs/ui_overhaul/STYLE_V8.md` under
Batch 1 DROP-delete (i.e. do not delete; opened), and
`game/docs/DECISIONS.md:346` (opened) cites `ui_overhaul/STYLE_V8.md` as
the v8 decision source. Note the file already self-marks one part
historical (:14-16, octagon arena) — the banner covers the Penpot claim,
not the layout record.

**Exact change** — prepend before current line 1 (file starts with body
text, title at :12), banner + blank line:
```
> SUPERSEDED SOURCE NOTE 2026-12-11: v8 Penpot layout record (2026-11-03). Penpot was retired 2026-11-29; for new UI art binding is tools/asset_factory_2d/ + docs/UI_RULES.md. Keep in place: cited as decision source in docs/DECISIONS.md (UI v8).
```

**Save impact:** none. **Risk:** low (prepend only; DECISIONS:346 unchanged).
**Test after item:**
```bash
head -4 docs/ui_overhaul/STYLE_V8.md
python3 tools/verify_layout.py
bash tests/python/run.sh
```

## B2-10 — M6 (missed): SUPERSEDED banner on `design/skill_tree_v2.md`

**Verdict: missed; replaced design still sitting in current-design folder.**
`game/docs/design/skill_tree_v2.md:1` (opened :1-33): “Uzmanlık Ağacı v2
… (Claude tasarımı, 22 Kas 2026)”, body presents it as applied (:13-33).
Replacement evidence (opened): `game/docs/DECISIONS.md:1821-1822`
“İki skill tree v3 — ST3 … **v2’nin yerini alır**”, `game/TODO.md:1917`
(opened: “skill tree v2 iptal, yerini ST3 iki ağaç aldı”), successor
`game/docs/design/SKILL_TREE_V4.md:1-14` (opened). Search
`skill_tree_v2\.md` in `game/docs` → only `DECISIONS.md:1816` (historical
mention — leave; it correctly records the v2 design’s origin).

**Exact change** — insert after `game/docs/design/skill_tree_v2.md:1`:
```
> SUPERSEDED: replaced by ST3 two v3 trees (docs/DECISIONS.md, "İki skill tree v3 — ST3", v2'nin yerini alır) and later docs/design/SKILL_TREE_V4.md. History only; do not implement from this file.
```

**Save impact:** none. **Risk:** low.
**Test after item:**
```bash
head -4 docs/design/skill_tree_v2.md
python3 tools/verify_layout.py
bash tests/python/run.sh
```

## B2-11 — T-14 docs portion: reports already in `docs/research/`; fix stale header examples

**Verdict: plan item is half stale.** Source portion (archive the six
`tools/*.py` harnesses) is Batch 3 (`inputs/REFACTOR_PLAN.md:95`) — not
Batch 2. Docs portion as written (`inputs/REFACTOR_PLAN.md:74`: “Move
one-off debate/freemodel/tr_loop *reports* into `docs/research/`
subfolders”) points at `refactor_tools__muse.md` T-14
(`inputs/refactor_tools__muse.md:325-338`, opened), which lists only
executable tools and states outputs already exist under
`docs/research/{design_debate_2026-11-30,tree_debate_2026-12-03,design_coalition_2026-12-06,gameplay_v2_ideas,gameplay_v2_critique,tr_loop}`.
Verified in this copy:
- Tools still live in `tools/` (glob `tools/*debate*`, `tools/fm_*`,
  `tools/tr_loop*`): `design_debate.py`, `tree_debate.py`,
  `coalition_debate.py`, `fm_ideas.py`, `fm_critique.py`, `tr_loop.py`.
- Their `--out` examples already target `docs/research/…`:
  `game/tools/design_debate.py:10`, `game/tools/coalition_debate.py:13`,
  `game/tools/fm_ideas.py:8`, `game/tools/fm_critique.py:4-5` (all opened).
  Exceptions: `game/tools/tree_debate.py:10` (opened) is a copy-paste of
  design_debate’s line (wrong tool, wrong out-dir; its own code writes
  `REPORT.md` to `--out` at :77-80,:99, opened), and
  `game/tools/tr_loop.py:14` (opened) examples `--out work/tr_loop/out`.
- Reports are cited at their research paths from current docs (opened):
  `game/TODO.md:338` (`design_debate_2026-11-30/REPORT.md`), `:339`
  (`freemodel_reports_2026-11-30/OZET.md`), `:344` (`docs/research/tr_loop/`),
  `game/docs/gameplay_v2/DECISION_LOG.md:55` (`gameplay_v2_critique/`),
  `game/docs/design/RUN_V3_MASTER_PLAN.md:16-17` (`design_coalition…/REPORT.md`,
  `map_debate…/REPORT.md`), `game/docs/design/run_v3/MAPS.md:3`.
- Search `design_debate|tree_debate|coalition_debate|fm_ideas|fm_critique|tr_loop`
  in `game/tests`, `game/scripts`, `game/ui` → no matches (3 searches);
  in `game/tools` → only the six tools’ own headers (7 hits);
  in `game/docs` → `DECISIONS.md:2730` (historical escape record — leave)
  plus generated CODEMAP entries (`game/docs/CODEMAP.md:774,793,882,884`).
- Work-copy staleness after the 78 deletions: `work/fm_reports` gone
  (`inputs/decisions_04.md:3` DELETE; absent from
  `inventory/work_copies_now.txt`), `work/tr_loop` gone
  (`inputs/decisions_08.md:8` DELETE; absent), `work/text_v2` gone
  (`game/TODO.md:350`: “text_v2/… kopyaları silindi”), while
  `work/design_coalition` remains (`inventory/work_copies_now.txt:5`).

**Exact change (Batch 2 scope only: verification + 3 docstring lines;
no file moves).**
Gate first (real tree; stop/report if any dir missing — do not invent):
```bash
ls docs/research/design_debate_2026-11-30 docs/research/tree_debate_2026-12-03 docs/research/design_coalition_2026-12-06 docs/research/map_debate_2026-12-06 docs/research/gameplay_v2_ideas docs/research/gameplay_v2_critique docs/research/freemodel_reports_2026-11-30 docs/research/tr_loop
# expected: each dir exists with its REPORT.md/OZET.md (exact filenames UNVERIFIED in this copy)
```
If the gate passes, **move no reports** (already at destination) and edit
only these header example lines:
1. `game/tools/design_debate.py:10`:
   - Old: `    python3 tools/design_debate.py --repo work/fm_reports/repo --out docs/research/design_debate_2026-11-30`
   - New: `    python3 tools/design_debate.py --repo <isolated-readonly-copy> --out docs/research/design_debate_2026-11-30  # historical run 2026-11-30; work/fm_reports copy deleted after merge`
2. `game/tools/tree_debate.py:10`:
   - Old: `    python3 tools/design_debate.py --repo work/fm_reports/repo --out docs/research/design_debate_2026-11-30`
   - New: `    python3 tools/tree_debate.py --repo <isolated-readonly-copy> --out docs/research/tree_debate_2026-12-03`
3. `game/tools/tr_loop.py:14`:
   - Old: `    python3 tools/tr_loop.py --base work/text_v2/repo_base/scripts/locale/en.json --out work/tr_loop/out`
   - New: `    python3 tools/tr_loop.py --base <pre-rewrite-en.json> --out docs/research/tr_loop  # historical run 2026-11-30; work/text_v2 and work/tr_loop copies deleted`
No change: `coalition_debate.py:13` (work copy still present, §above),
`fm_ideas.py:8` / `fm_critique.py:4-5` (`<scratch>` placeholders already).
Batch 3 must preserve these lines when archiving the tools (if Batch 3
runs first/instead, apply the same replacements at the archive path and
record that here — do not apply twice).

**Save impact:** none (docstring examples only; argparse unchanged —
`--repo/--out/--base` still required, `game/tools/tree_debate.py:75-77`,
`game/tools/tr_loop.py:170-172` opened). **Risk:** low; residual risk is
CODEMAP drift from header changes (§0.3) — use the `--out` diff-check,
commit CODEMAP only if the diff is exactly these three entries.

**Test after item:**
```bash
python3 -m py_compile tools/design_debate.py tools/tree_debate.py tools/tr_loop.py
rg -n 'work/fm_reports|work/text_v2|work/tr_loop/out' tools/design_debate.py tools/tree_debate.py tools/tr_loop.py
# expected: no matches (coalition_debate.py work/design_coalition intentionally kept)
bash tests/python/run.sh
python3 tools/verify_layout.py
python3 tools/code_map.py --out tests/artifacts/codemap-batch2-check.md && diff -u docs/CODEMAP.md tests/artifacts/codemap-batch2-check.md
# expected: diff limited to the 3 edited tool entries, or pre-existing drift reported per §0.3
```

---

## C. Checked in Batch 2 scope — no change (with evidence)

- **C1 `REFACTORING_AUDIT.md` / `CODE_REVIEW_2026-11-01.md`:** dated,
  self-labelled (`game/docs/REFACTORING_AUDIT.md:3` “Date: 2026-11-21”;
  `game/docs/CODE_REVIEW_2026-11-01.md:1-4`) and still used as re-check
  sources by tool prompts (`game/tools/game_review.py:83-88`,
  `game/tools/muse_jobs.py:104-111`, opened). Moving/bannering would
  break those pointers for no gain. Keep.
- **C2 `RUNE_VNEXT_IMPLEMENTATION_REPORT.md`:** generated file —
  `game/tools/vnext/write_report.py:2,203-204` (opened :1-15 + grep hits
  :203-204) writes `docs/RUNE_VNEXT_IMPLEMENTATION_REPORT.md`. Its stale
  Penpot instruction at :231 (grep hit) must be fixed in the generator
  (Batch 3 scope), not by editing the generated doc in Batch 2. Keep.
- **C3 Dated measurement/design reports at docs root**
  (`ECONOMY_STACKING.md:1`, `PERF.md:1`, `WORLD_FOG.md:1`,
  `UI_REVIEW.md:1`, `MECHANICS_V2.md:1` — all opened headers): titles
  carry dates; they are cited from current docs
  (`game/docs/PROJECT_OVERVIEW.md:15-19`, opened). Batch 2 moves none of
  them (only the B2-05 path tokens in MECHANICS_V2). A blanket
  “move all dated docs” item would break those citations; rejected.
- **C4 `docs/design/REWORK_PLAN_2026-12-06.md`:** already bannered
  (`game/docs/design/REWORK_PLAN_2026-12-06.md:3`, opened). Keep.
- **C5 `docs/design/MERCHANTS_V2.md` vs `MERCHANTS_V4.md`:** ambiguous —
  V2 header claims “decided” (`:3`), V4 (`:14-15`, opened) is run-v3-only
  with “Older merchant modes stay untouched”. Whether V2 needs a banner
  is a Claude/product call, not provable from names. **UNVERIFIED —
  excluded from Batch 2**, noted for Claude.
- **C6 Dated reports’ `repo/…` and `file:///home/asreonn/…` links:**
  search `\]\(repo/` in `game/docs` → 100+ matches (tool-truncated),
  files seen: `docs/reports/REFACTOR_PLAN_2026-11-29.md` (B2-04) and
  `docs/gameplay_v2/reports/{WATER_GRAFTS_C2,DESC_SCAN_C2,NEON_REVIEW_C1_R1,AUDIO_POLISH_C2,SUMMON_DECAY_C1,ENEMY_BATCH_C1,ROADS_LEGACY_SAVES_C1_R2}.md`
  (grep hits opened via search output). Search
  `file:///home/asreonn` in `game/docs` → 17 matches, all in
  `docs/gameplay_v2/reports/NEON_GAMEPLAY_V2_AUTO_FINAL.md`. These are
  dated delivery reports; `game/tools/verify_layout.py:76-77` explicitly
  treats `docs/research`/`docs/reports` as dated records keeping
  original paths, and `game/docs/DECISIONS.md:5-7` keeps older docs
  marked rather than rewritten. **Do not mass-rewrite links in dated
  reports in Batch 2.** (Implementer may re-run with
  `rg -c '\]\(repo/' docs` for a count; the truncated-100 result above
  is the honest in-copy evidence, not a total.)

## Search log (exact searches run in this audit; grep = ripgrep tool)

All searches are in the directory named; “no matches” means the tool
returned none. `.agent-cache` hits are reported separately where they occurred.

1. `tartisma` in `docs|scripts|tests|tools|ui|TODO.md` → no matches ×6.
   Whole `game/` → only `.agent-cache/state.json:3409` (+repo-index).
2. `RuneCraft_Gameplay_Overhaul` in `docs` → 3 hits (B2-03);
   in `scripts|tests|tools|ui|production|data|rules` → no matches ×7.
3. `NAMES_PROPOSALS` in `scripts|tests|tools|ui` → no matches ×4;
   whole `game/` → `TOWERS_AND_PASSIVES.md:154`, `TODO.md:964`, `.agent-cache`.
4. `REFACTOR_PLAN_2026-11-29` in `docs|scripts|tools|tests` → no matches ×4;
   whole `game/` → `TODO.md:350`, `.agent-cache`.
5. `tartisma|RuneCraft_Gameplay_Overhaul|NAMES_PROPOSALS|REFACTOR_PLAN_2026`
   in `production|data|rules` → no matches ×3.
6. `design_debate|tree_debate|coalition_debate|fm_ideas|fm_critique|tr_loop`
   in `tests|scripts|ui` → no matches ×3; in `tools` → 7 hits (tool headers);
   in `docs` → `DECISIONS.md:2730` + CODEMAP :774,:793,:882,:884.
7. `docs/research/(design_debate|tree_debate|design_coalition|gameplay_v2_ideas|gameplay_v2_critique|tr_loop|freemodel_reports|map_debate)`
   in `docs` → 6 hits (`DECISION_LOG.md:55`, `RUN_V3_MASTER_PLAN.md:16-17`,
   `run_v3/MAPS.md:3`, `REWORK_PLAN_2026-12-06.md:6,284`).
8. `design/DECISIONS|design/RUNE_MECHANICS` in `docs` → 10 hits
   (`PROJECT_OVERVIEW.md:105`, `SANDBOX.md:34`, `MECHANICS_V2.md:4`,
   `source_package/*:1-2` ×3 pairs, `reports/parity/PARITY_REPORT.md:71`).
9. `\]\(repo/` in `docs` → 100+ (truncated; §C6 files).
   `file:///home/asreonn` in `docs` → 17 hits, one file (§C6).
10. `pull_penpot` in `docs` → 11 hits (B2-06 list).
    `only from Penpot|only in Penpot` in `docs` → hits in
    `PROJECT_OVERVIEW.md:111`, `ASSET_WORKFLOW.md:27`, `UI_OVERHAUL.md:1,7,79`,
    `ui_overhaul/STYLE_V8.md:34` (+CODEMAP/DECISIONS historical mentions).
11. `UI_OVERHAUL` in `docs|tools|scripts` → no matches ×3.
    `PROJECT_OVERVIEW` in `docs|scripts|tests` → no matches ×3;
    in `tools` → `verify_layout.py:89` only.
12. `skill_tree_v2\.md` in `docs` → `DECISIONS.md:1816` only;
    `skill_tree_v2` in `TODO.md` → :1917-1918.
13. `fm_reports|tr_loop|design_coalition|refactor_plan|review_fixes` in
    `inventory/work_copies_now.txt` → lines 5,16,17 only.
14. `verify_layout|CODEMAP|tartisma|Gameplay_Overhaul|NAMES_PROPOSALS`
    in `tests` → only `test_zz_runtime_assets.gd:16`,
    `test_mechanics_v3.gd:216` (verify_layout comments), `tests/README.md:116`.

UNVERIFIED summary: contents/lines inside `docs/research/*` (absent in
copy); exact report filenames under each research dir (B2-11 gate);
`docs/asset_factory/` presence (B2-06 gate); `MERCHANTS_V2` banner need
(§C5); execution of every test command listed; whether the two
post-plan bug-fix patches changed any research-file line cited from
`inputs/refactor_leftovers__muse.md:300-303` (B2-02 gate searches
content, not lines, for exactly this reason).

REPORT COMPLETE
