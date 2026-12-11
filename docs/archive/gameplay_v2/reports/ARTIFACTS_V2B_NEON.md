> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/ARTIFACTS_V2B_NEON.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Artifacts / structures V2b — Neon implementation, Claude review (2026-12-02)

Neon (agy gemini-4-neon-high, `work/artifacts_v2b`) implemented `docs/gameplay_v2/ARTIFACTS_STRUCTURES_V2B.md` and hit
its 2-hour limit while the final full Godot run was queued, so it wrote no CHANGES.md. Claude reviewed the diff against
the design, fixed one Turkish text, merged (two 3-way conflicts resolved: `buy_body` keeps both the Trade Favour spend
and the new per-role price counter; `build_bench.gd` keeps both option sets) and ran acceptance on the main tree.

- L06: merchant-specific Royal Offers at every merchant incl. the Relic Dealer; castle/tower_smith as before,
  runesmith = curated recipe, pack_trader = pack +1 quality, artifact_keeper = relic with rarity floor +1.
  **Deviation (accepted by Claude):** `charm_seller` sells runes since VN3-2b removed charms, so its Royal Offer is
  an unlocked rune one grade above its best stock rune (≤ shop grade cap, priced `rune_grade_cost`).
- N18 Trade Favours (discount 0.30, max 3; exploration discoveries while held; never the Mint exchange; the damage
  path removed); N25 qualifying families (grade ≥ max(2, root − 1)); N10 quota invariants tested; N15 click-to-combine
  path + transaction tests; Forge **Melt** (no armory sell existed): one unused armory body → 50 % of its undiscounted
  body price, mutually exclusive with Recover.
- Curated runestones: 14 candidates measured on 7 enemy profiles (`docs/gameplay_v2/sim/curated_v2b_bench.md`); 10
  shipped (each ≥ the plain rune of its root grade in mean real DPS), rejected: `cryo_snap`, `scald_tide` (uses the
  retired Water push slot), `steam_quench`, `frost_siphon`.
- Tests: `tests/test_artifacts_v2b.gd` 142/142 (Neon), stage E updated; Python suite green in Neon's copy.