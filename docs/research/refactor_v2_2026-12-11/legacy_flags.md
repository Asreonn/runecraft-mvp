# Legacy flags and run modifiers — RuneCraft audit

| ID | Flag / modifier | Real new run (no `--script`) | Script new run (`--script` tools/bots) | Old saves only | Tests only | Dead for everyone | Verdict |
|---|---|---|---|---|---|---|---|
| L01 | `layout_v2` | Stamped, then inert (run_v3 branch pre-empts generator) | Live (implied by v3/v4/v5) | Yes | Yes | No | **Keep reader+stamp; optional migrate: stop stamping on run_v3 runs** |
| L02 | `layout_v3` | Stamped, then inert | Live (implied by v4/v5) | Yes | Yes | No | **Keep; same optional stamp migrate as L01** |
| L03 | `layout_v4` | Stamped, then inert | Live (implied by v5; forced on road camps) | Yes | Yes | No | **Keep; same optional stamp migrate as L01** |
| L04 | `layout_v5` | Never stamped (roads block skipped) | Live, always-on for roads runs | Yes | Yes | No | **Keep. Fix stale DECISIONS ×1.5 → ×1.15** |
| L05 | `roads_v1` (modifier) | Absent (run_v3 instead) | Live, stamped rev 3 | Yes | Yes | No | **Keep** |
| L06 | `camps.roads_v1` (derived, not saved) | **True on run_v3** (strip gets `road_net`) | True on roads+v5 | False only on classic/flagless large | Yes | No | **Keep** |
| L07 | `roads_rev` 3 / 2 / 1 / missing-0 | 3 on script roads runs; absent on run_v3 | 3 stamped | 0/1/2 + inference | Yes | No | **Keep all values + inference** |
| L08 | `director_interim_layout` (adjacent) | Never stamped for new runs | Never | Yes (v<14 roads saves) | Yes | No | **Keep** |
| L09 | `structure_spread_v1` | Stamped, then inert on strip maps | Live | Yes | Yes | No | **Keep reader; same optional stamp migrate as L01** |
| L10 | `run_v3` | **Always on** (`new_runs_v3` default true off-script) | Off by default; on via static or `--run_v3` | Absent = old flow for every old save | Yes | No | **Keep. Fix stale DECISIONS:3016** |
| L11 | `v3_map.gen` 3 / 2 / 1 | 3 stamped for every new v3 map | 3 if run_v3; 1/2 in tools/tests | 1 (absent) and 2 | Yes | No | **Keep 1/2 readers; stamp stays 3** |
| L12 | Map templates (strip) | Seeded pick only; never explicit | Seeded pick only | Template key never stamped by production code found | Explicit + alias only here | Aliases: no production caller found | **Keep seeded+explicit topologies; delete aliases only with migration (optional)** |
| L13 | `crit_v1` / `crit_on` / `scripts/crit.gd` | **Live** (stamped before run_v3 block, read in `sync_build`) | Off in runner default; on in crit tests | Absent = no crits | Yes | No | **Keep** |
| L14 | `merchants.v2` (run bool) | Stamped true, then dead: `discover()` bypassed on run_v3, strip has no POIs | Live on non-v3 roads/classic-large; forced true in tutorial | Restored from blob | Yes | Dead **only on run_v3** | **Keep reader/save field; migrate stamp to false on run_v3** |
| L15 | Per-merchant / per-offer `v2` dicts, `pending.v2` | Never created on run_v3 | Created on non-v3 v2 runs | Yes, in saved blobs | Yes | No | **Keep (save format)** |
| L16 | `new_runs_*` statics (13) in `scripts/game.gd` | Defaults are the player defaults | Mutated by runner/tools; two defaults depend on `--script` | Loaded saves ignore statics (restore their own state) | Primary consumers | No static is dead as an API; 3 tool setter lines are redundant | **Keep statics; delete 3 redundant tool lines** |
| L17 | Test-runner `fresh_*` defaults (`tests/run_all.gd`) | n/a | All false except `fresh_all_unlocked=true` | n/a | Yes | No | **Keep mechanism; migrate runner to snapshot/restore per test file** |
| L18 | `compact_world_v1` / `new_runs_compact_world` | Never stamped (run_v3 guard) | Stamped only when roads+run_v3 both absent | Yes (52×52 saves) | Yes | Stamp dead on classic/explicit-size runs | **Keep reader; migrate stamp guard** |
| L19 | `supporters_v1` / `new_runs_supporters` | **Live** (stamped, read by body pools) | Live when stamped | Absent = attacker-only pools | Yes | No | **Keep** |
| L20 | `new_runs_all_unlocked`, `new_runs_meta_rewards` | all_unlocked=false in real play; meta_rewards=true | all_unlocked=true under `--script`; overrides faith branch on run_v3 | Loaded saves: meta is live-null only on tutorial; unlocks restored from blob | Yes | No | **Keep; add precedence comment** |

Process model proved by code (the stamp order is the whole story):

1. `scripts/game.gd:334-345` stamps `layout_v2`, `layout_v3`, `layout_v4`, `structure_spread_v1`, `crit_v1`, `supporters_v1` for every `loaded == null` run, **before** the run_v3 test.
2. `scripts/game.gd:346-353` then stamps `run_v3` + `v3_map` only if `world_kind == "large" and not dev_map and not training and (new_runs_v3 or args.has("run_v3"))`.
3. `scripts/game.gd:354-360` stamps `roads_v1` + `roads_rev = ROADS_APPROACH` (+ `layout_v5` if enabled) only if run_v3 is absent.
4. `scripts/game.gd:361-362` stamps `compact_world_v1` only if both `roads_v1` and `run_v3` are absent.
5. `scripts/game.gd:363-364` overwrites all of the above for the tutorial (`TutorialWorld.modifiers()`).
6. Loaded saves skip every stamp and restore `campaign.run.modifiers` from the blob (`scripts/game.gd:366-367`, `scripts/world/campaign.gd:84-90`); maps then regenerate from seed + those modifiers (`scripts/save_system.gd:153-162`).

Consequences: on a real-play new run (`new_runs_v3` defaults true off-script, `scripts/game.gd:225`), step 2 fires, step 3 is skipped, and `scripts/world/world_gen.gd:14-18` returns a strip map **before ever reading** `layout_v2..v5`, `roads_*`, `structure_spread_v1` or `compact_world_v1`. Those four layout/spread stamps are therefore inert on exactly the runs that stamp them most — but their readers are live for script runs, old saves and tests (detailed per finding below). `crit_v1` and `supporters_v1` escape this because their readers are map-independent (`scripts/game.gd:2181`, `scripts/bodies.gd:114-116`).

Scope/method: read-only audit of `./game`. Every `file:line` below was opened (read or grep snippet). Searches that produced a truncation at 100 matches over the whole tree (`layout_v[0-9]` over `game/`; `roads_v1|roads_rev|structure_spread_v1` over `game/`; `new_runs_` over `game/`) were re-run scoped to `scripts/`, `tests/`, `tools/`, `ui/` and only the scoped results are used as evidence for dead/unused claims. `.agent-cache/` and `session-*.md` hits in whole-tree greps were not relied on. Binary assets were not searched (text copy only); any claim that would require asset evidence is marked UNVERIFIED.

---

## L01 — `layout_v2` modifier

- **id | what:** Campaign modifier `layout_v2=true`. Reader computes `v2 = layout_v2 or v3` and uses it for the non-roads road shape (`_path_v2` vs `_path`), the v2 forest pass, hill dressing and decor patchiness.
- **where:** Stamper `scripts/game.gd:334-335`; reader `scripts/world/world_gen.gd:50,122,330-342,400`; tutorial stamp `scripts/tutorial_world.gd:11`; static `scripts/game.gd:180`.
- **evidence (search):** `layout_v2` in `scripts/` → 7 matches (tutorial_world:11; game.gd:179-180,196,334-335; world_gen:50). No other reader of the modifier key exists in `scripts/`. `get("layout_v|...` in `scripts/` → 38 matches; the only `layout_v2` reader is `world_gen.gd:50`.
- **classification:** Always stamped on new runs (game:334) but **inert on real-play run_v3 runs** (world_gen:14-18 early return). Live on script roads runs only by implication (`v5→v4→v3→v2`, world_gen:47-50), live standalone for old v2-only saves and for `tests/test_layout_v2.gd` (which generates with `{"layout_v2": true}` only, test_layout_v2:5,17-18).
- **keep / migrate / delete:** **Keep reader and keep the save key. Migrate (optional): stop stamping it when the run will be run_v3.**
- **exact change:** No reader change. Optional stamp change in `scripts/game.gd` — replace lines 334-341 with a `will_run_v3` precompute (exact code in L09, shared):
  ```gdscript
  var will_run_v3 := loaded == null and world_kind == "large" and not dev_map and not training and (new_runs_v3 or args.has("run_v3"))
  if loaded == null and not will_run_v3 and new_runs_layout_v2:
      campaign.run.modifiers["layout_v2"] = true
  ```
- **risk:** Reader deletion would regenerate every v1/v2-modifier save on the v1 road/forest stream — tower cells, POIs and explored cells would move (proven distinct at `tests/test_layout_v2.gd:21`). Stamp suppression only affects future v3 saves, whose generator never reads the key; `campaign.check_blob` accepts absent booleans (`scripts/world/campaign.gd:76-77`).
- **tests:** `tests/test_layout_v2.gd:10` (runner stays v1), `:78-86` (live v2 run), `:100-102` (save round-trip); `tests/world/validate_worlds.gd` `--layout 2` (grep:59-62). Run: `bash tests/run.sh -- --only layout_v2` (`game/CLAUDE.md:24-25`).

## L02 — `layout_v3` modifier

- **id | what:** Campaign modifier `layout_v3=true`. Implies v2. Switches non-roads river to `_river_v3`, adds a second river at 30%, elevations to `_elevations_v3`, forest to `_forest_v3` + `_hill_dressing_v3`; also gates the camp-dressing v3 archetypes (only together with `structure_spread_v1`).
- **where:** Stamper `scripts/game.gd:336-337`; reader `scripts/world/world_gen.gd:49,55,126,137-142,186-187,317-329,381`; camp dressing `scripts/camp_dressing.gd:479`; tutorial `scripts/tutorial_world.gd:11`.
- **evidence (search):** `layout_v3` in `scripts/` → 8 matches (tutorial_world:11; camp_dressing:110,417 comments + 479 code; game.gd:183,336-337; world_gen:49).
- **classification:** Same shape as L01: stamped on every new run, inert on real-play run_v3 (strip generator ignores it), live standalone for old v3 saves and `tests/test_layout_v3.gd` (`{"layout_v2":true,"layout_v3":true,"structure_spread_v1":true}`, test_layout_v3:8), and live by implication on every v4/v5 map.
- **keep / migrate / delete:** **Keep reader + key. Optional stamp migrate identical to L01** (`not will_run_v3` guard on game:336).
- **exact change:** As L01; no other code change. Do **not** delete the `v3` branches at world_gen:126/137/186/317 — v3-only saves regenerate through them (test_layout_v3:54-62 proves v3-off byte-identity at 64×64, which is exactly the property deletion would break).
- **risk:** Deleting the v3 reader changes rivers/plateaus/forest for every save carrying `layout_v3` without `layout_v4`/`layout_v5`. Camp-dressing note: on road camps the v3 branch is already forced to the road spec (`scripts/camp_dressing.gd:482-484`), and strip camps always take the road path (`scripts/enemy_camps.gd:49`), so the L01-group stamp suppression does not change v3 camp art.
- **tests:** `tests/test_layout_v3.gd:47,54-62,86-103`; `tests/test_world_v4.gd:11,94-99` (v4=false preserves v3 bytes). Run: `bash tests/run.sh -- --only layout_v3,world_v4`.

## L03 — `layout_v4` modifier

- **id | what:** Campaign modifier `layout_v4=true`. Implies v3+v2. Switches rivers to `_river_v4` (also on roads maps, world_gen:90,95), elevations to composite L/U/stepped `_elevations_v4`, forest to `_forest_v4`, upper-tier tiles/stairs, and camp dressing to `v4_camp_spec` (non-road camps only; road camps force it anyway).
- **where:** Stamper `scripts/game.gd:338-339`; reader `scripts/world/world_gen.gd:48,90-97,132-136,184-185,260-265,283-284,304-316,381`; camp dressing `scripts/camp_dressing.gd:478,485-487,500`; tutorial `scripts/tutorial_world.gd:11`.
- **evidence (search):** `layout_v4` in `scripts/` → 8 matches (tutorial_world:11; game.gd:186,338-339; camp_dressing:175,436 comments + 478 code; world_gen:48).
- **classification:** Stamped on every new run, inert on real-play run_v3 generation, **live on every script roads run** because v5 implies v4 (world_gen:48) and roads rivers are always `_river_v4` (world_gen:90). Live standalone for old v4 saves. This is the only layout version that is live on the current script-play default path.
- **keep / migrate / delete:** **Keep reader + key + stamp on non-v3 runs. Optional stamp migrate on run_v3 as L01.**
- **exact change:** As L01 (`not will_run_v3` guard on game:338). Nothing else: `tests/test_world_v4.gd:102-103` proves `layout_v4` alone implies v2+v3, so the three stamps could collapse to one `layout_v4` stamp on non-v3 runs — but that would change the saved modifier set of future saves; only do it together with the L09 stamp migrate and accept the save-byte change.
- **risk:** Deleting v4 reader branches breaks byte-identity for all v4/v5 saves (test_world_v4:96-99,214-215 hash/river/plateau equality). Stamp suppression on run_v3: LOW (see L02 camp-dressing reasoning).
- **tests:** `tests/test_world_v4.gd:85,94-103,151-164,210-215`; `tests/test_roads_v1.gd:8` (MODIFIERS include layout_v4). Run: `bash tests/run.sh -- --only world_v4,roads_v1`.

## L04 — `layout_v5` modifier (three different keys share the name)

- **id | what:** (a) Campaign modifier `layout_v5` (generator input); (b) generated-map key `result["layout_v5"]`; (c) road-net key `net["layout_v5"]` and per-POI key `poi["layout_v5"]`. Effect: size-growing generation (64→128 step 2, world_spread SCALE 1.15), castle ring, camp spacing/fit checks, spread content placement, road-facing structure/merchant yaw.
- **where:** Modifier stamp `scripts/game.gd:360` (inside roads block only); generator branch `scripts/world/world_gen.gd:19-28,38,47,73-74,84-85,101-108,235-239,373,420`; net stamp `scripts/world/world_spread.gd:61`, poi stamp `:181`; map-key readers `scripts/merchants.gd:1073`, `scripts/structure_dressing.gd:67`; net-key reader `scripts/world/road_net.gd:180`.
- **evidence (search):** `layout_v5` in `scripts/` → 12 matches (listed in where). `new_runs_layout_v5|fresh_layout_v5` in `tools/` → **0 matches** (no tool sets the static; tools pass the modifier dict directly, e.g. `tools/compound_radius_bench.gd:6` MODIFIERS, read via grep).
- **classification:** **Never stamped on real-play runs** (roads block skipped when run_v3 fires, game:354-360). Always on for script roads runs (default static true, game:188). Forced side effect: `WorldGen.generate` with `layout_v5` **overwrites** `roads_v1=true, roads_rev=3` in its private flags copy (world_gen:23-24) — a v5+rev1/2 combination is unreachable through `generate()`. Old v5 saves regenerate by re-deriving the smallest fitting size from the seed, ignoring the saved size as the start point (world_gen:21-27).
- **keep / migrate / delete:** **Keep all three keys and readers.**
- **exact change:** No code change. Documentation-only: `docs/DECISIONS.md:2983` says "spacing ×1.5" but `scripts/world/world_spread.gd:8` sets `SCALE := 1.15` (comment at :5-7 records the shrink from ×1.5). Change DECISIONS:2983 `×1.5` → `×1.15`. Do not rename the map/net/poi keys — `merchants.gd:1073` and `structure_dressing.gd:67` read them off generated data, not off the save.
- **risk:** Deleting the modifier reader breaks every v5 save (map size, camp cells, POI cells all move). Deleting the poi/net keys breaks stall/structure yaw only (visual, but byte-visible in tests: test_world_spread:38-41).
- **tests:** `tests/test_world_spread.gd:10-15` (v5=false preserves every other layout), `:18-26` (grown-size regeneration), `:27-51` (live opt-in + save/bootstrap). Run: `bash tests/run.sh -- --only world_spread`.

## L05 — `roads_v1` modifier (generation input)

- **id | what:** Campaign modifier `roads_v1=true`. Generation input only: selects `RoadNet` generation, road content placement, 64×64-only constraint, and is a validity prerequisite for `roads_rev`.
- **where:** Stamps `scripts/game.gd:358`, `scripts/tutorial_world.gd:10`, forced merge `scripts/world/world_gen.gd:24`; readers `scripts/world/world_gen.gd:57-58`, `scripts/world/world_runtime.gd:48`, `scripts/world/campaign.gd:71`, `scripts/save_system.gd:116`, `scripts/save_codec.gd:99,136,578`.
- **evidence (search):** `get("layout_v|get("roads_|...` in `scripts/` → 38 matches; modifier readers of `roads_v1` are exactly the lines in *where* (world_runtime:48 is the only runtime-size reader).
- **classification:** Absent on real-play run_v3 runs (never stamped, game:354-355 guard) — yet run_v3 saves are treated as roads saves by the codec (`save_codec.gd:99,136`: `run_v3 == true` counts as roads_v1 for artifact/camp validation). Live on script roads runs and tutorial; live for every pre-v3 roads save.
- **keep / migrate / delete:** **Keep.**
- **exact change:** None. Retain game:358 stamp and world_gen:57 reader verbatim. Note the asymmetry to preserve: `campaign.check_blob` requires `roads_v1 == true` before `roads_rev` is legal (campaign:70-72), so a run_v3 save carrying a stray `roads_rev` without `roads_v1` is rejected as damaged — that is current, correct behaviour; do not "fix" it by relaxing the check without a save migration (see L07).
- **risk:** Deleting the modifier key breaks `check_blob` for every roads save and the rev-inference entry condition (save_system:116).
- **tests:** `tests/test_roads_v1.gd:8,26-31`; `tests/test_roads_legacy_saves.gd:20-31` (rev validity incl. invalid values rejected).

## L06 — `camps.roads_v1` derived flag (not a modifier, not saved)

- **id | what:** `var roads_v1 := game.map.has("road_net")` at camp-system construction. Gates the entire roads director (camp ownership, waves, economy branch, HUD fronts) vs the legacy five-wave single-path flow.
- **where:** Definition `scripts/enemy_camps.gd:17,33`; strip adapter always attaches `road_net` `scripts/world/world_gen.gd:17` + `scripts/world/strip_net.gd:14-63`; ~40 consumer sites in `scripts/game.gd` (grep `camps.roads_v1` in scripts: e.g. game.gd:389,428,1100,1242,1521), `scripts/world/campaign.gd:22`, `scripts/world/front_markers.gd:65,94,127`, `ui/hud.gd:836-867` (grep).
- **evidence (search):** `layout_v[0-9]|structure_spread|roads_v1|roads_rev|compact_world` in `scripts/` → 158 matches; the derived-flag definitions are enemy_camps:17,33 only (a `var roads_v1` declaration search finds no second definition — the other hits are reads).
- **classification:** **True on every run_v3 map** (strip_net fabricates a `road_net`), true on roads maps, false only on classic and flagless large maps. This is why "roads_v1 off" does **not** mean old flow on v3: the director, front markers and roads economy all run on strip maps through the adapter.
- **keep / migrate / delete:** **Keep.**
- **exact change:** None. Do not rename to `is_v3_or_roads` — 158-site blast radius for zero behaviour gain, and the name correctly describes the mechanism (presence of `road_net`).
- **risk:** Any change here re-routes wave ownership for one of the three map families. The strip adapter contract is pinned by `tests/test_strip_gen.gd:25-33` (WorldGen branch == direct StripGen minus adapter).
- **tests:** `tests/test_strip_gen.gd:144-176` (live v3 rebuild), `tests/test_roads_v1.gd:31-37`.

## L07 — `roads_rev` values 3 / 2 / 1 / missing-0, plus inference

- **id | what:** Integer modifier `roads_rev` ∈ {1,2,3} or absent. 1 = small compound (r=5, reveal 10.5); 2 = Stage E (adds watchtower/forge content + Stage-E structure gate); 3 = castle approaches painted after terrain. Absent/0 = pre-flag legacy resolution.
- **where:** Constants `scripts/world/world_rules.gd:10-12`; config split `:15-18` (rev<1 merges `roads_legacy`: compound 7, reveal 12 — `data/world_v1.json:116-120`; rev≥1 uses `roads`: r5/10.5 — `data/world_v1.json:70-80`); stamp rev3 `scripts/game.gd:359` + tutorial `scripts/tutorial_world.gd:10`; approaches gate `scripts/world/world_gen.gd:401-406`; content filter `scripts/world/road_net.gd:294-299` + `data/structures_v1.json:53,64` (`roads_min_revision: 2` on watchtower/forge); Stage-E gate `scripts/structures.gd:27-29`; validation `scripts/world/campaign.gd:70-72`; inference `scripts/save_system.gd:109-142` (merchant-cell distance vs legacy radius → rev1, structure-count > old → rev2, else stays absent); load-time use `scripts/save_system.gd:181-182`, `scripts/save_codec.gd:449-454`.
- **evidence (search):** `roads_rev|ROADS_SMALL_COMPOUND|ROADS_STAGE_E|ROADS_APPROACH` in `scripts/` → **22 matches**, all accounted for above. Key negatives: rev is forced to 0 when `roads_v1` is false (`world_gen.gd:58`); strip_net hardcodes rev3 config for footprints (`scripts/world/strip_net.gd:68`), so rev is inert on run_v3 maps.
- **classification:** Rev3 = only value stamped today (game:359, tutorial, v5 forced merge world_gen:24). Rev2 = reachable only from tagged rev2 saves and inferred pre-flag Stage-E saves. Rev1 = reachable only from tagged/inferred small-compound saves. Missing = v13-era saves and any roads save where inference guards bail (save_system:120-132: non-large world, missing castle merchant, or castle merchant outside the old square → return unchanged, still absent). **No value is dead.**
- **keep / migrate / delete:** **Keep all values, the validator range, and the inference.**
- **exact change:** None. If a future cleanup wants rev1/2 gone, the only safe migration is: at load, rewrite rev1/2 saves to rev3 **and** relocate/revalidate every tower, POI decision, merchant cell and explored cell against the rev3 regeneration — `check_map` (save_codec:449-454) proves merchant anchors are the canary for exactly this, and the frozen hashes in `tests/test_roads_legacy_saves.gd:9-14` show rev0≠rev1≠rev2 maps differ. That migration does not exist; do not delete readers without it.
- **risk:** Highest in this audit: rev0/1/2 maps are byte-frozen by real saved games (`tests/fixtures/roads_legacy/pre-stage-e-v13.json`, `...-v14.json` — glob confirmed both files exist). Rev2 vs rev3 differ by approach cells only (test_roads_v1 approaches section compares masks), rev1 vs rev2 differ by compound/content set.
- **tests:** `tests/test_roads_legacy_saves.gd:9-14,20-31,48-65,73-106` (frozen hashes per revision, invalid rev rejected, inference + anchor proof). Run: `bash tests/run.sh -- --only roads_legacy`.

## L08 — `director_interim_layout` (adjacent modifier, included because roads saves need it)

- **id | what:** Boolean injected at restore for pre-v14 roads saves; selects interim camp placement (`_place_interim_camps`) instead of the seeded director camps, and is erased on the next map travel.
- **where:** Injection `scripts/save_codec.gd:578-579`; reader `scripts/world/world_gen.gd:67`, `scripts/world/road_net.gd:122-124,146-165`; erase `scripts/game.gd:1371`.
- **evidence (search):** `director_interim_layout` in `scripts/` → 3 matches (the three sites above). No stamper in `scripts/game.gd` new-run code.
- **classification:** Old-save-only (v13 fixture path). Never stamped for new runs.
- **keep / migrate / delete:** **Keep.**
- **exact change:** None.
- **risk:** Removing it regenerates v13 saves with director camps — camp count/positions change (test expects 7 camps and consumed-wave replay, test_roads_legacy_saves:104-106).
- **tests:** `tests/test_roads_legacy_saves.gd:99-106`.

## L09 — `structure_spread_v1` modifier (and the shared L01 stamp migrate)

- **id | what:** Boolean modifier. Non-roads: reserves a 3×3 clearing envelope per region anchor before forest placement (world_gen), forces 3×3 structure footprints + `dressing_version=2` on POIs. Camp dressing: gates variant layouts and (with layout_v3/v4) archetype silhouettes on non-road camps.
- **where:** Stamper `scripts/game.gd:340-341`; readers `scripts/world/world_gen.gd:245,1968-1969,2017` (2017 via grep: `poi["dressing_version"] = 2`), `scripts/camp_dressing.gd:477-480,489,500`; dressing consumer `scripts/structure_dressing.gd:35-39,70`.
- **evidence (search):** `structure_spread_v1` in `scripts/` → 5 matches (camp_dressing:35 comment,477; game:341; world_gen:245,1968). Binding decision: `docs/DECISIONS.md:1749-1758` (flagless saves keep original footprint/POI/camp layout; "layout_v2 alone does not open spread").
- **classification:** Stamped on every new run; **inert on real-play run_v3** (strip map has `pois=[]`, so world_gen:245/1968 never run; camp dressing takes the forced road branch camp_dressing:482-484). Live on script non-roads and roads runs; live for old saves. Tutorial deliberately omits it (`scripts/tutorial_world.gd:10-11`) — tutorial structures use dressing_version 1.
- **keep / migrate / delete:** **Keep reader + key forever (save regeneration). Migrate (optional): include in the L01 stamp suppression.**
- **exact change:** Shared replacement for `scripts/game.gd:334-341` (covers L01/L02/L03/L09 stamps):
  ```gdscript
  var will_run_v3 := loaded == null and world_kind == "large" and not dev_map and not training and (new_runs_v3 or args.has("run_v3"))
  if loaded == null and not will_run_v3 and new_runs_layout_v2:
      campaign.run.modifiers["layout_v2"] = true
  if loaded == null and not will_run_v3 and new_runs_layout_v3:
      campaign.run.modifiers["layout_v3"] = true
  if loaded == null and not will_run_v3 and new_runs_layout_v4:
      campaign.run.modifiers["layout_v4"] = true
  if loaded == null and not will_run_v3 and new_runs_structure_spread:
      campaign.run.modifiers["structure_spread_v1"] = true
  ```
  (crit/supporters stamps at game:342-345 stay unconditional — they are live on v3, L13/L19.)
- **risk:** Stamp suppression: LOW for future v3 saves (readers unreachable, see L02). Reader deletion: HIGH — footprints, buildable reservations and POI cells change for every spread save; `dressing_version=2` is regenerated into POIs (world_gen:2017) and read back by structure_dressing:36,70, so the key is load-bearing in generated data even within one session.
- **tests:** `tests/test_camp_spread.gd` (grep: fresh_layout_v2+fresh_structure_spread live pair), `tests/test_layout_v3.gd:86-98`, `tests/test_world_v4.gd:10-12` (V2/V3/V4 dicts all carry spread — note V2 in tests bundles spread although DECISIONS:1758 says layout_v2 alone must not open it; the game stamps them independently, tests bundle them).

## L10 — `run_v3` modifier

- **id | what:** Boolean campaign modifier. `RunV3.active(game)` / `RunV3.enabled(run)` is the single gate for the whole v3 ruleset: strip maps, faith-tree unlocks, bazaar, events, salvage, seals, tiers.
- **where:** Gate `scripts/run_v3.gd:20-25`; stamp `scripts/game.gd:346-353`; generator branch `scripts/world/world_gen.gd:14-18`; unlock branch `scripts/game.gd:398-401`; merchants bypass `scripts/merchants.gd:234-235,314-317` (grep/read); validation `scripts/world/campaign.gd:73-75` (`v3_map` dict legal only when `run_v3` true); codec roads-equivalence `scripts/save_codec.gd:99,136`.
- **evidence (search):** `run_v3` in `scripts/game.gd` (grep via new_runs search): stamp at 347, static at 225. Whole-game grep truncated at 100 — not used for any dead claim about this flag; the gate definition (run_v3.gd:24-25) is the complete reader contract for the modifier key (`modifiers.get("run_v3", false)` in scripts appears at run_v3:25, campaign:75, save_codec:99/135, world_gen:14 per the 38-match modifier-reader search).
- **classification:** **Always on for real-play new runs** (static default true off-script, game:225; DECISIONS:3002-3005 binding: v3 rules apply only to runs carrying the modifier, flagless saves/tests keep old rules). Off by default in `--script` processes unless the caller sets the static or passes `--run_v3` (game:346). Absent on every old save → old flow preserved.
- **keep / migrate / delete:** **Keep. Fix one stale doc line.**
- **exact change:** No code change. `docs/DECISIONS.md:3016` ("`new_runs_v3` closed until work packages are playable; opened with `--run_v3`") is superseded by `scripts/game.gd:222-225` ("ON for real play since 2026-12-08"). Replace DECISIONS:3016 with: "`game.gd new_runs_v3` is on for real play since 2026-12-08 (default true when `--script` is absent); script processes keep the old flow unless they set it or pass `--run_v3`."
- **risk:** Deleting the modifier or defaulting it differently re-routes every save generation (strip vs large world) — the highest-risk change in this audit alongside L07. The `--script` asymmetry is load-bearing for every tool/test default (L16/L17).
- **tests:** `tests/test_strip_gen.gd:14-18` (run_v3=false byte-identical), `:21-33` (routing + adapter), `:144-176` (live rebuilds); `tests/test_run_v3_live.gd` exists (grep: v3_map_modifier usage :19,46).

## L11 — `v3_map.gen` (strip generator revision 1 / 2 / 3)

- **id | what:** Sub-key `gen` inside the `v3_map` modifier dict. 1 (or absent): straight canal river, full-canvas tiles/decor. 2: meandering river (`gen >= 2`). ≥3: strip+2 tiles only, decor in strip+1, extra groves, detour barriers; also suppresses the castle start-disk reveal.
- **where:** Stamp `"gen": 3` `scripts/game.gd:1439` (in `v3_map_modifier`, used at :353,:378,:1362); reader `scripts/world/strip_gen.gd:67-74,159,215,235,245-247,260,318`, config `data/map_v3.json:88-97`; reveal interaction `scripts/world/world_runtime.gd:69-72`; DECISIONS `docs/DECISIONS.md:3127,3135-3145`.
- **evidence (search):** `v3_req.get("gen"|gen3|gen >=|"gen":` in `scripts/` → relevant hits only strip_gen:71-73,159,215,235,245-246 + game:1439 (remaining hits are unrelated combat `ctx.gen`). `"gen": 2` in `scripts/` → **0 matches** (no production stamper sets 2). `"gen":` in `tools/*.gd` → 3 matches: `tools/strip_gen_probe.gd:25` (parameterised `--gen`, read :14-17) + 2 unrelated `ctx.gen` dicts.
- **classification:** Gen3 = every new v3 map (game:1439) and every next-map travel (game:1362). Gen2 = old saves from the gen2 window + `tools/strip_gen_probe.gd --gen 2` + test_strip_gen:141-142. Gen1/absent = pre-gen v3 saves + every hand-built `v3_map` dict without `gen` (tools/balance_calc dump, meta_backdrop backdrop at `ui/meta_backdrop.gd:126-133` — the menu backdrop is a gen1 map; intent UNVERIFIED, no comment states it).
- **keep / migrate / delete:** **Keep all three readers. Stamp stays 3.**
- **exact change:** None. Note `gen` is unvalidated: `campaign.check_blob` only requires `v3_map` to be a Dictionary (campaign:73-75), and strip_gen does `int(v3_req.get("gen", 1))` (strip_gen:71) — `gen: 99` would behave as gen3, `gen: 0`/negative as gen1. That leniency is worth keeping for save tolerance; do not tighten it without a migration.
- **risk:** Deleting gen1/gen2 branches regenerates old v3 saves on gen3 (tile count 2304→1056 per DECISIONS:3135-3139; test_strip_gen:141-142 pins gen2 full canvas). Explored-cell saves would reference cells with no tiles.
- **tests:** `tests/test_strip_gen.gd:94-142` (gen3 bounds/barriers, gen2 canvas).

## L12 — Map templates (strip topologies, explicit request, aliases, `proc`)

- **id | what:** `v3_map.template` request string resolved by `_resolve_template`: explicit known name → itself; alias → canonical; else seeded pick `posmod(seed + 2*(idx-1), n)` over `data/map_v3.json` templates `[snake, spiral, straight_bend, fork, proc]`. Templates drive road topology builders for normal, boss-1camp and boss-2entry maps.
- **where:** Data `data/map_v3.json:20-31`; resolver `scripts/world/strip_gen.gd:51,411-425`; topology matches `:447-546` (normal), `:578-600` (boss), `:644-664` (boss two-entry); seed includes template `:60`; production stamper `scripts/game.gd:1425-1440` (**never sets `template`**); backdrop `ui/meta_backdrop.gd:126-133` (also no template).
- **evidence (search):** `"template":` in `tests/` → 3 matches (`test_strip_gen.gd:39,50` + 1 unrelated python dict). `"template":` in `scripts/` → 1 match (strip_gen:366 output field). `"template":` in `tools/*.gd` → 1 match (`dump_strip_geometry.gd:50`, reads output template). `long-straight|long_straight` in `scripts/` → **0**; in `tools/` → **0**; in `tests/` → 2 (`test_strip_gen.gd:50-51`). Alias keys exist only in `data/map_v3.json:27-31`.
- **classification:** Seeded pick = the only production path (game v3_map_modifier omits `template`; resolver:424-425). Explicit template = test/tool-only forcing mechanism. Aliases = test-only (one check). **No production caller found that sets `template` or any alias** — dead for players, alive for tests. Sub-case: in boss two-entry topology there is no `proc` match arm (strip_gen:644-664 falls through to the fork arm), so a seeded `proc` boss-2entry map uses fork parameters with a different RNG stream (seed hash includes template, :60) — distinct map, collapsed semantics.
- **keep / migrate / delete:** **Keep seeded pick + explicit branch + all five topology arms. Aliases: delete-with-migration (optional, low value present).**
- **exact change (aliases only):**
  1. `data/map_v3.json`: delete the `template_aliases` block (lines 27-31).
  2. `scripts/world/strip_gen.gd`: in `_resolve_template`, delete lines 413-416 (`var aliases...` through the `if aliases.has(clean)` remap), keeping:
     ```gdscript
     var clean := requested.strip_edges().to_lower()
     if clean != "" and clean in templates:
         return clean
     ```
  3. `tests/test_strip_gen.gd:50-51`: replace the alias check with an unknown-template fallthrough check:
     ```gdscript
     var unknown_map := StripGen.generate(11, {"run_v3": true, "v3_map": {"kind": "normal", "template": "long-straight-plus-sharp-bend"}}, 1)
     t.check(str(unknown_map.v3.template) != "long-straight-plus-sharp-bend", "unknown template falls through to the seeded pick")
     ```
  4. Migration for a hypothetical saved `v3_map.template` alias (no production stamper found, so this is belt-and-braces): in `SaveSystem.restore_run` (`scripts/save_system.gd:109-142`), after `var modifiers` is taken, normalise:
     ```gdscript
     var vm = modifiers.get("v3_map", {})
     if vm is Dictionary and vm.has("template"):
         var alias_map := {"long-straight-plus-sharp-bend": "straight_bend", "long_straight_bend": "straight_bend", "long_straight_plus_sharp_bend": "straight_bend"}
         if alias_map.has(str(vm.template)): vm["template"] = alias_map[str(vm.template)]
     ```
- **risk:** Without step 4, a save (if one exists outside production stampers — UNVERIFIED for player disks) carrying an alias template would regenerate on the seeded pick instead of `straight_bend`. With step 4: LOW. Deleting the explicit branch instead would break `test_strip_gen.gd:37-48` wholesale — not recommended.
- **tests:** `tests/test_strip_gen.gd:35-66` (all templates × kinds, determinism, non-repetition); `tests/world/validate_strip.gd:62` (non-repetition, grep).

## L13 — Crit (`crit_v1` modifier, `crit_on`, `scripts/crit.gd`)

- **id | what:** Per-run combat switch. `crit_v1` modifier → `game.crit_on` (in `sync_build`) → `Crit.enabled(game)`. One roll per attack, snapshot in ctx, native-only unless `graft_crit`.
- **where:** Stamp `scripts/game.gd:342-343`; switch read `scripts/game.gd:2181` (called from `_ready` :405 and on load `scripts/save_system.gd:525,621`); gate `scripts/crit.gd:28-29,57-58`; consumers `scripts/tower.gd:503,599-602`, `scripts/combat.gd:277,295,637`, `scripts/combat_statuses.gd:151,237,289,733` (grep lines); Python twin `rules/python/crit.py:34-35` + `rules/python/sim.py:329` (`crit_on=False` default).
- **evidence (search):** `crit_v1|crit_on|new_runs_crit|Crit\.` in `scripts/` → 28 matches, all accounted for above. Contract stated at `scripts/crit.gd:18` ("New runs only (campaign modifier crit_v1)").
- **classification:** **Live on real-play new runs including run_v3** (stamped at game:342 before the run_v3 block; `sync_build` is map-agnostic). Off for flagless old saves (`crit_on` stays false; rolls return `{}` crit.gd:57-58, hit multipliers return 1.0). Off in the test runner by default (L17); `tests/test_crit_v3.gd:42` sets `g.campaign... crit_on = true` **directly**, bypassing both static and modifier — so the modifier path itself is covered by `test_review_fixes` player-defaults instead (grep: fresh_crit=true :180).
- **keep / migrate / delete:** **Keep modifier, switch, runtime and Python twin.**
- **exact change:** None. Do not "migrate" old saves by forcing `crit_v1` at load: crits consume `crit_serial` per tower (saved/restored at `scripts/save_system.gd:612`, `scripts/game.gd` serialize :48) and change damage outcomes mid-run; that is a balance change to in-progress saves, not a format migration. If the static is ever retired (L16), replace the stamp with unconditional `campaign.run.modifiers["crit_v1"] = true` for `loaded == null` and give the runner an explicit modifier-erase hook instead.
- **risk:** LOW to keep. Deleting the switch would re-roll every crit run's damage (frozen fixtures in test_crit_v3 assert exact roll-once/snapshot semantics).
- **tests:** `tests/test_crit_v3.gd:1-6,36-60` (roll-once, eligibility); `tests/python/test_crit_v3.py` exists (grep: run.sh:63; `sim.py:329` default off). Run: `bash tests/run.sh -- --only crit_v3` + `bash tests/python/run.sh`.

## L14 — Merchants v2, run-level bool (`merchants.v2`)

- **id | what:** Run-scoped boolean on the Merchants object (not a campaign modifier). When true, newly discovered travelling merchants are V2 merchants (`_v2_merchant`); when false, V1 archetype stock. Persisted inside the merchants blob, not in `campaign.run.modifiers`.
- **where:** Field `scripts/merchants.gd:15-19`; stamp `scripts/game.gd:410` (`training or loaded == null and new_runs_merchants_v2`); sole creation site `scripts/merchants.gd:242-243` inside `discover()`; run_v3 bypass `scripts/merchants.gd:234-235`; serialize/restore `:1121,1134`; map-travel carry `scripts/game.gd:1666-1669`.
- **evidence (search):** `_v2_merchant\(` in `scripts/` → 2 matches (call :243, definition :254). `merchants\.v2|\.v2 =|var v2` in `scripts/` → 10 matches (game:410 stamp, game:1666-1669 carry, merchants:18 field; rest unrelated locals). Binding decision `docs/DECISIONS.md:1400-1407`.
- **classification:** Live on non-v3 new runs (script roads runs, tutorial forced true) and restored on loaded v2 saves (restore overwrites the stamp, merchants:1134 — game:410 comment "a save restores its own flag" is accurate because `save_system.gd:628` calls `merchants.restore` after setup). **Dead on run_v3:** `discover()` returns immediately (merchants:234), strip maps have `pois=[]` (`scripts/world/strip_gen.gd:404`), and castle stock is always the V1 shelf (`refresh_castle`→`_stock`, merchants:66-68,87-106) regardless of the bool. Also dead on classic maps (`discover()` requires `world_rt != null`, merchants:236-237). `tests/test_review_fixes.gd:206-207` asserts only the bool is true on a v3 run, not that any v2 merchant exists.
- **keep / migrate / delete:** **Keep field, save format and non-v3 behaviour. Migrate the stamp: do not set it on run_v3 runs.**
- **exact change:** `scripts/game.gd:410` replace with:
  ```gdscript
  merchants.v2 = training or (loaded == null and new_runs_merchants_v2 and not campaign.run.modifiers.get("run_v3", false))
  ```
  And update `tests/test_review_fixes.gd:206` assertion from `g.merchants.v2` to `not g.merchants.v2` for the v3 player-defaults game (or drop that conjunct). No save-format change: old v3 saves already persisted `v2=true` in their merchants blob; `restore` (merchants:1134) will still read it and `discover()` will still ignore it on v3 — harmless.
- **risk:** LOW. The bool gates exactly one call site (merchants:242); on v3 that site is unreachable by two independent guards. Risk if not migrated: future readers may assume `merchants.v2 == true` implies V2 merchants exist on v3 (already the case in test_review_fixes:206).
- **tests:** `tests/test_vn3_merchants_v2.gd:31-36` (fresh_merchants_v2 → `ms.v2`), `tests/test_merchants.gd` (V1 default path), `tests/test_review_fixes.gd:172-202,205-207` (player defaults; needs the assertion update above).

## L15 — Merchants v2, per-merchant/per-offer `v2` dicts and `pending.v2` (save format)

- **id | what:** Saved-data shapes: merchant identity `m.v2 = {type, level, rarity, ...}`, offer flag `o.v2` (bool for singles, dict with seed/format for packs), escrow `pending.v2`. Validated strictly on load.
- **where:** Creation `scripts/merchants.gd:254-286`; reads `:120-125,156-167,203-210,305,406-407,648,670,712,746,761-765,838,866-867,927-928,946`; validation `:1218-1220,1241-1247,1316-1322`; codec int-schema `scripts/save_codec.gd:492-494`.
- **evidence (search):** `\bv2\b` in `scripts/merchants.gd` → 43 matches (all sites above). Validation rejects cross-shaped blobs (`offer.has("v2") and not m.has("v2")` → damaged, merchants:1241-1242).
- **classification:** Never created on run_v3 (L14). Live in saved blobs of every non-v3 v2 run; the validator branches are the load path for those saves.
- **keep / migrate / delete:** **Keep entirely.**
- **exact change:** None. Any future retirement must first migrate saved merchants byte-for-byte (DECISIONS:1400-1407 contract: flagless saves keep V1 stock; saved V2 stock/sold slots/escrow must survive) — no such migration exists today.
- **risk:** Deleting any validator branch either rejects valid v2 saves (load failure) or, if the whole check is dropped, accepts corrupt ones. The `pending.v3` branch (merchants:1304-1315) is separate and must not be conflated with `pending.v2` (:1316-1322).
- **tests:** `tests/test_vn3_merchants_v2.gd:13-20,52-57` (hand-built v2 merchant, pack seed determinism, blob + escrow round-trip).

## L16 — `new_runs_*` statics in `scripts/game.gd` (13 statics)

- **id | what:** Process-global mutable defaults consulted once per new run in `_ready` (game:334-362,396,410,415). Two have `--script`-dependent defaults; the rest default true. They are the test-runner/tool opt-out API, not player settings.
- **where:** Declarations `scripts/game.gd:180,183,186,188,189,191,197,198,203,215,218,221,225`; uses `game.gd:334-362,396,410,415`; runner producers `tests/run_all.gd:80-92`; UI reader of the v3 static `ui/meta_menu.gd:198,229,310,339,663,722,950,1404` (8 matches, grep in `ui/`).
- **evidence (search):** `new_runs_roads|new_runs_structure_spread|...|new_runs_v3` in `tools/` → 22 matches: setters in `v3_ui_shot.gd:24`, `court_shot.gd:54-55`, `build_bench.gd:86-91,97-98`, `strategy_telemetry.gd:78-81`, `strategy_bot.gd:45-48`, `meta_v3_shots.gd:30`, `pack_gif.gd:37-38`, `policy_validate.gd:25-28`, `vn3/early_craft_probe.gd:35-36`, `bench/fixed_load.gd:52` (string list), `meta/wave_kill_probe.gd:17`. `new_runs_layout_v5|fresh_layout_v5` in `tools/` → **0 matches**.
- **classification per static:**
  - `new_runs_layout_v2/v3/v4` (:180,183,186, default true): live as opt-outs for runner/build_bench/manual probes (`tests/manual/save_fixture_probe.gd:116-118` sets false). Three tool lines set them **true redundantly** (default is already true in any process): `tools/meta/wave_kill_probe.gd:17`, `tools/strategy_bot.gd:46`, `tools/strategy_telemetry.gd:79`, `tools/policy_validate.gd:26` (grep lines). Dead as setters, alive as statics.
  - `new_runs_layout_v5` (:188): live; only the runner sets it (`tests/run_all.gd:85`); no tool setter found (0 matches above).
  - `new_runs_roads` (:189): live; runner + build_bench/strategy/policy tools toggle it (build_bench:86 false → :97 conditionally true).
  - `new_runs_structure_spread` (:191): live; runner only (`run_all.gd:81`) plus manual probe (`save_fixture_probe.gd:119`, grep).
  - `new_runs_merchants_v2` (:197): live; runner (`run_all.gd:90`) sets it per fresh game; builds the L14 stamp.
  - `new_runs_all_unlocked` (:198, default `"--script" in OS.get_cmdline_args()`): live and **load-bearing for precedence**: `game.gd:396` checks `dev_map or new_runs_all_unlocked` **before** `RunV3.active` (:398), so in script processes the faith-unlocks branch is unreachable unless the caller also sets this false (court_shot:55 does; v3_ui_shot:24 sets v3=true but not this — its unlocks are `everything()`, UNVERIFIED whether intended for the shot). Comment at `tests/test_effect_fixes.gd:36` ("test games open everything; a real faith run does not") shows the project knows. See L20.
  - `new_runs_meta_rewards` (:203): live; consumed at game:415 (`meta = MetaRewards.new(...) if new_runs_meta_rewards and not training`). Runner default false (run_all:70,92).
  - `new_runs_crit` (:215): live; sole consumer is the stamp at game:342. Only setters: runner (run_all:87) and manual probe (grep:122).
  - `new_runs_supporters` (:218): live; stamp game:345; tools set true redundantly (strategy_*:48/81, policy_validate:28 — defaults already true).
  - `new_runs_compact_world` (:221): live; stamp game:361 (see L18 guard fix).
  - `new_runs_v3` (:225, default `not OS.get_cmdline_args().has("--script")`): live; read by game:346 and by `ui/meta_menu.gd` statics for pre-run UI choice — correct there because the menu runs before any run exists; for a loaded save the transition choice correctly goes through `uses_v3_transition` → `RunV3.enabled(saved.run)` (`ui/meta_menu.gd:1393-1396`). Whether `--script` reliably appears in `OS.get_cmdline_args()` in every embedded/headless invocation is **UNVERIFIED** (no runtime probe run in this audit); every in-repo caller that cares sets the static explicitly (runner run_all:80, tools above).
- **keep / migrate / delete:** **Keep all 13 statics.** They are the only mechanism the runner/tools have to opt out of player defaults (L17). Deleting any one requires replacing its runner producer first.
- **exact change:** Delete only the five redundant `= true` setter lines (defaults already true at game:180-218): `tools/meta/wave_kill_probe.gd:17`, `tools/strategy_bot.gd:46`, `tools/strategy_telemetry.gd:79`, `tools/policy_validate.gd:26`, and the `new_runs_supporters = true` lines at `tools/strategy_bot.gd:48`, `tools/strategy_telemetry.gd:81`, `tools/policy_validate.gd:28`. No other change. Do not flip `new_runs_all_unlocked` precedence (L20).
- **risk:** Deleting statics wholesale breaks `tests/run_all.gd:80-92` (every fresh game would stamp player defaults into frozen fixtures) and the tools above. The `--script` defaults (game:198,225) are the fragile part: a caller that forgets to set statics in a script process silently gets player-default *layout* stamps but old-flow *roads* stamps — exactly the split the runner's explicit assignments exist to prevent.
- **tests:** `tests/run_all.gd:80-92` (all producers), `tests/test_review_fixes.gd:172-201` (all-true player-defaults fixture + restore), `tests/manual/save_fixture_probe.gd:116-125` (all-false fixture probe, grep lines).

## L17 — Test-runner `fresh_*` defaults in `tests/run_all.gd`

- **id | what:** Runner member vars, all false except `fresh_all_unlocked=true`, copied into the `new_runs_*` statics on every `fresh_game()`; `fresh_loop_v2` instead mutates `game.spec.waves` directly. `fresh_director()` is a save/set/restore wrapper for roads+v4+loop.
- **where:** Defaults `tests/run_all.gd:58-71`; propagation `:80-92`; loop mutation `:114-116`; `fresh_director` `:126-140`; per-file game creation `:372` (`var fresh = await fresh_game()` before `test.run` at :378).
- **evidence (search):** `fresh_(run_v3|...|all_unlocked)` in `tests/` → 152 matches. Producers that set-and-restore correctly are plentiful (e.g. test_layout_v2:78-80, test_world_v4:151-159, test_review_fixes:172-201). One non-restoring producer read in full: `tests/test_effect_fixes.gd:10-26` sets seven `fresh_* = true` (lines 11-17), calls `fresh_game(true)` (:18), finishes (:26) with no restore in its `run()`.
- **classification:** Test-only by construction. Defaults freeze every fixture on v1/flagless: no run_v3, no roads, no layouts, no spread, no crit, no supporters, no compact, no merchants-v2, no meta-rewards; fully unlocked (`fresh_all_unlocked=true`, run_all:66) so fixtures can buy any family. `fresh_layout_v4` comment (run_all:64) and `fresh_crit` comment (:69) state the freeze rationale.
- **keep / migrate / delete:** **Keep the mechanism. Migrate the runner: snapshot and restore all defaults around each test file.**
- **exact change:** In `tests/run_all.gd` `_run()`, after `await test.run(fresh, self)` (line 378) and before the `check(completed, ...)` at :379, insert a restore of the declared defaults (lines 58-71 verbatim):
  ```gdscript
  fresh_run_v3 = false
  fresh_structure_spread = false
  fresh_layout_v2 = false
  fresh_layout_v3 = false
  fresh_roads = false
  fresh_layout_v5 = false
  fresh_layout_v4 = false
  fresh_merchants_v2 = false
  fresh_all_unlocked = true
  fresh_supporters = false
  fresh_compact_world = false
  fresh_crit = false
  fresh_meta_rewards = false
  fresh_loop_v2 = false
  ```
  Rationale: per-file games are created from the *current* vars at :372, so a non-restoring test file (test_effect_fixes pattern above) leaks its values into the next file's initial `fresh_game()`. Whether that leak currently changes any outcome is **UNVERIFIED** (no suite run in this audit; DECISIONS:2774 records a green full suite at an earlier revision) — the restore makes the question moot either way. Note `fresh_director()` (:126-140) already save/restores its four vars and needs no change; it deliberately does not touch layout_v5/spread (test_world_spread:27-29 sets fresh_layout_v5 around its own `fresh_director()` call and restores after).
- **risk:** LOW. The restore only reasserts the declared defaults between files; tests that set vars mid-file and restore themselves (majority pattern) are unaffected.
- **tests:** Full suite `bash tests/run.sh` (`game/CLAUDE.md:24-25`: real total is the last `N/M checks passed` line); targeted: `--only effect_fixes,layout_v2`.

## L18 — `compact_world_v1` / `new_runs_compact_world`

- **id | what:** Boolean modifier selecting 52×52 instead of 64×64 large world (data `compact_size`, `data/world_v1.json:5`).
- **where:** Static `scripts/game.gd:221`; stamp `:361-362`; sole consumer `scripts/world/world_runtime.gd:47,49-50` (`default_size = compact ? 52 : cfg.size`, but `size = cfg.size if roads else (world_size if world_size > 0 else default_size)`).
- **evidence (search):** `supporters_v1|compact_world_v1|crit_v1` in `scripts/` → 11 matches: compact reader is world_runtime:47 only; stamps at game:362 only. Binding decision `docs/DECISIONS.md:2261-2264`.
- **classification:** **Never stamped on real-play runs** (run_v3 guard, game:361) and never on script roads runs (roads guard). The stamp fires only when roads and run_v3 are both absent — runner-default games, build_bench-style roads-off cases, and (uselessly) classic/explicit-size runs where world_runtime:50 ignores `default_size` because `world_size > 0` or there is no world_runtime at all (classic path game:637). Live consumer path = large world, `world_size == 0`, no roads, no run_v3.
- **keep / migrate / delete:** **Keep reader + modifier. Migrate the stamp guard to match the sole consumer.**
- **exact change:** `scripts/game.gd:361` replace the condition with:
  ```gdscript
  if loaded == null and new_runs_compact_world and world_kind == "large" and world_size == 0 and not campaign.run.modifiers.has("roads_v1") and not campaign.run.modifiers.has("run_v3"):
  ```
- **risk:** LOW. Saves already stamped compact on classic/explicit-size runs keep the bool either way (absent booleans are legal, campaign:76-77; present booleans are ignored by those paths). Live 52×52 tests (test_layout_v3:89,98 expects `Vector2i(52,52)` with compact on, roads off, size 0) still stamp.
- **tests:** `tests/test_layout_v3.gd:86-98`; `tests/test_world_v4.gd:151-159` (compact live game).

## L19 — `supporters_v1` / `new_runs_supporters`

- **id | what:** Boolean modifier gating supporter bodies in random pools (merchants/packs/rewards).
- **where:** Static `scripts/game.gd:218`; stamp `:344-345`; sole reader `scripts/bodies.gd:112-116` (`pool_ids`: supporters only if modifier present, else `attacker_ids()`).
- **evidence (search):** `supporters_v1|compact_world_v1|crit_v1` in `scripts/` → 11 matches (supporters reader: bodies:115 only). `new_runs_supporters|supporters_v1` in `tests/` → 8 matches (`test_support_system.gd:494-515` toggles the modifier directly and asserts shelf composition; `test_bot_front_coverage.gd:18` stamps it; runner :88).
- **classification:** **Live on real-play runs including run_v3** (stamp before run_v3 block; reader is map-independent). Off for flagless old saves and runner fixtures by default.
- **keep / migrate / delete:** **Keep.**
- **exact change:** None. (The redundant tool setters are listed in L16.)
- **risk:** Deleting the reader would put supporter bodies into every old save's regenerated offers (bodies:112-113 states this is exactly what the modifier prevents).
- **tests:** `tests/test_support_system.gd:494-515`; `tests/test_water_rework.gd:239-241` (fresh_supporters toggle).

## L20 — `new_runs_all_unlocked` precedence and `new_runs_meta_rewards`

- **id | what:** Two statics whose *interaction* with run_v3 ordering matters more than either alone. (a) all_unlocked short-circuits the faith-tree unlock branch on v3 runs in script processes. (b) meta_rewards creates the HRP reward resolver; null in tutorial regardless.
- **where:** (a) static `scripts/game.gd:198`, branch `:392-403` (loaded → restore; training → from_account; `dev_map or new_runs_all_unlocked` → `everything()`; `RunV3.active` → faith `build_unlocks`; else from_account). (b) static `:203`, use `:415`.
- **evidence (search):** `new_runs_meta_rewards|new_runs_all_unlocked` in `ui/` → **0 matches** (no UI reads either static; meta_menu reads only `new_runs_v3`, L10/L16). Tests: `test_vn3_unlocks.gd:8,70`, `test_meta_unlocks.gd:72,122,129,136` toggle fresh_all_unlocked (grep); `test_meta_account.gd:157,259`, `test_meta_run_end.gd:25,62` toggle fresh_meta_rewards (grep).
- **classification:** (a) Real play: all_unlocked=false (no `--script`), so v3 runs get faith unlocks (game:398-399) and non-v3 runs get Grace starting unlocks (:403) — both live. Script mode: all_unlocked=true by default (:198) **and** the runner forces it (run_all:66,91), so any script-mode v3 game that does not explicitly set it false gets `everything()` instead of faith unlocks. That includes the runner's own v3 tests unless they set fresh_all_unlocked=false (test_review_fixes:183 does; test_effect_fixes instead patches `all_open` by hand at :35-36). Whether every shot/tool that sets only `new_runs_v3=true` intends `everything()` is **UNVERIFIED** per tool (court_shot sets false at :55; pack_gif sets true at :38; v3_ui_shot sets neither — grep lines).
  (b) Live on real new runs; null on tutorial (game:415 `and not training`) and on loaded tutorial-shaped runs; runner default false protects structure-option fixtures (run_all:70 comment).
- **keep / migrate / delete:** **Keep both statics and the current precedence.**
- **exact change:** Comment-only at `scripts/game.gd:396`: add `# NOTE: in --script processes new_runs_all_unlocked defaults true (see :198), so script-mode run_v3 games get everything() unless the caller sets it false — court_shot.gd does, v3_ui_shot.gd does not. Player mode (no --script) always takes the faith branch below.` No behaviour change: flipping the precedence would silently change unlocks for every script-mode v3 tool/test (bots in strategy_bot:47 rely on all-unlocked; faith-branch games need a prepared account). If the project later wants script-mode v3 tools on faith unlocks, do it per-tool (`new_runs_all_unlocked = false` next to each `new_runs_v3 = true`) after auditing each tool's account setup — not by reordering game:396-403.
- **risk:** Reordering = HIGH (breaks bot/tool assumptions wholesale). Comment-only = none.
- **tests:** `tests/test_meta_unlocks.gd`, `tests/test_vn3_unlocks.gd`, `tests/test_meta_account.gd`, `tests/test_meta_run_end.gd` (toggles above); `tests/test_review_fixes.gd:172-187` (player-defaults combination).

---

## Cross-reference: what is actually live where

**Real-play new run (no `--script`, no CLI flags):** `run_v3` + `v3_map{gen:3}` (game:346-353,1439); derived `camps.roads_v1=true` via strip_net (L06); `crit_v1` live (L13); `supporters_v1` live (L19); `new_runs_merchants_v2` stamp live as a bool but dead as behaviour (L14); `layout_v2/v3/v4` + `structure_spread_v1` stamped but inert (L01-L03,L09); `roads_v1/roads_rev/layout_v5/compact_world_v1` never stamped (L04,L05,L07,L18).

**Script new run (default statics):** roads + rev3 + layout_v5 (game:354-360, world_gen:24) with v4/v3/v2 implied (world_gen:47-50); compact suppressed by the roads guard. This is the only path family that exercises the roads generator (L04-L09) in current production code, plus the tutorial (`scripts/tutorial_world.gd:9-11`: roads rev3 + layout_v2/v3/v4, no spread, no v5).

**Old saves:** every absent-flag reader is a load path — v1/v2/v3/v4 non-roads layouts (L01-L03), rev0/1/2 + inference + interim camps (L07,L08), spread footprints (L09), flagless merchant/crit/supporter behaviour (L13-L15,L19), gen1/gen2 strip maps (L11). `docs/DECISIONS.md` is binding here (e.g. :1749-1758 spread, :2890-2893 rev3 opt-in for new runs only, :3005 run_v3 scoping, :3144 gen rule); the two stale lines found are DECISIONS:2983 (×1.5, see L04) and DECISIONS:3016 (see L10).

**Dead for everyone (found):** no flag, reader or value is fully dead. The dead items are narrower: (1) the `layout_v2/v3/v4`+`structure_spread_v1` **stamps** on run_v3 runs (L01/L02/L03/L09 optional migrate); (2) the `merchants.v2` **stamp** on run_v3 runs (L14 migrate); (3) template **aliases** in production (L12 optional delete); (4) five redundant `= true` tool setter lines (L16 delete); (5) the `compact_world_v1` stamp outside its sole consumer conditions (L18 guard migrate). Everything else classified keep is reachable by at least one of: real-play new runs, script runs, old saves, or tests.

**UNVERIFIED summary:** (a) `--script` presence in `OS.get_cmdline_args()` for every embedding (L16); (b) whether a player-disk save contains `v3_map.template`/alias or `gen` outside {1,2,3} (L11,L12) — no production stamper found in searched dirs; (c) intent of gen1 menu backdrop (L11) and of v3_ui_shot's unlock mode (L20); (d) whether the L17 fresh_* leak currently alters any test outcome (no suite run performed — this audit ran no Godot/python tests); (e) asset-side references (binary assets not searched).

REPORT COMPLETE
