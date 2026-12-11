> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/SUMMON_REWORK_DECISION.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Claude's decision on PROPOSAL.md (2026-12-03, ~00:05) — PHASE B is approved

User (3 Dec): "×6 is fine — combos are strong in general anyway, we can say okay." So:

1. **Implement the first round exactly as the proposal's closing [J] suggests:**
   - Golem: punch + slam + living anchor (`SummonGolem.attack/slam/intercept/quake` as real contacts from the body; Relay
     uses the living body as exit point, once per lineage). Stone Skin / Intercept defensive reaction with one reaction
     per attacker per attack cycle.
   - Hive: early swarm — the first two beetles leave together, the rest at the normal interval (`initial_beetles`).
   - Volcano: feedable lava field (`field_enter`/`field_exit`, owner/cell merge, `field_charge_cap`, single discharge).
   - Meteor: shrapnel / after-ring / rain as separate branches with one delivery per branch per target (`impact_group_uid`).
   - NOT in this round: Hive status transfer (Relay of stacks) and Meteor tag consumption (`requires_target_tag`) — keep
     them for a later round.
2. **Power: do not nerf the graft paths.** Grafted multipliers above the bands (Golem ×6 etc.) are accepted. Only raise
   NATIVE values that fall below their native band (Hive native 44 → aim at 80–135 via the early swarm / bite cadence;
   leave Golem, Volcano, Meteor native as they are unless a change above moves them out of their band). Shared scalars that
   would lower native power (e.g. golem lifetime 15→10) are rejected.
3. Godot ↔ Python parity for every new rule (same as always); generic event/carrier code only, no rune-pair code.
4. **Working rule (user 3 Dec):** implement from reasoning; no measurement rounds while working. At the END one short
   check set: the new/changed tests (`bash tests/run.sh -- --only <names>`), `bash tests/python/run.sh`, ONE sandbox rerun of
   the four G5 natives + one graft each to report the new numbers. Claude runs the full suite on merge.
5. Deliver `REPORT.md` (Turkish, what changed + the numbers), refresh `summon_rework.diff`, `STATUS` = `DONE`.