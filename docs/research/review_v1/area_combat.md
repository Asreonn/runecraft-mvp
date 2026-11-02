AREA: rule compiler + combat runtime. Files: scripts/rune_lib.gd, scripts/combat.gd, scripts/tower.gd,
scripts/enemy.gd, scripts/vfx.gd and the Python twins rules/python/resolver.py, sim.py.
Focus: hot-path performance (e.g. alive() filtering, nearest() scans, Dictionary allocations per event, string
keys), duplicated logic that could be one helper, parity risks between the GDScript and Python twins (point to
exact mismatches), simplifications that keep identical behaviour. Report file: review_combat.md
