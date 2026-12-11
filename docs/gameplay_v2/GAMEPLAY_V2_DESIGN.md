# Gameplay V2 — design (revised 2026-12-02)
> **Run v3 note (2026-12-11):** for new runs, Koşu v3 (`docs/DECISIONS.md`, 6–7 Dec) supersedes this design; Gameplay V2 still describes flagless/roads runs and their tests. Current numbers live in the data files, not these tables.

Source: the user's "Gameplay Design V2" brief (2026-12-01) and the **Revised Design Review (2026-12-02)**, which
supersedes conflicting recommendations from earlier V2 drafts.

Status labels used across `docs/gameplay_v2/`:
`Decided` (explicit user decision) · `Implemented` · `Verified` · `Experimentally evaluated` · `Proposed` · `Rejected` · `Awaiting human playtest`.
Numbers marked *(experimental)* are starting hypotheses awaiting validation through the rebuilt strategy-oriented player framework (`PLAYER_POLICY_SPEC.md`).

Target identity: a strategic roguelike tower defense built around multi-front defense, creative rune crafting,
meaningful exploration, economic specialization and run-defining discoveries. What stays: the rune/graft engine,
combat runtime, tower bodies and supporters, the voxel/diorama art, save architecture, telemetry. What changes: the
loop, the map topology, how camps attack, the economy's time dependence, the automated gameplay testing infrastructure,
and the roguelike discovery/artifact/structure identity.

---

## 1. Core loop — preparation · combat · resolution

**D1. Three states.** `prep` (was `build`): unlimited, nothing happens with time. `combat` (`spawning` + `fighting`):
automatic. `resolve`: rewards and camp results, then back to `prep` with the next wave's fronts shown. `travel` and
`lost` are unchanged.

**D2. Manual start.** No countdown. The wave starts only from the Start button / its key. Early-call bonus,
countdown tick sound, countdown modifiers and the "prep income limited by countdown" rule are removed.

**D3. One action gate at command level.** `game.can_act(action: String) -> bool` is the single predicate. In combat
it refuses `build, sell, move, buy_rune, buy_body, combine, craft, graft, socket, unsocket, policy, merchant,
structure, scout`. Every command function checks it first (not just the UI), so shortcuts, drag-drop, callbacks, dev
key paths and HUD buttons are all covered. While any pause is active **every** gated action is refused, in any state.
Read-only inspection (tower card, rune inspector, enemy card, craft page browsing, map, logs) stays open in combat.

**D4. No tactical pause — Model A (user 2026-12-01, final).** There is no Space pause, no pause button, no pause
budget, no counter. Combat runs automatically without gameplay intervention. **Esc** opens the conventional pause
menu: it stops the simulation and every gameplay action is locked while it is open (`can_act`). A structure decision
also holds the simulation (its own choice is the action). Tests/tools freeze the simulation through an internal
`paused` flag that no player input reaches.

**D5. Speeds 1×/2×/3× (+5× unlock) stay.** Simulation step is bounded by `MAX_SIM_DT`; an equivalence test proves the
same damage, mana, spawns, trigger counts and rewards at every speed for a fixed seed (Stage A test).

**D6. No mana from waiting.** `mana_regen_per_s` stops producing idle income. Income sources: kills, wave clear,
camp destruction, mana-rune mechanics (siphon/mark), artifacts, structures, merchants. Passive regen's measured
share of income (baseline) moves into wave-clear and kill rewards so the total per wave is comparable at first;
then the economy is re-tuned for the new map (§5). Artifacts/nodes/curses that scale regen or countdown are reworked
(list in `ARTIFACT_CATALOG_V2.md`; `dry_spring` and `short_fuse` curses are redesigned).

## 2. Map — central castle and road network

**D7. Topology.** The castle sits near the map centre inside a **castle compound** (non-buildable grounds, walls as
decor). Exactly **four principal roads** leave its four gates (N/E/S/W) and wind outward on the grid with the
existing straight-leg rules. Each road is a tree: **junctions** spawn **side roads** (6–18 tiles), side roads may end
in a **dead end**, a **structure**, or a **camp**; a principal road may continue past a camp to a farther camp.
Roads never touch each other except at their own junctions; parallel legs keep ≥ 3 cells between them (tower room).
Rivers stay; where a road crosses water it gets a bridge.

**D8. Road graph contract (`scripts/world/road_net.gd`, pure data).** Nodes `{id, cell, kind: gate|junction|bend|
end|camp|structure_access}`, edges `{a, b, cells[]}`, `roads[0..3]` (principal road id per gate), and for every
hostile spawn a **route**: ordered cells from the camp to its gate. Routes on the same principal road share their
trunk cells. Everything derives from the seed (saves regenerate it); new runs opt in through a run modifier
`roads_v1`, flagless saves keep the old single path.

**D9. Hostile distribution.** At least **three** principal roads carry camps; one road may be peaceful (structures and
exploration only). Minimum **7 camps**; Map 1 starts with **8 camps** across 3 hostile roads *(e.g. 2/3/3)*, Map 2 with
**9** *(3/3/3 or 2/3/4)*, Map 3 with **10** *(3/3/4 or across 3–4 hostile roads)* (D19). Which road is peaceful
varies by seed and is never shown. Camps can be sequential on one road (outpost → town → fortress) or on branches. The peaceful road always carries at
least one structure (generator rule, not a UI tell — critique 1 Dec).

**D10. Building anywhere discovered.** Any discovered, physically valid, unoccupied cell is buildable. Camp
footprints, structures, road, water, castle compound stay blocked. Camp-conquest build unlocks are removed. No
castle relocation.

**D11. No trivial universal castle defense (revised 2026-12-02).** `[Decided direction; r=7 is Experimental]`
Zero dual-road tower cells is **not** the actual design objective. The objective is to prevent ordinary castle-side
placement (range 4) from trivially dominating every defensive front, while preserving interesting multi-front
opportunities for long-range bodies, supporter networks and advantageous terrain. Alternative compound radii
(`r = 4, 5, 6, 7`) and road approaches are benchmarked via `tools/road_coverage.gd` + actual GPU captures measuring
buildable area lost, ordinary vs long-range vs supporter coverage, empty central terrain, enemy exposure time, and
spawn-to-first-contact time. Do not decorate an oversized compound to hide a geometric problem.

**D12. Structures attach by data.** Each structure type declares a placement rule in `data/structures_v1.json`
(`placement: {anchor: roadside|junction|dead_end|branch_end, dist_min, dist_max, per_map}`); the generator places
any type through that rule. No per-type generator branches; a new structure is data + its interaction script.

## 3. Camps and the global wave director

**D13. Independent camps.** A camp has `{id, archetype, road, route, attacks_total, attacks_left, local_attack,
threat_class, composition, discovered, status: waiting|attacking|destroyed}`. Archetypes *(start)*:

| archetype | attacks | threat × | where | final attack |
|---|---|---|---|---|
| outpost | 2 | 0.75 | near half of a road / branch | champion (light) |
| camp | 3 | 1.0 | anywhere | champion |
| town (fortified) | 4 | 1.3 | outer half | champion + escort |
| fortress | 5 | 1.7 | road ends, ≤ 1 per map | warlord champion |

Compositions reuse the six existing camp templates as **profiles** (swarm, fast raiders, armored, distributed,
shielded, healers) — chosen per camp, so each front has an identity the player learns by watching.

**D14. Champion.** A camp's last attack carries its champion; the camp is destroyed only when that attack is cleared
with the champion dead (today's rule, per camp). If the champion survives (leaks), that attack is repeated later.

**D15. Director (revised 2026-12-02).** `[Implemented in Stage C; parameters Experimental]` Global wave `w` launches
a set of camps. The schedule is computed deterministically from the seed at map start (and recomputed from the same
seed + camp state after a champion retry). Constraints:
- waves 1–2 single front from a near camp (D17);
- parallel distinct-front cap rises with progression *(experimental: ≤ 2 from wave 3, ≤ 3 from wave 9)*;
- **intentional coordinated same-road attacks** (revised §3.1): two camps on the same principal road sometimes
  intentionally launch together (not merely as a feasibility fallback), creating a concentrated single-front surge
  distinct from multi-front splits;
- rear camps have lower initial attack weight until a front camp on that road has attacked, but never require the
  front camp's destruction;
- **front exhaustion guard** (revised §3.2): prevent an entire hostile road from exhausting excessively early without
  artificially locking every front until the final wave;
- feasibility guarantees all remaining attacks fit without deadlock.

**D16. Information and Discovered Camp Inspection (revised 2026-12-02 — FINAL CORRECTION).** `[Decided]`
- In `prep`, reveal only the **attack directions** (gates/principal roads) of the immediately upcoming global wave
  (gate banners + road glow up to the discovered edge). Never reveal future wave schedules or exact upcoming enemy
  compositions.
- **Discovered camps MUST expose remaining attack opportunities (`attacks_left`)** in their inspection UI, alongside
  camp identity/archetype, physical location, status (`standing` / `defeated` / `routed`), and previously observed enemy
  kinds (`seen_kinds`). This supersedes the earlier proposal to hide `attacks_left` on discovered camps. Exact future
  wave numbers remain hidden.
- **Undiscovered camps leak nothing:** no label, marker, tooltip, minimap pin, notification naming them, enemy origin
  label, reward modal leak, or destruction VFX. An undiscovered camp destroyed earlier shows as ruins when discovered.
  Silence of a road is not given special UI treatment.

**D17. First wave fair.** `[Decided]` Wave 1 is single-front from a near outpost/camp, threat sized for the starting wallet.

## 4. Difficulty mathematics

**D18. Threat per wave (revised 2026-12-02).** `[Experimental — do NOT finalize from old wave-25 compression]`
Stage C implements the starting formula `T(w) = T0 · g_m^(w-1) · m^(map-1)` with multi-front base share
`F_base = T(w) · k^(-front_exponent)` and front-weighted camp shares. Per the 2026-12-02 review (§5), do **not** blindly
compress legacy wave-25 threat into wave 15; use the rebuilt strategy-oriented player framework (`PLAYER_POLICY_SPEC.md`)
in Stage D to compare linear, bounded exponential, piecewise, and hybrid growth curves alongside champion-inclusive
budgets and alternative front-pressure exponents. The director must **never** dynamically counter the player's build.

**D19. Map length.** `[Experimental]` Current test configurations: map 1 = 8 camps / 15 waves, map 2 = 9 / 15, map 3 =
10 / 16 *(experimental; continue evaluating alternative camp counts and attack distributions with runtime simulations)*.
Three maps (biomes) stay.

## 5. Economy

**D20. Rewards split.** `[Decided direction; numbers Experimental]` Wave clear = one global reward per wave (not per
camp). Camp destruction = its own reward (stones + relic chance, scaled by archetype). Kills unchanged per enemy.
Starting mana (`120` provisional), kill rewards, wave rewards, camp rewards, and Mana Stone income will be recalibrated
in Stage D using the validated strategy-oriented bot framework, preserving Mana rune specialization.

**D21. Castle shop sells unlocked grades directly.** `[Decided; Implemented in Stage A]` Pick family + any unlocked
grade. Price = exact cost of assembling it by hand right now (next `2^(g-1)` G1 prices + combine fees); advances the
purchase counter by `2^(g-1)`. Specific to the castle shop; bought runes have no grafts. Manual combine stays.
Traveling merchants keep their distinct identities, packs, gambling and random stock.

**D22. Sell/relocate.** `[Decided]` Selling refunds 50 % of `min(paid, rebuild)` in `prep` only (D3). Do not
automatically reduce selling losses or add unrestricted relocation; special recovery opportunities come from exploration
(e.g., Abandoned Forge body recovery, Salvage Seal).

## 6. Fog hints

**D23.** `[Decided; Implemented/Verified via GPU]` Undiscovered structures and camps remain rendered; only naturally
protruding tall geometry above the fog slab (rooftops, banners, tall stones) provides organic hints. Discovery state,
interaction, inspection, minimap visibility, and hidden info remain strictly separated. Watchtower discoveries update
these systems cleanly without adding omniscient map markers.

## 7. Later stages (designs in their own files)

- Testing & policy rebuild: `PLAYER_POLICY_AUDIT.md`, `PLAYER_POLICY_SPEC.md`, `POLICY_VALIDATION_RESULTS.md`,
  `GAMEPLAY_SIMULATION_MATRIX.md`, `BUILD_BENCHMARK_RESULTS.md`.
- Artifacts v2 (6/8 capacity, Quiet Watch rejected, Mint Licence / Ancient Foundation / Merchant Kingdom revised):
  `ARTIFACT_CATALOG_V2.md`, `ARTIFACT_INTERACTION_MATRIX.md`.
- Structures + merchants v2 (Watchtower camp reveal, Forge tower-body dismantle, Shrine of Two Roads rejected,
  Curated Crafted-Rune Discoveries): `STRUCTURE_CATALOG_V2.md`, `STRUCTURE_INTERACTION_CONTRACTS.md`,
  `CURATED_BUILD_POOL.md`.
- Rune identity + Water rework (Basin Share experimental; multi-candidate study): `RUNE_IDENTITY_AUDIT.md`,
  `WATER_REWORK_CANDIDATES.md`.
