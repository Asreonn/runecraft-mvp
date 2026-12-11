# Curated Crafted-Rune Discovery Pool (`CURATED_BUILD_POOL.md`, 2026-12-02)

Status: **`[Verified by Python compiler (`rules/python/resolver.py`); Runtime drop integration Proposed for Stage E]`**.
Machine-readable catalog: [`data/curated_builds_v1.json`](../../data/curated_builds_v1.json).

## 1. Purpose & Design Rules (§7.3)

- **Replaces standalone Echo Stone shards** as the primary crafting discovery reward from **Cave (F3+)**, **Tribe (Champion Hunt contract)**, **Caravan (high-roll chest)**, and **Merchant Kingdom (Runesmith Royal Offer)**.
- **Grade philosophy:** Uses the **lowest legal grades** (`G2–G3` hosts, `G1–G2` donors, `150–426` mana equivalent) that express each mechanical identity cleanly — giving players a creative pivot starter they can upgrade and extend rather than a finished endgame handout.
- **Diversity guarantee:** Covers **all 14 canonical rune families as hosts**, zero Electric+Poison clones, and includes 2 nested depth-2 builds to organically demonstrate multi-layer grafting inside the Craft / Inspector UI.
- **Unlock & legality guards:** Runtime draw filters by `required_families` and `min_unlocked_grade` against `unlocks.gd`. Every single recipe below was compiled via `resolver.parse → validate → compile_recipe → cost` with **0 rejections and 0 off-carrier penalties (`off_c=[]`)**.

---

## 2. Compiler-Verified Pool (19 / 19 Passing)

| # | ID | Canonical Recipe | Mana Eq. | Depth | Mechanical Identity | Best Against | Upgrade / Artifact Hooks |
|---:|---|---|---:|:---:|---|---|---|
| 1 | `cinder_blight` | `fire2{burn:[poison1:poison_tick]}` | 150 | 1 | Burn ticks inject stacking poison | Armored, Healers, Swarm | Fire G3 trail; Poison G3 anti-heal; `R02`, `N25`, `L05` |
| 2 | `frost_arc` | `electric2{chain:[ice2:chill]}` | 200 | 1 | Instant chains chill bounced squads | Raiders, Distributed, Swarm | Ice G3 freeze; Water wet primer; `R02`, `N20`, `L02` |
| 3 | `gale_hemorrhage` | `wind2{confluence:[blood1:bleed]}` | 150 | 1 | Path-gather triggers `forced_bleed` | Raiders, Distributed, Swarm | Wind G3 current; Blood G3 open wound; `N25`, `N02` |
| 4 | `shatter_beam` | `light3{pierce:[stone2:armor_shred]}` | 310 | 1 | Piercing beam shreds whole column | Armored, Shielded, Distributed | Light G4/G5; Fire burn (`burn_softens_shred`); `R07`, `N19` |
| 5 | `crater_frost` | `meteor2{meteor_area:[ice2:chill]}` | 240 | 1 | High-radius burst chills clusters | Swarm, Armored, Healers | Meteor G4 aftershock; Ice G3 freeze; `N13`, `R02` |
| 6 | `tithe_volley` | `electric2{chain:[mana1:mana_siphon]}` | 150 | 1 | Multi-target frontline mana siphon | Swarm, Raiders, Distributed | Mana G3 mark / G5 crystal; `N10` Mint, `N12` Siphon |
| 7 | `brood_venom` | `hive2{beetle_bite:[poison1:poison_tick]}` | 190 | 1 | Pursuing beetles stack poison | Distributed, Shielded, Healers | Hive G3 focus; Poison G3/G4; `L03`, `N25` |
| 8 | `molten_shred` | `volcano2{splash:[stone2:armor_shred]}` | 240 | 1 | Choke splash strips armor | Armored, Swarm, Shielded | Volcano G4 pool; Fire burn synergy; `R03`, `R07` |
| 9 | `bulwark_chill` | `golem2{stone_skin:[ice2:chill]}` | 240 | 1 | Defensive Golem retaliates with chill | Raiders, Armored, Boss | Golem G3 slam / G4 intercept; Ice G3 freeze; `N04` |
| 10 | `tidal_conduit` | `water2{wet:[electric2:chain]}` | 200 | 1 | Wet primer fires `wet_conducts` chain | Swarm, Raiders, Shielded | Electric G4 overload; pair with Ice; `N20`, `E02` |
| 11 | `ash_fracture` | `stone3{fragments:[fire2:burn]}` | 310 | 1 | Fragments ignite shredded targets | Armored, Shielded, Healers | Stone G4 fracture; Fire G3 trail; `N03`, `N13` |
| 12 | `crimson_trail` | `fire3{fire_trail:[blood1:bleed]}` | 260 | 1 | Burning road field bleeds runners | Raiders, Swarm, Healers | Blood G2/G4; pair with Wind push; `R03`, `E03` |
| 13 | `dazzling_current` | `wind3{countercurrent:[light2:dazzle]}` | 310 | 1 | Pushback field weakens support auras | Healers, Raiders, Armored | Wind G5 vortex; Light G5 lit; `R03`, `N03` |
| 14 | `glacial_prism` | `ice3{freeze:[light2:dazzle]}` | 310 | 1 | Freeze weakens nearby supports & sets up `frozen_refracts` | Healers, Raiders, Boss | Ice G4 shards; pair with Light carry; `L02`, `R07` |
| 15 | `harvest_quench` | `mana2{harvest:[water2:wet]}` | 200 | 1 | Economy mark primes targets with wet | Swarm, Raiders, Armored | Mana G3 mark; feed Electric/Ice carries; `N10`, `N12` |
| 16 | `scarlet_barrage` | `blood2{bleed:[stone2:armor_shred]}` | 200 | 1 | Moving bleed ticks strip armor | Armored, Raiders, Shielded | Blood G4 rupture; pair with Wind; `R07`, `N02` |
| 17 | `venom_pyre` | `poison2{toxic_stack:[fire2:burn]}` | 200 | 1 | Poison stack threshold ignites burn | Armored, Healers, Boss | Poison G3/G4; pair with Stone shred; `R02`, `L05` |
| 18 | `cyclone_lacerator` | `wind2{confluence:[blood2:bleed{bleed:[stone1:stone_hit]}]}` | 266 | 2 | Nested: gather → `forced_bleed` → stone hits | Raiders, Swarm, Distributed | Upgrade Stone to G2 shred (`N25` +24 %!); `N17`, `E02` |
| 19 | `storm_prism_lance` | `light3{pierce:[water2:wet{wet:[electric2:chain]}]}` | 426 | 2 | Nested: pierce beam wets column → `wet_conducts` chain | Swarm, Shielded, Distributed | Light G4 prism; Electric G4 overload; `N25`, `N20` |

## 3. Verification Record & Next Benchmarks
- **Compiler validation (`[Verified]` 2026-12-02):** `19/19` parsed, validated, compiled in `rules/python/resolver.py` with `rejections = 0`, `off_carrier = []`.
- **Runtime combat benchmark (`[Proposed — Stage D2/F]`):** Once `tools/build_bench.gd` lands, benchmark all 19 recipes at equal mana investment against all 6 enemy camp profiles (`BUILD_BENCHMARK_RESULTS.md`) to ensure every curated discovery feels genuinely exciting and competitive.
- **Standalone Echo Stone disposition:** Retired as default reward; only revisit if playtesting reveals demand for blank single-ability donor shards independent of curated runes.
