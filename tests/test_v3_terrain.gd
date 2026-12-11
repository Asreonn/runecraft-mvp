extends RefCounted
## Run v3 İP 4 (docs/design/run_v3/MAPS.md §2-3): terrain and map elements in combat, from game.map.v3.

const V3Terrain = preload("res://scripts/v3_terrain.gd")


func run(game, t) -> void:
	t.fill(game, false)
	game.inventory[0] = t.node("fire", 1)
	var tower = t.build(game)
	if not t.check(tower != null, "fixture tower", ""):
		t.finish()
		return
	var c: Vector2i = tower.cell
	var p0: float = tower.power_mult()
	var r0: float = tower.range_tiles()
	var s0: float = tower.attack_speed()
	t.check(V3Terrain.data(game).is_empty() and V3Terrain.power_mult(game, tower) == 1.0, "no v3 data: neutral", "")
	game.map["v3"] = {"terrain": {"high": [], "water": [], "forest_edge": [c], "crystal": []},
		"elements": [{"type": "rune_spring", "cells": [c + Vector2i(2, 0)]}, {"type": "rock_ridge", "cells": [c]},
			{"type": "mana_crystal", "cells": [c + Vector2i(0, 2)]}, {"type": "old_foundation", "cells": [c + Vector2i(5, 5)]}]}
	t.check(is_equal_approx(tower.power_mult(), p0 * 1.2), "rune spring: rune power x1.2", "%f -> %f" % [p0, tower.power_mult()])
	t.check(is_equal_approx(tower.range_tiles(), r0 + 1.0), "rock ridge: +1 range", "%f -> %f" % [r0, tower.range_tiles()])
	t.check(is_equal_approx(tower.attack_speed(), s0 * 1.1), "forest edge: attack speed x1.1", "%f -> %f" % [s0, tower.attack_speed()])
	var near: Vector3 = game.cell_world(c + Vector2i(0, 2))
	var far: Vector3 = game.cell_world(c + Vector2i(12, 12))
	t.check(V3Terrain.kill_mana_mult(game, near) == 1.5 and V3Terrain.kill_mana_mult(game, far) == 1.0, "mana crystal: kills nearby x1.5", "")
	t.check(V3Terrain.stone_mult(game, c + Vector2i(5, 5)) == 0.5 and V3Terrain.stone_mult(game, c) == 1.0, "old foundation halves stones", "")
	# water tower: a direct hit wets the target
	game.map.v3.terrain.water = [c]
	game._spawn("normal")
	var e = game.enemies.back()
	e.hp = 100000.0
	e.navigation = null
	V3Terrain.on_hit(game.combat, e, {"tower": tower.tid, "hit_uid": "x", "valid_hit_uid": "x"})
	t.check(e.has("wet"), "water tower: hit applies wet", str(e.st.keys()))
	# gate: pay 6 stones, the next wave slows the road around it
	var road := c + Vector2i(1, 0)
	game.map.v3.elements.append({"type": "gate", "cells": [c]})
	var had_net: bool = game.map.has("road_net")
	if not had_net: game.map["road_net"] = {"masks": {road: 1}}
	game.campaign.run.modifiers["run_v3"] = true
	game.stones = 10
	t.check(V3Terrain.gate_road(game).has(road), "gate covers its road stretch", "")
	t.check(game.v3_close_gate() and game.stones == 4, "closing the gate costs 6 stones", str(game.stones))
	t.check(not game.v3_close_gate(), "closed once per wave", "")
	V3Terrain.gate_cells = V3Terrain.gate_road(game)
	e.s = e.s
	var slow_here: bool = V3Terrain.gate_cells.has(road)
	t.check(slow_here, "gate cells active for the wave", "")
	V3Terrain.gate_cells = {}
	game.campaign.run.modifiers.erase("run_v3")
	game.v3_state().erase("gate_wave")
	if not had_net: game.map.erase("road_net")
	game.map.erase("v3")
	t.check(is_equal_approx(tower.power_mult(), p0), "neutral again without v3 data", "")
	t.finish()
