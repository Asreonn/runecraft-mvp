extends RefCounted
## Run v3 İP 9 model & placement checks:
## - All 13 v3_* GLB models and receipts exist and load as single-surface vertex-color meshes.
## - Every map element type and crystal ridge gets its expected v3_* prop in generated normal and boss maps.
## - Towers built on water cells attach V3RaftBase + V3RaftFoam and raise visual_root to the deck top (view only);
##   towers on rock_ridge / old_foundation stand on top of the element model; dry grass towers stay unshifted.

const StripGen := preload("res://scripts/world/strip_gen.gd")
const GLB := preload("res://scripts/glb.gd")

const ALL_MODELS := [
	"v3_raft_base",
	"v3_raft_foam",
	"v3_frost_pedestal",
	"v3_frost_collar",
	"v3_basalt_pedestal",
	"v3_ember_collar",
	"v3_sandstone_pier",
	"v3_rune_spring",
	"v3_mana_crystal",
	"v3_old_foundation_a",
	"v3_old_foundation_b",
	"v3_old_foundation_c",
	"v3_rock_ridge",
	"v3_gate_open",
	"v3_gate_closed",
	"v3_current_stone",
	"v3_crystal_ridge_a",
	"v3_crystal_ridge_b",
]

const EXPECTED_BIOME_WATER_BASES := {
	"meadow": ["v3_raft_base", ""],
	"mountain": ["v3_raft_base", ""],
	"glacier": ["v3_frost_pedestal", "v3_frost_collar"],
	"volcanic": ["v3_basalt_pedestal", "v3_ember_collar"],
	"canyon": ["v3_sandstone_pier", "v3_raft_foam"],
}

const EXPECTED_ELEMENT_PROPS := {
	"rune_spring": ["v3_rune_spring"],
	"mana_crystal": ["v3_mana_crystal"],
	"old_foundation": ["v3_old_foundation_a", "v3_old_foundation_b", "v3_old_foundation_c"],
	"rock_ridge": ["v3_rock_ridge"],
	"gate": ["v3_gate_closed"],
	"current_stone": ["v3_current_stone"],
}


func _props_at(props: Array, cell: Vector2i) -> Array:
	var out: Array = []
	for p: Dictionary in props:
		if p.cell == cell:
			out.append(p)
	return out


func run(_g, t) -> void:
	t.context = "v3_models"

	# 1. All 13 exported GLBs + receipts exist and load with single-surface sRGB vertex colors.
	for id: String in ALL_MODELS:
		var glb_path := "res://assets/props/%s.glb" % id
		var rec_path := "res://assets/props/%s.export.json" % id
		t.check(FileAccess.file_exists(glb_path), "GLB exists: %s" % id)
		t.check(FileAccess.file_exists(rec_path), "receipt exists: %s" % id)
		var inst := GLB.instance("props/%s.glb" % id)
		var meshes := inst.find_children("*", "MeshInstance3D", true, false)
		var ok_mesh := not meshes.is_empty()
		var ok_vcol := true
		for mi in meshes:
			var m: Mesh = (mi as MeshInstance3D).mesh
			if m == null or m.get_surface_count() != 1 or (m.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR) == 0:
				ok_vcol = false
		t.check(ok_mesh and ok_vcol, "GLB loads as 1-surface vertex-color mesh: %s" % id)
		inst.free()

	# 2. Every element type gets its expected prop in both normal and boss generated maps.
	for kind: String in ["normal", "boss"]:
		for etype: String in EXPECTED_ELEMENT_PROPS:
			var found_map: Dictionary = {}
			var elem_entry: Dictionary = {}
			for s in range(1, 30):
				var m := StripGen.generate(s, {"run_v3": true, "v3_map": {"kind": kind, "index": 1, "elements_open": [etype]}}, 1)
				for el: Dictionary in m.v3.elements:
					if str(el.type) == etype:
						found_map = m
						elem_entry = el
						break
				if not found_map.is_empty():
					break
			if not t.check(not elem_entry.is_empty(), "%s map places element %s" % [kind, etype]):
				continue
			var expected_ids: Array = EXPECTED_ELEMENT_PROPS[etype]
			var cells: Array = elem_entry.cells
			var all_props_ok := not cells.is_empty()
			var seen_ids := {}
			var bset := {}
			for bc: Vector2i in found_map.buildable:
				bset[bc] = true
			for ec: Vector2i in cells:
				var at_cell := _props_at(found_map.props, ec)
				var matched := false
				for p: Dictionary in at_cell:
					if str(p.id) in expected_ids and bool(p.get("large", false)) and int(p.rot) >= 0 and int(p.rot) <= 3:
						matched = true
						seen_ids[str(p.id)] = true
						if etype == "gate":
							t.check(p.has("center") and (p.center as Vector2).distance_to(Vector2(25.0, 25.0)) > 20.0,
								"%s gate prop center offsets beam across road" % kind)
				if not matched:
					all_props_ok = false
			t.check(all_props_ok, "%s/%s every cell has expected v3 prop (%s)" % [kind, etype, str(expected_ids)])
			if etype == "old_foundation":
				t.check(seen_ids.size() == 3, "%s/old_foundation uses all 3 variants a/b/c (%s)" % [kind, str(seen_ids.keys())])
			if etype in ["old_foundation", "rock_ridge"]:
				t.check(cells.all(func(c: Vector2i) -> bool: return bset.has(c)), "%s/%s remains buildable with prop underneath" % [kind, etype])

	# 3. Crystal ridge uses v3_crystal_ridge_a/b (never old placeholder rocks) in both normal and boss maps.
	for kind: String in ["normal", "boss"]:
		var cmap: Dictionary = {}
		for s in range(1, 30):
			var m := StripGen.generate(s, {"run_v3": true, "v3_map": {"kind": kind, "index": 1}}, 1)
			if not (m.v3.terrain.crystal as Array).is_empty():
				cmap = m
				break
		if t.check(not cmap.is_empty(), "%s map generates crystal ridge" % kind):
			var cr_ok := true
			for cc: Vector2i in cmap.v3.terrain.crystal:
				var at_cell := _props_at(cmap.props, cc)
				var hit := false
				for p: Dictionary in at_cell:
					if str(p.id) in ["v3_crystal_ridge_a", "v3_crystal_ridge_b"] and bool(p.get("large", false)):
						hit = true
				if not hit:
					cr_ok = false
			t.check(cr_ok, "%s crystal ridge cells use v3_crystal_ridge_a/b props" % kind)

	# 4. Live game: water tower gets V3RaftBase + V3RaftFoam and raised visual_root; rock_ridge / old_foundation raise visual_root.
	var live = await t.fresh_game(true)
	if live == null:
		t.finish()
		return
	live.campaign.run.modifiers["run_v3"] = true
	live.campaign.run.modifiers.erase("roads_v1")
	live.campaign.run.modifiers.erase("layout_v5")
	live.campaign.run.modifiers["v3_map"] = {"kind": "normal", "index": 1, "elements_open": ["rock_ridge", "old_foundation"]}
	live.rebuild_map()
	live.paused = true
	await t.process_frame

	var water_cells: Array = live.map.v3.terrain.water
	if t.check(not water_cells.is_empty(), "live v3 map has buildable water cells"):
		var wc: Vector2i = water_cells[0]
		var wt = live.place_tower(wc, 0)
		var raft = wt.get_node_or_null("V3RaftBase")
		var foam = wt.get_node_or_null("V3RaftFoam")
		t.check(raft != null and not raft.find_children("*", "MeshInstance3D", true, false).is_empty(), "water tower attaches V3RaftBase node with mesh")
		if raft != null and raft.get_meta("model_id", "") == "v3_raft_base":
			t.check(foam == null and raft.has_meta("duet_file"), "wooden raft uses its embedded foam only")
		else:
			t.check(foam != null and not foam.find_children("*", "MeshInstance3D", true, false).is_empty(), "pedestal has its separate collar")
		t.check(is_equal_approx(wt.visual_root.position.y, 0.16), "water tower raises visual_root to deck top (0.16)", "got %f" % wt.visual_root.position.y)
		t.check(wt.position.is_equal_approx(live.cell_world(wc)), "water tower keeps simulation position at cell_world (view only)")

	# Dry grass tower: no raft nodes, visual_root at y=0
	var elem_cells := {}
	for el: Dictionary in live.map.v3.elements:
		for ec: Vector2i in el.cells:
			elem_cells[ec] = str(el.type)
	var water_set := {}
	for wc: Vector2i in water_cells:
		water_set[wc] = true
	var dry_cell := Vector2i(-1, -1)
	for bc: Vector2i in live.map.buildable:
		if not water_set.has(bc) and not elem_cells.has(bc) and live.cell_level(bc) == 0:
			dry_cell = bc
			break
	if t.check(dry_cell.x >= 0, "found plain buildable dry grass cell"):
		var dt = live.place_tower(dry_cell, 0)
		t.check(dt.get_node_or_null("V3RaftBase") == null and dt.get_node_or_null("V3RaftFoam") == null, "dry grass tower has no raft nodes")
		t.check(is_equal_approx(dt.visual_root.position.y, 0.0), "dry grass tower keeps visual_root.position.y == 0.0")

	# Rock ridge and old foundation tower height checks
	for etype: String in ["rock_ridge", "old_foundation"]:
		live.campaign.run.modifiers["v3_map"] = {"kind": "normal", "index": 1, "elements_open": [etype]}
		live.rebuild_map()
		live.paused = true
		await t.process_frame
		var target_cell := Vector2i(-1, -1)
		for el: Dictionary in live.map.v3.elements:
			if str(el.type) == etype and not (el.cells as Array).is_empty():
				target_cell = el.cells[0]
				break
		if t.check(target_cell.x >= 0, "live v3 map places %s for tower elevation test" % etype):
			var et = live.place_tower(target_cell, 0)
			var want_y := 0.88 if etype == "rock_ridge" else 0.0
			t.check(et.get_node_or_null("V3RaftBase") == null, "%s tower has no raft base" % etype)
			t.check(is_equal_approx(et.visual_root.position.y, want_y), "%s tower raises visual_root to %.2f" % [etype, want_y], "got %f" % et.visual_root.position.y)

	# 5. Per-biome water-tower bases: glacier/volcanic/canyon get their biome pedestal + collar; meadow/mountain keep raft.
	for bid: String in EXPECTED_BIOME_WATER_BASES:
		var want: Array = EXPECTED_BIOME_WATER_BASES[bid]
		live.v3_state()["biomes"] = [bid, bid, bid]
		live.campaign.run.map_index = 1
		live.campaign.run.modifiers["v3_map"] = {"kind": "normal", "index": 1, "biome": bid}
		live.rebuild_map()
		live.paused = true
		await t.process_frame
		var bw_cells: Array = live.map.v3.terrain.water
		if t.check(not bw_cells.is_empty(), "%s v3 map has buildable water cells" % bid):
			var bwc: Vector2i = bw_cells[0]
			var bwt = live.place_tower(bwc, 0)
			var base_node = bwt.get_node_or_null("V3RaftBase")
			var collar_node = bwt.get_node_or_null("V3RaftFoam")
			var base_meshes: Array = base_node.find_children("*", "MeshInstance3D", true, false) if base_node != null else []
			var collar_meshes: Array = collar_node.find_children("*", "MeshInstance3D", true, false) if collar_node != null else []
			t.check(base_node != null and str(base_node.get_meta("model_id", "")) == str(want[0]) and not base_meshes.is_empty(),
				"%s water tower attaches %s base" % [bid, str(want[0])],
				"got=%s" % str(base_node.get_meta("model_id", "") if base_node != null else "null"))
			if want[1] == "":
				t.check(collar_node == null, "%s raft has no duplicate foam" % bid)
			else:
				t.check(collar_node != null and str(collar_node.get_meta("model_id", "")) == str(want[1]) and not collar_meshes.is_empty(),
					"%s water tower attaches %s collar" % [bid, str(want[1])])
			if base_node != null:
				var box := preload("res://scripts/voxel_snap.gd").world_bounds(base_node)
				var top: float = box.end.y - bwt.global_position.y
				if bid == "canyon": top -= 0.16 # two bollard layers above the deck
				t.check(is_equal_approx(top, bwt.visual_root.position.y), "%s tower rests on its physical deck" % bid, str(top))
			t.check(is_equal_approx(bwt.visual_root.position.y, 0.16),
				"%s water tower raises visual_root to deck top (0.16)" % bid, "got %f" % bwt.visual_root.position.y)
			t.check(bwt.position.is_equal_approx(live.cell_world(bwc)),
				"%s water tower keeps simulation position at cell_world" % bid)

	t.finish()
