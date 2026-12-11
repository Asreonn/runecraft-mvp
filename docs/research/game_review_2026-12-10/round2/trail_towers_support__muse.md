# RuneCraft audit (trail follow-up) — Towers, bodies and supporters

Follow-up to the interrupted audit in `trails/runecraft_towers_and_supporters_audit.md`. Every file:line below was re-opened in this pass; anything not verified is marked UNVERIFIED. Paths are relative to `game/` unless stated. Findings already in `existing/towers_support__muse.md` are listed only in the Overlap section; one of them (BUG-06) is contradicted by this copy — see Disagreements.

| id | type | severity | title | file:line |
|---|---|---|---|---|
| NEW-01 | Bug | P1 | v3 body packs leak Grace-locked common supporters (fresh account: 4 locked supporters vs 1 unlocked common attacker in the common band) | `scripts/bazaar_v3.gd:1285` |
| NEW-02 | Bug | P1 | Supporter-granted status ops bind `@element` to the host attacker, breaking the donor-element rule for statuses | `scripts/support/support_runtime.gd:322` |
| NEW-03 | Spec mismatch | P2 | Field Resonator covers a trailing strip field only at its newest point, not the strip's real area | `scripts/support/support_coverage.gd:47` |
| NEW-04 | Bug | P2 | Dismantling an enemy-mode supporter loses its Ally/Enemy mode (swap preserves it, dismantle+replace resets to Ally) | `scripts/game.gd:3256` |
| NEW-05 | Tangled | P2 | Dead fifth price authority: `RunV3.tower_price` has no callers and encodes a third (per-map, unscaled) formula | `scripts/run_v3.gd:103` |
| TG-01 | Test gap | P2 | No test pins pack-band unlock filtering, grant element identity, Resonator strip coverage, or dismantle mode round-trip | `tests/test_bazaar_v3.gd:176` |

No P0 (crash / softlock / save loss) was proven in this pass.

## 1. NEW-01 (P1, bug) — Run-v3 body packs leak Grace-locked supporters

Scenario: fresh account (starting bodies only: `data/unlocks_v1.json:12-17` = hunter/ricochet/prism/sentinel; rarities uncommon/rare/rare/common at `data/tower_bodies_v2.json:37,73,110,377`). No `GT_support_*` Grace node bought, so no supporter body is in the run's `bodies` set (`scripts/unlocks.gd:221-224`). Buy a small body pack in run v3. The common rarity band pool is built as `_open_bodies() + _open_supporters()` (`scripts/bazaar_v3.gd:274-275`, deduped at `:278-284`) and rolled at `:251-257`. `_open_bodies()` is correctly unlock-filtered (`:933-936`), but `_open_supporters()` returns **all common supporters as a fallback when the unlock filter is empty** (`:1288-1293`). The four common supporters are `support_core/horizon/director/pulse` (`data/supporter_bodies_v1.json:7-29`). The common band therefore contains 1 unlocked attacker (sentinel) + 4 locked supporters: ~80% of common-band cards are bodies the player has not unlocked.

This contradicts two stated contracts: the unlock filter's own header ("locked runes / bodies … never come out of a merchant, pack, gamble, structure or camp reward", `scripts/unlocks.gd:2-5`) and the Grace design (14 individual supporter unlocks, Core at 1 point, `docs/DECISIONS.md:2202-2203`; all 14 node values verified present and correctly spelled in `data/meta/grace_v3.json:1589-2086`). Correct implementations exist in the same codebase for contrast: legacy packs (`scripts/packs.gd:41-45`), legacy merchant offers (`scripts/merchant_offers.gd:40-45`), and even v3's own gamble chest (`scripts/bazaar_v3.gd:330-346`, filtered `_open_bodies()` only) never leak. Related latent instances found while following the trail: the same "keep the unfiltered pool if the open pool is empty" pattern at `scripts/events.gd:1220-1225` (latent today — `data/events_v1.json` body effects use roles `attacker`/`any` only, e.g. `:406,635,932`, so the supporter-role branch is unreachable from data) and the role-fallback in `_roll_body_with_role` (`scripts/bazaar_v3.gd:1303-1306`: if no body of the requested role is open, it silently rolls any body; latent — live pack items hardcode role `"any"` at `:82`).

Fix: delete the fallback at `scripts/bazaar_v3.gd:1292-1293` (return the filtered list, possibly empty; `_band_bodies`/`_pack_band` already handle empty bands). Apply the same guard to `scripts/events.gd:1222-1223` and the role fallback at `:1303-1306` before data can reach them.

## 2. NEW-02 (P1, bug) — Supporter status grants take the host attacker's element

`SupportRuntime._lite_op` binds the donor ability's first graft op with the **covered attacker's** element for every op family (`scripts/support/support_runtime.gd:322-325`: `el = t.rune element`, then `_bind(gops[key], stats, el)`). The attacker compiler deliberately splits this: grafted **status** ops keep the donor rune's element, all other payloads inherit the host's (`scripts/rune_lib.gd:1165-1168`, the K-V4-09 rule), where `@element` is substituted by `_bind` (`scripts/rune_lib.gd:660-666`).

Scenario: ally supporter `poison3{poison_tick:[fire2:burn]}` covers a poison attacker that lacks burn. The burn branch is an `extend`+`grant` projection (`data/support_projections_v1.json:123-136`, operator AddPeriodicPayload; `$family`=`ApplyStatus` via `scripts/support/support_data.gd:98-101,141`). The grant op is built by `_lite_op` with the attacker's (poison) element, so the burn graft op's `"element": "@element"` (`data/rune_mechanics_v1.json:945`) becomes `poison`. The resulting burn DoT ticks as poison element, because DoT element is read from the stored op params (`scripts/combat_statuses.gd:414-417`). Fire-element interactions and the ledger's per-element breakdown therefore misclassify supporter-granted burns (14 `@element` graft params exist in `data/rune_mechanics_v1.json`; the status-family subset is affected, literal-element statuses such as poison at `:1845` are not). The identical graft on a normal attacker tower keeps fire. Transform (non-status) lite ops are unaffected — host element is correct there per the same rule.

Fix: mirror `scripts/rune_lib.gd:1167` in `_lite_op` — bind with the donor rune's element (`spec.runes[b.rune].element`) when the op family is `ApplyStatus`, the host element otherwise.

## 3. NEW-03 (P2, spec mismatch) — Resonator covers strip fields only at their head

The Field Resonator provider (`attacker_area`) reduces every attacker field to a single circle at `field_pos(f.pos)` (`scripts/support/support_coverage.gd:39-49`) and tests membership by distance to that centre (`:135-139`). For trailing strip fields, `f.pos` is by construction only the **newest point** of the strip (`scripts/combat_fields.gd:47`, synced in `_sync_strip_bounds`), while the strip's real geometry is its point polyline (`scripts/combat_fields.gd:50-64`, used by the field's own `inside_field` at `:70-71`).

Scenario: enemy-mode Resonator near a fire-trail attacker. Enemies standing on older strip points — still inside the burning trail — are not covered; only enemies near the strip's head are. The plan defines this provider as using the fields attackers *really produced* as the coverage area, geometry and lifetime included (`docs/design/supporter/RuneCraft_Supporter_Sistemi_14_Kule_Uygulama_Plani.md:42,58`). Ally mode is partially mitigated by the owners shortcut (`scripts/support/support_coverage.gd:181`: the field's owner tower is always selected), so the defect shows in enemy mode and for non-owner attackers.

Fix: for strip fields, carry the strip points into the region and test with the same segment distance the field itself uses (`point_in_strip`, converting tile space as `field_pos` does today).

## 4. NEW-04 (P2, bug) — Dismantle silently resets supporter mode to Ally

Supporter mode lives only on the placed tower (`scripts/tower.gd:90`; persisted on tower rows at `scripts/save_system.gd:47`). The blacksmith dismantle returns `{tower, grade, paid}` to the armory with no mode (`scripts/game.gd:3256-3258`) and erases the tower (`:3263-3272`). Re-placing the body creates a fresh tower with the default Ally mode (`scripts/game.gd:3536-3543` place path; default at `scripts/tower.gd:90`). The body-item schema has no mode field (`scripts/towers.gd:99-109`).

Scenario: enemy-mode supporter dismantled with the blacksmith and re-placed — it comes back in Ally mode with no message. The swap path behaves oppositely: `configure_body` never touches `support_mode` (`scripts/tower.gd:414-423`), so swapping a supporter body off and back preserves the old mode by accident. Two return paths, two semantics.

Fix: carry `support_mode` on the recovered item (extra keys already pass `v2_body_ok`, `scripts/towers.gd:99-109`) and apply it in the place path of `use_tower_body`; or explicitly reset mode in `configure_body` so swap and dismantle agree — but the former preserves player intent and is the smaller change.

## 5. NEW-05 (P2, tangled) — Dead `RunV3.tower_price` is a fifth price authority

`RunV3.tower_price(bought_this_map)` (`scripts/run_v3.gd:103-105`) computes `base × growth^n` from `data/run_v3.json` economy tower data with no rarity/grade multipliers, no income scale and no shop mods. A grep of `scripts/*.gd` for `tower_price(` finds only this definition — no caller. The live v3 price (`scripts/bazaar_v3.gd:862-876`) uses the shared `tower_buys` counter with rarity/grade tables, income scale and shop multipliers. The dead function is therefore a misleading extra authority next to the four live ones in existing TAN-01, and its per-map counter semantics match neither the shared display counter nor the legacy split counters.

Fix: delete `RunV3.tower_price`, or wire the live path through it and delete the duplicate formula in `_price`.

## 6. Overlap (confirmed still present in this copy; one line each)

- BUG-01 — `Bodies.period` still bypasses supporter/ST3/terrain speed for projectile/beam towers (`scripts/bodies.gd:217-220`).
- BUG-02 — `status_params` patches a copy while status records keep the original op (`scripts/support/support_runtime.gd:524-528` vs `scripts/combat_statuses.gd:52-53`).
- BUG-03 — Threshold speed/patch/grants unconditional, ally status extensions dead via null target (`scripts/support/support_runtime.gd:268-304,513`).
- BUG-04 — Depth≥2 transforms still dropped for Pierce/Meteor/Path/Native/MultiImpact parents (`scripts/combat_propagators.gd:61-91`); enemy-side analogue: depth≥2 branches under non-event parents apply standalone (`scripts/support/support_runtime.gd:362-380`).
- BUG-05 — Legacy merchant singles/pack bodies still lose `paid`; `confirm_pack` never reads v3 pending `paid` (`scripts/merchants.gd:890-903,1005-1017`).
- BUG-07 — Swarm Doctrine `tower_cost` still bypassed by `body_price` (`scripts/game.gd:2272-2275` vs `:2376`).
- BUG-08 — `control_taken` still bypassed by internal static `control_dur` paths (wrapper at `scripts/combat.gd:1380-1383`).
- BUG-09 — `slow_tile` still applies an enemy-bound slow (`scripts/bodies.gd:408-410`).
- BUG-10 — Prism split still hits `in_range()` order, not the picked target (`scripts/bodies.gd:294-299`).
- BUG-11 — Jolt-parented enemy kids still never run (`scripts/support/support_runtime.gd:613-622`).
- BUG-12 — Pierce bolt still reaches 1.5× range without a visibility check (`scripts/bodies.gd:543,596-602`).
- BUG-13 — Ally/Enemy switch still ungated (`scripts/game.gd:2479-2484`).
- BUG-14 — Cone still counts fogged enemies; overlap still order-dependent (`scripts/support/support_runtime.gd:186-204`).
- BUG-15 — Timed-vuln/dual-bond credit still missing from `damage_factor` shares (`scripts/support/support_runtime.gd:442-471`); panel/report ranking by `total` only is the same blind spot (`scripts/damage_ledger.gd:172-179`, `ui/damage_report.gd:170`).
- BUG-16 — First writer's condition still wins shared extension keys (`scripts/support/support_runtime.gd:286`).
- BUG-17 — Absent-key extensions and route-flow field patches still dropped (`scripts/support/support_runtime.gd:495-500`, `scripts/combat_fields.gd:134-136`).
- BUG-18 — Forge dismantle still discards put results before erasing the tower (latent; `scripts/structures.gd:1065-1076` per existing report).
- BUG-19 — `confirm_pack` still checks physical nulls only, bypassing the usable armory limit (latent; `scripts/merchants.gd:996`).
- BUG-20 — `can_place` still ignores the tower cap (`scripts/game.gd:2364-2367`).
- SPEC-01 — `supporter_base_mult` still applied after the `max_mult` cap (latent; `scripts/economy.gd:140-141`, no such key in `data/camps_v2.json:303-308`).
- SPEC-02 — Executioner <40% HP priority still unimplemented (damage multiplier only, `scripts/bodies.gd:337-341`).
- SPEC-03 — Per-body `allowed_modes` still absent; any supporter accepts any mode (`scripts/tower.gd:268-274`).
- SPEC-04 — Damage-free invariant still gated on `support.active` (`scripts/combat.gd:962-964` per existing report).
- TXT-01 — Dwell factors still shown as seconds (`ui/merchant_skin.gd:165-166`).
- TXT-02 — Supporter rune tooltip still attacker-shaped; `SupportData.describe` still callerless (`scripts/support/support_data.gd:242-249`).
- TXT-03 — ST12 still false for link/partner providers; reach still shown three ways (`scripts/support/support_coverage.gd:31`, `scripts/tower.gd:289-292`).
- TXT-04 — Tips still omit cone/graph/triangle/policy numbers; `missing_link` still unrendered (`ui/merchant_skin.gd:139-170`).
- TXT-05 — First-sighting lines still ally-only (all 14 present in EN and TR at `scripts/locale/en.json:2738-2751` / `scripts/locale/tr.json:2738-2751`).
- TXT-06 — Threshold/Jolt texts still ambiguous/hardcoded (`scripts/locale/en.json:2484,2542` per existing report).
- TXT-07 — Legacy shelf tooltip price still differs from charge under Trade Favour (`ui/hud_towers.gd:37,45` vs `scripts/game.gd:2382-2386`); v3 hides the legacy shelf (`ui/merchant_panel.gd:272`), so this is legacy-only.
- TXT-08 — `body_mechanic_short_*` still dead (no `mechanic_short` reference under `ui/`); `support_missing_link` still unread.
- TAN-01 — Four live price authorities remain (legacy economy, bazaar `_price`, merchant quote, pack price); only the display≠charge consequence is fixed (see Disagreements).
- TAN-02 — Two timing systems plus post-hoc patch remain (`scripts/tower.gd:631-637` per existing report).
- TAN-03 — Legacy class-tower paths still live beside body paths (`scripts/tower.gd:640-738` per existing report).
- TAN-04 — `bodies.gd` monolith and unused-in-production registry remain (registry callers are tests only).
- TAN-05 — One `support.<tid>` channel still mixes Marker, Resonance and Supporters (`scripts/combat.gd:1023-1029` per existing report).
- TAN-06 — Ally `range` kind, `SupportData.describe` and measurement switches still dead (`scripts/support/support_runtime.gd:270-271`, `scripts/bodies.gd:24-28`).

## 7. Disagreements

**Existing BUG-06 (run-v3 castle display price ≠ charged price) no longer reproduces in this copy.** The catalogue card, the armory button and the charge now share one function: `catalogue()` prices via `castle_body_price` (`scripts/bazaar_v3.gd:715-720`), which is documented as "the one castle body price" (`:723-727`), and `game.castle_body_price` delegates to it in run v3 (`scripts/game.gd:2383-2384`, via `scripts/merchants.gd:1385-1386`). This matches the fix already recorded in `existing/README.md:66`. The existing report's related §2.6 observation (bazaar purchases advance the shared `tower_buys` counter used at `scripts/bazaar_v3.gd:874`, while legacy split counters behave differently for refunds/`try_build`) remains true, but the display/charge divergence itself is resolved. No other existing finding was found wrong; spot-checks (BUG-01/05/07/12/13, TXT-08 dead keys, effective camps growth 1.18 from the `tower_price` block overriding the flat 1.26 key at `data/camps_v2.json:301-308` via `scripts/economy.gd:116-124`) all confirm the existing report.

## 8. Test gaps (new)

- TG-01a (NEW-01): `tests/test_bazaar_v3.gd:176-177` only asserts castle-tower presence disjunctively; no test asserts a fresh account's `_band_bodies("common","any")` excludes locked supporters (grep of `tests/` for `_open_supporters`/`_band_bodies`: no matches).
- TG-01b (NEW-02): the only supporter-grant element coverage asserts a water `head_rate`, not status element identity (`tests/test_water_rework.gd:262-264`); no test grants a status (e.g. burn) through a supporter and asserts the DoT element.
- TG-01c (NEW-03): grep of `tests/` for `support_resonator`/`attacker_area`: no matches — the provider has no runtime test at all, let alone a strip-field case.
- TG-01d (NEW-04): no test asserts supporter mode after dismantle→replace (grep hits for dismantle in `tests/` are forge/blacksmith presence checks, e.g. `tests/test_bazaar_v3.gd:213,296`).
- TG-01e (compile semantics): no test pins (a) unpicked legacy donors in `SupportData.compile` — `_walk` recurses per open ability (`scripts/support/support_data.gd:222-238`), so a deep graft under an unpicked donor is offered under every open ability branch, unlike the attacker compiler's per-ability attachment (`scripts/rune_lib.gd:1198`); ally transforms dedupe by family (`scripts/support/support_runtime.gd:307-311`) but enemy timed-vuln kids append per branch (`:606-609`) — UNVERIFIED live impact, needs a fixture; (b) same-hit `sup_seen` semantics — `damage_factor` records the current hit's tags before condition checks (`scripts/support/support_runtime.gd:434-437`), so depth-1 enemy branches can self-satisfy on the hit that establishes eligibility; whether DECISIONS' "within the last 3 s" (`docs/DECISIONS.md:2187`) includes the current hit is UNVERIFIED.

UNVERIFIED: supporter/body GLB model presence — `game/assets/` is absent from this read-only copy (glob for `assets/units/bodies/*.glb` returns nothing), so whether supporter bodies render with distinct models or fall back to the standard tower (`scripts/tower.gd:429-430`, placeholder per `data/supporter_bodies_v1.json:5`) cannot be checked here; full EN/TR locale parity beyond the supporter/body keys spot-checked at matching lines in both files.

REPORT COMPLETE
