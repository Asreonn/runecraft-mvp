AREA: game core / "backend". Files: scripts/game.gd (1319 lines), scripts/save_system.gd, scripts/economy.gd,
scripts/rune_store.gd, scripts/world_builder.gd, scripts/world/world_runtime.gd, scripts/world/world_rules.gd,
scripts/camera_rig.gd. Focus: what should move out of game.gd (demo/probe/capture modes, indicators, building)
into modules; state that is duplicated or can desync; save/load robustness; dead code; anything that grows
game.gd unnecessarily. Report file: review_core.md
