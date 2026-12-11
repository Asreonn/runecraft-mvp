# RuneCraft — Batch 6 human decisions (G-01…G-18) and §10 register: evidence, options, recommendations

## Türkçe özet (karar sahibine)

Bu rapor `inputs/REFACTOR_PLAN_v2.md` Batch 6'daki 18 kapılı işi (G-01…G-18) ve §10
insan-kararı kaydını (HD-01…HD-18) tek tek incelemiştir; hiçbir oyun dosyası
değiştirilmemiştir. Öne çıkan düzeltmeler: (1) G-01'de UT06/UT10 düğümlerini silmek
donmuş (frozen) yapıların geçersiz sayılıp sessizce kök düğüme düşmesine yol açar;
canlı gövde yoluna taşımak (P) daha güvenlidir. (2) G-02'de onaylı ses kaydı hâlâ
boştur (`files: []`), aday sesler varsayılan açıkken DECISIONS yalnız onaylı ses
ister; önce bu çelişki çözülmelidir. (3) G-10 ve G-12 planlarında eksik çağrı
yerleri bulundu (craft_table/hud_tower_card; tutorial replay). (4) G-13'te planın
kaçırdığı `export_validation.sh` ve probe referansları vardır. (5) G-16'da kayıt
normalizasyonu `restore_run`'daki erken dönüşlerden **önce** konmalıdır. (6) §10'daki
HD-18 (kayıt dönüştürücü) ile G-18 (doku göçü) aynı numarayı paylaşır; ikisi ayrı
kararlardır. (7) G-17'de tower_forge bugün dört canlı araç tarafından
kullanılmaktadır; "referanssız" yalnız B3 vendoringinden sonra doğru olur.
Önerilerin çoğu: kapıyı şimdi bekletmek yerine küçük, kanıtı tamamlanmış
değişikliklerle açmak; eski kayıtları üreten generator bayrakları ve save-codec
legacy yolları HD-18 dönüştürücü yayınlanmadan silinmemelidir.

## Summary table

| ID | Decision required | Recommendation | If decided wrong / deferred too long |
|---|---|---|---|
| G-01 / HD-01 (UT06/UT10) | Port Long Aim / No Wasted Shot to body path (P) or retire both nodes (R) | **P — port**; retire only with an explicit frozen-build loss/refund decision | R silently invalidates frozen spec builds (`tree_engine.gd:280,457-465`); P deferred leaves paid-for nodes dead on body towers |
| G-02 / HD-02 (ritual audio) | Approve `craft.ritual` files, or record silence-by-design; resolve candidates-default vs DECISIONS approval rule | **Approve-and-promote or record silence first**; do not delete sine cues before a `reward.land` row exists | Deleting now silences reward landings (direct `play()` at `reward_fly.gd:766` has no registry row) |
| G-03 / HD-03 (responsive containers) | Retire `ResponsiveRoot`/`AutoFitGridContainer` direction or keep as future infra | **Keep (wontfix for now)**; revisit after G-07…G-12 UI migrations settle | Deleting against `DESIGN_SYSTEM.md:73` loses deliberately merged infra (`TODO.md:393`) for ~2 files |
| G-04 / HD-04 (craft_table via hud_widgets) | Approve component equivalence for 3 manual buttons + status label | **Approve** with captures; preserve rects/font overrides | Low code risk; deferral only prolongs duplicate manual button setup |
| G-05 / HD-05 (MERCHANTS_V2 doc) | Archive+stub vs banner-keep | **Archive+stub** | Leaving it in `docs/design/` root keeps a "decided" spec for a merchant system that was never built |
| G-06 / HD-06 (PROJECT_OVERVIEW) | ≤40-line stub rewrite vs banner-only | **Stub rewrite** (old text to `docs/reports/2026-11-01/`); keep same path | Banner-only leaves operationally wrong commands/architecture in the first doc a reviewer opens |
| G-07 / HD-07 (body margins + merchant_skin) | Add `V3.body_margins()`, replace 9 `body_like(...)` shims; then migrate `panel_box()`, delete `section()` | **Approve** per-site with screenshot diff; tools-side caller search is now resolved (see §G-07) | Margin drift only; deferral keeps pointless Penpot PNG loads whose pixels are discarded |
| G-08 / HD-08 (RU per-function migration) | Migrate `lintel`/`icon_button`/`number_box` one function at a time | **Approve per-function, never bulk**; keep `rune_ui.gd` facade | Bulk migration is a design change on every screen; per-function deferral is safe |
| G-09 / HD-09 (bar.gd → factory meter) | Publish factory meter variants at inspector/report sizes, swap 5 live sites, delete `bar.gd` | **Publish variants first** (incl. text/segments behaviour); do not delete before variants exist | `f2d_meter.gd` has no text/segments/shine; swapping blindly loses information display |
| G-10 / HD-10 (hidden rune_tree) | Delete hidden StructureAPI container + `rune_tree.gd`; repoint dev/test callers to inspector | **Approve only with expanded caller list** (plan misses `craft_table.gd:92,233` and tower path) | Deleting per plan text alone breaks `show_structure_of("base")` callers still in craft_table |
| G-11 / HD-11 (meta_trees_view) | Flip test harness to `fresh_run_v3` default, repoint captures, simplify menu, delete ST3 view | **Defer flip** until ST3 tests are rewritten/repointed; engines `tree_engine`/`build_mods` stay regardless | Flipping `run_all.gd:58` alone changes every frozen fixture; deleting view before that breaks script-mode menu/tests |
| G-12 / HD-12 (loading unification) | Teach `v3_transition.open_root` a headerless mode; switch menu + warmup (+ tutorial site plan missed); delete `loading_screen.gd` | **Approve after headerless mode + captures**; include `game.gd:3106` in scope | Old-save Continue (`uses_v3_transition` false) is the visible path; a bad header mode shows wrong map/seal chrome |
| G-13 / HD-13 (Noto fonts) | Repoint factory refs + tests/tools to Nunito/Eczar, delete project Noto TTFs | **Approve, with expanded ref list** (plan misses `export_validation.sh:17`, probe, `test_zz:48`) | Deleting per plan text alone breaks export validation; keeping costs ~2.56 MB and dead refs |
| G-14 / HD-14 (layout stamps) | Suppress `layout_v2/v3/v4`+`structure_spread_v1` (and compact guard) on future run_v3 saves | **Approve stamp suppression; readers/keys stay forever** | Reader deletion would regenerate old saves on wrong streams; suppression itself is future-bytes only |
| G-15 / HD-15 (merchants.v2 stamp) | Stop stamping `merchants.v2=true` on run_v3 runs; flip `test_review_fixes:206` | **Approve** | Keeping the stamp misleads future readers into thinking V2 merchants exist on v3 |
| G-16 / HD-16 (template aliases) | Delete `template_aliases` + resolver remap (+ save normalization) or keep shim | **Keep/defer** — value is ~3 lines; if owner insists, normalization must precede `restore_run` early returns | Deleting without migration regenerates a hypothetical player-disk alias save on the seeded pick |
| G-17 / HD-17 (work-copy deletions) | Delete forge/directions/struct_review work copies after B3 vendoring | **Vendor first, then delete per-copy with R/N gates**; sizes in plan are overstated vs inventory | Early deletion breaks 4 live tools importing `work/tower_forge` and the `W` workdirs of struct tools |
| G-18 / HD-18* (texture families) | Continuous per-family Penpot→factory migration via `RC_TEX_AUDIT` | **Approve the process, never bulk delete** | Several PNGs are existence *gates*, not pixels; bulk deletion flips UI variants silently |
| HD-17 extras (B1-25, B3-11, B3-21) | gitignore for `.claude/skills/*`; passive archive destination; systemd check before archiving loop scripts | **Approve**: gitignore-only (no tree deletion); `tools/archive/passive/`; host unit check first, never run `orch/pipeline.sh` | Deleting skill trees or archiving units still referenced by systemd breaks host workflows |
| HD-18 (LS-02 converter; §10) | Ship save-converter alone one release cycle; then floor/LS-40/LS-21 decisions | **Ship alone first (Batch 7 Step 1)**; keep generators (Option A); LS-40 document-keep, LS-21 keep parse-time migration | Any generator/reader deletion before this breaks old saves regenerating from seed+modifiers |

Numbering collision (must be fixed in the plan): §10 HD-18 is the LS-02 converter
(`inputs/REFACTOR_PLAN_v2.md:545`), while Batch 6 labels the texture item
"G-18 … (HD-18*)" with a footnote admitting the clash
(`inputs/REFACTOR_PLAN_v2.md:479`). This report therefore calls the converter
"HD-18 (converter)" and the texture item "G-18".

---

## Method, binding guards, evidence limits

**Binding guards applied to every recommendation.** `game/docs/DECISIONS.md:5-7`
wins over older documents. `game/CLAUDE.md:53-55`: saves regenerate the map from
seed + `campaign.run.modifiers`; generator changes must be opt-in flags; flagless
saves and frozen fixtures keep v1. `game/AGENTS.md:61-63`: design is Claude's
alone — visual/UX migrations below are therefore gated on Claude approval even
when the code change is trivial. `game/AGENTS.md:80-87` lists acceptance
commands; `game/AGENTS.md:92-94` makes a missing GPU a host gate, never a pass.
`game/CLAUDE.md:14-16` requires CODEMAP regeneration after adding/renaming/
re-heading mapped files.

**Text-copy limits.** This copy has no `work/`, `assets/`, `fonts/`, `_build/`
or `.claude/` trees (opening `game/work` → file-not-found; root listing has no
such entries). Binary existence is therefore cited from
`inventory/assets_files.txt` / `inventory/work_copies_now.txt` where used, and
everything host-only is marked UNVERIFIED. No test was run for this report;
every "test after" is a gate for the implementer, not a result.

**Search discipline.** Every "unused/dead" claim below gives the exact pattern
and directories searched in this session. `.agent-cache/` and the session dump
`game/session-288590ed-*.md` were excluded from dead-claim evidence (generated
cache noise). File:line citations are only to lines opened by read in this
session; prior-audit reports in `reports/` are cited as `reports/...:line`
where their opened evidence is relied on instead of re-opening the game line.

---

## G-01 / HD-01 — UT06 Long Aim + UT10 No Wasted Shot: port (P) or retire (R)

**What exactly is to be decided.** Whether the two Specialization effects
`tower.long_aim` (UT06) and `tower.no_empty_shot` (UT10) stay as purchasable
nodes. If they stay, their only implementation must move from the legacy
neutral-tower path into the body-tower projectile path. If they go, the nodes,
their data rows, locales and tests must be removed — which touches frozen
player builds.

**Facts.**
- The nodes are live catalogue entries, not strays: ST4 carries the
  `tower.long_aim` flag with `migration_key ["UT06"]`
  (`game/data/meta/spec_v3.json:1725-1744`) and ST5 carries
  `tower.no_empty_shot` with `migration_key ["UT10"]`
  (`game/data/meta/spec_v3.json:1761-1783`, cost 2, prerequisite ST3 at
  `:1752-1756`). The same effect ids appear in
  `game/data/meta/meta_rules_v1.json:246-247` and
  `game/data/meta/meta_registry_v1.json:5049,5141` (search
  `tower\.long_aim|tower\.no_empty_shot` in `game/data` → exactly those hits).
- DECISIONS records them as implemented F7 effects: UT06 retargets a bolt once
  to a new in-range target, UT10 skips a target that will leave range before
  impact, visible in `target.*` combat counters, Godot-only because the Python
  1-D simulator has no projectile flight (`game/docs/DECISIONS.md:1482-1486`).
  A loaded run rebuilds these effects from the saved build
  (`game/docs/DECISIONS.md:1485-1486`).
- The only implementation is in the neutral delivery path:
  `Tower._fire` applies the UT10 impact prediction at
  `game/scripts/tower.gd:758-766`, `_flight_s`/`_in_range_at_impact` at
  `game/scripts/tower.gd:769-777`, and `_bolt`'s one-time retarget at
  `game/scripts/tower.gd:781-800`. `_fire` is reached from `_deliver` for
  shape `single`/`splash`/`volley`/`nova` (`game/scripts/tower.gd:692-700`).
- Body towers do **not** use it: in `Tower.step`, a tower with `body_id != ""`
  goes through `Bodies.step` and returns early for projectile/beam runes
  (`game/scripts/tower.gd:632-640`); the body projectile path schedules
  `_on_land` with only an alive/leaked check — no retarget, no impact
  prediction (`game/scripts/bodies.gd:360-372`). So today the effects work on
  neutral (non-body) towers but are unreachable on body towers in live play.
- Tests exercise the neutral path directly: `_bolts` calls `tower._fire` and
  `tower._in_range_at_impact` and asserts both effects
  (`game/tests/test_meta_targeting.gd:157-195`). The Python flag list that
  Option R would have to edit still contains both ids
  (`game/tests/python/test_trees_v3.py:57-59`).
- Retiring the nodes breaks frozen builds in a specific, proven way:
  `spec_errors` flags any unknown node id as `st3_err_unknown`
  (`game/scripts/meta/tree_engine.gd:279-280`), and `run_build` falls back to
  `last_valid_active`, then to the root alone
  (`game/scripts/meta/tree_engine.gd:457-465`). Since `last_valid_active`
  normally contains the same now-unknown node, the practical outcome is a
  silent reset to root — the player loses the whole build, not just UT06/UT10.
- Optional same-gate readers exist and are shape-based: beam ramp reads
  `class_def().get("shape") == "beam_ramp"` (`game/scripts/vfx.gd:618-620`),
  the nova cast ring reads `shape == "nova"`
  (`game/scripts/vfx/vfx_monitor.gd:638-639`), and `balance_dump` still emits
  `"special": t.class_def()` (`game/tools/balance_dump.gd:49`).
- Search `UT06|UT10` in `game/TODO.md` → line 1850 records both as ready in
  F7 part 1 with `test_meta_targeting` 68/68 at the time.

**Options.**
- **P (port).** Pros: players who spent points on ST4/ST5 keep working nodes;
  DECISIONS text stays true; reuse the exact flight/impact math
  (`tower.gd:769-777`) as a Bodies helper. Cons: gameplay numbers move for
  body towers that previously silently ignored the nodes; sandbox/balance
  neutral baselines must be retired to an explicit body (Hunter G1), which
  changes recorded baselines (noted in `reports/plan_b4.md:714-721`).
- **R (retire).** Pros: removes two nodes and the legacy `_fire/_bolt` block
  entirely; simpler tree. Cons: frozen builds referencing ST4/ST5 (or migrated
  UT06/UT10 ids) become invalid and fall back to root per above; needs a
  refund/repair decision that does not exist in DECISIONS; locale/data/python
  flag edits across at least the files listed in Facts.

**Recommendation: P.** The nodes are bought with points, documented as
implemented, and counted in combat stats; retiring them is a product removal,
not a cleanup. Porting preserves player investment and makes DECISIONS true
for the towers players actually build now (bodies). Choose R only if the owner
explicitly wants the mechanic gone **and** accepts a designed repair/refund
for frozen builds — that repair is UNVERIFIED to exist today.

## G-02 / HD-02 — Ritual audio: approved files, silence, and the candidates default

**What exactly is to be decided.** (a) Are the `craft.ritual` candidate oggs
approved for shipping, or is the craft ritual / reward landing silent by
design? (b) Does the candidates-on default stand, given DECISIONS says only
user-approved sounds play in game?

**Facts.**
- The approved registry row for `craft.ritual` is `"status": "designed"` with
  `"files": []` (`game/data/audio/audio_events_v1.json:560-579`, files at
  `:577`). There is no `reward.land` row: search `reward\.land` in `game/data`
  → no matches.
- Candidate files do exist in the dev manifest with three ogg paths
  (`game/data/audio/audio_candidates_dev.json:669-673`), and the binary
  inventory lists all three candidate oggs present on the host
  (`inventory/assets_files.txt:2035,2073-2074`). Audibility/quality is
  UNVERIFIED headless.
- `AudioDirector.DEFAULT_CANDIDATES := true`
  (`game/scripts/audio/audio_director.gd:6`); settings default to it
  (`game/scripts/audio/audio_director.gd:113`) and `_clip` prefers a
  non-empty candidate entry when candidates are on
  (`game/scripts/audio/audio_director.gd:163-169`). So with defaults, the
  unapproved candidates are what ships unless the player turns them off.
- DECISIONS states the opposite policy: only sounds the user approved in
  Review Studio play in game; candidates play only via Dev Audio Lab and the
  `audio_candidates` developer setting; the old sine cues in
  `ritual_audio_v8.gd` leave "when approved counterparts arrive"
  (`game/docs/DECISIONS.md:2624-2625`). This is a direct, unresolved
  contradiction between code default and binding decision.
- The sine-cue file is still live on two paths: the craft ritual passes it as
  the `AudioDirector` fallback (`game/ui/craft_ritual.gd:4` preload, `:52`
  fallback call — opened), and reward landings call
  `preload("res://ui/ritual_audio_v8.gd").play(self, q)` directly
  (`game/ui/reward_fly.gd:766`, with quality/throttle logic at `:758-765`).
  The cue generator itself is bounded PCM synthesis
  (`game/ui/ritual_audio_v8.gd:6-30`), and `test_v8` asserts its output
  properties (`game/tests/test_v8.gd:101-106`).
- Audio is presentation-only (`game/scripts/audio/audio_director.gd:1-2`), so
  no save impact either way.

**Options.**
- **Approve-and-promote:** listen to the three candidates; if good, copy them
  into the approved registry row (non-empty `files`, status no longer
  `designed`), add a `reward.land` row, repoint `reward_fly.gd:766` to
  `AudioDirector.emit_at`, drop the fallback at `craft_ritual.gd:52` and the
  preload at `:4`, delete `ritual_audio_v8.gd`, rewrite the test block.
  Pros: ritual keeps sound; DECISIONS approval rule becomes true for this
  event. Cons: needs a human listening check (UNVERIFIED headless); does not
  by itself resolve the global candidates default for other events.
- **Silence-by-design:** record in DECISIONS that ritual/reward landing are
  intentionally silent, then delete the sine file and its call sites anyway.
  Pros: fully honours the approval rule today. Cons: removes an answered
  audio cue players currently hear on every reward landing.
- **Keep sine cues:** Pros: no audible regression. Cons: contradicts
  DECISIONS:2625 indefinitely and keeps a synthesiser in the UI layer.

**Recommendation: decide (a) by listening, (b) separately.** Promote the
candidates if they pass a host listen; otherwise record silence-by-design.
Either outcome unblocks deletion of `ritual_audio_v8.gd` — but only after the
`reward.land` row exists (or silence is recorded), because today that direct
`play()` is the *only* sound on reward landings. Do not flip the global
`DEFAULT_CANDIDATES` as a side effect of this item: that changes audibility
for every event that has candidates, which is a separate, larger decision
that DECISIONS:2624-2625 already prejudges toward approved-only.

## G-03 / HD-03 — Responsive containers: retire or keep as future infrastructure

**What exactly is to be decided.** Whether Claude retires the responsive-
container direction (and thus deletes both container scripts and their tests),
or keeps them as built-but-unused future UI infrastructure.

**Facts.**
- Definitions: `ResponsiveRoot` with breakpoint/bounded-scale logic
  (`game/ui/containers/responsive_root.gd:1-52`) and
  `AutoFitGridContainer extends even_grid.gd` with Taffy-derived auto-repeat
  (`game/ui/containers/auto_fit_grid.gd:1-57`).
- Search `ResponsiveRoot|AutoFitGridContainer` in `game/ui` → definitions only
  (`responsive_root.gd:1`, `auto_fit_grid.gd:4`). Same pattern (+paths) in
  `game/scripts` → no matches. In `game/tests` → only the two dedicated test
  files' preload/context lines. In `game/main.tscn` → no matches. In
  `game/tools` → only the design-system sentence (below). No live screen uses
  either class; their parent `EvenGrid` is live elsewhere, but that does not
  make the subclass used.
- Counter-evidence to simple deletion: the factory design system lists both as
  runtime containers under the adaptation order
  (`game/tools/asset_factory_2d/design_system/DESIGN_SYSTEM.md:71-74`), and
  TODO records them as deliberately merged 29 Nov with host acceptance
  (`game/TODO.md:393`: containers + tests merged, `--only f2d_` 125/125 at the
  time). Deleting them means explicitly retiring that merged direction.
- CODEMAP impact is expected to be nil: the UI section glob is `ui/*.gd`
  (`game/tools/code_map.py:22`), so `ui/containers/` is unmapped today —
  verify with a diff after any deletion rather than assuming.

**Options.**
- **Retire:** delete both scripts + both tests, remove the
  `DESIGN_SYSTEM.md:73` sentence. Pros: removes test-only code; one less
  direction to maintain. Cons: decision must also retire the DESIGN_SYSTEM
  responsive story; if a later screen rewrite wants bounded-scale containers,
  they must be rebuilt.
- **Keep (wontfix):** files and tests stay. Pros: zero risk, preserves merged
  infra; EvenGrid parent remains the live path meanwhile. Cons: two unused
  classes remain discoverable/dead-looking to future audits.

**Recommendation: keep for now.** The saving is two small files; the cost of
deleting against the factory spec is a design-direction reversal that should
be made explicitly, ideally after G-07…G-12 settle which layout system screens
actually use. Revisit when a screen migration next touches responsive
behaviour: either adopt `ResponsiveRoot` there or retire it then, with the
DESIGN_SYSTEM sentence removed in the same commit.

## G-04 / HD-04 — `craft_table` buttons/status via `hud_widgets`

**What exactly is to be decided.** Whether Claude approves the component
equivalence of replacing `craft_table`'s three hand-built buttons and its
status RichText setup with the shared `hud_widgets` builders (plus a new
`rich_status()` helper), preserving rects and font overrides.

**Facts.**
- `craft_table.gd` preloads do not include `hud_widgets`
  (`game/ui/craft_table.gd:10-22`, opened). The manual buttons are
  cancel (`:116-127`), legacy-take (`:129-133`) and return-root (`:135-142`),
  each `Button.new()` + `V8.skin_button(..., "stone")`, and the status label
  setup at `:148-158` (opened). `HW.btn` already exists with stone mapping
  for kind `"btn"` and an optional size-sniff screen-button branch
  (`game/ui/hud_widgets.gd:26-53`, opened in full); passing `Vector2.ZERO`
  avoids the size-sniff branches at `:42-48`.
- Precedent in-tree: the expanded craft graph already builds its cancel button
  via `HW.btn` then applies font overrides — cited with lines in
  `reports/plan_b5.md:817-818` (opened); the plan's verbatim replacement code
  is at `reports/plan_b5.md:821-848`.
- The change is code-trivial but design-owned: `game/AGENTS.md:61-63` reserves
  every visual/UX decision to Claude. Tests that pin the current buttons
  (geometry/texture assertions) are enumerated in `reports/plan_b5.md:811-815`;
  none was re-opened here beyond the plan, so their exact assertions are
  UNVERIFIED in this report.
- Search `rich_status` in `game/ui` → no matches today (the helper does not
  exist yet; it would be added by this item).

**Options.**
- **Approve:** add the `HW` preload, build the 3 buttons via `HW.btn` with
  `Vector2.ZERO` size (rects are assigned manually later), re-apply font
  overrides and the cancel penpot screen-button, add `rich_status()` copying
  the status setup minus `bind_keywords` (needs `hud`, stays at call site).
  Pros: one button factory; matches the expanded-graph precedent. Cons: any
  missed override changes the craft arena's look — needs Claude visual check.
- **Reject/keep manual:** Pros: zero visual risk. Cons: duplicate button
  construction remains; future button changes must be made twice.

**Recommendation: approve**, with the plan's exact preservation steps
(rects, font overrides, `penpot_face` screen-button for cancel) and a Claude
visual pass before merge. This is the rare Batch 6 item where the gate is
purely formal: the code path already exists and is used by a sibling screen.

## G-05 / HD-05 — `MERCHANTS_V2.md`: archive+stub or banner-keep

**What exactly is to be decided.** Whether the roads-six-merchants design doc
is migrated to an archive with a superseded stub at the old path, or kept in
place with a banner.

**Facts.**
- The doc still presents itself as decided/current: "Status: decided (replaces
  the 2026-12-01 draft…)" (`game/docs/design/MERCHANTS_V2.md:3`), anchors
  passive mana regen 2.0/s (`:11`) and tower growth `1.5^owned` (`:20-21`),
  and specifies six road merchants with 12-stone joining (`:37-43,49-59`).
- Those numbers are void in current code/decisions per the prior audit:
  passive mana off, tower price `8 × min(1.2^owned,5)`, joining 24 stones,
  run-v3 removes road discovery, v4 professions are a different set of seven
  (`reports/legacy_docs.md:128-133`, opened). No production code implements
  Broker/Scrapcode-style merchants (prior audit search quoted there:
  `Broker|Scrapcode|Framewalker` in `game/scripts/` → 1 unrelated hit, in
  `game/data/` → 0).
- Own pointer searches: `MERCHANTS_V2` in `game/scripts` → no matches; in
  `game/ui` → no matches; in `game/tools` → no matches; in `game/docs`
  (outside the file itself) → no matches. Moving it breaks no live pointer
  found by these searches.
- The name collides with the live VN3 "Merchants V2" spec, which is the
  confusion risk the prior audit flags (`reports/legacy_docs.md:133`).

**Options.**
- **Archive+stub:** move to e.g. `docs/design/archive/MERCHANTS_V2_roads_proposal.md`,
  leave a one-line stub naming the current systems (stub text drafted in
  `reports/legacy_docs.md:132`). Pros: ends implementer confusion; history
  preserved. Cons: any external/bookmarked deep link to sections breaks
  (none found in-repo).
- **Banner-keep:** prepend a superseded banner in place. Pros: zero path
  churn. Cons: a "decided" doc about a never-built system stays in the design
  root, still discoverable as if current.

**Recommendation: archive+stub.** Pointer greps are clean in all four
searched trees, and DECISIONS' house policy (mark superseded, don't delete)
is satisfied by archiving rather than deleting
(`game/docs/DECISIONS.md:5-7`).

## G-06 / HD-06 — `PROJECT_OVERVIEW.md`: stub rewrite or banner-only

**What exactly is to be decided.** Whether the top-level overview is rewritten
as a short current stub (old text archived), or merely banner-labelled
historical (Batch 2 B2-07) and left otherwise intact.

**Facts.**
- The file still describes the Nov 1 game: "class defines delivery; rarity
  rolls stats and opens passive-support slots"
  (`game/docs/PROJECT_OVERVIEW.md:3-8`), a reader list with dead paths
  (`:13-19`), and commands pointing at missing files such as
  `rules/python/test_mechanics.py` (`:28`). It also claims GL Compatibility
  (`:3`) while the project renderer is Forward+ desktop / GL mobile
  (`game/project.godot:22-23`).
- The stale-claims inventory (passives removed from live play, save version,
  manual wave start, missing paths) is itemised with search evidence in
  `reports/legacy_docs.md:292-298` (opened). Passives are indeed save-
  migration-only now (`game/scripts/towers.gd:3-5`).
- Live pointers are few and path-based, not content-based: `README` links to
  it (`game/README.md:37`) and `verify_layout.py` includes it in its
  stale-path doc list (`game/tools/verify_layout.py:89-92`). Own search
  `PROJECT_OVERVIEW` in `game/docs` → no matches; in `game/tools` → only
  `verify_layout.py:89`. Keeping the same path preserves both pointers.

**Options.**
- **Stub rewrite:** archive current text to `docs/reports/2026-11-01/`,
  replace with a ≤40-line current stub (DECISIONS binding, CODEMAP index,
  current defaults, acceptance commands from `game/AGENTS.md:80-87`).
  Pros: the first doc a reviewer opens stops being operationally wrong;
  same path, so verify_layout/README untouched. Cons: old measurements/links
  leave the top level (preserved in archive).
- **Banner-only:** Pros: least churn; history stays inline. Cons: the
  Running/flags/architecture sections remain wrong under the banner — the
  prior audit's explicit objection (`reports/legacy_docs.md:295-297`).

**Recommendation: stub rewrite** (after the Batch 2 banner lands, so the
interim state is never unlabelled). This is doc-only with no save or code
impact; the stub must have every named path glob-checked before merge.

## G-07 / HD-07 — `body_margins()` helper + `merchant_skin` panel seam (LUI-05+LUI-12)

**What exactly is to be decided.** Whether to add a margins-only factory
helper and replace the nine `body_like(UISkin.box/V8.box(...))` shims with
effective-margin values (no Penpot texture load), and to then migrate
`pack_stage`'s `panel_box()` call and delete `merchant_skin.section()`.

**Facts.**
- `body_like` duplicates the factory `hudv3.band` box and copies only content
  margins from the old box (`game/ui/hudv3_parts.gd:263-270`) — the Penpot
  texture passed in is loaded but never drawn. The loader still loads the PNG
  (`game/ui/skin.gd:46-49`, opened) and `box()` adjusts content margins
  internally (`rp - Vector4(8,8,8,8)` at `game/ui/skin.gd:118`), so the
  replacement must copy *effective* margins per site.
- Search `body_like` in `game/ui` → 9 call sites + 1 definition; the site
  list is enumerated in `reports/legacy_ui.md:148-152` (opened): relic_reward,
  run_end, pack_stage, hud, meta_menu ×2, damage_report, craft_graph_expanded,
  hud_tower_card.
- `merchant_skin.panel_box()` returns `V8.box("panel8", 24)`
  (`game/ui/merchant_skin.gd:173-175`); its sole UI caller is
  `pack_stage.gd:111` (`M.panel_box()`, opened). `section()` is defined at
  `game/ui/merchant_skin.gd:177-181`.
- **Tools-side resolution (new in this audit, was UNVERIFIED in the plan):**
  search `\.section\(|panel_box\(` in `game/tools` → matches only in the
  Python design-sheet preview's own `self.section`/`sh.section` methods, not
  MerchantSkin; search `merchant_skin|MerchantSkin` in `game/tools` → callers
  use only `pack_name`/`body_tip`/`body_stats`, never `section`/`panel_box`.
  Search `\.section\(|panel_box\(` in `game/scripts` → no matches; in
  `game/tests` → no matches; in `game/ui` → only `pack_stage.gd:111` +
  definition. So `section()` has no caller in any searched tree.

**Options.**
- **Approve:** add `V3.body_margins(content)`, replace the 9 sites with
  effective margins, screenshot-diff; then repoint `pack_stage.gd:111` to the
  helper, delete `panel_box()` and `section()`. Pros: kills pointless Penpot
  loads on 9 live panels; removes a dead seam function. Cons: margin drift if
  a site's effective content padding is mis-copied — mitigated by screenshot
  diff + Claude visual gate (`game/AGENTS.md:61-63`).
- **Defer:** shims keep working. Cons: every menu/panel open pays a discarded
  PNG load; the seam stays ambiguous for the texture migration (G-18).

**Recommendation: approve**, per-site with captures. The previously
UNVERIFIED tools grep is now resolved negatively for `section()`/`panel_box()`
in tools/scripts/tests, so the second half is safer than the plan states.

## G-08 / HD-08 — RU per-function migration (`lintel`, `icon_button`, `number_box`)

**What exactly is to be decided.** Whether each of the three Penpot-backed
`rune_ui.gd` helpers is migrated to its factory counterpart, function by
function, with Claude approving captures each time. The `rune_ui.gd` facade
itself stays either way.

**Facts.**
- `RU.lintel` builds a TexBox nine-slice header (`game/ui/rune_ui.gd:251-274`);
  its factory counterpart `V3.lintel` exists (`game/ui/hudv3_parts.gd:277-294`).
  `title_banner` already delegates to the factory title
  (`game/ui/rune_ui.gd:282-287`) — the migration pattern is proven in-tree.
- `RU.icon_button` builds Penpot `button__<family>__*` faces
  (`game/ui/rune_ui.gd:388-410`); `V3.key` is the factory key button
  (`game/ui/hudv3_parts.gd:44-61`) but takes an explicit `Rect2` and different
  font/icon handling, so it is not a drop-in signature match.
- `RU.number_box` builds a TexBox number well (`game/ui/rune_ui.gd:291-313`);
  no exact factory equivalent was opened in this audit — "factory well" is
  UNVERIFIED as a named component.
- Search `RU\.lintel|RU\.icon_button|RU\.number_box` in `game/ui` → 13
  matches (lintel 2, icon_button 1, number_box 10, all in meta_menu /
  structure_decision per that search). Search `\.lintel\(|\.icon_button\(|\.number_box\(`
  in `game/scripts` → no matches. The facade is preloaded across the UI
  (prior audit, `reports/legacy_ui.md:263-267`).

**Options.**
- **Per-function migration:** lintel→`V3.lintel`, icon_button→`V3.key`,
  number_box→factory well, each with captures. Pros: Penpot faces retire
  incrementally; each step is reviewable/revertible. Cons: three separate
  design approvals; `icon_button` callers must absorb the `Rect2`-based API.
- **Bulk migration:** Pros: one commit. Cons: every screen changes at once;
  a single visual regression is hard to bisect — exactly what the prior audit
  warns against (`reports/legacy_ui.md:268-273`).
- **Keep all:** Pros: no visual risk. Cons: three Penpot seams remain on the
  texture-migration critical path (G-18).

**Recommendation: per-function approval only**, starting with `lintel`
(closest equivalent, already delegated for `title_banner`). Do not approve
`number_box` until a named factory well component is identified and captured.

## G-09 / HD-09 — `bar.gd` → factory meter variants

**What exactly is to be decided.** Whether factory meter variants are
published at the inspector/report sizes (1:1), the five live `Bar.new` sites
are swapped preserving kind colours, and `bar.gd` is deleted. `SegmentedBar`
migration is explicitly per-site later.

**Facts.**
- `bar.gd` draws flat procedural rects (groove, fill, shine, optional segment
  ticks, centred text) — its header claims Penpot textures its body never
  loads (`game/ui/bar.gd:1-62`, opened in full; colours at `:7-19`).
- Live `Bar.new` sites (all opened): camp inspector hp/shield
  (`game/ui/camp_inspector.gd:86-89`), tower details mana bar
  (`game/ui/tower_details.gd:387-392`, sized 220×28 with text), damage report
  wave/run bars (`game/ui/damage_report.gd:217-230`, height 30, expand-fill,
  with text). A sixth site is the hidden dummy in `hud_craft_page.gd:108`
  (1×1, invisible) — that one belongs to G-10's hidden container, which is
  why the plan says "5 sites".
- The factory replacement `f2d_meter.gd` takes a fixed factory size via
  `Kit.size(id)`, clips sleeve+fill (plus optional gain ghost), and has **no
  text, no segments, no shine** (`game/ui/f2d_meter.gd:21-55`, opened). Its
  current uses are boss-banner meters at fixed rects
  (`game/ui/hud_status.gd:313-314,346-347`, opened).
- UI rules require 1:1 scale: a component needing another size gets a design
  at that size published by the factory (`game/docs/UI_RULES.md:7-18`).

**Options.**
- **Publish-then-swap:** factory publishes meter variants at inspector/report
  sizes including text/segment behaviour (or the design explicitly drops
  text/segments), swap the 5 live sites preserving `bar.gd:7-19` colours,
  delete `bar.gd`. Pros: Penpot-era procedural bar retires; 1:1 compliant.
  Cons: needs factory publishing + captures at all UI sizes; text/segment
  loss must be an explicit design choice, not an accident.
- **Keep `bar.gd`:** Pros: zero visual risk today. Cons: a procedural bar
  that contradicts its own header remains, outside the factory system.

**Recommendation: publish first, swap second, delete last — in that order.**
Do not approve deletion of `bar.gd` until variants exist at the exact sizes
above *with* the text/segment behaviour either replicated or explicitly
designed away by Claude. The hidden 1×1 dummy at `hud_craft_page.gd:108`
should be removed with G-10, not counted as a migration site.

## G-10 / HD-10 — Hidden `rune_tree` StructureAPI: delete after repointing (plan incomplete)

**What exactly is to be decided.** Whether the invisible "StructureAPI"
container and `rune_tree.gd` are deleted, with dev/test callers repointed to
the inspector/craft-table state.

**Facts.**
- The hidden container is built at `game/ui/hud_craft_page.gd:39-58`
  (`hidden.visible = false`, comment "Structure API remains available to
  tools; the full inspector owns the expanded tree", opened). The API block is
  `show_structure_of` (`:251-254`), `_struct_rune` (`:257-274`),
  `_struct_update` (`:277-308`), `_struct_caption` (`:311-320`),
  `_struct_action` (`:323-340`), `_open_struct_details` (`:343-345`) — note
  the block starts at :277, not :280 as the plan states.
- The plan's repoint list is **incomplete**. Own search
  `show_structure_of` in `game/ui` → the definition, the `hud.gd` forwarder
  (`game/ui/hud.gd:927-937`, which routes `"tower"` to `inspect()` at `:928-930`
  and everything else to the hidden tree at `:931-937`), plus live callers the
  plan does not mention: `craft_table.gd:92` (base slot click) and
  `craft_table.gd:233` (ability slot select), and the tower-card socket click
  in `hud_tower_card.gd` (per that search). Search in `game/tests` → only
  `run_ui.gd:264`; in `game/scripts` → only `dev/session_modes.gd:97-108`
  (drives `struct_tree.root_item/selected/picked` for screenshots, opened).
- The replacement already exists: the inspector builds the same tree via
  `RV.build` (`game/ui/rune_inspector.gd:138`) and describes it via
  `RV.describe` (`game/ui/rune_inspector.gd:195-197`). `RV.build/describe`
  staying is correct — they are live through the inspector, not only through
  the hidden container (`hud_craft_page.gd:293,312` are the hidden uses).
- `hud.gd` members to remove are at `game/ui/hud.gd:68-76` (struct_tree,
  struct_cap, struct_name, struct_act, struct_src/pick/node, `_struct_sig`),
  opened. Careful: `details_btn` at `:72` is also the tower-card's live
  button name in another part — declarations must be checked per-use, not
  name-matched.
- The hidden dummy bar (`hud_craft_page.gd:108-110`, opened) and hidden
  inv_title/inv_count (`:102-107`) sit in the same hidden host and should be
  removed with it.

**Options.**
- **Delete with expanded repointing:** repoint `session_modes.gd:97-108` and
  `run_ui.gd:264` **and** `craft_table.gd:92,233` to inspector/craft state;
  keep the `"tower" → inspect()` behaviour of `hud.gd:927-930` (or repoint the
  tower-card caller directly); delete container `:39-58`, API `:251-345`,
  `hud.gd` members `:68-76` (verified per-use), `rune_tree.gd`, and the hidden
  dummy widgets. Pros: removes a player-invisible tree duplicate. Cons:
  dev screenshot prefixes in session_modes change; craft_table clicks lose
  their (invisible) side effect and must be confirmed as no-ops visually.
- **Delete per plan text only:** breaks the craft_table callers above at
  runtime (missing method on hud forwarder). Not viable as written.
- **Keep:** hidden API stays for tools. Cons: a second tree implementation
  (`rune_tree.gd`) must be maintained for zero player benefit.

**Recommendation: approve deletion only with the expanded caller list.**
The inspector replacement is proven (`rune_inspector.gd:138,196`), so the
migration target exists; but the plan's exact-change list must be amended
before implementation. Risk is medium (dev captures), not low.

## G-11 / HD-11 — `meta_trees_view` retirement (ST3 view vs faith view)

**What exactly is to be decided.** Whether the test harness default flips to
run-v3 (making the faith tree the script-mode menu view), captures are
repointed, the menu's static-flag branches are simplified away, and
`meta_trees_view.gd` is deleted.

**Facts.**
- The menu branches on the static at setup:
  `_spec_view = faith_tree_view.new() if new_runs_v3 else TreesView.new()`
  (`game/ui/meta_menu.gd:196-206`, opened; `TreesView` preload at `:24` per
  search). The static defaults on for real play, off under `--script`
  (`game/scripts/game.gd:222-225`, opened).
- The harness default is the blocker: `fresh_run_v3 := false`
  (`game/tests/run_all.gd:58`), copied into the static per fresh game
  (`game/tests/run_all.gd:80`). Only two test files set it true today
  (search `fresh_run_v3` in `game/tests` → `run_all.gd:58,80`,
  `test_effect_fixes.gd:11`, `test_review_fixes.gd:173,188`).
- Load-bearing ST3 test/capture sites: `test_trees_v3.gd` source-string
  checks read `meta_trees_view.gd` directly
  (`game/tests/test_trees_v3.gd:249-252`, opened); the UI baseline capture
  drives the ST3 view by id (`game/tools/ui_baseline/capture.gd:247-259`,
  opened: `_spec_view`, `focus_half`, `_select("s:SC8")` etc.). The faith
  view shares the interface (`game/ui/faith_tree_view.gd:4` per search:
  "Same interface as ui/meta_trees_view.gd").
- The engines are **not** the view: `unlocks.gd` loads
  `tree_engine.gd` for run snapshots (`game/scripts/unlocks.gd:100,191`,
  per search) and serializes `spec_build` (`:332`). Deleting the *view* must
  not delete `tree_engine.gd`/`build_mods.gd` — frozen saves still read them.
  Whether those engines can ever retire is UNVERIFIED and out of scope here.
- Related old-mode menu branches on the same static (keeper/HRP plaque,
  account page variants) are enumerated in `reports/legacy_ui.md:416-418`;
  simplifying only `:198` while leaving those branches would strand dead
  flag checks.

**Options.**
- **Full sequence (plan):** flip harness default + fix ST3 tests → repoint
  captures → simplify menu branches → delete view. Pros: script mode matches
  real play; one tree view remains. Cons: medium-high now — every frozen
  fixture's fresh-game defaults change at step 1.
- **Defer flip, keep both views:** Pros: zero fixture risk today; real-play
  already shows faith. Cons: ST3 view stays alive only for tests/tools;
  two view implementations to maintain.
- **Delete view without flip:** breaks `--script` menu construction at
  `meta_menu.gd:198` immediately. Not viable.

**Recommendation: defer the harness flip until the ST3 tests/captures are
rewritten against the faith view** — i.e. approve the sequence, not the
shortcut. The decision Claude is actually making is "script-mode menu should
show the faith tree"; once that is stated, step 1's fixture churn is expected
work, not a surprise. Keep `tree_engine.gd`/`build_mods.gd` untouched in all
options.

## G-12 / HD-12 — Loading-screen unification into `v3_transition`

**What exactly is to be decided.** Whether `v3_transition.open_root` gains a
headerless (non-v3) mode, the menu and warmup else-branches switch to it, the
`tutorial replay` site (missed by the plan) is included, and
`loading_screen.gd` is deleted.

**Facts.**
- `loading_screen.gd` is a 91-line factory-parts cover with `open()`/`current()`
  statics and a `finish()` fade (`game/ui/loading_screen.gd:20-33,84-91`,
  opened in full). `v3_transition.open_root(tree, map_index, seal, biome)`
  always stamps a map/seal/biome header via `update_header`
  (`game/ui/v3_transition.gd:40-59,66-75`, opened) and has its own `finish()`
  (`:144-154`, opened).
- Selection is save-based for loaded runs: `uses_v3_transition` returns the
  static default for new runs, `RunV3.enabled(saved.run)` for saves, false
  for tutorial (`game/ui/meta_menu.gd:1393-1396`); the menu opens the matching
  screen at `:1404-1413` (opened). Comment at `:1399`: in Run v3 the menu uses
  the unified screen, "never the old loading_screen".
- Warmup mirrors this: v3 branch at `game.gd:491-505`, else-branch opens
  `loading_screen` at `:506-510`, `ls.finish()` is type-agnostic at `:591-594`
  (all opened).
- **Plan gap:** tutorial replay opens `loading_screen` directly
  (`game/scripts/game.gd:3106`, opened) — a headerless mode must cover this
  site too, or the file cannot be deleted. Search `loading_screen|LoadingScreen`
  in `game/ui` → `meta_menu.gd` + definition only; in `game/scripts` →
  `game.gd:507,3106` (both now opened).
- Both screens suppress themselves under `--script` unless
  `RC_FORCE_LOADING=1` (`loading_screen.gd:21`, `v3_transition.gd:43`, opened),
  so headless suites cannot prove the visual result — rendered/manual check
  is a host gate.

**Options.**
- **Unify:** add headerless mode to `open_root`, switch
  `meta_menu.gd:1412-1413`, `game.gd:506-510` **and** `game.gd:3106`, keep the
  `finish()` contract, delete `loading_screen.gd`. Pros: one transition
  screen; old-save Continue keeps a cover. Cons: headerless classic/large
  maps must not show v3 map/seal/biome chrome; needs rendered checks.
- **Keep both:** Pros: zero risk to old-save Continue today. Cons: two
  loading screens with duplicated warmup contracts indefinitely.

**Recommendation: approve unification only with the tutorial site included**
and rendered captures for both a flagless save Continue and tutorial replay.
Until the headerless mode exists, keep both files.

## G-13 / HD-13 — Noto fonts: repoint project refs, then delete TTFs

**What exactly is to be decided.** Whether all project-font Noto references
(factory, tests, export tooling) are repointed to Nunito/Eczar and the four
project Noto TTFs deleted (OFL texts kept conservatively or removed by
policy).

**Facts.**
- Project fonts on the host per binary inventory: `Eczar.ttf`, `Nunito.ttf`,
  `Cinzel-Variable.ttf`, plus `NotoSans-Bold/Medium/Regular` and
  `NotoSerifDisplay-Bold` and `OFL-NotoSans.txt`
  (`inventory/assets_files.txt:1-15`, opened; the four Noto TTFs total
  2,555,512 bytes by those listed sizes). `fonts/` itself is absent from this
  text copy — host `ls` remains the deletion gate.
- Runtime game code does not use Noto: search `res://fonts/` in `game/ui` →
  only the Cinzel wordmark (`meta_menu.gd:352`, per search); factory tokens
  already name Eczar/Nunito as the approved families
  (`game/tools/asset_factory_2d/design_system/DESIGN_SYSTEM.md:9,16,42-46`,
  per search; primitive tokens at `.../tokens/primitive.tokens.json:582-636`,
  per search).
- Factory/test refs (6, per search `Noto` in `game/tools/asset_factory_2d`):
  render-pipeline test + fixture, `core/service.py`, button sample×2.
- **Plan gap — refs outside the factory (own search `Noto` in `game/tools`):**
  `tools/export_validation.sh:17` copies `$root/fonts/NotoSans-Regular.ttf`
  into the filter project (opened), and
  `tools/export_filter_probe/probe.gd:3` lists that path (opened). The
  runtime-assets test uses it at **two** lines, `:25` and `:48`, not only
  `:25` as the plan states (`game/tests/test_zz_runtime_assets.gd:23-48`,
  opened). Deleting per plan text alone breaks export validation.
- System-font refs are a different class: `world_accept_report.py` and the
  vfx sheet builders reference `/usr/share/fonts/noto/...` host paths (per
  search in `game/tools`). Those do not consume the project `fonts/` copies
  and are unaffected by deleting them; whether those tools work on hosts
  without system Noto is UNVERIFIED and out of scope.

**Options.**
- **Repoint-then-delete (expanded list):** factory 6 + `export_validation.sh`
  cp dest + probe path + `test_zz` both lines → any TTF (Nunito) works as
  pack payload; then delete the 4 TTFs. Keep OFL txts conservatively.
  Pros: ~2.56 MB recovered; no runtime change (Cinzel wordmark untouched).
  Cons: factory test churn; fixture semantics must be rechecked.
- **Keep fonts, repoint nothing:** Pros: zero churn. Cons: dead project fonts
  stay packed/shipped.
- **Delete per plan list only:** breaks `export_validation.sh` (cp fails under
  `set -e`). Not viable.

**Recommendation: approve with the expanded ref list.** The search now covers
`game/tools` beyond the factory, resolving the plan's UNVERIFIED note for this
copy; host `ls fonts/` is still required before the actual `rm`.

## G-14 / HD-14 — Layout/spread/compact stamp suppression on run_v3 saves

**What exactly is to be decided.** Whether future run_v3 saves stop stamping
the inert large-world modifiers (`layout_v2/v3/v4`, `structure_spread_v1`,
and the compact guard fix), while all readers and save keys remain forever.

**Facts.**
- Stamp sites: `layout_v2` (`game/scripts/game.gd:334-335`), `layout_v3`
  (`:336-337`), `layout_v4` (`:338-339`), `structure_spread_v1` (`:340-341`),
  all unconditional on `loaded == null` (opened). The `will_run_v3` condition
  already exists as the run_v3 stamp guard at `:346` (same operands:
  large world, not dev_map/training, `new_runs_v3 or args.has("run_v3")`).
- On run_v3 runs these stamps are inert: `WorldGen.generate` returns the
  strip map before reading layout flags (`game/scripts/world/world_gen.gd:14-18`,
  opened); the implied chain `v2 = layout_v2 or v3` etc. lives at `:47-50`.
  `crit_v1`/`supporters_v1` stamps at `game.gd:342-345` are *live* on v3
  (map-independent readers) and must stay unconditional.
- Readers/keys must stay: absent booleans are legal in `campaign.check_blob`
  (`game/scripts/world/campaign.gd:70-77`, opened), and old saves carrying
  the keys regenerate through them (binding rule,
  `game/CLAUDE.md:53-55`). The prior audit proves each reader with scoped
  searches and gives the exact shared replacement block
  (`reports/legacy_flags.md:47-55,141-155`, opened).
- Compact (`game.gd:361-362`, opened) is the mirror case: never stamped on
  real-play runs (run_v3/roads guards), and stamped uselessly on
  classic/explicit-size runs where the consumer ignores it; the guard fix is
  at `reports/legacy_flags.md:302-308` (opened).

**Options.**
- **Suppress stamps on will_run_v3** (shared precompute at `game.gd:334`
  block; compact guard aligned to its sole consumer). Pros: future v3 saves
  carry only live modifiers; no reader touched. Cons: future v3 save bytes
  change — acceptable only as an explicit approval (old v3 saves unaffected:
  they keep their stamped keys and readers).
- **Keep stamping:** Pros: zero byte change. Cons: inert keys accumulate;
  future readers may infer v3 runs are large-world runs.
- **Delete readers/keys:** breaks regeneration of every save carrying them.
  Prohibited by the binding guard; not an option.

**Recommendation: approve stamp suppression; readers and keys are permanent.**
Pair it with the L18 compact guard in the same commit, and run the
layout/world_spread/compact suites named in the plan before merge.

## G-15 / HD-15 — `merchants.v2` stamp suppression on run_v3

**What exactly is to be decided.** Whether the run-level `merchants.v2` bool
stops being stamped true on run_v3 runs (old v3 blobs keep `v2=true`
harmlessly), with the one asserting test flipped.

**Facts.**
- Stamp: `merchants.v2 = training or loaded == null and new_runs_merchants_v2`
  (`game/scripts/game.gd:410`, opened) — no run_v3 exclusion. Map travel
  carries the bool (`game.gd:1666-1669`, opened).
- The bool's only creation effect is inside `discover()`
  (`game/scripts/merchants.gd:242-243`, opened), and `discover()` returns
  immediately on run_v3 (`:234-235`, opened). So on v3 the stamp is dead as
  behaviour but live as a misleading signal.
- The player-defaults test currently asserts the misleading state:
  `g.merchants.v2` must be true on a run_v3 game
  (`game/tests/test_review_fixes.gd:206-207`, opened; fixture at `:172-202`
  sets `fresh_merchants_v2=true` at `:184`).
- Save format is untouched by the stamp change: v2 merchant/offer/escrow
  shapes and their validators are a separate, keep-forever surface
  (prior audit `reports/legacy_flags.md:226-233`, opened).

**Options.**
- **Suppress + flip test:** `game.gd:410` gains
  `and not campaign.run.modifiers.get("run_v3", false)`;
  `test_review_fixes.gd:206` asserts `not g.merchants.v2` for the v3 game.
  Pros: the bool means what it says on every run kind. Cons: none identified
  beyond test churn.
- **Keep stamping:** Pros: nothing changes. Cons: future code can (and one
  test now does) treat `v2==true` as "V2 merchants exist" on v3 runs where
  `discover()` can never create one.

**Recommendation: approve.** This is the lowest-risk stamp item in Batch 6:
one consumer site, unreachable on v3 by two independent guards, and old blobs
restore harmlessly.

## G-16 / HD-16 — Template aliases: delete-with-migration or keep the shim

**What exactly is to be decided.** Whether the three `template_aliases`
entries and the resolver remap are deleted (with a save-side normalization in
the same commit), or the harmless test-only shim is kept.

**Facts.**
- Data: three aliases → `straight_bend` (`game/data/map_v3.json:27-31`);
  templates list at `:20-26` (opened). Resolver remaps before the known-name
  check (`game/scripts/world/strip_gen.gd:411-418`, opened).
- No production stamper sets `template` at all: `v3_map_modifier` omits it
  (`game/scripts/game.gd:1425-1440`, opened; stamp `gen: 3` at `:1439`), so
  production always uses the seeded pick reset at `strip_gen.gd:423-425`.
  Search `long-straight|long_straight|template_aliases` in `game/scripts` →
  only the resolver line; in `game/tools` → no matches; in `game/tests` →
  only the alias check at `test_strip_gen.gd:50-51` (opened). Search
  `"template":` in `game/scripts` → only the output field (`strip_gen.gd:366`
  per search). Aliases are test-only today.
- **Placement trap in the plan's migration sketch:** the proposed
  normalization in `SaveSystem.restore_run` must run **before** that
  function's early returns — `restore_run` returns at
  `game/scripts/save_system.gd:115` (roads_rev present) and `:116-117`
  (no `roads_v1`, which is every run_v3 save). A normalization placed after
  "modifiers is taken" but before those returns only works if inserted above
  `:112`; placed per the sketch's literal position it would be skipped for
  exactly the v3 saves it exists to fix (opened `:109-142`).
- Player-disk existence of an alias-carrying save is UNVERIFIED (no
  production stamper found in-repo; external tools/backups cannot be excluded
  from this copy).

**Options.**
- **Delete with correct migration:** remove data block + resolver remap,
  replace the test with an unknown-template fallthrough check, and normalize
  alias→canonical inside `restore_run` above its early returns, same commit.
  Pros: three dead aliases and a remap branch gone. Cons: touches the save
  restore path for a cosmetic gain; any missed normalization site silently
  regenerates an alias save on the seeded pick.
- **Keep shim:** Pros: zero save-path risk; aliases remain a free compat
  shim like the slot migrations. Cons: three entries of inert config remain.

**Recommendation: keep/defer.** The saving is a 3-entry JSON block and four
resolver lines; the risk concentrates in the save loader, the one place this
project cannot afford quiet surprises. If the owner nonetheless wants the
deletion, approve it only with the normalization placed above
`save_system.gd:112` and a fixture save carrying an alias template in the
test. Do not approve the plan's sketch placement as written.

## G-17 / HD-17 — Post-vendoring work-copy deletions

**What exactly is to be decided.** After Batch 3 vendoring (forge libs and
2D-factory concepts) is green, which `work/` copies may be deleted, in what
order, under what per-copy gates.

**Facts.**
- **Today `tower_forge` is referenced, not unreferenced.** Live tools insert
  `work/tower_forge` into `sys.path` and import `forge`:
  `game/tools/desc_audit.py:14-15` (opened),
  plus `ui_rules_audit.py`, `model_loop.py`, `opt_v3_models.py` (same pattern,
  per search `work/tower_forge` in `game/tools`). The plan's "(unreferenced)"
  is true only *after* B3-23 repoints all 12 importers into
  `production/tools/forge_lib/` (`reports/plan_b3.md:457-488`, opened: source
  hunt first, SHA receipts, per-file repoints, generator smoke tests; deletion
  explicitly deferred to this gate at `:482`).
- `struct_review` is a workdir, not a source tree: both live tools hardcode
  `W = ROOT / "work/struct_review"` (`game/tools/struct_review.py:25`;
  `game/tools/struct_apply.py:27`, both opened). It can only "move" if both
  tools change together; deleting it first strands generated review/edit
  state.
- `world_forge`/`f2d_directions` were deliberately kept by Claude on
  11 Dec (`game/TODO.md:15`, opened: sole home of `wforge`/`wcritic`;
  altar variations + sigil generators, user choice open). The altar choice is
  still open in TODO (`[~]` entries at `game/TODO.md:394-399`, opened).
  B3-24 vendors the four concept scripts first
  (`reports/plan_b3.md:490-498`, opened).
- Host sizes per inventory: tower_forge 228M, structure_forge 115M,
  world_forge 242M, f2d_directions 133M, struct_review 93M
  (`inventory/work_copies_now.txt:9,21,22,25,30`, opened). Note the plan's
  "~1.2 GB copies" (`inputs/REFACTOR_PLAN_v2.md:481`) does not reconcile:
  tower+structure = 343M; all five = 811M. Treat any saving figure as
  UNVERIFIED until Batch 0 `du` on the host. This text copy has no `work/`
  at all (opening `game/work` → not found).
- Binding rules: `work/<task>/` copies are disposable after merge
  (`game/AGENTS.md:22-23`), but Claude reviews/merges and deletes only
  copies whose deliverables are verified live (`game/AGENTS.md:61-65`).

**Options.**
- **Sequenced deletion:** B3-23/24 green + import/regen smoke → per-copy
  R/N gates (repo diff, reverse-apply check, named live deliverable) →
  delete tower_forge, structure_forge; then world_forge/f2d_directions only
  after their vendoring + TODO closure; struct_review only if `W` moves in
  both tools together. Pros: ~343M recoverable first with the source safely
  vendored. Cons: host-only gates; cannot be proven from this copy.
- **Delete now:** breaks the four live `work/tower_forge` importers and both
  struct tools' workdir. Not viable.
- **Keep all:** Pros: zero risk. Cons: disposable copies accumulate against
  project rules; generator sources remain outside the repo's tracked tree.

**Recommendation: sequenced deletion exactly as above, tower/structure
first.** Update the plan's saving figure from inventory/Batch 0 numbers, and
record per-copy gate evidence before each `rm`. `world_forge` and
`f2d_directions` need their own explicit closure decisions (TODO items still
open) — they are not covered by the forge vendoring alone.

## G-18 / HD-18* — Continuous per-family texture migration (not a one-off decision)

**What exactly is to be decided.** Whether the standing process — run
`RC_TEX_AUDIT` in both flag modes, publish factory replacements per family,
archive unrequested files with receipts — is approved as the *only* way
Penpot PNG families retire. (Numbering: this is the item Batch 6 mislabels
"HD-18*"; §10's HD-18 is the converter, covered last.)

**Facts.**
- The audit hook appends every requested texture name when `RC_TEX_AUDIT` is
  set (`game/ui/skin.gd:65-81`, opened); the loader resolves
  `res://assets/ui/%s.png` (`game/ui/skin.gd:46-49`, opened).
- Several families are existence *gates*, not pixels: deleting the PNG flips
  behaviour. Examples opened: enemy cell render choice
  (`game/ui/hud_status.gd:546-547`), pack die-blank art height
  (`game/ui/pack_stage.gd:326-327`), tab face fallback after an existence
  check (`game/ui/hud.gd:1248-1256`).
- Precedent: the 2026-11-22 orphan sweep archived 584 PNGs with SHA receipts
  after static + runtime-audit evidence, leaving 29 family suspects in place
  (`game/production/ui_design/_superseded_assets/ui_orphans_2026-11-22/REVIEW_NOTES.md:3`,
  opened; TODO records the same sweep as 581 moved + 3 kept for `ui_fx.gd`
  at `game/TODO.md:1947`, opened — the 584/581 wording difference is the
  3 kept files, not a contradiction in substance).
- Speed-button PNGs that G-08/Batch 4 orphans are still inventoried on the
  host (`inventory/assets_files.txt:4986-5018`, opened: `button__speed-*`
  family). Their retirement belongs to this per-family process, not to the
  code-deletion commits that orphan them.
- Current counts of unrequested families are UNVERIFIED: assets are absent
  from this text copy, and the audit has not been re-run in this session.

**Options.**
- **Standing per-family process:** audit (both flag modes) → publish
  replacements → archive unrequested with receipts, family by family.
  Pros: matches the proven 2026-11-22 precedent; gates are checked before
  any file moves. Cons: slow by design; needs rendered runs (host gate).
- **Bulk delete by static grep:** Pros: fast. Cons: dynamic names
  (`"rune_%s_g%d"`, `"icon_"+name`, `"tab12_"+face`) and existence gates are
  invisible to static grep — silent UI variant flips. Prohibited.
- **Freeze everything:** Pros: no risk. Cons: Penpot families remain the
  shipped UI art indefinitely, against the factory-only rule
  (`game/AGENTS.md:42-44`).

**Recommendation: approve the standing process; approve no bulk deletion.**
Each family retirement is its own small decision with audit evidence attached.
This item never "completes" — it should be re-scoped as a recurring gate, not
a Batch 6 deliverable.

## §10 remainder — HD-17 extras: gitignore, passive archive, systemd loops

HD-17 bundles three unrelated host decisions with G-17. Each needs its own
recorded answer; none should be smuggled through with the forge deletions.

**B1-25 — `.claude/skills/{music-production,sound-effects}` gitignore.**
Decision: gitignore-only (never delete the trees). Facts: this copy has no
`.claude/` tree and glob `**/.gitignore` in `game/` → no files, so current
coverage is UNVERIFIED here; the trees exist on the host per inventory
(`reports/plan_b1.md:551-564`, opened). Exact step:
`git check-ignore .claude/skills/music-production .claude/skills/sound-effects`;
append both paths only if silent. Recommendation: **approve gitignore-only** —
it is the only option that cannot destroy host skill state.

**B3-11 — passive tools archive destination.** Decision: confirm
`tools/archive/passive/` as the destination, delete
`passive_v2_acceptance.py` outright, archive the other seven files, fix the
two stale doc citations. Facts: the acceptance script never exits non-zero
and writes outside the project (`reports/plan_b3.md:271-282`, opened); its
replacement `persona_acceptance.sh` propagates exit codes (same source). The
live save-migration predicates must not move:
`is_passive`/`passive_ok` remain solely for pre-v12 validation/refund
(`game/scripts/towers.gd:3-5,52-62`, opened). Recommendation: **approve the
destination**; archiving (not deleting) the seven evidence files preserves
reproducibility while removing a non-failing, out-of-project writer.

**B3-21 — agent loop scripts + systemd.** Decision: archive the loop family
only after a host unit check proves nothing references them. Facts: the
duplicate `.glm_ds_loop.running.sh` is byte-identical to `glm_ds_loop.sh`
and deletable unconditionally; `switch_ui_loop.sh`/`pause_resume_loop.sh`
call `glm_ds_loop2.sh`, and `orch/lane.sh` invokes `orch/pipeline.sh`
(search `glm_ds_loop|orch/pipeline` in `game/tools/agents`, opened hits);
`pipeline.sh` auto-merges on APPROVED and still demands Penpot-only art,
conflicting with Claude-only merging (`reports/plan_b3.md:430-443`, opened).
Host systemd state is UNVERIFIED from this copy by construction.
Recommendation: **run `systemctl --user list-units 'rc-*'` and grep the unit
dir first**; delete only the exact duplicate unconditionally; archive the
rest only if no unit references them; never invoke `orch/pipeline.sh` to
"test" the move.

## §10 HD-18 (converter) — LS-02 ship-alone decision, LS-40 strip, LS-21 parse-time keep

**What exactly is to be decided.** (1) Ship the LS-02 rewrite-on-load
converter alone for one release cycle before any generator/reader deletion.
(2) The bundled LS-40 question: strip persisted `all_open` on publish, or
document-keep it. (3) The bundled LS-21 question: after rewrite-on-load,
delete slot migrations entirely, or keep the recipe-parse-time leg.

**Facts.**
- Current version is 14 and the codec accepts 1…14
  (`game/scripts/save_codec.gd:52,61-63`, opened). Legacy backups already
  exist on the explicit load path: `backup_candidate` writes `.pre_vXX`
  (`game/scripts/save_system.gd:334-363`), `restore_candidate` backs up only
  after preflight when a path is given (`:372-381`), and `load_game` passes
  the path (`game/scripts/game.gd:3074-3086`, opened).
- The gap is the boot-Continue path: menu Continue sets `pending_load`
  (`game/ui/meta_menu.gd:559-570`, opened) and `_ready` restores via
  `saves.restore(loaded)` with no path (`game/scripts/game.gd:423-424`,
  opened) → `restore(d)` → `restore_candidate(candidate)` with `path=""`
  (`save_system.gd:367-381`). No backup, no rewrite: a v<14 save booted this
  way stays v<14 on disk forever, so no legacy reader can ever be retired
  for those installs. Player-disk existence of old saves is UNVERIFIED, but
  the code gap is proven.
- `publish()` is safe to reuse for the rewrite: encode → check → tmp write →
  read-back → rename, previous file untouched on failure
  (`game/scripts/save_system.gd:280-311`, opened).
- LS-40: `all_open` is serialized into every snapshot
  (`game/scripts/unlocks.gd:327-334`) and read back on restore (`:337-344`,
  opened) despite its header contract. Stripping it on publish for non-dev
  saves is a behaviour change for dev/script-started runs saved through
  normal paths (`reports/legacy_saves.md:86`, opened).
- LS-21: slot migrations run in four places — save restore
  (`save_system.gd:180` per search), codec validation resolution
  (`save_codec.gd:370,373,400,419` per search), account data
  (`account.gd:168` per search), and recipe parsing (`rune_lib.gd:290` per
  search; the shared helper is `game/scripts/rune_slot_migrations.gd:1-67`,
  opened). Only the first three are save-side; the parse-time leg serves
  hand-typed old recipe strings and has no save to rewrite
  (`reports/legacy_saves.md:67`, opened).
- The binding constraint: generator flags and codec legacy paths that old
  saves need must stay unless a safe migration replaces them
  (`game/CLAUDE.md:53-55`); the Batch 7 programme sequences converter →
  stamps → deletions one commit each
  (`inputs/REFACTOR_PLAN_v2.md:487-495`, opened).

**Options.**
- **Ship LS-02 alone:** on any successful load with `version < 14`, back up →
  restore in memory → `publish()` rewritten v14 to the same path, only after
  preflight; failed rewrite leaves original bytes + backup untouched.
  Pros: creates the precondition for every later retirement; boot path fixed.
  Cons: adds code first (negative saving); needs fault-injection tests.
- **Bundle converter with deletions:** Pros: faster cleanup. Cons: a
  converter bug and a reader deletion land together — old-save failures
  become unattributable. Not viable.
- **LS-40 strip now:** Pros: header contract becomes true. Cons: may lock
  content in dev-started runs saved via script tools; behaviour change
  unrelated to the converter.
- **LS-21 delete all legs after rewrite:** Pros: migration module gone.
  Cons: hand-typed pre-rename recipe strings break at parse time forever.

**Recommendation: ship LS-02 alone for one release cycle (Option A: keep all
generators).** Decide LS-40 as **document-and-keep** for that cycle (strip
later only with a dedicated test), and LS-21 as **keep the parse-time leg**
while removing save-side legs only after the converter has rewritten in the
wild. No Batch 6 item (G-14/G-15 stamp suppressions included) requires
reader deletion, so none of them needs to wait for the converter — but every
future "delete the legacy branch" item does.

## Cross-item ordering notes

- G-14/G-15 (stamp suppressions) are safe any time: readers stay, only future
  bytes change. G-16's deletion is the only stamp-adjacent item that touches
  the loader, and it is also the lowest-value — defer it.
- G-07 (margins) unblocks G-18 family retirements for panel textures and
  G-08's lintel migration; sequence G-07 → G-08 → G-09.
- G-10 must land before G-09's `bar.gd` deletion (the hidden dummy site) and
  before any `rune_tree` texture family audit in G-18.
- G-11's harness flip should not be bundled with G-12: both touch the menu,
  but G-11 changes test fixtures everywhere while G-12 changes a transition
  screen. Separate commits, separate captures.
- G-17 deletions wait for B3-23/B3-24 vendoring proof on the host; nothing in
  this text copy can prove that proof. Batch 0 inventory first, always.

REPORT COMPLETE
