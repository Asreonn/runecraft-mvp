extends RefCounted
## Castle v5 (2026-12-08) tests: compact single-gate keep on Run v3 strip maps, gate facing incoming road,
## radius-2 compound parity, leak point at gatehouse arch, merchant stall on castle5_plaza, and non-regression
## of castle4 on non-v3 road_net maps.

const WorldBuilder := preload("res://scripts/world_builder.gd")


func run(_g, t) -> void:
	t.context = "castle5"
	var live = await t.fresh_game(true)
	if not t.check(live != null, "fresh live game"):
		t.finish()
		return

	# 1. Non-v3 road_net map still builds castle4 (20 modules = 4 quarters + 4 gates + 8 walls + 4 corners).
	if live.map.has("road_net") and not live.map.has("v3"):
		t.check(live.wb.castle_modules.size() == 20, "non-v3 road_net map keeps castle4 modules", str(live.wb.castle_modules.size()))
		t.check(live.wb.castle_node != null and live.wb.castle_node.get_node_or_null("Idle") != null, "non-v3 castle4 attaches crystal")

	# 2. Run v3 normal and boss strip maps build compact castle5 with its own crystal and a market plaza.
	for cfg_row in [[1, "normal", 7], [1, "normal", 13], [2, "boss", 19], [2, "boss", 29]]:
		var idx: int = cfg_row[0]
		var kind: String = cfg_row[1]
		var s: int = cfg_row[2]
		var tag := "%s(s=%d)" % [kind, s]
		live.campaign.run.seed = s
		live.campaign.run.modifiers["run_v3"] = true
		live.campaign.run.modifiers.erase("roads_v1")
		live.campaign.run.modifiers.erase("layout_v5")
		live.campaign.run.map_index = idx
		live.campaign.run.modifiers["v3_map"] = {"kind": kind, "index": idx}
		live.seed_value = live.campaign.map_seed()
		live.rebuild_map()
		live.paused = true
		await t.process_frame

		var m: Dictionary = live.map
		var c: Vector2i = m.castle
		var gdir := WorldBuilder.castle5_gate_dir(m)
		t.check(absi(gdir.x) + absi(gdir.y) == 1, tag + ": incoming gate dir is cardinal", str(gdir))
		t.check(live.wb.castle_node != null and live.wb.castle_modules.size() == 1,
			tag + ": castle5 builds 1 plaza module (not castle4's 20)", str(live.wb.castle_modules.size()))
		t.check(live.wb.castle_modules[0].name == "castle5_plaza", tag + ": module is castle5_plaza", str(live.wb.castle_modules[0].name))
		var crystal := false
		for mesh: MeshInstance3D in live.wb.castle_node.find_children("*", "MeshInstance3D", true, false):
			for surface in mesh.mesh.get_surface_count():
				var mat := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
				if mat != null and mat.resource_name == "crystal_cyan" and mat.emission_enabled:
					crystal = true
		t.check(crystal and live.wb.castle_node.get_node_or_null("Idle") == null,
			tag + ": castle5 shows its embedded glowing crystal once")

		# Gate (-X in model space) points along world incoming road direction (gdir.x, 0, -gdir.y) via quarter turn.
		var want_dir := Vector3(float(gdir.x), 0.0, float(-gdir.y)).normalized()
		var cnode: Node3D = live.wb.castle_node
		var gate_world: Vector3 = (-cnode.basis.x).normalized()
		t.check(gate_world.dot(want_dir) > 0.999, tag + ": castle5 -X gate faces incoming road",
			"got=%s want=%s" % [str(gate_world), str(want_dir)])

		# Compound parity: both strip_gen.blocked and road_net.compound are 5x5 (Chebyshev radius 2).
		t.check(m.road_net.compound.size() == 25 and m.blocked.size() == 25,
			tag + ": radius-2 compound (25 cells) matches blocked",
			"compound=%d blocked=%d" % [m.road_net.compound.size(), m.blocked.size()])

		# Leak point: runtime road_net routes end at gate cell (castle + gdir), 2.0 u from castle center.
		var gate_cell := c + gdir
		var route_ok := true
		for r: Array in m.road_net.routes:
			if r.is_empty() or Vector2i(r[-1]) != gate_cell:
				route_ok = false
		t.check(route_ok and m.road_net.roads[0].gate == gate_cell,
			tag + ": road_net leak point lands at gatehouse arch cell", str(m.road_net.roads[0].gate))

		# Castle merchant stall stands on castle5_plaza inside compound, off road, and is present in stalls.
		var market := WorldBuilder.castle5_market_cell(m)
		var cheb := maxi(absi(market.x - c.x), absi(market.y - c.y))
		var stall_node: Node3D = live.merchants.stalls.get("castle")
		t.check(cheb == 2 and not m.road_net.masks.has(market),
			tag + ": market plaza cell is on compound corner off road", str(market))
		t.check(stall_node != null and stall_node.get_meta("cell", Vector2i(-99, -99)) == market,
			tag + ": castle merchant stall stands on market plaza cell", str(stall_node.get_meta("cell", null) if stall_node else null))
		t.check(live.wb.castle_modules[0].position.is_equal_approx(live.cell_world(market)),
			tag + ": castle5_plaza sits directly under castle merchant stall")
		t.check(live.world_rt != null and live.world_rt.gate_banners.is_empty(),
			tag + ": no enemy GateBanner spawned inside castle5")

	t.finish()
