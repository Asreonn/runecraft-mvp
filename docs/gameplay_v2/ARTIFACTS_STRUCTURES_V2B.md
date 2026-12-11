# Artifacts and structures V2b — design completion (Claude, 2026-12-02)

Status: **design decision** (Claude is the design authority). Numbers marked *provisional* are re-measured by the
progression matrix (`docs/gameplay_v2/PROGRESSION_BALANCE.md`) and may change without a new design.
Preserved: six initial artifact slots, eight through Grace; Rare available from the start; Legendary locked behind
progression; Quiet Watch rejected; first-leak champion rule (heavy castle damage, rout, no reward).

## L06 Merchant Kingdom — merchant-specific Royal Offers

One additive Royal Offer at **every** active merchant, including the Relic Dealer (`artifact_keeper`, previously
excluded by `is_keeper`). The offer never replaces or reorders discovered stock. Its id is
`<merchant>_royal_<cycle>` (castle: wave; traveling: that merchant's own `stock_cycle`), rolled from a seed derived
from that id only, so reloading, unequipping/re-equipping or reopening the panel can never reroll it, and its sold
state persists with the merchant.

| Merchant | Royal Offer | Price (never cheaper than the normal route) |
|---|---|---|
| castle | Royal Rune: an unlocked rune at G2 (G3 from map 2), ≤ account shop grade cap | `rune_grade_cost` (unchanged) |
| tower_smith | Royal Body: a body one grade above its normal stock roll, unlocked bodies only | undiscounted `body_price` |
| runesmith | Royal Recipe: one curated pre-crafted rune (`data/curated_builds_v1.json`) whose families are all unlocked and whose grades are ≤ the shop grade cap | Σ `rune_grade_cost` of its nodes + graft fees |
| charm_seller | Royal Charm: one charm one quality tier above its stock's best (capped at the top tier) | its normal price at that tier |
| pack_trader | Royal Pack: one sealed pack one quality above its best stock pack (capped) | `Packs.price` |
| artifact_keeper | Royal Relic: one extra artifact roll with the dealer's source and rarity floor +1 (Rare→Epic); Legendary only when the account has it unlocked | the dealer's normal price for that rarity |

If an archetype cannot form its offer (nothing unlocked fits), it shows no Royal Offer rather than a fallback.
Visuals: the same card component as that merchant's normal offers plus the existing royal treatment.

## N18 Roadside Fortune — exploration → commerce

Replaces "+3 % damage per 2 discoveries". New rule: every road structure or traveling merchant **discovered by
exploration while N18 is held** grants one **Trade Favour** (held max 3). Buying any merchant offer (stones or mana,
including Royal Offers; never the Mint exchange) consumes one Favour and costs 30 % less (rounded down, min 1).
Not counted: watchtower reveals, the starting reveal, structures seen before N18 was taken. Removing N18 clears the
Favours. Params *provisional*: `{"discount": 0.30, "max_favours": 3}`.
UI: the merchant card shows the discounted price while a Favour is available; the artifact's slot shows the
Favour count (same count badge component the slots already use for stacks, if any; otherwise report).

## N25 Elemental Covenant — only meaningful families count

A family beyond the root's counts only when a rune of that family in the tower's tree has grade
`≥ max(2, root_grade − 1)`. A G1 graft (or a far lower-grade graft) on a high-grade root no longer buys the bonus.
Bonus unchanged (+8 % per qualifying extra family, max +40 %) *provisional*.

## N10 Mint Licence

Keep the castle exchange tile (base 14 mana + 1 per use, max 4 per wave) *provisional — re-evaluated with the new
tower price model*. Required invariants with tests: the per-wave quota survives unequip/re-equip, sell/re-pick,
save/load and panel reopen; it resets only on a new wave; discounts never apply; no mana↔stone loop exists anywhere
that returns more mana than was spent (check pack removed-value, refunds, structure stone rewards).

## N15 Ancient Foundation

Unchanged rule (different-type same-grade bodies; the player-selected primary survives at +1 grade; the donor is
consumed). Required: a full UI + transaction test (drag-drop and click paths, armory full, grade 5 cap, refusal
leaves both bodies untouched, save/load mid-run). Strategic value is measured by the matrix under new prices.

## Abandoned Forge — melt option

If the armory has no existing way to turn an unused body into stones, the forge offers a second, mutually exclusive
card: **Melt** — pick one unused armory body (never a placed tower) and receive 50 % of its current undiscounted
`body_price` in stones. One use per forge (Recover OR Melt). If an armory sell already exists, do not add Melt and
record that in DECISIONS instead.

## Curated runestones

Add recipes that teach a mechanic at accessible grades (G2–G3, starting families first, more for later unlocks).
A recipe ships only if it compiles cleanly and its measured DPS in its role (`tools/build_bench.gd`) is at least that
of a plain rune of the same root grade; failing candidates are listed in the report, not shipped.

## Outpost artifact chance (experiment, not a decision)

`camps_v2.archetypes.outpost.reward.relic` (today 0.0) is measured at 0.0 / 0.15 / 0.25 by the progression matrix.
Rewardless rout on first leak stays.
