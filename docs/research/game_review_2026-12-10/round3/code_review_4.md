| ID | Severity | File:line in ./game | Finding |
|---|---|---|---|
| F01 | P1 | scripts/combat.gd:1254 | Supporter crystal_chance bonus never pays out (accumulation reads unmerged op params) |
| F02 | P2 | scripts/support/support_runtime.gd:606 | Conditional "range" support bonus written to conditional row but range_add() never reads it (latent: no shipped projection emits it) |
| F03 | P2 | scripts/combat_fields.gd:133 | Conditional supporter target threading incomplete: field creation, trailing strip, and non-body period paths pass no target, so threshold bonuses silently drop there |
| F04 | P2 | scripts/tower.gd:638 | Post-attack timer adjustment recomputes period without target; with aura + conditional speed the tower attacks faster than intended |
| F05 | P2 | scripts/bazaar_v3.gd:1077 | Map-start arrivals loop dropped open-type validation; stale/legacy arrival ids from old saves would crash in _create_merchant (UNVERIFIED present in real saves) |
| F06 | P2 | scripts/bazaar_v3.gd:1197 | _normalize_showcase is defined but never called; from_blob restores showcase unnormalized and bazaar_v3 is unvalidated in save_codec |
| F07 | P2 | scripts/bazaar_v3.gd:1123 | Champion chest mega fallback can create a permanently unopenable rune/large chest |
| F08 | P2 | scripts/intro_director.gd:50 | Boss seen-sync uses an unguarded nested .get chain; malformed seen_intros crashes setup |
| F09 | P2 | scripts/bodies.gd:297 | Split mechanic unconditionally push_front(target) even if target left in_range() (UNVERIFIED reachability in shipped data) |
| F10 | P2 | tools/events_v2_build.py:317 | Version guard is dead (version=2 assigned at line 315 before the >2 check); merchant-group clause still protects the current catalogue |
| F11 | P2 | scripts/support/support_runtime.gd:302 | Grant slot children appended without the empty-op check added for the grant itself (UNVERIFIED reachability) |

Method: read game/CLAUDE.md, game/docs/CODEMAP.md and game/docs/DECISIONS.md first (DECISIONS treated as binding for deferred sub-events, status credit, and save-between-waves rules). Every diff hunk in inputs/review_fixes_part4.diff was traced into the live tree under ./game; callers, writers, save/restore paths and the Python twins were opened before any line was cited. No P0 was verified: old saves produced by this tree still load (seal_add rename aligns reader with the sole writer; showcase "free" defaults via .get; ally/support state is runtime-only and rebuilt on refresh). Findings below the table repeat id, severity, file:line, concrete scenario and suggested fix.

## Findings

### F01 — P1 — scripts/combat.gd:1254 — supporter crystal bonus never pays
Scenario: a DeathResourceContribution supporter (data/support_projections_v1.json:639-648, patch crystal_chance 0.05) covers an attacker whose host status has no native crystal_chance. The part-4 merge at scripts/combat.gd:1217 makes detection use support_params, but the payout at scripts/combat.gd:1254-1255 still accumulates float(crystal_best.op.params.crystal_chance) — 0 for such an op — so crystal_acc never reaches 1 and no stone is granted. The best-selection compare at scripts/combat.gd:1227 is also asymmetric (merged p vs unmerged crystal_best.op.params). Mana-mark hosts lose the patch even earlier: riders are only stored in apply_dot (scripts/combat_statuses.gd:280-305), while the mana_mark branch at scripts/combat_statuses.gd:98-107 discards the patched params.
Fix: keep the merged params with crystal_best (as spreads/echoes do) and accumulate/count that merged chance at lines 1254-1255; compare merged-vs-merged at line 1227. Optionally store support_params riders on non-DoT status records too, or restrict the projection to DoT hosts in data.

### F02 — P2 — scripts/support/support_runtime.gd:606 — conditional range bonus dead (latent)
Scenario: _apply_ally routes a "range" branch to the conditional row when cond is non-empty (scripts/support/support_runtime.gd:260,272-273), but range_add() at line 606 reads only the unconditional ally[tid].range, so the bonus is stored and never applied (pre-patch it was applied unconditionally). No shipped operator emits ally kind "range" today (ALLY_KINDS at scripts/support/support_data.gd:15 lists it; a search of data/support_projections_v1.json found no "kind": "range"), so this is latent until data uses it.
Fix: accumulate range on the main record (range is a static tower stat with no per-target context), or explicitly drop/document the branch in the conditional row.

### F03 — P2 — scripts/combat_fields.gd:133 — conditional support dropped on field/trail/period paths
Scenario: a threshold supporter (data/supporter_bodies_v1.json:94, hp_below 0.4) in ally mode covers a field-creating attacker. Field creation calls patch_params without target (scripts/combat_fields.gd:133) and the trailing strip does the same (scripts/combat.gd:1347, although the enemy e is in scope at line 1342), so _cond_ok(hp_below, null) is false (scripts/support/support_runtime.gd:403) and conditional extends drop — while the propagator path passes target (scripts/combat_propagators.gd:31,59) and Bodies.period honours conditional speed (scripts/bodies.gd:220). Likewise Tower.period() (scripts/tower.gd:611) and the meteor timer reset (scripts/tower.gd:675) call attack_speed() with no target although a target was just picked.
Fix: thread the event enemy into make_field/_drop_trailing_strip and pass the picked target to attack_speed() at tower.gd:611,675 (and tower.gd:1139 by the same pattern); where no target exists, the conditional bonus cannot apply by design — state that in the support header.

### F04 — P2 — scripts/tower.gd:638 — aura adjustment uses a different period than the attack used
Scenario: Bodies.step sets body_timer from period(t, target) (scripts/bodies.gd:220,242); after the attack, Tower.step subtracts Bodies.period(self) with target=null (scripts/tower.gd:638) when an aura interval < 1 (scripts/combat.gd:1765). With conditional speed s for that target, the effective timer becomes P/(1+s) − P(1−interval) instead of the intended P·interval/(1+s) (e.g. interval 0.8, s 0.5: 0.467P vs 0.533P, about 14% fast).
Fix: have Bodies.step return or store the period it used (or the picked target) and reuse it in the Tower.step adjustment at line 638.

### F05 — P2 — scripts/bazaar_v3.gd:1077 — arrivals validation dropped (stale-save crash risk, UNVERIFIED presence)
Scenario: the new arrivals loop arrives any type that is not resident/visitor (lines 1077-1079) without checking membership in _open_types() (lines 949-970). The pre-patch code substituted an available open type or skipped. With current authored data no bypass was found: tower_merchant is always open, the rune_merchant letter is resident-gated (data/events_v1.json:2020-2022), and empty merchant picks open.front() at line 1076. The risk is saved state: from_blob restores _arrivals raw (line 1207) without the LEGACY_TYPES mapping (line 15) that _migrate_v3 applies to open_merchants (line 1231); a stale arrival carrying a legacy/garbage id would reach config().professions[type] at line 980 and crash at map start (would be P0 for that save). Whether released saves contain such arrivals is UNVERIFIED.
Fix: restore the availability check (skip or substitute an open type) and map legacy ids when consuming _arrivals.

### F06 — P2 — scripts/bazaar_v3.gd:1197 — showcase normalizer never wired; bazaar blob unvalidated
Scenario: the part-4 hunk adds "free" defaulting to _normalize_showcase (lines 562-571), but that function has no call sites; from_blob duplicates the saved showcase array raw (line 1197). Save validation passes bazaar_v3 through untouched (scripts/save_codec.gd:521-522 schema has no bazaar_v3 key; pass-through at line 562). Valid old saves load fine (entries written by _add_chest at lines 1128-1131 carry the keys, and readers use .get defaults for "free"), but a malformed entry crashes later at _showcase_view entry.id (line 500) or in the _keep_letter_chests filter (line 1097).
Fix: run _showcase entries through _normalize_showcase in from_blob (skipping non-Dictionary rows), or delete the dead normalizer and validate in the save codec.

### F07 — P2 — scripts/bazaar_v3.gd:1123 — champion fallback can strand an unopenable chest
Scenario: the while loop at lines 1119-1120 downgrades mega→large→small until pack_open or small. If even small is closed for the rolled kind, the fallback forces kind=rune with chosen_size "large" for mega (line 1123) — a combination the loop just proved closed for the original kind, and rune/large may be closed while rune/small is open. _add_chest then creates a chest that buy_showcase can never open (_can_deliver returns false on !pack_open, lines 1272-1273) until the map-end filter drops paid chests.
Fix: fall back to the first open size for the fallback kind (try large, then small), defaulting to small.

### F08 — P2 — scripts/intro_director.gd:50 — unguarded seen_intros chain in boss sync
Scenario: line 50 chains game.account.data.get("seen_intros", {}).get("enemies", {}).get("boss", false) without the is-Dictionary guards used for the stored loop above it (lines 35-39) and in _save_seen (line 275). Account blob validation does not check seen_intros shape (scripts/meta/account.gd:294-298). Game-written saves always store dict-of-dicts (lines 273-280), so valid old saves load; a corrupt/foreign account file with a non-dict seen_intros.enemies crashes intro setup.
Fix: extract boss-seen through the same guarded pattern as lines 35-39.

### F09 — P2 — scripts/bodies.gd:297 — split push_front can hit an out-of-range target (UNVERIFIED reachability)
Scenario: targets.erase(target) (line 296) is a no-op if the target is absent, then push_front(target) (line 297) still inserts it as the primary split target. Attackers normally pick from in_range() (scripts/tower.gd:550-591), but the delayed echo call at scripts/bodies.gd:252-255 validates only alive/leaked, not range. Shipped split bodies never take the echo schedule (every>0 gate requires mechanic "echo" at line 246) and no custom mechanic registrations were found under scripts/, so reachability in shipped data is UNVERIFIED.
Fix: only push_front when the erase actually removed the target (or when target is in targets).

### F10 — P2 — tools/events_v2_build.py:317 — version guard dead code
Scenario: build() loads the live catalogue into data (line 284), then line 315 unconditionally sets data["version"] = 2, so the int(data.get("version", 0)) > 2 check at line 317 can never fire. The merchant-group clause in the same condition still aborts before any write today because the live catalogue contains merchants-group events (data/events_v1.json:2242). If those events were ever removed while the catalogue version was bumped elsewhere, the tool would silently rewrite events at lines 319-320 and downgrade the catalogue to v2.
Fix: capture the on-disk version before line 315 (or move the guard above the assignment).

### F11 — P2 — scripts/support/support_runtime.gd:302 — unchecked empty child ops in grant slots (UNVERIFIED reachability)
Scenario: the patch skips empty grant ops at line 298, but the child-transform loop at lines 299-302 appends _lite_op(s, c, t, "transform") results without an empty check; _lite_op returns {} when the branch def has no graft ops (lines 321-322). An empty dict in g.slots[slot] would later be executed as an op whose family/params are missing. Whether any shipped branch has a grant child without graft ops is UNVERIFIED.
Fix: skip empty child ops (and prune resulting empty slot lists), mirroring line 298.

## Hunks checked and found correct

- support_runtime.gd:250 _rec_ally conditional init — records always carry conditional/ext/grants/transforms/speed/range/patch keys; refresh clears ally at line 151 so no state leaks between refreshes.
- support_runtime.gd:260,269 amp routing — conditional amp shares the main list but each entry stores its cond and damage_factor gates it at lines 446-447; no unconditional leak.
- support_runtime.gd:298 grant empty-skip — empty lite-op grants are skipped instead of offered (child slot ops remain F11).
- support_runtime.gd:480-500 _ext_for/_ally_for — add sums across main+matching conditional rows clamped to add_cap, mult takes max; row gating replaces the old per-entry cond check equivalently.
- support_runtime.gd:522-552 status_params — target-threaded ext+patch sums over matching rows; new integer keys get sane bases at lines 546-548 matching shipped patches (data/support_projections_v1.json:529,568,628).
- support_runtime.gd:556-596 with_grants/_best_offers — one grant per family wins across main+conditional rows; no double application.
- support_runtime.gd:579-587 transform_ops — target-threaded best-offer, one transform per family; both propagator callers pass target (scripts/combat_propagators.gd:31,59).
- support_runtime.gd:599-602 speed_mult — sums rows with total cap +50%; unconditional rows still included when target is null.
- support_runtime.gd:610-620 body_extra — routes through target-aware _ext_for; single-mechanic return preserved.
- support_runtime.gd:656-657 jolt kids gate — run_event_kids runs only when jolt() returns true (merge/resist return false at lines 670-676).
- combat.gd:143 vnext deferred — spec model is "vnext" (data/rune_mechanics_v1.json:34); deferred sub-events now match the Python reference deferral (rules/python/sim.py:3138-3143) and DECISIONS breadth-first rule.
- combat.gd:262-270 mods_damage — ledger rune_power applied once per mods_damage call; burn_damage only when dot=true; no double application inside deal paths traced.
- combat.gd:275,280,318 mods_status_params — both early and main returns forward target to support.status_params; sole caller passes the enemy (scripts/combat_statuses.gd:23).
- combat.gd:450 run_event grants — passes the event target into with_grants.
- combat.gd:1217,1468 merged death/bleed params — spread/echo read merged contagion_n/echo_n (scripts/combat_statuses.gd:764,789); crystal payout excluded (F01).
- combat.gd:1231 _poison_death dedent — poison_death self-guards via fx() (scripts/meta/spec_combat.gd:13-16,132-135) and Godot spec_fx is always a built object in real runs (scripts/game.gd:404, scripts/meta/spec_effects.gd:44-45), matching Python's gated call (rules/python/sim.py:2275-2277) in practice.
- combat.gd:1385-1386 control_dur dedup — sup_control scaling retained in CombatStatuses.control_dur (scripts/combat_statuses.gd:547-549); no loss, no double.
- bazaar_v3.gd:321 pack_open guard — nonexistent pack size now returns false instead of true via missing rarity_weights.
- bazaar_v3.gd:570 _normalize_showcase free default — the defaults themselves are correct; wiring is F06.
- bazaar_v3.gd:876 tower_price_growth — multiplies the growth axis (data/events_v1.json:391-392 mult 0.92); _ledger_mult skips starts_next_map entries (lines 536-547).
- bazaar_v3.gd:896 tower_cost mods — applied once in the v3 _price path; legacy economy tower_cost (scripts/economy.gd:158-167) does not apply this stat.
- bazaar_v3.gd:1072-1073 base visitors pop_front — equivalent order to the old index loop after the seeded shuffle.
- bazaar_v3.gd:1096-1102 _keep_letter_chests/on_map_end — free unsold chests persist across maps, paid/sold dropped; idempotent across end+start.
- bazaar_v3.gd:1158-1161 pack event — pack_open gate, count loop, free chests; price 0 (line 1340) is affordable/spendable (lines 459-473).
- bazaar_v3.gd:1119-1120 champion downgrade loop — mega→large→small terminates correctly (fallback case is F07).
- bodies.gd:217-220 + tower.gd:633-638 cadence move — cadence_mult now inside attack_speed and the /cadence division removed; unconditional equivalence verified (conditional-target mismatch is F04).
- bodies.gd:282,298,303,326-331 extra targets — bounce/split/pierce pass target into body_extra/_ext_for.
- bodies.gd:296-297 split primary-first — picked target is in in_range() on the normal path (scripts/tower.gd:550-591); absent-target case is F09.
- events.gd:15-27 LEDGER_ONLY_TYPES pack removal — the constant has no other use in the file; real dispatch is the apply_effect match (pack at lines 785-786, merchant_chest already at 750-754).
- events.gd:348-354 ledger_delta — mirrors ledger_mult starts_next_map dormancy (lines 333-344); restored entries are sanitized to Dictionary params (lines 301-310).
- events.gd:583-585 pack validation — merchants._bazaar_v3() always constructs (scripts/merchants.gd:1389-1392); authored pack effects carry kind/size/count (data/events_v1.json:151-155).
- events.gd:1044 seal_add rename — reader now matches the sole writer (scripts/game.gd:1581); no seal_tier_add writer exists in live scripts, so saves from this tree are unaffected.
- tower.gd:298-299 range ledger — placed towers now match the preview body_range delta (scripts/game.gd:2401); maxf(0) guards the night_blindness −0.5 curse (data/events_v1.json:102-108).
- tower.gd:458-465 attack_speed plumbing — ramp order cadence→mods→terrain→support preserved for unconditional rows.
- intro_director.gd:50-51,257-261 boss persistence — boss goes through _save_seen (lines 273-280) because note_seen ignores boss (scripts/run_v3.gd:228); malformed-input case is F08.
- intro_director.gd:73 mudling suppression — kinds still enter via intro_kind (scripts/run_v3.gd:218-224) and become seen on kill (scripts/enemy_camps.gd:366-372).
- intro_director.gd:220-238 cancel_all/_abort — tags freed, queue cleared, runlog started/finished paired (lines 235,271), structures null-guarded; map travel also clears observed_pois (scripts/game.gd:1641-1643).
- tests/python/test_balance_calc.py:184-193 — legacy branch discriminates: _wave_clear(1)=155 (50+5+2.0×50 folded; tools/balance_calc/model.py:251-253, data/rune_mechanics_v1.json:594-595,639-643) vs new-formula 55, so a broken legacy flag fails the test.
- rules/python/v3_mods.py:13-19,124-148 caps — mirrors Godot BuildMods value/_cap including cap-on-baseline when the stat is absent (scripts/meta/build_mods.gd:85-86,105,159-163); values() mirrors Godot values() (lines 152-156).
- tests/test_faith_tree_v3.gd:50-58 — can fail: fresh migration total stays 0; GR_G4/GT_B4 caps flow through legacy_caps (scripts/meta/faith_tree.gd:219-223) into build_unlocks (lines 169-170); merchant ids map rune_trader→rune_merchant, relic_dealer→packer (line 215).
- ui/meta_trees_view.gd:448-454 slots.at abandon — identity path for slot 1 and correct subdir creation for later slots (scripts/meta/slots.gd:88-93); settle_saved_blob is null-safe (scripts/meta/progression.gd:146-148).
- tests/test_packs.gd:55 paid expectation — confirm_pack writes delivered paid=share (scripts/merchants.gd:1029-1030); exact dict equality can fail.
- account.gd:117-120,284 faith flush — dirty set by earn_faith (scripts/run_v3.gd:278), cleared only after successful rename (lines 281-284), flushed on save (scripts/save_system.gd:274), wave resolve (scripts/game.gd:1278) and exit (scripts/game.gd:598); sandbox copies start clean (lines 110-114).
- tools/events_v2_build.py:317 merchant clause — aborts before any write (lines 319-320) on the current catalogue; only the version clause is dead (F10).

## Unverified items

- F05: whether any released save contains a legacy/garbage _arrivals id could not be traced from the live tree alone.
- F09/F11: reachability depends on custom mechanics or branch data not present in shipped scripts/data searched; marked UNVERIFIED rather than asserted.
- Python has no events-ledger twin (no rune_power/burn_damage/ledger hits in rules/python/sim.py): treated as a Godot run-layer difference, not a parity break, because the supporter/ledger systems are documented Godot-side (scripts/support/support_runtime.gd:1-13, scripts/events.gd:1-5). If a Python ledger twin is expected, this becomes a parity gap.
REPORT COMPLETE
