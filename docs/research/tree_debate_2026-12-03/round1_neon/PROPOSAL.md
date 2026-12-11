# Skill Tree Redesign Proposal — The Runic World Tree (Neon)

> Coalition member proposal (`work/tree_neon/PROPOSAL.md`).
> Goal: a single unified composition that **looks like a majestic branching tree from afar**, reads as **PoE2-ordered thematic clusters up close**, has **zero overlaps and zero edge crossings**, uses **only existing game stats and engine contracts**, and respects `docs/UI_RULES.md`.

---

## 1. Core Concept: Rebuild From Scratch as a "World Tree" (Canopy Up, Roots Down)

**Recommendation to Codex C2:** **Rebuild the layout generator and canvas renderer from scratch** (keeping all backend contracts: `scripts/meta/tree_engine.gd`, `build_mods.gd`, `spec_effects.gd`, `progression.gd`, `ui/meta_menu.gd` hooks `setup/refresh/fit_view/focus_half/act/refund`, and `tests/ui/spec_tree_shot.gd`). Do **not** patch the V3/V5/V6 hybrid in `ui/meta_trees_view.gd` or the polar auto-fan in `tools/meta/trees_v3.py`.

### Why a World Tree Solves Every Failure Simultaneously
- **Specialization (`Y < 0`, growing UP)** becomes a **broad, majestic Tree Canopy**:
  - One sturdy central **Trunk** rises from the Heartstone (`(0, 0)`) and splits cleanly into **3 Primary Boughs** (*Arcana & Fortune*, *Arsenal & Precision*, *Elements & Affliction*).
  - Each Bough forks into **3–4 Category Limbs** arranged in strict planar left-to-right order (never crossing).
  - Along each limb sit **true PoE2 clusters** (2-arm horseshoes, crescents, and diamonds of small passives curving around a quiet hollow center and crowning a **Notable at the apex**).
  - **Keystones** crown the outer canopy rim on dedicated plinth spurs with clear breathing room.
  - **Canopy Bridges** connect *only physically adjacent limbs* at matching altitude, forming a graceful PoE2 outer-rim arch with **zero crossings**.
- **Grace (`Y > 0`, growing DOWN)** mirrors the canopy as a **grounded Root System**:
  - Three thick curved **Taproots** (*World*, *Architecture*, *Runes*) descend from the Heartstone and split into **6 ordered Sub-Roots** (*Relics*, *Merchants*, *Features*, *Supporters*, *Towers*, *Runes*).
  - Every `start_open` node sits on the inner taproot collar (short organic segments, NEVER 12 bare rays shooting 700 px from `(0, 0)`).
  - `GT_prism → GT_marker → GT_resonance` sits on the western flank of *Towers* immediately adjacent to `GT_support_resonator` on the eastern flank of *Supporters*, turning V5's ugly cross-disc laser into a clean 110-unit neighboring root bridge!

---

## 2. Coordinate System & Macro Geometry (No `XS = 1.35` Distortion Hack)

Drop the `XS = 1.35` coordinate-divide / screen-multiply hack completely. Author everything directly in a clean 1:1 Euclidean world space proportioned for 16:9 screens:

- **Total World Envelope:** `X ∈ [-1380, +1380]` (width `2760`), `Y ∈ [-1120, +960]` (height `2080`).
- **Fit Zoom (`fit_view()`):**
  - At `1920×1080` (`canvas ≈ 1920×1016`): `zoom ≈ 0.46` — the whole World Tree (canopy + roots + outer titles) fills ~85% of the viewport with balanced negative space and zero clipping.
  - At `2560×1440` (`canvas ≈ 2560×1376`): `zoom ≈ 0.63`.
- **Half Focus (`focus_half("spec" | "grace")`):**
  - Reserves `CARD_W + 40` on the right and `28 px` on the left/top/bottom so **no leftmost/rightmost title is ever clipped** (fixing V5's `SER` / `ERLER` bug).
- **Step-Length Discipline (PoE2 Rhythm):**
  - Intra-cluster stone spacing: `72–95` world units (never colliding; minimum center-to-center distance `r_a + r_b + 26`).
  - Bough / limb step spacing: `95–155` world units.
  - **Hard rule:** No bare straight edge longer than `240` world units anywhere on the map (goodbye V5/V6's 800 px laser spokes!).

---

## 3. Whole-Composition ASCII Sketch (Both Trees Together)

```text
                                     [TOWERS CROWN]
                              (ST9 Single)    (ST10 Swarm)
                                    \          /
                [CHAIN]             [ST6 Marksman]             [CRIT]
             (SZ5 Storm)           /              \         (SC8 Total)
                 |           (ST4 Aim)          (ST5 Shot)    /      \
             [SZ4 Air]           \    (ST3)       /       (SC6)     (SC7)
             /       \            \     |        /          |         |
         (SZ2*)     (SZ3*)   [ST12]--[ST2]--[ST7]        (SC5*)    (SC4*)
         /   \       /         |        |                  \         /
      (SZE2) (o)   (o)       [ST11]     |                 (SC2)   (SC3)
        |      \   /                    |                    \     /
      (SZE1)   [SZ1]                    |                     [SC1]---(SC9 Steady)
                 \                      |                      /
  [GRAFT]         \____                 |                 ____/         [CONTROL]
 (SG4) (SG5)           \                |                /            (SK5 Control)
   \   /                \               |               /                   |
   (SG3*)   (SGG1)(SGH1) \              |              /               (SK4* Thresh)
     |        \   /       \             |             /                /           \
    (o)      [SG2]         \        [ST1 Might]      /             (SK3*)        (SKI2*)
      \      /              \       (0, -165)       /              /   \            |
       [SG1]                 \          |          /            (SKW1) (SK2)     (SKI1)
         |                    \         |         /                      \         /
 [MANA]  |                     \        |        /                        \       /
(SN4)    |                      \       |       /                          [SK1]        [AREA]
  |      |                       \      |      /                             |       (SA6 Wide)
(SN3*)   |                        \     |     /                              |           |
 /   \   |                         \    |    /                               |       [SA5 Ground]
(o) (o)  |    [MERCHANT]            \   |   /                                |        /       \
(o) (o)  |   (SM9 Whole)             \  |  /                                 |    (SA3*)     (SA4*)
 \   /   |     /     \                \ | /                                  |    /   \       /
 [SN1]   |  (SM3*)  (SM8*)             \|/                                   | (SAM1) (SA2) (SAV1)
   \     |     \     /                  |                                    |     \   |   /
    \    |     (SM2*)    (SM6*)(SM7*)   |                                    |      \  |  /
     \   |       |          \   /       |                                    |       [SA1]          [DOT]
      \  |       |          [SM5]       |                                    |        /        (SD6)   (SD7)
       \ |       |            |         |                                    |       /           \     /
        \|       |          [SM4]       |                                    |      /         (SD5* Deep)
[RELICS] \       |           /          |                                    |     /         /           \
(SE5)     \______|__________/           |                                    |____/      (SD3*)         (SD4)
  |              |                      |                                    |           /   \            |
(SE3*)   (SE6)   |                 [SB_ARC]    [SB_HEX]                      |       (SDF2)(SDB2)      (SDP2)
 /   \     |     |               (-195,-145) (+195,-145)                     |         |     |            |
(o) (SE2)(SE4*)  |                      \      /                             |       (SDF1)(SDB1)      (SDP1)
  \   \   /  \   |                       \    /                              |          \    |           /
   \ [SE1]  (SE7)|                        \  /                               |           [SD2]          /
    \  \_________|________________________ \/ _______________________________|____________/            /
=====\\===================================((O))======================================================//====
UZMANLIK ↑                           HEARTSTONE (0, 0)                                     (Horizon Y = 0)
LÜTUF    ↓                            (S00 / G00)
                                    /      |      \
                       ____________/       |       \______________
                      /                    |                      \
              [WORLD TAPROOT]       [ARCH TAPROOT]          [RUNES TAPROOT]
              (-320, +165)           (0, +185)               (+320, +165)
             /      |      \          /       \            /     |     |     \
       [RELICS] [MERCH] [FEAT]  [SUPPORTERS] [TOWERS]   [ICE] [ELEC] [WATER] [FIRE]
        GA_first GM_rt  GF_tgt  GT_sup_core  4 bodies   golem light  poison  meteor
        slots/   arch/  reroll/  3 ordered   +grades/   hive  blood  stone   volcano
        rarity/  gamb/  speed5   sub-roots   +legend          mana   wind
        5 fams   host            +constell   +exec           [D2->D3] [G4->G5]
```

*Legend:* `((O))` = Heartstone core, `(NAME)` = Keystone, `(NAME*)` = Notable, `[NAME]` / `(o)` = Small/Entry stone. Notice the **organic vase/canopy silhouette** above (`3 primary boughs → 10 limbs → horseshoes → outer keystones`) and the **mirrored 3-taproot spread** below.

---

## 4. Concrete Coordinate Blueprint (Both Trees)

All coordinates are `(x, y)` in 1:1 world units (`Y < 0` up, `Y > 0` down). Every cluster is defined cleanly by `(center_x, center_y, orbit_r)` so the generator can compute exact deterministic stone positions and circular `draw_arc` connections with guaranteed zero overlap.

### A. Specialization Canopy (`spec_v3.json`) — Anchor Coordinates

| Bough | Category Limb | Trunk / Entry `(x, y)` | Primary Cluster Center & Radius | Secondary Cluster / Sub-Arc | Outer Keystone(s) `(x, y)` |
|---|---|---|---|---|---|
| **Core** | Heartstone (`core`) | `S00 (0, 0)` | — | — | — |
| **Left Bough** *(Arcana)* | **Gate** | `SB_ARC (-195, -145)` | — | — | — |
| Left | **Relics** (`artifacts`) | `SE1 (-520, -210)` | `(-780, -245), R=105` (`SE2, SE7` → `SE3*, SE4*`) | — | `SE5 (-1120, -220)`, `SE6 (-960, -390)` |
| Left | **Merchant** (`merchant`) | `SM1 (-470, -310)` | Upper `(-780, -490), R=105` (`SM2*, SM3*, SM8*`) | Lower `(-690, -390)` (`SM4, SM5` → `SM6*, SM7*`) | `SM9 (-1080, -560)` |
| Left | **Mana** (`mana`) | `SN1 (-390, -430)` | `(-640, -640), R=110` (`SN2, SN5` + `SN6, SN7` → `SN3*`) | — | `SN4 (-860, -830)` |
| Left | **Summon & Graft** (`graft`) | `SG_GATE (-310, -470)` | Summon `(-460, -720), R=95` (`SG1, SG2` → `SGG1*, SGH1*`) | Graft `(-590, -760)` (`SG_S1` → `SG3*`) | `SG4 (-690, -960)`, `SG5 (-530, -985)` |
| **Center Bough** *(Arsenal)* | **Gate** | `ST1 (0, -165)` | — | — | — |
| Center | **Chain & Bounce** (`chain`) | `SZ1 (-175, -365)` | `(-285, -620), R=110` (`SZ_S1, SZ2*` + `SZ_S2, SZ3*` → `SZ4`) | Electric `(-405, -660)` (`SZE1` → `SZE2*`) | `SZ5 (-340, -945)` |
| Center | **Tower Arch.** (`towers`) | `ST2 (0, -310)` | ` (0, -610), R=120` (`ST3` → `ST_S2, ST4*` + `ST_S3, ST5*` → `ST6`) | Left `(-140, -455)` (`ST11→ST12*`); Right `(+140, -455)` (`ST_S1→ST7*`) | `ST9 (-110, -1020)`, `ST10 (+110, -1020)` |
| Center | **Critical** (`crit`) | `SC1 (+185, -365)` | `(+315, -640), R=115` (`SC3, SC4*, SC7*` + `SC2, SC5*, SC6*`) | Inner plinth for `SC9` | `SC9 (+350, -355)`, `SC8 (+370, -945)` |
| **Right Bough** *(Elements)* | **Gate** | `SB_HEX (+195, -145)` | — | — | — |
| Right | **Control** (`control`) | `SK1 (+375, -420)` | `(+595, -665), R=115` (`SK2, SK3*, SKW1` + `SKI1, SKI2*` → `SK4*`) | — | `SK5 (+750, -920)` |
| Right | **Area & Ground** (`area`) | `SA1 (+485, -310)` | `(+810, -515), R=115` (`SA2, SAM1, SA3*` + `SA_S1, SAV1, SA4*` → `SA5`) | — | `SA6 (+1120, -670)` |
| Right | **Decay & Tick** (`dot`) | `SD1 (+530, -185)` | `(+860, -255), R=120` (`SD2, SD3*` + `SD4, SD5*`) | Element twigs: Fire `(+940, -410)`, Blood `(+1060, -365)`, Poison `(+960, -105)` | `SD6 (+1235, -340)`, `SD7 (+1235, -170)` |

*Bridge Altitude Check:* Every one of the 10 existing bridges connects two neighboring rows in the table above (`SE2↔SM5`, `SM4↔SN3`, `SN2↔SG3`, `SG2↔SZ4`, `SZ1↔ST3`, `ST7↔SC7`, `SC4↔SK4`, `SK3↔SA4`, `SA3↔SD3`, `SAM1↔SDF1`). Every single bridge segment runs cleanly in the open corridor between adjacent limbs — **zero intersections with any trunk, bough, limb, or cluster!**

### B. Grace Root System (`grace_v3.json`) — Anchor Coordinates

`G00 (0, 0)` descends via **3 curved Taproot Trunks** (cubic Bézier channels, no fake nodes needed):

| Taproot | Sub-Root Category | Entry Collar `(x, y)` | Sub-Root Layout & Extent | Notes |
|---|---|---|---|---|
| **West Taproot** *(fork `(-320, +165)`)* | **Relics** (`artifacts`) | `GA_first (-590, +230)` | Three clean downward fans: Slots (`-960, +250`), Rarity arc (`-860.. -1120, +380..+480`), War + 5 Family Relics crescent (`-660..-940, +460..+640`) | All 12 nodes kept; short 90–120 unit steps |
| West Taproot | **Merchants** (`merchants`) | `GM_rune_trader (-465, +330)` | Left twin-prong (`GM_host1 → GM_host2` at `-590, +540`), right diamond (`GM_tower_architect`, `GM_gambler` → `GM_relic_dealer` at `-460, +620`) | `GM_relic_dealer` cleanly below its two parents |
| West Taproot | **Features** (`features`) | `GF_targeting (-320, +350)` | Neat 3-node V-root (`GF_reroll` left at `-365, +475`, `GF_speed5` right at `-265, +475`) | Adjacent to `GM_tower_architect` so secondary prereq is short & non-crossing |
| **Center Taproot** *(fork `(0, +185)`)* | **Supporters** (`towers / supporter`) | `GT_support_core (-165, +340)` | Orderly 3-prong root canopy (`X: -390..-30, Y: +440..+860`): West prong (Horizon→Annulus→Crossing), Mid prong (Director→Twins→Tracker/Weaver→Sacrifice), East prong (Pulse→Accumulator→Threshold & **Resonator** at `(-35, +570)`), culminating at `GT_support_constellation (-210, +860)` | All 14 Supporter nodes get real mapped icons (no blank black octagons!) |
| Center Taproot | **Towers** (`towers`) | Inner collar arc `(+75..+315, +310..+345)`: `GT_prism`, `GT_sentinel`, `GT_hunter`, `GT_ricochet` | Ordered left-to-right so `GT_prism → GT_marker → GT_resonance (+65, +560)` sits right beside `GT_support_resonator (-35, +570)`! Control prong (`+160`), Precision prongs (`+255, +355`), converging cleanly to `GT_B4→GT_B5 (+230, +790..+890)` and `GT_LEG→GT_executioner (+375, +790..+890)` | Eliminates V5's cross-disc laser! All 17 non-supporter tower nodes kept |
| **East Taproot** *(fork `(+320, +165)`)* | **Runes** (`runes`) | Inner collar arc `(+520..+780, +250..+360)`: `GR_ice`, `GR_electric`, `GR_water`, `GR_fire` | Four neat non-crossing elemental root strands fanning East & Southeast (`X: +520..+1180, Y: +250..+780`): Ice→Golem→Hive, Electric→Light→Blood→Mana, Water→Poison→Stone→Wind, Fire→Meteor→Volcano. Grade & Graft milestones (`GR_D2→GR_D3` at `+710, +690..+790`, `GR_G4→GR_G5` at `+920, +690..+790`) sit cleanly at the deep rune root tips | All 18 rune nodes kept; zero tangled spiderweb! |

---

## 5. Content Changes (Strictly Existing Stats Only!)

### Rules Preserved 100%
- Every single existing **Notable** (32) and **Keystone** (15) in `spec_v3.json` keeps its exact effect, cost (`2` / `3`), exclusive group, and eligibility rules.
- Every single existing **Grace** node (71) keeps its exact ID, unlock effect, cost (total 84 points, max level 85), and experience gates.
- Specialization point cap remains **60 HRP** (`data/meta/progression_v1.json`).
- **Save migration:** Existing `active_node_ids` that remain valid stay active; any profile whose active nodes became disconnected by inserting the 2 new bough gates (`SB_ARC`, `SB_HEX`) either auto-prepends the gate if budget permits or cleanly refunds stranded nodes via `tree_engine.gd` migration + unit tests. (Even simpler: if we test migration explicitly, refunding invalid/removed ids and keeping `last_valid_active` safe is already supported.)

### Minimal, High-Impact Additions to Specialization (`+20` small stones, ALL using existing `build_mods.gd` stats)
Goal: turn thin 1-node sticks into real PoE2 2-arm clusters and give the 3 primary boughs clean entry gateways:

1. **2 Primary Bough Gates (1 HRP each):**
   - `SB_ARC` (*Arcane Current / Gizem Akışı*, Left Bough gate, parent `S00`): `[fx("mana_income", "inc", 0.05), fx("artifact_power", "inc", 0.03)]` (benefits Relics, Merchant, Mana, Graft alike).
   - `SB_HEX` (*Runic Echo / Rün Yankısı*, Right Bough gate, parent `S00`): `[fx("status_duration", "inc", 0.06), fx("damage", "inc", 0.05, dot=True)]` (benefits Control, Area, DoT alike).
   - *(Center Bough reuses existing `ST1` Tower Might `+6% damage` directly as the Center Bough gate — zero extra tax!)*
2. **Mana Wheel Expansion (+4 small stones, turning 4-node twig into a 8-node PoE2 horseshoe):**
   - `SN5` (*Tithe / Öşür*): `[fx("kill_mana", "inc", 0.06)]`
   - `SN6` (*Wellspring / Pınar*): `[fx("mana_income", "inc", 0.06)]`
   - `SN7` (*Conduit / İletken Damar*): `[fx("mana_income", "inc", 0.06)]`
   - `SN8` (*Bounty / Ganimet Payı*): `[fx("kill_mana", "inc", 0.08)]` (optional inner arm completion, or keep 3 additions for a crisp 7-node horseshoe: `SN1` entry → left `SN2→SN5`, right `SN6→SN7` → apex `SN3` → keystone `SN4`).
3. **Horseshoe Arm Completions for Thin Categories (+11 small stones):**
   - **Relics (+2):** `SE8` (*Relic Polish / Eser Cilası*, `artifact_power inc 0.05`), `SE9` (*Deep Dig / Derin Kazı*, `artifact_luck flat 0.35`) — turns Relics into a clean 2-arm diamond converging on `SE3` & `SE4`.
   - **Merchant (+1):** `SM10` (*Trade Craft / Ticaret Hüneri*, `shop_first_discount flat 0.08`) — balances the Reroll arm opposite the Quality arm.
   - **Graft (+2):** `SG_S1` (*Graft Edge / Aşı Keskinliği*, `damage inc 0.08, native=False`), `SG_S2` (*Pack Instinct / Sürü İçgüdüsü*, `damage inc 0.08, summon=True`) — gives Graft a proper twin-branch root.
   - **Chain (+2):** `SZ_S1` (*Arc Span / Ark Mesafesi*, `chain_range inc 0.08`), `SZ_S2` (*Swift Ricochet / Hızlı Sekme*, `attack_speed inc 0.05`) — creates a true 2-arm horseshoe between `SZ1` and `SZ4`.
   - **Towers (+3):** `ST_S1` (*Hair Trigger / Hassas Tetik*, `attack_speed inc 0.05` leading to `ST7`), `ST_S2` (*Heavy Frame / Ağır Gövde*, `damage inc 0.06` leading to `ST4`), `ST_S3` (*High Sight / Yüksek Nişan*, `range flat 0.2` leading to `ST5`) — makes the Central Tower Crown a majestic symmetrical PoE2 horseshoe!
   - **Area (+1):** `SA_S1` (*Broad Reach / Geniş Çap*, `area_radius inc 0.06`) — creates the lower arm of the Area horseshoe opposite `SA2`.
   - **Control (+1):** `SK_S1` (*Chill Grip / Soğuk Kavrayış*, `status_duration inc 0.08`) — balances the Control horseshoe.
   - **Crit (0 additions — restructure topology!):** Make `SC2` (Crit Mult) and `SC3` (Crit Chance) the **two opposing arms** branching directly off `SC1` and converging into `SC4/SC5 → SC8`! Instant PoE2 choice with zero bloat.
   - **DoT (0 additions — restructure topology!):** `SD1` splits cleanly into upper arm `SD2 → SD3` (tick speed + Fire/Blood twigs) and lower arm `SD4 → SD5` (stacks/damage + Poison twig), both converging on the twin keystones `SD6` / `SD7`.

*Total Specialization size:* **100 nodes** (1 root + 52 small + 32 notable + 15 keystone), total cost ~161 HRP (cap stays 60 HRP). Every single category now has **7–13 nodes** — no more pathetic 4-node twigs!

---

## 6. Visual & UX Specification (Canvas Renderer From Scratch)

1. **Tapered Organic Curves (Trunk → Bough → Limb → Arc):**
   - Trunk/Taproot arteries use cubic Bézier splines with tapered widths: Trunk `11 px` → Primary Boughs `6.5 px` → Category Limbs `3.8 px` → Cluster Orbit Arcs `2.4 px` (all with dark `RU.GROOVE` outer casing `+3 px`).
   - Lit active veins glow in warm molten `RU.GOLD` (`+1 px` wider + subtle soft glow underlay); available frontier paths glow in cool `RU.RUNE`; locked paths sit in quiet dark slate (`#2E3348`).
2. **Quiet Cluster Rings (No Neon Petri Dishes):**
   - Each horseshoe/diamond cluster renders a subtle carved stone ring (`alpha 0.16`, `1.5 px`) + a tiny low-alpha watermark glyph at its hollow center. No big region discs, no hanging plates.
3. **Distinct 4-Tier Carved Stone Frames:**
   - Heartstone (`r=40`): double octagonal astrolabe medallion.
   - Keystone (`r=34`): heavy double-beveled ornate octagon with 4 corner crown studs + red `×` badge for exclusive pairs.
   - Notable (`r=24`): chamfered octagon with 4 subtle cardinal accent pips in bough color.
   - Small (`r=16`): clean bevelled stone socket.
   - Minimum screen-space floor only gentle (`small ≥ 6.5 px`, `notable ≥ 10 px`, `keystone ≥ 15 px`) so size ratios stay crystal clear even at fit zoom!
4. **Zoom-Tiered Labels & Hover Path Preview:**
   - **Fit zoom (`< 0.65`):** zero individual stone labels; clean restrained outer canopy/root category titles (`Eczar 15 px`, `alpha 0.85`, guaranteed inside viewport with `≥ 16 px` margin, fading smoothly out as zoom approaches `0.95`).
   - **Mid zoom (`0.65–1.15`):** Keystones show compact stone-pill labels (collision-checked).
   - **Close zoom (`≥ 1.15`):** Keystones + Notables show stone-pill labels; Small stones label on hover/selection.
   - **Hover Shortest-Path Preview:** Hovering any unallocated Specialization node runs BFS from `active_node_ids` and highlights the shortest legal path in pulsing cyan + appends `"Requires N HRP (path)"` to the hover tooltip.
5. **Fix Missing & Cloned Icons:**
   - Map all 14 `GT_support_*` Grace nodes to valid existing icons (zero `missing UI texture` warnings in `godot.log`).
   - Differentiate notable/keystone icons within Crit, Towers, Control, and Area using existing ability/status glyphs from `assets/ui/`.
6. **Top Bar & Cards (UI_RULES.md Compliant):**
   - Keep the existing `ui/meta_trees_view.gd` top bar (Level, XP bar, Grace points, Completion %, HRP budget, Reset, Fit, End Run when locked), optional compact search/filter field, right-side Node Inspection Card (`CARD_W = 380`), and cursor-following hover tooltip — all 1:1 scale, Eczar/Nunito fonts only, granite material.

---

## 7. Testable Acceptance Checklist (Hard Automated + Visual Gates)

Codex C2 should implement automated assertions in `tests/test_skill_tree_layout.gd` (and Python parity/check tests) covering every single item below:

### A. Graph & Topology Invariants (Automated)
- [ ] **Root branching degree:** `S00` has exactly **3** direct children (`SB_ARC`, `ST1`, `SB_HEX`) — never a 10+ ray starburst.
- [ ] **Zero node-node overlap:** For every pair `(a, b)` in both trees, `dist(pos[a], pos[b]) >= R[a] + R[b] + 24.0` (1:1 world units, no `XS` hack).
- [ ] **Zero edge-edge crossings:** For every pair of non-adjacent tree edges (AND all 10 canopy bridges in `spec`, AND all primary/secondary edges in `grace`), the rendered polyline/curve segments have **0 strict interior intersections**.
- [ ] **Zero edge-through-node collisions:** No edge segment passes within `R[c] + 6.0` of any third node `c` that is not one of its endpoints.
- [ ] **Step-length rhythm:** Every non-bridge edge length is `<= 260.0` world units (eliminates 800 px bare laser wires).
- [ ] **Reachability & Completeness:** Every existing Notable (32) and Keystone (15) effect/flag id in `spec` is reachable from `S00` within the 60 HRP budget; every Grace node (71) is reachable from `G00`, total Grace cost unchanged (`84`, max level `85`).
- [ ] **Save Migration:** Profiles with old `spec_v3` `active_node_ids` (before `SB_ARC` / `SB_HEX` insertion) migrate cleanly without crashes or invalid builds, refunding any disconnected/removed nodes deterministically.

### B. Text, Numbers, Icons & UI_RULES Invariants (Automated)
- [ ] **Zero missing textures:** Every node's resolved `TT.icon(tree, id)` exists on disk (`Assets.exists`), including all 14 Grace Supporter nodes (`godot.log` emits 0 `missing UI texture` warnings).
- [ ] **EN & TR text & numbers:** Zero raw `st3_*` keys, zero malformed format strings (`-%,0f`, `{var}`, `nan`), all node names `≤ 190 px` at 14 px, all effect lines wrap in `≤ 3` lines inside `CARD_W = 380`.
- [ ] **Viewport framing (1920×1080 & 2560×1440):** At `fit_view()`, `focus_half("spec")`, and `focus_half("grace")`, **every node and every drawn category title** lies strictly inside the visible canvas rect with `≥ 12 px` margin and does not overlap the open `NodeCard` or top HUD bar.
- [ ] **Zero label collisions:** At fit, mid (`0.85`), and close (`1.35`) zooms, zero drawn text rects intersect each other or any stone circle.
- [ ] **1:1 UI Scale Audit:** `tools/ui_scale_audit.gd` reports zero violations on the tree screen.

### C. Visual Review Gates (Host GPU Captures at 1920×1080 & 2560×1440)
- [ ] **Squint Test (Fit Zoom):** Squinting at `trees_fit_tr.png` reads unmistakably as a **branching tree canopy above + root system below** (trunk → 3 boughs → 10 limbs → crown), NOT a starburst and NOT floating petri-dishes.
- [ ] **PoE2 Cluster Test (Mid Zoom):** `trees_spec_zoom_tr.png` shows curved multi-node horseshoe/diamond arcs leading to prominent crowned Notables and spacious outer Keystones, with golden active veins glowing clearly against quiet carved stone.
- [ ] **Grace Cleanliness Test:** `trees_grace_tr.png` shows 3 grounded taproots with zero crossing lasers between Supporters and Towers, and every Supporter stone displays a real icon.
- [ ] **Conflict & Path Preview Test:** `trees_spec_conflict_tr.png` clearly highlights exclusive partners (`SC8` ↔ `SC9`) without permanent cross-map spaghetti, and hover previews shortest path + HRP cost.


---

## 8. Agreement / Disagreement with the Debate (`docs/research/tree_debate_2026-12-03/REPORT.md`)

After reading the 4-persona, 2-round debate report (`REPORT.md`), here is where Neon aligns with the debate and where we explicitly advise Codex C2 to deviate.

### Strong Agreements (Adopt Together)

1. **Hybrid 3-Up / 3-Down Macro Architecture:** Both analyses independently converged on a single shared central core (`S00/G00`), **3 Primary Boughs** growing UP (Specialization) and **3 Primary Taproots/Boughs** growing DOWN (Grace), rejecting V5's region petri-dishes and rejecting 1,300-node PoE2 bloat.
2. **Single Source of Truth for Node Radii (Data ↔ View):** The debate made a great catch: `trees_v3.py` defines `RADIUS = {17, 25, 40}` while `ui/meta_trees_view.gd` defines `R_TIER = {15, 21, 28}`. Unifying tier radii in one shared data/view contract eliminates silent overlap drift between tests and rendering.
3. **Outward Radial Label Placement (Never Hardcoded Below):** Another strong catch by the debate (`meta_trees_view.gd:666` places every label at `c.y + r + 14`, which pushes Specialization labels *inward* onto incoming branches). Pushing pills radially outward from each cluster center — and registering edge rects in `taken` — should definitely be adopted.
4. **Allow Total Spec Cost to Grow (`~160–185`) While Keeping the 60 HRP Cap Fixed:** Both sides agree that 10 thin 4–13 node chains cannot form real PoE2 clusters without adding small-node filler using existing stats only, and keeping `points_cap = 60` preserves build tension while `migration_key` handles save refunds cleanly.
5. **Automated Layout & Text Gate in `tests/test_skill_tree_layout.gd`:** Both sides converge on hard automated checks for node gap, zero label/edge/node overlap, zero edge crossings, EN/TR single-formatter validation, save migration refund, `--check` parity, and multi-viewport visual captures.

### Sharp Disagreements (Advise Codex C2 to Reject / Modify)

1. **Do NOT Patch `layout_wheels()` with `r0 = 480, step = 260` — Rebuild as a Real Trunk → Bough → Limb Tree:**
   - The free-model personas read only the code and **never saw `tree_shot_v6/`**. Their Stage 1 recommendation (keeping `layout_wheels()` with `r0 = 480` and changing `anchor` to `keystone or len(kids) != 1`) still shoots straight thin radial spokes ~480 px out of `(0, 0)` across an empty inner hole and still puts Keystones at `orbit 0` surrounded by small stones — which is **backwards from PoE2** and still fails *"looks like a tree and feels branched"*.
   - **Use instead:** Explicit authored/structured **Trunk → 3 Primary Boughs → 10 Category Limbs → Horseshoe/Diamond Clusters (Notable at apex) → Outer Keystone Plinths**, rendered with **tapered curved Bézier branches** (`11 px → 6.5 px → 3.8 px → 2.4 px`).
2. **Do NOT Enforce `wheels >= 25` (Contradiction Inside the Debate Report):**
   - `REPORT.md` S2 recommends *"3 boughs × 2–3 wheels"* (`6–9` Spec wheels), and line 48 explicitly flags *"Spec 20–30, Grace 10–15 conflicts with 155 stones"*, yet S5 #9 and S6 still put `wheel count >= 25` as a hard pass gate! With ~100 Spec + 71 Grace nodes, **10–14 rich multi-stone clusters in Spec + 6 ordered sub-roots in Grace** is the right density; forcing 25+ wheels brings back V6's 1–2 node ghost lollipops.
3. **Do NOT Drop `control` or Collapse 10 Categories Into 7:**
   - In S2 line 50, the debate accidentally omitted the `control` sector completely (`dot+area+crit / towers+chain+graft / mana+merchant+artifacts`), and in S3 proposed collapsing 10 categories into 7 (merging `mana + merchant + artifacts` into one blob). Keep all **10 Specialization categories** as distinct limbs under the 3 Primary Boughs (`Arcana: Relics, Merchant, Mana, Graft` | `Arsenal: Chain, Towers, Crit` | `Elements: Control, Area, DoT`) so every existing `st3_sector_*` identity stays clear up close.
4. **Do NOT Halve Existing Small Nodes Into Weak `+4%` Filler (`SD1 0.08 → 0.04 + 0.04`):**
   - Splitting existing small passives in half turns every 1-HRP click into a weak tax. Keep small passives crisp (`+5–8%`, `+3%` crit, `+0.2` range) and add ~20 purposeful small stones (all existing `build_mods.gd` stats) so every cluster offers a **real two-arm PoE2 routing choice** (e.g., *Crit Chance arm* vs *Crit Mult arm*, *Kill Mana* vs *Mana Income*, *Range* vs *Damage*).
5. **Do NOT Delete All 10 Spec Bridges:**
   - With strict left-to-right planar limb ordering (`SE — SM — SN — SG — SZ — ST — SC — SK — SA — SD`), **all 10 existing `BRIDGES` connect immediately adjacent limbs with zero crossings**. Keep them as subtle outer-canopy arcs (brightening on hover/active) rather than deleting cross-sector routing or hacking shared orbit slots.
6. **Keep Fit Zoom Clean (No 15 Keystone Pills + 16 Category Titles Simultaneously):**
   - Showing 15 keystone text pills + 16 category titles at fit zoom (`0.68`) creates 31 text boxes competing with the tree silhouette. At fit zoom, show only restrained outer category titles and let the **ornate oversized Keystone medallions** read visually; reveal Keystone pills at mid zoom (`≥ 0.70`), Notable pills at close zoom (`≥ 1.05`), and Small stone names on hover/selection.
7. **Fix Visual/Runtime Issues the Debate Missed Entirely:**
   - **Missing Supporter textures:** All 14 `GT_support_*` Grace nodes currently emit `missing UI texture: icon_tw_support_*` and render as blank dark octagons — must be mapped to valid icons.
   - **Viewport edge clipping:** `focus_half()` must pad left/right titles so `ESER`/`ESERLER` never clip at 1920×1080 or 2560×1440.
   - **Font contract clarification:** `REPORT.md` line 133 mistakenly flags Eczar/Nunito as unverified; `docs/UI_RULES.md §3` explicitly mandates **Eczar for titles, Nunito for body** (mapped via `ui/style.gd`).
   - **Hover shortest-path preview (PoE2 QoL):** Highlighting the shortest legal path + HRP cost on hover adds huge real usability with minimal code.
