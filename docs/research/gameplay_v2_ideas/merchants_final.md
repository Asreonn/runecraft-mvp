<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
Now I have a complete understanding of all the game systems. Let me write the revised `MERCHANTS_V2.md` that addresses every critique point.
Done. Created the revised `docs/design/MERCHANTS_V2.md` with six distinct traveling merchant specialisations that address every critique point:

### Key fixes from the critique

| Issue | Resolution |
|-------|------------|
| **Wrong anchor numbers** | All prices now use exact values from `rune_mechanics_v1.json` (mana_regen 2.0, mana/kill 6, wave_clear 65+7w, graft_fee 20×1.3^(N−2), tower_cost_base 8, etc.) |
| **Rune Fence / Grafter overlap** | Both **removed** — they duplicated castle shop (D21) and craft table. Replaced by **Scrapcode** (rune recycling → essences + fragments) which has a unique mechanic. |
| **Voucher/mana arbitrage** | Eliminated — no vouchers, no cross-currency pricing. Scrapcode pays mana for runes, stones for fragments. |
| **R01 misapplied to Broker lock** | Fixed — R01 only reduces graft fees in **mana** (now correctly only on Scrapcode's graft removal). |
| **`dry_spring` giving better broker rate** | Fixed — curse only reduces passive regen; no merchant interaction. |
| **Clean-host pricing in stones** | Removed — castle shop sells any unlocked grade directly (D21). |
| **Path Guarantee** | Removed — trivialised weighted spawn table. |
| **Curse Investment "content promise"** | Made deterministic — fixed upgrade table (8→8 mappings), not random. |
| **Graft Insurance** | Removed — preview shows exact outcome; insurance covered buyer's remorse only. |
| **Body Forge laddering** | Fixed — requires **different classes**; 60% of higher cost; cannot combine same class. |
| **Discount isolation** | Explicit table (§5) — no merchant touches castle shop. C02, R01, curses all documented as no-effect where appropriate. |

### The six final specialisations

1. **The Argent** (Broker) — Mana⇄Stone conversion with drifting rate + 3-wave lock
2. **The Hollow** (Curse Buyer) — Buys curses, sells cleanses/transfer, **Curse Investment** (15 stones/3 waves → deterministic upgrade), Amalgamation
3. **The Pathfinder** (Cartographer) — Camp Intel, Road Forecast, **Scout Contract** (40 mana → full reveal of next 2 camps)
4. **The Framewalker** (Body Smith) — Targeted bodies, **Body Forge** (cross-class → +1 rarity), Shape Transplant
5. **The Alembic** (Essence Distiller) — Essences, **Essence Vials** (+1 effective grade for 3 waves, non-stacking), Element Swap (grafts preserved)
6. **The Scrapcode** (Rune Recycler) — Recycles runes → essences + **Rune Fragments** (advance purchase counter), buys runes for mana, free graft removal + bonus fragment

Each has concrete pricing formulas, artifact interaction table, exploit mitigations, and spawn rules.
