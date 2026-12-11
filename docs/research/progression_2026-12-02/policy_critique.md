## RuneCraft bot policy — read-only critique

**Source location.** The five policy files sit at the repository root of this checkout (`policy_brain.gd`, `player_obs.gd`, `craft_advisor.gd`, `strategy_bot.gd`, `strategy_telemetry.gd`). Their own doc comments and the reports still say `tools/…`; the citations below use the bare filename to stay honest about where the code actually is.

**Labels.** MEASURED = a number printed by the Stage G report. DERIVED = arithmetic from code + `data/`. HYPOTHESIS = a mechanism I cannot confirm from the aggregate JSON.

---

## 1. Verdict in one paragraph

The bots lose at W10–13 with hundreds of unspent mana because the policy's only *aggressive* pumps are gated on a coverage score that stops registering a threat around W8, and because the only rune sink above ~94 mana is an atomic 552–665 mana purchase that the bot is 30–80 mana short of at the moment of death. Currency pools not because the bot hoards deliberately, but because every candidate action that could absorb 100–500 mana is either absent from the action set or gated behind a comparison it can never win. Scouting is structurally impossible for 4 of 8 policies and blocked by "uncovered front first" for most of the rest. Artifact Adapter is a purely *reactive* policy: every branch that makes it different requires it to already own an artifact, so with the artifact desert measured in the report it is byte-for-byte the generic defender. No policy reads hidden information.

---

## 2. The rune price ladder, exactly (DERIVED)

`rune_grade_cost` (`scripts/economy.gd:64–75`) buys `2^(g−1)` G1 copies at `base × min(1.09^k, 2.5)`, rounding each copy (`merchant_price → roundi`, `scripts/economy.gd:53`), then adds `combine_fees(g)` (`scripts/economy.gd:79–83`) with `combine_fee(g) = 10·g` (`scripts/game.gd:2502–2503`).

With `rune_buy_g1_mana = 40/60` (`data/rune_mechanics_v1.json:547–550`), `rune_price_growth 1.09`, cap `2.5` (`:603–604`), purchase counter `k = 0`:

| Grade | `default` (base 40) | `summon` (base 60) |
|---|---:|---:|
| G1 | 40 | 60 |
| G2 (2 copies +10) | 94 | 135 |
| G3 (4 copies +40) | 224 | 314 |
| G4 (8 copies +110) | **552** | **772** |
| G5 (16 copies +260, 4 capped buys) | 1,467 | 2,069 |

The G3→G4 action is `upgrade_rune_root_replace` (`policy_brain.gd:686–692`) and it **buys the output grade as a new carrier**: `_do_root_replace` calls `g.buy_rune(family, grade)` with `grade = cur_g + 1 = 4` (`strategy_bot.gd:295`), then pays `combine_fee(3) = 30` for the craft. So the real requirement is:

| counter `k` | G4 purchase | + root craft | total |
|---:|---:|---:|---:|
| 0 | 552 | 30 | **582** |
| 1 | 592 | 30 | **622** |
| 2 | 635 | 30 | **665** |

MEASURED `advanced_s7` sits at **583.5 mana / 53 stones with 0 actions at W11** (`docs/gameplay_v2/reports/STAGE_G_SIMS_NEON.md:186`). That is 0.5 mana above the theoretical *k=0, ungrafted* price and 28.5 short of the k=1 price — which is exactly the shape of a dead zone, not a spending decision.

**The cheaper path the engine already allows and the policy never uses.** `rune_store.combine` accepts any two runes of the same family and grade, grafts included (`scripts/towers.gd:73`, `scripts/rune_store.gd:268–291`), for `combine_fee(3) = 30`. Two owned G3s therefore make a G4 for **224 + 30 = 254**, 2.29× cheaper than 582. The policy can never express this: `combine_inv` (`policy_brain.gd:486–496`) only looks at inventory slots, skips any rune with `graft_count > 0` (`:489`, `:493`), and never unsockets a tower rune first. With a measured median of 12 grafts per run (MEASURED, `SIMULATION_RESULTS.md:127`), essentially no G3 in reach is ungrafted.

---

## 3. Why the coverage check stops buying towers around W8 (DERIVED)

`front_analysis` computes per-road "power" as a **count of rune grades**, not a damage estimate (`policy_brain.gd:83`):

```
power += rg * (1 + 0.35·(body_grade−1)) * (1 + 0.4·graft_count)
```

and the target it is compared against grows linearly (`:92`): `desired = 1.2 + 0.42·next_wave`, +2.2 if `attacks_left == 1` (`:94`), +1.6+0.6·leaks (`:96`).

At W10 (`next_wave = 11`): `desired = 5.82`. Two plain G3 towers contribute 6.0 — already "covered". Two G3 towers with one graft each contribute 2 × 3 × 1.4 = **8.4** → deficit −2.6. From that point the road can never satisfy `deficit > 1.2`, which is the *only* non-stone route into a new attacker (`policy_brain.gd:530`). The remaining route is `stone_surplus`, which requires `stones ≥ 2 × tower_cost` (`:529`): at a tower price of 24 that is 48 stones, against a measured median of 35.5 at death (MEASURED, `SIMULATION_RESULTS.md:127`).

So the policy concludes "this front is handled" at exactly the wave where the real threat curve compounds (`threat_rate 1.09`, `hp_curve.growth 1.095`, `data/camps_v2.json:38–41`) and 3-front waves open (`parallel_cap [[9,3]]`, `data/camps_v2.json:36`). MEASURED castle damage jumps from 1.34 HP/wave at W5–8 to 11.62 HP/run across W9–13 (`SIMULATION_RESULTS.md:155`). The model has no term that can see that jump.

Secondary: each tower is assigned to a road by *nearest currently visible road cell* (`player_obs.gd:382–392`, used at `:316`), so with a small reveal radius towers can be credited to the wrong road and inflate that road's power. (HYPOTHESIS: cannot be sized without per-run traces.)

---

## 4. Candidate-action generation: what exists, what can never fire

Order in `plan_prep_step` (`policy_brain.gd:475–599`), with the gate that decides it:

| # | Action | Line | Fires only if | Practical effect |
|---|---|---|---|---|
| 0 | `combine_inv` | 486–496 | competent+, two **ungrafted** same-family/same-grade inventory runes, grade < cap | almost never (grafted runes) |
| 1 | `socket_inv` / `buy_and_socket` | 498–510 | a tower has `rune == null` | one-shot per tower |
| 2 | `place_armory` | 512–525 | supporter covers ≥2 attackers, or attacker body in armory | depends on step 3 having bought one |
| 3 | `buy_and_place_body` | 527–550 | `deficit > 1.2` **or** `stones ≥ 2×price`; needs `bprice ≤ stones`, free armory slot, `mana ≥ 35` | dies out at W8 (§3) |
| 4 | exploration | 552–556 | policy ∈ {explorer, adaptive_generalist, mechanic_crafter, economy_specialist} | 4/8 policies excluded |
| 5 | `buy_merchant` | 558–563 | `net > 4.0` (`craft_advisor.gd:438`) with `stone_weight = 2.2 + 3.8·pressure` (`:432`) | rarer as pressure rises |
| 6 | `graft_tower` | 565–579 | 2 free slots, score ≥ 14/18/22 (`:568`), donor G2 only if `mana ≥ 150` (`:624`), graft width < 2 (`:628`) | the main mana sink; small amounts |
| 7 | `upgrade_rune_direct` / `root_replace` | 581–584, 645–692 | any tower with `cur_g < cap` and `cost ≤ mana` — **no minimum score, no comparison against idling** | fires whenever affordable |
| 8 | body merge | 586–597 | `towers ≥ 3` or novice, `bg ≤ 1/2`, matching body on the castle shelf | stone sink only |

Missing entirely from the action set:

- **Sell / reposition.** `choose_sell_candidate` exists (`policy_brain.gd:249–287`) and has **zero callers** in the repository — dead code. A badly placed tower is permanent.
- **Merchant recruitment.** `merchants.recruit` (`scripts/merchants.gd:152`) costs 48 stones (`data/merchants_v1.json:4–7`) and buys a *restocking* stall (`:177–190`). No policy issues it. Also no `leave`, no `open_keeper`, no `mint_exchange` action.
- **Supporters for anyone but `support_architect`** (`:535–540`). Every other policy can only place a supporter that is already in the armory, and only with ≥2 covered attackers (`:516`). Meanwhile `front_analysis` prices a supporter at `0.6 × body_grade` (`:78`) versus `rg × …` for an attacker, so supporters are systematically undervalued by the very score that decides purchases.
- **Any artifact-seeking action.** See §6.
- **Partial rune progress.** Nothing buys and holds a G2/G3 donor toward a later G4; nothing unsockets + combines. The ladder is all-or-nothing at 552–665.

---

## 5. Why competent and advanced barely separate (DERIVED, MEASURED)

The entire tier delta is five knobs:

| Knob | competent | advanced | line |
|---|---|---|---|
| scout budget | 0 | 14 | `policy_brain.gd:388` |
| `stone_surplus` tower route | disabled | enabled | `:529` |
| graft-width cap | 2 | 3 | `:611` |
| graft minimum score | 22 | 18 | `:568` |
| max body merge grade | 1 | 2 | `:589` |

None of them touches the coverage model in §3, and the advanced-only `stone_surplus` still needs 2× the tower price. MEASURED: median death W10.5 vs W12.0 (+1.5 waves), mana-left 115.8 vs 204.5 (`SIMULATION_RESULTS.md:126–127`). Progression is a purchase-count difference, not a strategy difference.

---

## 6. Why Artifact Adapter never meets an artifact

There are only four ways an artifact can enter the run:

1. **Camp destruction** — `artifacts.on_boss_defeated` plus the archetype relic roll (`scripts/enemy_camps.gd:215–223`). MEASURED: 15 of 384 camps destroyed (3.9 %) and `outpost` — 32 of 43 champion leaks — has `relic: 0.0` (`data/camps_v2.json:3`; `SIMULATION_RESULTS.md:156`).
2. **Caravan POI** — needs a *visible* caravan (`player_obs.gd:254`) and `interact_poi` (`policy_brain.gd:377`).
3. **Relic-dealer merchant** — created only when its POI is currently visible (`scripts/merchants.gd:213–229`), and `active()` also requires visibility (`:315–324`), so a dealer in fog is invisible to `_observe_merchants` (`player_obs.gd:279`).
4. **Structure/boss relic modal** — `choose_artifact` is only called when such a modal opens (`strategy_bot.gd:373–390`).

`artifact_adapter` can trigger none of them on purpose: it is excluded from the exploration branch (`policy_brain.gd:553`), so it never scouts and never visits a caravan; it has no POI priority of its own (`:341–350` only special-cases `explorer` and `mechanic_crafter`); and its two unique code paths — `choose_rune_family` bonuses (`:448–455`) and `score_artifact` +12 (`craft_advisor.gd:379–380`) — both `require "obs.artifacts"` to be non-empty. With zero artifacts, every branch is dead and the policy is literally the generic one. MEASURED: 0/3 seeds, identical row to `multi_front_defender` (`STAGE_G_SIMS_NEON.md:92`, `:97`, `:180`; `SIMULATION_RESULTS.md:139`, `:144`), and 47/48 runs finished with 0 artifacts (`:136`).

This is a design inversion: the adapter is written to *exploit* artifacts, but the run never gives it the *acquisition* half.

---

## 7. Why scouting is structurally ~impossible

- Only 4 of 8 policies call `choose_exploration_action` at all (`policy_brain.gd:553`). `concentrated_builder`, `multi_front_defender`, `support_architect` and `artifact_adapter` cannot scout by construction.
- For the other four, `uncovered > 0` returns `"none"` before any probe logic runs (`:386`). With 3 fronts open from W9 and towers on 2–3 roads, at least one upcoming front has no attacker, so the scout is vetoed for the rest of the run.
- If that gate passes: budget is `26.0` for `explorer`, `14.0` for advanced, **`0.0` for competent** (`:388`), so competent can never scout (`mana ≥ 0 + 35` is the only thing it can satisfy, and then `trip_mana > 0` fails).
- `14.0` at `mana_per_tile = 2.0` (`data/world_v1.json:13`) is a **7-tile** round trip (`:402`), and the probe starts wherever it was left (`:394`), usually the castle — most frontier cells are farther than that.
- POI interactions face the same visibility limit: `discovered_pois` only contains visible POIs (`player_obs.gd:254`), and the score must beat 20 (`policy_brain.gd:375`) without dipping below one tower price in stones (`:369`).

MEASURED: 45/48 runs sent **0** scouts and 37/48 made **0** POI interactions; only `explorer` scouted (9–10 per run) and it also survived longest (median W13) (`STAGE_G_SIMS_NEON.md:137`, `:191`). That is the strongest evidence in the report that information, not mana, is the binding constraint.

---

## 8. Hidden information: clean (with two caveats worth stating)

**Verdict: no policy reads hidden information.** Evidence:

- `player_obs.gd:4–16` states the contract; enforcement is real: undiscovered camps are dropped (`:219`), invisible POIs are dropped (`:254`), only `costs` is exported for a POI — never `expected_rewards` (`:264`), and merchants are filtered by visibility or `joined` (`:279–280`).
- Merchant packs expose `{kind, size, quality}` only (`scripts/merchants.gd:75`), and contents are rolled at open time (`scripts/merchant_offers.gd:130`), so `player_obs.gd:293–294` leaks no RNG outcome.
- `next_wave_fronts` uses `camps.front_roads(wave + 1)` (`player_obs.gd:27`), and `plan(n)` indexes `schedule[n − completed_wave − 1]` (`scripts/enemy_camps.gd:256–259`) — only one wave, and the live UI draws the same banner from the same call (`scripts/world/world_runtime.gd:178`). The full schedule exists in memory but is never read past wave+1.
- The omniscient block is gated on `tier == "omniscient_upper_bound"` (`strategy_bot.gd:63`) and only then populated (`player_obs.gd:115–116`, `:363–379`). The reported 48/57 runs are novice/competent/advanced, so no upper-bound data entered the measured medians.

Caveats (not cheating, but they flatter the absolute numbers):

- `strategy_bot.gd:47` sets `new_runs_all_unlocked = true`, so `shop_grade_cap()` returns 5 (`scripts/unlocks.gd:232–233`) and every rune family is open. A fresh account starts at G1–G3 and a restricted family set (`data/unlocks_v1.json:52`). The measured "G3→G4 cliff" is therefore the *best-case* account, not the typical one.
- `castle_shelf` is exported (`player_obs.gd:93`) but is deterministic from the run seed (`scripts/bodies.gd:71–76`) and is visible in the castle UI, so it is fair — it is the one "future" thing the player actually sees.

---

## 9. What the evidence cannot settle

- The repository holds only aggregate Stage G JSON (`summary.json`), not the per-action `--trace` JSONL. So *which* gate produced "0 actions at 583.5 mana" in `advanced_s7` is inference: the 582 requirement fits only if that rune was ungrafted with `k = 0`; a grafted or recently-repurchased family needs 622–665, which is the likelier case. (HYPOTHESIS)
- The claim that *no* buildable cell was available near the visible road in late waves is plausible — `buildable` is built only from cells within tower range of **visible** road cells (`player_obs.gd:172–200`) and `choose_build_cell` returns `null` on an empty list (`policy_brain.gd:152–154`) — but I cannot confirm it fired in any specific run. (HYPOTHESIS)
- `code` cannot explain `concentrated_builder`'s 1,034.5 mana / 5 towers on its own: the hard cap is 4 and new towers are suppressed at ≥3 towers (`policy_brain.gd:528`, `:531–532`), which is consistent, but the 1,034.5 figure comes from `STAGE_G_SIMS_NEON.md:104` and is not decomposable without traces.

---

## 10. The five changes that would move these numbers most

1. **Add the cheap G3→G4 craft**: unsocket a G3 and combine it with an inventory G3 (254 mana instead of 582), and let `combine_inv` consider grafted runes (the engine already allows it).
2. **Scale `power` with the threat curve** — multiply by the wave's HP/threat factor, or compare against an incoming-HP estimate; the current count model saturates at W8.
3. **Break the `deficit > 1.2` monopoly**: allow a new tower at `stones ≥ 1.25 × price`, and evaluate stones against the *next* price rather than `2 ×` the current one.
4. **Give every policy an exploration branch** (or at least a "mana > 200 → scout/POI" fallback), and decouple scouting from `uncovered > 0`.
5. **Add acquisition actions**: merchant recruitment (48 stones) and a caravan/keeper visit for `artifact_adapter`; without them its scoring bonuses can never execute. And either wire `choose_sell_candidate` or delete it.
