# Packs and the shop (design, 2026-11-02)
> **SUPERSEDED IN PART:** Passive packs were removed (VN3-2b); live packs roll v2 bodies (`scripts/packs.gd`). Saved passive-pack escrows still validate/settle via the `removed_kinds` reader — do not delete that reader. Passive-pack rows below are history.

User decisions:
- TODO AB7: pack size sets the number of choices; quality sets the rarity pool.
- 2026-11-02:
  - Every pack has its own icon by kind.
  - The tablet behind it is shared.
  - The game renders the name, icon and price.
  - No rune packs: runes are bought one by one.
  - Tower packs instead.
  - Like Balatro, the shop sells single items and packs.

## 1. What the shop sells

- **Singles:**
  - runes (as today);
  - base towers of every class at a fixed price (AB8);
  - an occasional single passive.
- **Packs:** open into visible choices; you keep N of them. Two kinds:

| Kind | Theme / content | Icon (Penpot `icon / pack / …`) |
|---|---|---|
| Passive pack · Tempo | Momentum, Echo (attack speed, rhythm) | `passive_tempo` |
| Passive pack · Affliction | Agony, Fracture (damage over time, thresholds) | `passive_affliction` |
| Passive pack · Spread | Chain Master, Expanse | `passive_spread` |
| Passive pack · Duration | Lingering, Soul Tether (control and summon time) | `passive_duration` |
| Passive pack · Harvest | Blood Oath, Harvest (kill power, mana) | `passive_harvest` |
| Passive pack · Wild | any passive | `passive_wild` |
| Tower pack · <class> | tower bodies of that class (sharpshooter, volley, siege, nova, focus, trapper) | `tower_<class>` |
| Tower pack · Any | tower bodies of any class | `tower_any` |

The themes are the passives' real families (`passive_family_*`). No theme is invented.

## 2. Two separate axes

- **Size: how many are shown / kept.**

| Size | Shown | Kept |
|---|---|---|
| Small | 2 | 1 |
| Large | 4 | 1 |
| Mega | 4 | 2 |

- **Quality: the rarity pool.**
  - Common … Legendary.
  - Passive packs: quality raises the passive tier weights.
  - Tower packs: quality raises the rarity (body) weights.
  - An expensive pack guarantees at least one usable option:
    - passive packs: one that fits a placed tower;
    - tower packs: one affordable to place.

The pack name the game shows is "<Quality> <Size> <Kind> Pack", for example "Legendary Mega Volley Tower Pack".

## 3. Visuals (Penpot → game)

- **Background:** `PackBack`, one stone tablet per quality (5 exports). It has:
  - a stone frame with moss;
  - rune stones in the quality colour;
  - a carved magic circle with grade light;
  - an empty name plaque;
  - the price seat.
- **The game draws on top:**
  - the pack icon (monochrome, tinted with the quality colour) in the circle;
  - the name on the plaque;
  - the size pips (shown / kept) under the circle;
  - the price.
- **Tower class emblems:** `icon / class / <class>`, monochrome. They replace the old multicolour class icons; each is carved into its tower pack icon.

## 4. Open (to measure, not decided here)

- Prices per size × quality.
- Shop slots per visit.
- Which merchant (castle / traveling) sells which quality (AB9).
- Economy tests with the bots before any number is fixed (TODO AB7).

## 5. Implementation / currency addendum (2026-11-02)

All packs and body contracts use **mana stone** (`game.stones`). Rune singles
retain their mana economy. `data/shop_v1.json` owns placeholder stone prices;
small common packs cost one initial `tower_cost`, with size and quality multipliers.
No balance result is implied. The old 40-mana passive price is historical only.

A rare-or-better themed passive offer is disabled before payment when placed
towers exist but none can use any passive in that theme and quality pool. This
covers empty rune sockets and missing effect carriers without substituting a
passive from a different theme. Once a suitable rune is equipped, it is buyable.
