# Path of Exile 2 Passive Skill Tree — Structural & Visual Reference

> Scope: structural, geometric, and UX principles only. No art assets, silhouettes, or copy are borrowed.
> Purpose: establish a concrete shared reference for the RuneCraft skill tree coalition (`work/tree_neon/`).

## Primary Sources

- Official site & passive tree overview: [Path of Exile 2](https://pathofexile2.com)
- Interactive tree & node/keystone database: [PoE2DB Passive Skill Tree](https://poe2db.tw/us/passive-skill-tree/), [PoE2DB Keystones](https://poe2db.tw/us/Keystone)
- Build planner & passive tree guide (travel nodes, class starts, clusters, weapon sets): [Maxroll PoE2 Planner & Guides](https://maxroll.gg/poe2)
- Community interactive planner: [PoE2.dev](https://www.poe2.dev/)
- Technical geometry reference (`groups`, `orbitRadii`, `skillsPerOrbit`, `oidx`, curved orbit arcs): [Path of Exile Wiki — Passive skill tree data](https://www.poewiki.net/wiki/Passive_skill_tree)

---

## 1. Why the PoE2 Tree Looks "Majestic from Afar, Ordered Up Close"

From full zoom-out, the PoE2 passive tree never reads as a burst of thin straight spokes radiating from a dot, nor as isolated balloons floating at the ends of long sticks. It reads as a **dense, continuous astronomical / botanical lattice** with clear macro-anatomy:

1. **Central Anchor Ring (Not a Bare Point).**
   At the center sits a substantial, ornate central medallion surrounded by a structured start ring where the major directional arteries originate. Nothing shoots straight from a 15 px dot to the outer rim across empty black space.
2. **Primary Structural Arteries ("Highways").**
   Six major directional arteries (corresponding to the three core attributes — Strength, Dexterity, Intelligence — and their three hybrids) step outward through **chains of evenly spaced travel nodes**. Because every step on a highway is an actual allocatable stone (~50–70 world units apart, never a 900 px bare wire), the tree has **physical visual mass** and rhythm along its entire length.
3. **Concentric Rings + Radial Boughs (A Real Canopy Silhouette).**
   The highways fork into secondary branches and wrap into an inner ring, a mid-ring, and an outer rim. The outer rim connects neighboring neighborhoods without long diagonal spaghetti cutting across the middle. From afar, you see **trunk → boughs → clusters → outer crown**, giving a cohesive silhouette with balanced positive and negative space (roughly 35–45% occupied structure rather than 90% void with tiny dots pushed to the edges).
4. **Thematic Neighborhoods by Position & Motif, Not Giant Boxes.**
   You know where Crit, Minions, Fire/Ignite, Lightning/Chain, or Area live because related clusters sit **physically adjacent** along the same directional highway and share a subtle iconography/palette family. PoE2 does **not** draw giant cartoon circles around every category, nor does it paste 10 floating labels directly over nodes.

---

## 2. Node Hierarchy & Visual Weight

PoE2's instant scan-readability comes from **strict, unmistakable size + frame + ornament ratios** across four node roles:

| Role | Relative Scale | Frame / Silhouette | Mechanical Role | Placement Rule |
|---|---|---|---|---|
| **Travel / Connector** | `1.0×` (smallest) | Simple bevelled circle/octa, muted metallic rim | Cheap stepping stone along highways and trunk-to-bough transitions | Evenly spaced along main trunks/boughs (`~1.0–1.3×` step length) |
| **Small Passive (Minor)** | `1.0×–1.15×` | Clean socket with thematic icon inside | Modest incremental scaling (`+X%` of one theme stat); shapes the cluster geometry | Forms the **arms / arcs** of a cluster leading toward a Notable; **never** dangles alone as a dead-end stub |
| **Notable** | `~1.5×–1.7×` | Ornate outer bezel / filigree collar, higher contrast | The real build milestone inside a cluster — strong stat bundle or distinct mechanic | Sits at the **apex, tip, or crown** of a cluster (the reward for traversing 2–4 small nodes), NOT buried with 1 tiny satellite behind it |
| **Keystone** | `~2.2×–2.5×` | Heavy architectural medallion with dramatic outer crown | Rule-changing trade-off ("X, but Y"); build-defining commitment | Sits **prominently on an outer spur or dedicated plinth** off a bough/rim with breathing room around it so its silhouette is readable even at fit zoom |

> Critical PoE2 lesson: **the ratio between Small, Notable, and Keystone is large enough that at fit zoom you read the Keystones as landmarks, Notables as bright constellations along the boughs, and Small nodes as beaded stems connecting them.**

---

## 3. Cluster Geometry ("Wheels", Arcs, Diamonds, and Prongs)

PoE2's data model places nodes in **groups** with polar coordinates (`orbitRadii`, `skillsPerOrbit`, `oidx`):

$$\theta = \frac{2\pi \cdot \text{oidx}}{\text{skillsPerOrbit}[\text{orbit}]}, \quad (x, y) = (X_{\text{group}}, Y_{\text{group}}) + R_{\text{orbit}} \cdot (\cos\theta, \sin\theta)$$

Crucially, **how GGG shapes clusters using those orbits is the opposite of putting a Notable at orbit 0 with 1–2 small nodes dangling behind it:**

1. **The Classic PoE Horseshoe / Two-Arm Wheel (Most Common):**
   - **Entry node** at the base of the wheel (connected to the highway/bough).
   - **Two curved orbit arms** sweep around left and right (2–3 small passives per arm, joined by circular orbit arcs) and **converge on the Notable at the far apex** of the wheel!
   - Sometimes a **decorative emblem or thematic crest** sits in the *hollow center* of the wheel (in PoE1, Masteries sit there; in PoE2, decorative thematic filigree/medallion art sits in the hollow center, or a second inner notable).
   - Why this works:
     - It creates a **real choice of approach** (e.g., left arm = crit chance, right arm = crit multiplier, both converging on the Crit Notable — or take both arms).
     - Visually, the hollow ring + curved arcs + crowned apex Notable reads as an **ordered jewel / leaf-cluster** on the branch, never as a stray stick.
2. **The Asymmetric Arc / Crescent:**
   - 2–3 small nodes curve along one orbit arc into a Notable at the tip (used for compact sub-themes like a specific element or status).
   - Optional secondary notable at the opposite tip of the crescent.
3. **The Diamond / Fork Cluster:**
   - Entry splits into two symmetric 1-node flanks that rejoin at a Notable (4-node diamond), or forks into two mutually exclusive / divergent Notables (Y-fork).
4. **Keystone Spur:**
   - A Keystone branches off a highway junction or a bough tip via 0–1 travel stone, sitting in its own clear alcove on the outer canopy rim so its oversized frame never crowds a cluster.

**Edge rendering rule from PoE2:**
- Connections between consecutive nodes on the **same group orbit** are drawn as **smooth circular arcs** along that orbit's radius.
- Connections between different orbits or between a highway and a cluster entry are drawn as **clean short straight segments** (or gentle Bézier curves on trunk-to-bough transitions).
- **Short uniform step lengths:** almost every edge in PoE2 is roughly `1.5×–3.0×` a small node diameter. There are **no** 600 px naked telegraph wires shooting across empty space.

---

## 4. Zoom Levels, Label Policy & Path Highlighting

1. **Zoomed Out (Macro / "Majestic" View):**
   - **Zero individual node name labels.** Text soup destroys the tree silhouette.
   - What *does* read from afar:
     1. The overall **tree/canopy silhouette** (central trunk/core, major boughs, outer crown).
     2. **Allocated path lighting** — active edges glow warmly in bright gold/amber with crisp dark casing; active stones burn brightly; unallocated structure recedes into low-contrast dark iron/slate (`~25–35%` luminance contrast against the background) so your current build glows like veins of gold inside a dark carved tree.
     3. **Available frontier nodes** — adjacent allocatable stones pulse/edge-glow in cool rune-cyan so the next legal click is obvious without opening tooltips.
     4. **Subtle domain landmarks** — either modest, restrained outer canopy titles at fit zoom only (fading out as you zoom in) or domain crest badges on the major boughs, never giant floating billboards colliding with nodes.
2. **Mid Zoom (Cluster Planning View):**
   - Individual clusters fill the viewport cleanly; you immediately see the horseshoe/diamond shape, the Notable crowns, and distinct thematic icons inside every stone.
   - Hovering any node shows a **compact, crisp tooltip** near the cursor (name, tier/cost, concise effect bullets, lock/conflict state). Clicking locks the full inspection/action card on the right (with `now → after` stat delta and Allocate/Refund).
   - **Path preview on hover** (a signature PoE2 UX win): hovering an unallocated node subtly highlights the shortest legal path from your active build to that node and shows the point cost.
3. **Allocated & Unallocated Contrast:**
   - Unallocated edges: thin, recessed dark stone grooves (`~2 px`).
   - Available frontier edges: medium cool rune glow (`~2.5 px`).
   - Allocated edges: thick, luminous molten gold (`~3.5–4.5 px`) with dark outline casing so the active build path pops instantly at any zoom.
   - Search / filter highlight (optional future or lightweight enhancement): typing a keyword dims non-matching stones and rings matching stones in gold.
4. **Background & Atmosphere:**
   - Not flat uniform `#181A24` void. PoE2 uses a dark, quiet, atmospheric backdrop with subtle radial vignettes, faint architectural/astrolabe rings, and delicate organic/engraved linework behind the trunk and boughs so the nodes feel **seated in a world artifact** rather than pasted onto a graph-theory debugger.

---

## 5. What Transfers Directly to RuneCraft (and What Does Not)

RuneCraft is **not** a 1,500-node 360° class-start RPG tree — it has **~150–185 total nodes** split into **two complementary halves** in one unified composition:
- **Specialization (Uzmanlık — UP, growing skyward):** build-defining canopy (HRP budget capped at 60, free respec between runs, 10 categories, keystones with trade-offs).
- **Grace (Lütuf — DOWN, growing rootward):** permanent account unlocks (Grace points from player level, 100% completable, 5–6 categories: Runes, Towers, Supporters, Relics, Merchants, Features).

This dual-half structure actually gives RuneCraft an **even stronger visual metaphor than PoE2's flat circle**:

> **The World Tree / Yggdrasil Composition:**
> - **Center:** The Runic Seed / Heartstone (`S00` / `G00` unified core medallion) sitting on a subtle horizon line.
> - **Upward (Specialization):** A **majestic branching canopy** — a real thick central **Trunk** rising upward and splitting into **3 primary Boughs** (e.g., *Combat / Arsenal*, *Elements / Affliction*, *Arcana / Economy*), which fork into **category limbs** (never crossing!), where each limb carries **PoE2-style horseshoe/diamond clusters** (small-node arcs leading to Notables) and culminates in **crowned Keystones** along the upper canopy rim, with subtle **canopy bridges** linking adjacent limbs near the mid/outer ring.
> - **Downward (Grace):** A **deep, grounded Root System** — mirroring the canopy with **3 primary Taproots** (*Runes*, *Architecture / Towers & Supporters*, *World / Relics, Merchants & Features*) branching cleanly downward into ordered sub-root clusters (no spiderweb crossings, every node a real iconized stone on short root segments).

### Principles We Adopt Directly from PoE2
1. **Short, rhythmic edge lengths** — never draw 700 px naked wires across empty screen space. Every bough has stepping-stone nodes (or organic trunk forks with closely spaced junction stones) so the tree feels dense, connected, and alive.
2. **True PoE2 cluster shapes** — small passives form curved 2-arm arcs, crescents, or diamonds that *converge on* a Notable apex (instead of hanging awkwardly behind a Notable on a single wire).
3. **Clear 3-tier node scale hierarchy** — Small (`1.0×`), Notable (`1.55×`), Keystone (`2.25×`) with unmistakably distinct carved stone collars/crowns.
4. **Zero map-text clutter at fit zoom** — no floating pill soup over edges; clean, understated bough/domain headers only where space is intentionally carved out, fading cleanly on close zoom; hover/click provides full text.
5. **High-contrast golden active vein vs quiet carved dark stone** — your build literally illuminates the branches of the tree.
6. **Planar, zero-crossing branching topology** — trunk → primary boughs → category limbs → clusters → keystones; optional inter-limb bridges only between *physically adjacent* limbs at matching altitude so they form graceful canopy arcs, never diagonals slashing across the tree.

### Principles We Intentionally Do NOT Copy from PoE2
- **No 1,500-node bloat:** RuneCraft's 60 HRP cap means a tight, curated **~105–125 Specialization nodes** (every small stone meaningful, ~22–28 Notables, 14–15 Keystones) + **~71 Grace nodes** feels substantial and rich without tedious +1% filler.
- **No class-start outer ring:** RuneCraft has one shared root core between the upward build canopy and downward permanent roots.
- **No weapon-set dual-spec UI clutter:** One clean build state per profile.
