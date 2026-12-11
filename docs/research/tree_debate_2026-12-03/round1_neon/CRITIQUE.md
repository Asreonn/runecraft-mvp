# Critique of Current Captures (`now`, `v5`, `v6`) and Claude's Approach

> Blunt assessment for the coalition (`work/tree_neon/`), based on direct visual inspection of all 15 PNGs in `tests/artifacts/tree_shot_{now,v5,v6}/` and the code in `tools/meta/trees_v3.py`, `ui/meta_trees_view.gd`, `scripts/meta/tree_text.gd`, and `tests/test_skill_tree_layout.gd`.

---

## 1. Executive Verdict

The user's blunt reaction — *"Does PoE2 look like this? It's very bad"* / *"I don't see a real branching structure, categories run into each other"* — is completely justified.

Across all three iterations, **none of them looks like a tree, none of them feels branched, and none of them captures why Path of Exile 2's passive tree feels majestic from afar and ordered up close.** Worse, V6 was a severe visual regression from V5: it replaced awkward corporate petri-dishes with a 22-spoke bicycle wheel shooting across an empty black void to cramped blobs on the rim.

---

## 2. Capture-by-Capture Breakdown

### A. Baseline (`tree_shot_now/` — V3 Tidy Radial Fan)

What the screenshots actually show:
- **A starburst / firework, not a tree (`trees_fit_tr.png`):** 22 straight spokes radiate directly out of one tiny center dot (`S00/G00`). There is no trunk, no boughs, no visual hierarchy — just rays shooting outward in every direction.
- **Cross-map spiderweb spaghetti (`trees_spec_tr.png`, `trees_grace_tr.png`):** Dashed bridges (`SD3–SA3`, `SC7–ST7`, `SK4–SC4`, etc.) and Grace multi-parent links (`GR_D2`, `GR_G4`, `GT_LEG`, `GT_B4`, `GT_support_resonator`) cut diagonally across unrelated branches. On the Grace half, the lower-right Runes/Towers zone is an unreadable tangle of crossing lines.
- **Label collisions and edge-sliced text:**
  - In `trees_grace_tr.png`, `Rüzgâr Rünü` literally collides on top of the orange `RÜNLER` category header.
  - On the left of `trees_grace_tr.png`, `Kule Ustalığı Eserleri`, `Zehir Ustalığı Eserleri`, `Aşı Ustalığı Eserleri`, `Zincir Ustalığı Eserleri` smear into a wall of bare grey text over lines.
  - In `trees_spec_zoom_tr.png`, edges slice directly behind node names (`Keskin Göz`, `Ağır Darbe`, `Tam Kritik`).
- **Broken numbers in live UI (`trees_spec_tr.png`, `trees_spec_conflict_tr.png`):** The node card literally displays **`-%,0f (çarpan) kritik çarpanı`** and **`+%,0f (çarpan) hasar`**. That bug shipped into the baseline capture because automated text validation didn't exist yet.
- **Missing Supporter icons:** Every Supporter body node in Grace (`Nabız Gövdesi`, `Ufuk Gövdesi`, `Yön Taşı Gövdesi`, etc.) renders as a **completely empty black octagon** because `icon_tw_support_*` textures are missing (confirmed in `godot.log`).
- **Unreadable scale from afar:** At fit zoom, small stones collapse into ~4–5 px pinheads, and Small vs Notable vs Keystone barely separate in silhouette.

### B. V5 (`tree_shot_v5/` — "Region Discs + Highways")

What improved (credit where due):
- Fixed the `tree_text.gd` number bug (`-%20`, `+%12` now render cleanly).
- Hid cross-map bridges and exclusive dashed lines unless hovered/selected/active, eliminating the baseline cobweb.
- Added the red `×` exclusive-conflict badge on keystones and opaque pills behind node names.

Why V5 still failed the user's request completely:
- **Looks like a solar system / org chart / petri dishes on coat-hangers (`trees_fit_tr.png`):** All 10 Specialization categories and 6 Grace categories are shoved into thin wireframe circles floating on the outer rim at the ends of **700–1,000 px naked straight wires**. Roughly 75% of the entire 1920×1080 canvas is dead empty void traversed by barren sticks.
- **Fake branching:** The `_highway` routes are just straight wires with one arbitrary elbow kink halfway out. They do not look like a trunk splitting into boughs — they look like PCB traces or a power-line schematic.
- **PoE2 does NOT put giant wireframe hoops and floating nameplates around categories:** Putting `MANA` (4 nodes!) or `ÖZELLİKLER` (3 nodes!) inside giant empty circles with oversized chamfered banners (`KULE MİMARİSİ`, `ÇÜRÜME VE TİK`, `DESTEKÇİLER`) makes the sparseness glaringly obvious and turns a fantasy skill tree into a node-graph debugger.
- **Viewport clipping (`trees_spec_tr.png`, `trees_grace_tr.png`):** On both focus views, the leftmost category banners (`ESER`, `ESERLER`) are literally sliced in half by the left edge of the screen (`SER`, `ERLER`).
- **Still has ugly cross-disc crossings (`trees_grace_tr.png`):** The `GT_resonance → GT_support_resonator` link shoots a long horizontal cyan laser straight across the borders of BOTH `KULELER` and `DESTEKÇİLER` circles.
- **Awkward stick-figures inside circles (`trees_spec_zoom_tr.png`):** Zoomed into `KRİTİK`, the nodes sit as a crooked zig-zag stick inside a giant empty red hoop, with a dotted line cutting diagonally across empty space. It looks neither organic nor PoE-ordered.

### C. V6 (`tree_shot_v6/` — "Auto Wheels")

V6 is objectively the worst of the three captures at fit zoom:
- **Massive regression into a 22-spoke dandelion / bicycle wheel (`trees_fit_tr.png`, `trees_spec_tr.png`, `trees_grace_tr.png`):** Claude threw away V5's shared highways and ran `layout_wheels()`, which loops `r0 *= 1.08` up to 40 times until the inner ring explodes outward to `r0 ≈ 1,200+ px`. The result is **22 razor-thin straight laser spokes** shooting from one tiny center dot across a massive hollow black hole to tiny clusters crammed onto the outer crust. Look at `trees_grace_tr.png`: it is literally 12 straight yellow/cyan rays radiating 700 px downward into emptiness.
- **Fundamental misunderstanding of what a PoE2 "wheel" is:** In `layout_wheels()`, Claude placed each Notable/Keystone at `orbit = 0` (wheel center) and put the single-child small nodes leading into it on `orbit = 1` facing the parent. Because `spec_v3.json` only has **1 or 2 small nodes** between notables, "a wheel" collapsed into **a giant empty ghost circle with 1 stone in the middle and 1 stone on the rim** — a lonely eyeball/lollipop! Look at `trees_spec_zoom_tr.png`: there are huge empty circles floating around single straight lines and **zero actual curved multi-node orbit arcs** anywhere in the Crit branch!
- **Categories slam into each other again (`trees_fit_tr.png`):**
  - Upper half: `ESER`, `TÜCCAR`, `MANA`, `ÇAĞRI VE AŞI`, `ZİNCİR VE SEKME`, `KULE MİMARİSİ`, `KRİTİK`, `KONTROL VE EŞİK`, `ALAN VE ZEMİN` pack shoulder-to-shoulder on the rim; `KRİTİK` collides visually with `KONTROL VE EŞİK`, and `KONTROL VE EŞİK` bleeds into `ALAN VE ZEMİN`.
  - Lower half: `TÜCCARLAR` and `ÖZELLİKLER` titles literally press into each other, and `ÖZELLİKLER` stones overlap the outer edge of `KULELER` (Supporters).
- **Empty Supporter icons still unfixed:** Every Supporter node is still a blank black octagon.
- **Broken internal consistency / stale tests:** `tools/meta/trees_v3.py` switched output to `layout: "v6_wheels"` with `"wheels"` instead of `"regions"`, leaving `tests/test_skill_tree_layout.gd` (which still asserts `layout == "v5_regions"` and non-empty `regions`) broken, and leaving dead V5 `_highway` code and mismatched V5 comments inside `ui/meta_trees_view.gd`.

---

## 3. What Claude Got Wrong in Approach (Root Causes)

1. **Treating an artistic tree-composition problem as a 60-line polar auto-layouter.**
   Every single attempt (`layout`, `layout_regions`, `layout_wheels`) used the exact same mental model: *take the root at `(0, 0)`, divide 180° into slices, and compute polar `(r, θ)` automatically.* A polar fan around a single point can **never** look like a branching tree (trunk → boughs → twigs). It will always produce a starburst, a dandelion, or a pie chart.

2. **Refusing to fix the root-star graph topology.**
   In `tools/meta/trees_v3.py`:
   - `S00` has **11 direct children** (`SD1`, `SA1`, `SK1`, `SC1`, `ST1`, `SZ1`, `SG1`, `SG3`, `SM1`, `SE1`, `SN1`).
   - `G00` has **12 direct children** (`GR_fire/water/electric/ice`, `GT_hunter/ricochet/prism/sentinel/support_core`, `GA_first`, `GM_rune_trader`, `GF_targeting`).
   A graph whose root has degree 23 is **mathematically a star, not a tree with boughs**. Until the graph itself branches hierarchically — *Core → 3 Primary Boughs (with real stepping/junction structure) → Category Limbs → PoE-style Clusters → Outer Keystones* — any layout algorithm will either draw 23 spokes out of the root (now / V6) or fake it with long kinked wires (V5).

3. **Trying to fake PoE2 density without PoE2 cluster structure.**
   Claude only noticed *after* V6 failed (in `SKILL_TREE_V4.md §5`) that 10 thin 4–13 node chains cannot form PoE2 wheels. Even then, §5 still proposed putting the Notable *at the center* (`orbit 0`) with small nodes around it — whereas in actual PoE2, small passives form **two curved arms (a horseshoe/crescent/diamond)** starting from the bough and **converging on the Notable at the outer apex**, with the wheel center hollow (carrying a subtle decorative motif or crest). Putting the Notable in the middle makes every cluster feel inverted and cramped, with edges crossing from the rim into the center.

4. **Zero visual craft on the canvas (lines & boxes instead of a living runic tree).**
   `ui/meta_trees_view.gd` draws a flat dark solid background, one 1.5 px straight divider line, and uniform-width `draw_line()` segments between identical octagons. Nothing communicates:
   - **Tapered organic weight:** thick carved trunk → medium primary boughs → finer category limbs → delicate cluster arcs.
   - **Atmospheric depth:** no subtle radial stone vignette, no carved horizon/heartstone shrine at the center, no quiet engraved celestial/botanical geometry anchoring the silhouette.
   - **Unmistakable tier silhouettes:** Small, Notable, and Keystone stones barely read differently from afar because all three are the same flat grey octagon with almost identical rim styling (Keystone just adds a thin outer octagon).
   - **Icon clarity:** Reusing one identical `icon_tower` or `icon_cl_sharpshooter` across 10 nodes in a branch makes nodes indistinguishable at mid zoom, and leaving 14 Supporter nodes completely iconless (`missing UI texture`) looks unfinished.

5. **Patching incrementally instead of designing the whole picture first.**
   V4, V5, and V6 were reactive patches layered onto `ui/meta_trees_view.gd` without ever drawing a full-composition blueprint first (proving bounding boxes, positive/negative space ratio, trunk-to-bough curvature, cluster spacing, and Grace-vs-Spec balance across 1920×1080 and 2560×1440). That is why the user explicitly suggested designing the tree view from scratch.

---

## 4. Non-Negotiable Lessons for the Coalition's Final Design

1. **Break the star at the root.** Both Specialization (up) and Grace (down) must emerge from a **real Trunk / Taproot structure** (3 major upward boughs + 3 major downward taproots), NEVER 22 rays radiating directly out of `(0, 0)`.
2. **Short, uniform step rhythm.** Eliminate all 400–900 px naked straight wires. Every trunk, bough, and limb is populated with rhythmic stepping stones or gently curved tapered branch arteries (`~70–130` world units per step).
3. **True PoE2 cluster geometry (Horseshoes, Diamonds, Crescents).** Small passives curve *around* a hollow cluster center and crown a **Notable at the apex/tip** — never 1-node lollipops and never giant wireframe petri-dishes.
4. **Build the view from scratch (keep only engine/menu contracts).** Do not keep bolting patches onto the V3/V5/V6 hybrid code in `ui/meta_trees_view.gd`. Build a clean, purpose-built tree renderer with tapered curved branches, carved tier silhouettes, clean zoom-tiered readability, hover path-preview, and proper fallback icons for every Grace Supporter node.
5. **Test visually AND structurally.** No node overlap, no edge crossings anywhere (including Grace), no clipped titles at 1920×1080 / 2560×1440, no missing textures, no broken EN/TR number formats.
