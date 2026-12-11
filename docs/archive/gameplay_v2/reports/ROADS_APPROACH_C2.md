> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/ROADS_APPROACH_C2.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Castle road approaches (C2 implementation, completed and merged by Claude, 2026-12-03)

User: "the roads do not join the castle". C2 added opt-in `roads_rev = 3` (new runs and the tutorial): four straight
approaches from the castle footprint to the compound gates, joined to the road masks; compound radius 5, start reveal
10.5, enemy routes, leak point and balance unchanged; rev 2 / flagless saves byte-identical (C2: reversing only the
approach tiles reproduced revision 2 for all three maps); one castle side needed one extra tile to close the gap.
C2's quota ran out during the final Python reruns; Claude merged (one DECISIONS conflict, both kept) and verified on
the main tree: targeted Godot (roads, world, save, tutorial, director, camp, structure, merchant) 3,705/3,705;
`validate_worlds` 100/100 seeds (old layout 20/20); GPU capture `tests/artifacts/roads_approach_shot/` (all four roads
meet the castle).