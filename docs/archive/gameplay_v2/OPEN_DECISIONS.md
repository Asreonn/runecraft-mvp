> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/OPEN_DECISIONS.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Gameplay V2 — open decisions & experimental hypotheses (revised 2026-12-02)

Each item distinguishes what is `Decided` vs `Experimental` vs `Open`, with the evidence required to settle it.

1. **Castle compound radius (`r = 5`) — `[Decided & Implemented 2026-12-02]`.**
   User approved `compound_radius = 5` (with `start_reveal_radius = 10.5` so the nearest outpost stays behind fog at
   start with tall geometry protruding above fog). Applied in `data/world_v1.json` and verified across `test_roads_v1`,
   `test_director_v1`, `test_policy_validate`, and `validate_worlds --roads`.
2. **Camp counts & wave lengths (`8/15`, `9/15`, `10/16`) — `[Experimental]` (§3).**
   Promising schedule values, not final. Settled by: Stage C director exhaustion metrics + Stage D validated strategy
   bot campaign runs + human playtest.
3. **Champion leak rule — `[Decided & Implemented 2026-12-02]`.**
   No champion retry loop. On its first leak, a camp champion deals heavy archetype-scaled castle damage (`4 / 6 / 8 / 10`
   HP for outpost/camp/town/fortress in `data/camps_v2.json`), the camp immediately routs (`status = "routed"`,
   `attacks_left = 0`), and yields zero camp reward (no stones, no relic). Exact `castle_damage` values remain tuneable
   in Stage D2.
4. **Difficulty & economy curves — `[Implemented provisionally, Stage D2: bounded_exp]` (§5).**
   Do not blindly compress old wave-25 threat into wave 15; starting mana `120` is provisional. Settled by: Stage D2
   comparison of linear / bounded-exponential / piecewise / hybrid curves using validated strategy policies.
5. **Artifact slot capacity `6/8` vs `5/8` — `[Decided default: 6/8]` (§6.1).**
   Default remains 6 initial / 8 max (via Grace). `5/8` is only a controlled future alternative if playtest/simulation
   evidence shows 6 initial slots weaken selection decisions.
6. **Water rework final identity — `[Implemented: Candidate E Hydrostatic Head (Stage F race winner); legacy slot-id retirement awaits user]` (§10).**
   Basin Share is an experimental candidate, NOT approved final (risk of overlapping Electric/Fire/Poison propagation).
   Compare multiple complete G1–G5 alternatives across native, host, donor, nested, single/multi-target, and supporter
   roles (`WATER_REWORK_CANDIDATES.md`, `RUNE_IDENTITY_AUDIT.md`). Settled by: Stage F multi-candidate study + sandbox
   benchmarks + user approval.
7. **Next-wave enemy strip & combat info — `[Experimentally implemented in Stage C]` (D16).**
   In prep on `roads_v1`, show only the next wave's front arrows/banners; enemy strip moves to combat (filling as kinds
   spawn), while **discovered camps show `attacks_left`, archetype, status, and `seen_kinds`** (`Decided` 2026-12-02).
   Settled by: human playtest of Stage C.
8. **Peaceful road on Maps 2–3 — `[Experimental]` (D9).**
   Map 1 has 1 peaceful road (3 hostile); Maps 2–3 can keep 1 or roll 0–1 (all 4 hostile under ≤ 3 front cap).
   Settled by: Stage C/D front-pressure simulations + playtest.
9. **Map size (`64×64`) — `[Keep 64 while validating topology]` (§2.2).**
   Do not shrink simultaneously with topology changes. Revisit only if pacing, travel-time, and exploration data demand it.
10. **Shrine of Two Roads replacement — `[Rejected; replacement optional]` (§7.5).**
    The 25 % power-transfer concept is rejected. Either replace with a genuinely strong structure concept (e.g., Rune
    Crucible / Investment Contract evaluated in `STRUCTURE_CATALOG_V2.md`) or remove the slot cleanly so structure count
    is never inflated artificially.
11. **Watchtower Ruin reveal scope — `[Proposed, awaiting Stage E validation]` (§7.2).**
    Reveals 1–2 undiscovered camps (making them inspectable with `attacks_left`), without exposing the full surrounding
    map or allowing instant build-camping around the camp unless physically scouted. Settled by: Stage E contract review
    + playtest.

12. **Map-1 difficulty wall (Stage G, §S5) — `[Resolved 2026-12-02 by the user: fresh-account failure is intentional; curve stays as control; see PROGRESSION_BALANCE.md]`.** Note: the 57 runs were fully unlocked diagnostic accounts (`new_runs_all_unlocked`), and "the cap never binds" holds only for ≤ 8 purchases — reopened for developed accounts (cap binds from purchase 11 at growth 1.26). Original text: 0/57 post-merge bot campaigns clear map 1
    (deaths W10–13); 47/48 runs end with 0 relics; `tower_price_max_mult` never binds (max 8 purchases) — the cap
    question is closed. Neon's proposals (curve relax, outpost relic chance, separate supporter/combine price counter)
    are proposals only. Claude: first separate bot spending gaps (advanced idles with 583 mana / 53 stones at W11) and
    the G3→G4 root-upgrade cost cliff (~560 mana) from the curve itself.

