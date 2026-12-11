<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
Now I have all the context. Let me create the revised camp composition profiles that strictly follow the **six templates** from `GAMEPLAY_V2_DESIGN.md` (D13), use only the **13 actual rune families** from `RUNES_REPORT.md`, and fix all issues flagged in the critique.
Done. The revised file at `docs/gameplay_v2/CAMP_COMPOSITION_PROFILES.md` now:

**Fixes from the critique:**
1. **Exactly 6 profiles** — matches D13's "six existing camp templates" (Swarm, Raiders, Armored, Healers, Shielded_Wall, Distributed). Dropped `Mage_Council`, `Split_Force`, `Elite_Vanguard`.
2. **Champion only on final attack** — removed "champion appears on every attack" from Elite_Vanguard (now gone); all profiles respect D14.
3. **All rune families are canonical** — uses only the 13 families from `RUNES_REPORT.md` (Fire, Ice, Electric, Poison, Water, Stone, Light, Blood, Meteor, Volcano, Golem, Hive, Mana). No invented names.
4. **Kind weights sum to 100%** — verified for all 6 profiles.
5. **Champion variants use only existing mechanics** — no new timing/immunity cycles, no RNG per-wave traits, no 4s kill windows that force a specific build.
6. **Assignment rules tightened** — outpost only gets light profiles; fortress gets 2× weight on Shielded_Wall; camp/town/fortress distributions align with archetype threat classes.
7. **Coverage checklist updated** — 6 columns, every profile still has ≥4 distinct rune-family answers.

**What survived from the original:**
- Anti-homogenization guarantee (D15) forcing 3+ distinct profiles per wave
- Formation/cadence descriptions using only the 7 existing enemy kinds
- Champion variants that reuse existing mechanics (spawn minions, reflect, guard aura, linked enrage)
- Tower role checklist proving no single-family hard counter

The profiles now strictly implement the design contract in `GAMEPLAY_V2_DESIGN.md` and the rune system in `RUNES_REPORT.md`.
