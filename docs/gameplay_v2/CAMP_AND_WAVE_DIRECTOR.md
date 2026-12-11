# Camps and the global wave director (Claude design, Stage C)

Contracts D13–D19 in `GAMEPLAY_V2_DESIGN.md`; this file is the algorithm C1 implements. *(start)* = tune by simulation.

## 1. Data

`data/camps_v2.json` (new):

```json
{
  "archetypes": {
    "outpost":  {"attacks": 2, "threat": 0.75, "champion": "light",   "reward": {"stones": 4,  "relic": 0.0}},
    "camp":     {"attacks": 3, "threat": 1.0,  "champion": "normal",  "reward": {"stones": 6,  "relic": 0.35}},
    "town":     {"attacks": 4, "threat": 1.3,  "champion": "escorted","reward": {"stones": 9,  "relic": 0.6}},
    "fortress": {"attacks": 5, "threat": 1.7,  "champion": "warlord", "reward": {"stones": 14, "relic": 1.0}}
  },
  "profiles": ["swarm", "raiders", "armored", "distributed", "shielded", "healers"],
  "director": {
    "waves_per_map": [15, 15, 16],
    "camps_per_map": [8, 9, 10],
    "parallel_cap": [[1, 1], [3, 2], [9, 3]],
    "front_exponent": 0.6,
    "local_step": 0.12,
    "rear_weight": 0.35,
    "repeat_penalty": 0.25,
    "idle_front_bonus": 0.4
  }
}
```

`profiles` map onto today's six `camp_templates` (kind weights, caps, specials introduction order); a camp keeps its
profile for its whole life. Profile assignment: seeded, no two camps on the same road share a profile when avoidable,
specials-introducing profiles (shielded/healers) not before wave 5 in practice (their first attack is scheduled ≥ 5).

## 2. Threat

`T(w) = T0 · g_m^(w-1) · m^(map-1)`. Fit `T0` = today's wave-1 template threat (camp 1 `threat_per_wave[0]`), per-map
`g_m` so `T(waves_per_map[map-1])` = today's wave-25 threat, and `m` = today's per-map factor. With `k` active fronts
(distinct principal roads), front `f` gets base share `F_base = T(w) · k^(-front_exponent)`. If front `f` launches
camps `C_f`, its effective front budget is `F_base · mean_{c in C_f}(threat_class(c))` split among `c in C_f`
proportionally to `threat_class(c)` (for a single camp, this equals `F_base · threat_class(c)` identically; for a
same-road merge, two camps never exceed one front's weighted budget). Each camp's share then multiplies by
`(1 + local_step · (i-1))`, `i` = its 1-based local attack index. Final attack adds the champion (today's boss threat
14 × archetype champion factor). Enemy HP scaling uses global progression (`w`, map) — not the old `camp index` — so a
rear camp attacking late is late-strength.

## 3. Schedule (deterministic, computed at map start)

Inputs: camps with `attacks`, `road`, `rank_on_road` (0 = nearest the castle), seed. Output: `schedule[w] = [camp ids]`
(1-based wave index `w = 1..W`; upcoming wave in prep is `w_next = completed_wave + 1`).

1. `W = waves_per_map[map-1]`; `A = Σ attacks`. `parallel_cap` caps **distinct active fronts (principal roads)** per
   wave (`1` on waves 1–2, `2` on waves 3–8, `3` on waves 9+); additionally at most **1 camp per road per wave** unless
   same-road merging is required by feasibility (same-road merge stays within 1 front). Feasibility: if remaining
   attacks exceed remaining distinct-front capacity, allow same-road merging first, then add waves (never drop attacks).
2. Per wave, `slots(w)` = number of camps launched, chosen so `Σ slots = A`: start with 1 everywhere, then add parallel
   slots in later waves first (respecting `parallel_cap` on distinct roads), seeded jitter so not every late wave is maximal.
3. Fill waves in order. Candidate score for camp `c` at wave `w`:
   `urgency = attacks_left(c) / max(1, waves_left_where_c_can_go)`;
   × `rear_weight` if a camp ahead of it on its road has not attacked yet;
   × `repeat_penalty` if `c` attacked in `w-1` (hard-filtered out unless it is the only camp left on its road or
   needed by feasibility; champion retries are exempt);
   × `(1 + idle_front_bonus)` if its road was not active in `w-1` and `w-2`;
   seeded tie-break. Pick up to `slots(w)` respecting `parallel_cap` on distinct roads, with the rule "at most one
   champion attack per wave" in waves < 6.
4. Deadlock guard: before committing wave `w`, verify remaining attacks fit in remaining waves under the caps; if not,
   prioritize the most urgent camps (allowing same-road merge before adding a wave).
5. Wave 1 and 2: single front, from a rank-0 outpost/camp (D17).
6. Champion leak rule (`[Decided & Implemented 2026-12-02]`):
   - No champion retry loop. On a camp's final attack (`attacks_left == 1`), killing the champion sets `attacks_left = 0`,
     `status = "destroyed"`, and pays full camp stones + relic roll.
   - If the champion leaks and hits the castle on that attack, it deals heavy archetype-scaled castle damage
     (`data/camps_v2.json` `champions.*.castle_damage`: `light 4`, `normal 6`, `escorted 8`, `warlord 10` out of 20 HP),
     the camp immediately ends (`attacks_left = 0`, `status = "routed"`), and yields **zero** camp reward (no stones, no
     relic offer). Schedule length never bloats with retry waves.
7. Intentional coordinated same-road attacks (revised 2026-12-02 §3.1):
   - Same-road merges must NOT occur exclusively as a scheduling feasibility fallback. From wave 5+, when a hostile road
     has ≥ 2 standing camps, the director deliberately schedules occasional coordinated same-road waves (data parameter
     `coordinated_same_road_chance` in `data/camps_v2.json`), producing a concentrated single-front push distinct from
     multi-front splits.
8. Front exhaustion guard (revised 2026-12-02 §3.2):
   - Apply a soft weight dampener when scheduling a camp's final attack would exhaust the last standing camp on its
     principal road excessively early (e.g. before wave `floor(W * 0.6)`), without forcing every front to stay alive
     until the final wave.
9. Map end: the map is won as soon as every camp is `destroyed` or `routed` — there are never empty "free reward" waves.
   The wave count is whatever the schedule needed (≈ `waves_per_map`). Flagless legacy saves (`!has("roads_v1")`) keep
   the legacy single-path wave scheduler and map length untouched.
10. Four hostile roads: the parallel cap (≤ 3 fronts) still holds; one road simply waits.
11. Same-road merge: camps on one road in the same wave form one front; their shares follow §2's front-weighted split
    (never more than one front's budget); kills/leaks/champion stay booked per camp.

Save (corrected, critique 1 Dec): champion deaths depend on play, so the schedule cannot be rebuilt from the seed
alone. Store per camp `{attacks_left, status (waiting|destroyed|routed), retries, seen_kinds}` plus `completed_wave`;
the remaining schedule is recomputed deterministically from seed + these states. Discovery stays in the explored-cells
blob; ruins derive from `status`. Autosave always fires **after** the full wave-end resolve pass (camp results + rewards
queued), never before.

## 4. Runtime

- `start_wave()` launches every camp in `schedule[w]` (`w = completed_wave + 1`); each camp gets its own spawn stream on
  its route (existing `mix_release_plan` per stream). Same-road camps share the trunk crowd (ROADS-V1).
- Every enemy carries `camp_id`. Kills, leaks and the champion flag are booked per camp.
- The wave ends when all streams are empty and no enemy is alive; then, per launched camp (in camp-id order):
  - if `attacks_left > 1`: `attacks_left -= 1`;
  - if `attacks_left == 1` (final attack): if champion died → `attacks_left = 0`, `status = "destroyed"` (+ reward);
    else if `retries == 0` → `retries = 1` (`attacks_left` stays `1`, retry queued);
    else → `attacks_left = 0`, `status = "routed"` (no reward).
  - global wave reward is paid once.
- Resolve modal queue: if multiple camp relic offers (or structure hooks) trigger on one wave end, they queue and open
  **one at a time** in deterministic camp-id order before returning to `prep` (autosave fires once resolve completes).

## 5. Rewards (D20)

Wave clear: one global reward. Camp destroyed (champion killed): `stones` + `relic` chance (choice of 3, the boss source weights by
archetype instead of camp index). Undiscovered camp destroyed: reward is still paid, the message says "a camp fell"
without naming or locating it; its node switches to ruins silently.

## 6. Information (D16 — revised 2026-12-02)

Prep HUD: front banners on the gates of `schedule[completed_wave + 1]` (gate arrows + road glow up to the discovered
edge) — never which camp, never counts, never later waves.
**Camp card (discovered camps only — FINAL USER CORRECTION 2026-12-02):** shows camp identity & archetype, physical
location, **remaining attack opportunities (`attacks_left`)**, standing / defeated / routed status, and enemy kinds
already seen from it (`seen_kinds`). Never shows exact future wave numbers.
Enemy strip in prep is removed on `roads_v1` (OPEN_DECISIONS 1); in combat the strip shows kinds as they appear.
Dev Mode overlay shows the full schedule. Undiscovered camps leak nothing via notifications, enemy origin labels,
reward modals, minimap markers, or VFX.

## 7. Tests and simulations C1 delivers

- 10 000 seeds: schedule always complete, no deadlock, wave 1–2 single front, cap respected, no camp twice in a
  row unless forced, front activity distribution (each hostile road active in ≥ 25 % of waves *(start)*).
- Runtime: two camps on one road + one on another in the same wave; per-camp booking; champion retry; save/load
  between waves mid-map regenerates the identical schedule.
- `tools/director_sim.py` (or GDScript headless): wave/attack/parallel histograms per map, CSV for SIMULATION_RESULTS.

## 8. Front indicators — visual design (Claude; implement exactly, report open visual questions)

- **In the world (primary):** at each gate of a next-wave front, the existing `assets/props/v2/camp4_banner.glb`
  rises out of the compound wall (0.35 s ease-out, voxel-snapped, quarter turns), and the road from that gate glows
  with the existing path-highlight material up to the discovered edge. Banners sink when the wave starts. No text.
- **On the HUD:** inside the existing next-wave row (where the enemy strip was), one 28 px direction chip per front:
  factory glyph `icon.ui.arrow` rotated to the gate's direction **relative to the current camera yaw** (it turns
  with Q/E), tinted the danger red token. Hover: the gate's name ("North gate"). Click: camera focuses that gate.
  No counts, no camp names.
- **Combat:** chips stay; the enemy strip appears beside them and fills with kinds as they spawn.
- **Camp destroyed:** discovered → the existing collapse VFX; undiscovered → silent, ruins on discovery.
- Factory glyph request for later polish (Claude): `icon.ui.front` (crossed blades). Until then `icon.ui.arrow`.
