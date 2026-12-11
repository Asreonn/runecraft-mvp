<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
Now I have a thorough understanding of the game systems. Let me create the traveling merchant v2 design.
Done. Created `docs/design/MERCHANTS_V2.md` with 7 distinct traveling merchant specializations:

| # | Specialist | Core Hook | Special Transaction |
|---|------------|-----------|---------------------|
| 1 | **Mana Stone Broker** (The Argent) | Mana ↔ Stone conversion at drifting rates | Lock rate for 3 waves (3 Stones) |
| 2 | **Rune Fence** (The Graftmonger) | Pre-grafted runes + graft fee vouchers | Graft preview (10 Mana), bulk graft 2→1 (30 Mana, 15% off) |
| 3 | **Grafter** (The Suture) | Graft service for Stones, mechanic swap | Insurance (5 Stones), mechanic swap (preserves host) |
| 4 | **Body Smith** (The Framewalker) | Targeted tower bodies, forge, shape transplant | Forge 2 bodies → +1 rarity (diff classes), shape transplant 25 Stones |
| 5 | **Cartographer** (The Pathfinder) | Camp intel, road forecast, fog scrolls | Scout contract (40 Mana, reveal 2 camps), path guarantee (15 Stones) |
| 6 | **Curse Buyer** (The Hollow) | Buys curses, sells cleanses/transfer/keys | Curse investment (5 Stones/wave ×3, returns upgraded), amalgamation |
| 7 | **Essence Distiller** (The Alembic) | Element essences, status catalysts, element converter | Distillation (3 essences → vial), catalyst synthesis, element swap (grafts preserved) |

Each has:
- **Sell/buy lists** with concrete pricing formulas anchored to game economy (base 12 Mana/Stone, tower base 8 Stones, graft fee 20 Mana)
- **Why detour** — specific build/strategy reasons
- **Artifact interactions** — table mapping 15+ artifacts/curses to each merchant
- **Exploit risks** with mitigations (buyback caps, one-per-visit, class-different forge, curse upgrade guarantee)
- **Discount isolation** — explicitly never touches castle shop

Spawn: every 2–4 waves on roads, 3-wave lifetime, weighted pool, no duplicate specialization per map.
