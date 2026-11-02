AREA: large world, fog and tests/tools. Files: scripts/world/*.gd, scripts/map_gen.gd, scripts/world_builder.gd,
shaders/fog_cubes.gdshader, tests/world/*.gd, tests/run_all.gd, tests/test_*.gd, tools/*.gd.
Focus: duplication between map_gen.gd and world/world_gen.gd, chunk rebuild cost (terrain_view / fog_view
rebuild whole chunks; O(n) scans in fog reveal), rendering cost of the voxel GLB meshes (draw calls, primitive
counts — docs/WORLD_FOG.md has measurements), test gaps and flaky patterns (wall-clock waits). Report file:
review_world.md
