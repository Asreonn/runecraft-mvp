# Follow-up (from the player, after your first pass)

The player asks: "Does it write, for each combo it thinks of, whether the mechanics SUPPORT it or not — e.g. so we
know which new mechanics to add?" Extend REPORT.md (keep everything already there) with:

1. **Combo table, new columns** for every combo you designed (and add more if useful, aim for ≥20 total):
   - `Mekanik destekliyor mu?`: **evet** (works today as intended) / **kısmen** (the effect exists but cannot reach
     the intent — say which link of the chain breaks: trigger never fires, range too short, threshold unreachable,
     budget/generation cap, carrier semantics, …) / **hayır** (no mechanic in the game can express it).
   - `Gereken mekanik`: for kısmen / hayır, the exact new or changed mechanic that would make it work.
2. **Yeni mekanik kataloğu** (new section): every new mechanic you wanted while designing combos, even ones you did
   not prototype. For each: name, one-line rule, which runes / abilities / carriers it touches, which combos it
   unlocks (refer to the table), whether it is general (works for every rune through the compiler, no pair code —
   required by the design) or rune-specific, risk (power creep, readability, performance), and implementation size
   (S/M/L, which files: `data/rune_mechanics_v1.json`, `scripts/combat.gd`, `scripts/rune_lib.gd`,
   `runes/mechanics/*.py` twins). Mark the ones you prototyped with their diff + experiment numbers.
3. **Önceliklendirme**: the top 5 new/changed mechanics by "combos unlocked per complexity", with a recommended order.
Same rules as before (work only here, keep experiments reproducible, Turkish report). End with a short final message.
