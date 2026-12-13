# Faith tree, drawn whole from the data (Duet, 13 Dec 2026)

`python3 faith_tree_full.py <repo> <published f2d dir> <out>` reads `data/meta/faith_tree_v1.json`,
`scripts/locale/tr.json` and the published parts and writes:

- `faith_tree_fit.png`: the game's default whole-tree view at 1920×1080 (fit_view zoom 0.239) with the top bar
- `faith_tree_zoom.png`: zoom 0.62 on the fire / ice canopy, hover on FIRE_K1 with its real tooltip text
- `faith_tree_atlas.png` / `faith_tree_atlas.svg`: every stone named, every category plate

Geometry follows `ui/faith_tree_view.gd`; the look is the approved Dec 11 tree (round 9). The player state is an
example build (`BUILD` in the script). Details in `docs/reports/DUET_HANDOFF_REQUESTS_2026-12-13.md`.
