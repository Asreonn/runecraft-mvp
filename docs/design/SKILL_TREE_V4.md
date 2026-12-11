# Skill trees V4 — readable, meaningful, never overlapping (Claude design, 2026-12-03)
> **SUPERSEDED IN PART:** §§1–5 (orbit-cluster layout) are superseded by §6 / V7 trunk-and-crown layout in this same file (3 Dec round 2) — later DECISIONS sections win where they conflict. History only for §§1–5.

User (2026-12-03): make the skill tree more readable; nodes should be meaningful skills like Path of Exile 2 rather than
a random tree; nodes must never overlap; the texts did not fit last time; check the numbers; local image models may
be used for art.

Current state (capture `tests/artifacts/tree_shot_now/`): tiny nodes, long edges and dashed conflict lines crossing the
whole map, most nodes unlabeled, labels drawn over edges and node rims, the same tower glyph repeated many times.

## 1. Structure (what a node means)

Keep the two trees and their rules (Grace = permanent unlocks, down; Specialization = allocated points, up; costs,
budgets and prerequisites in `data/meta/{grace_v3,spec_v3,progression_v1}.json`). Re-organise every tree into
**themed clusters** in PoE2 style:
- each cluster has **one theme** (e.g. Critical, Chain & Bounce, Control & Threshold, Area & Ground, Decay & Ticks,
  Mana, Grafting, Tower Architecture, Merchants, Artifacts; Grace: Runes, Grades, Bodies, Supporters, Artifacts,
  Merchants, Features);
- **small passives** (+x of one stat) are stepping stones; they never stand alone at the end of a path;
- **notables** (2–4 per cluster) are the meaningful picks: a mechanic change or a strong, named effect;
- at most **one keystone** per cluster: a build-defining trade-off ("X, but Y");
- an effect that does not change a decision (duplicate +3 % lines, two nodes with the same stat in one cluster) is
  merged into one node. Grace unlock nodes are already meaningful (they unlock content); they get the same cluster shape.
Content work is a re-arrangement of existing effects + merges; new effects only where a cluster has no notable, as
proposals listed for Claude. Totals of points and costs stay the same.

## 2. Layout (PoE2 orbit clusters)

- Each cluster is laid out on concentric **orbits** around its own centre (radii 0 / 56 / 104 / 152 px at fit zoom ×1);
  nodes snap to angle slots on their orbit; edges inside a cluster are short arcs along an orbit or straight spokes
  between neighbouring orbits.
- Clusters sit on a radial layout around the root (Specialization in the upper half, Grace in the lower half, as now);
  one **trunk** edge from the root (or a parent cluster) to each cluster's entry node. No other long edges.
- Exclusive / conflicting nodes: no dashed lines across the map. Both nodes carry a small crossed-swords badge; hover
  highlights the partner.
- Sizes: small 26 px, notable 44 px, keystone 64 px octagons (existing node art, factory). Hit areas never overlap.
- Labels: notables and keystones always labelled; small passives only on hover. A label sits outward from its cluster
  centre on a granite pill (`chip.label`) so edges never run under text; Eczar for keystone names, Nunito bold for
  notables (≤ 16 px), modest sizes (UI_RULES).
- Cluster titles: inside a reserved band at the cluster's outer edge, never over nodes or edges.

## 3. Hard checks (automated, fail the test)
`tests/test_skill_tree_layout.gd` on the real view at 1920×1080 fit and default zooms, both languages:
no node–node overlap (≥ 10 px gap), no label–node, label–label or label–edge overlap, no edge passing through a node
that is not its endpoint, no edge crossing inside a cluster, every label fits its pill (measured text width), every
node card's text fits (title, cost line, effect lines, numbers formatted by one formatter: percentages as "+25 %",
multipliers as "×1,25", seconds as "2,5 sn" in TR / "2.5 s" in EN), cluster titles inside the viewport.

## 4. Art
Glyphs per cluster theme come from the 2D Factory (no repeated generic tower glyph for unrelated nodes). Keystone
medallion art may be produced with the local ComfyUI (SDXL) as an experiment: generated images go through the factory
as framed portrait layers (same palette, outline, 1:1), and only after Claude approves a sample sheet.

## 5. Revision after the user's review (3 Dec ~05:00): authored PoE-style wheels

User: "does PoE2 look like this? it is very bad" (V5 regions) and V6 auto-wheels was still sparse. Root cause: the content
is 10 thin chains (84 stones); no layout can make that look like Path of Exile. Decision (Claude): re-author the
Specialization tree as wheels, and generate the picture from that authored structure.
- Start ring around the root (short spokes), one entry per category.
- Each category = 2–3 wheels: a notable at the centre, 4–6 small stones on its orbit joined by orbit arcs (two of
  them are the wheel's in/out gates); keystones alone on the outer rim (big, ornate) behind their category's last wheel.
- Small stones use existing stats only (`scripts/meta/build_mods.gd` / `spec_effects.gd`), modest values; notables keep
  today's named effects; decision-free duplicates disappear into the small-stone budget.
- Web: neighbouring categories' outer wheels are joined by short links (alternative routes, any-of prerequisites).
- The point cap (60 HRP) stays; save migration refunds allocations on removed / moved stones; Grace (unlocks) keeps
  its content and gets the same wheel layout per sub-group.
- Map shows no names (hover/selection), faint orbit rings, arcs on orbits; GPU review before merge.

## 6. Round-2 decision and V7 tree (3 Dec ~13:30, Claude after Neon + C2 critiques)
Inputs: `work/skill_tree_poe/DECISION.md` (C1 coalition draft: A PoE2-fed branched tree, B "Castle and Foundations"),
`work/tree_round2/{NEON,C2}.md`. Both critics chose B's silhouette; Neon: angular stone channels read as plumbing → smooth
tapered curves; C2/Neon agree on the bridge-friendly category order and on hiding non-planar alternatives at rest.
Decision (implemented, `layout: v7_tree`, `tools/meta/trees_v3.py layout_tree`, `ui/meta_trees_view.gd`):
- One trunk from the root; Specialization crown up, Grace roots down. Three boughs per tree with clear angular gaps:
  Spec [dot, area, control] · [crit, towers, chain] · [graft, mana, merchant, artifacts]; Grace [runes] ·
  [towers, supporters] · [features, merchants, artifacts] (Grace towers split into Towers + Supporters for display).
- Tidy radial tree inside each category: every subtree gets the angle its leaves need, so no path crosses another;
  spacing radii include the fitted-zoom screen floors (no stone overlap at fit, measured).
- Trunk, boughs and category limbs are drawn as shared tapered branches (gold if a carried stone is taken, rune-blue if
  one is buyable, else stone); a root entry's own line starts at its limb tip; parent→child edges are outward-flowing
  Bézier curves whose width tapers with the subtree size. Decoration is never a prerequisite: the card names it.
- Alternative prerequisites (Grace any-of hubs), Specialization bridges and exclusive pairs show on hover/selection or
  when both ends are lit; category titles at the outer tip of each category.
- Content, costs, budgets and saves unchanged (positions only; layout and Python tree tests green).
GPU: `tests/artifacts/tree_shot_v7/`.
