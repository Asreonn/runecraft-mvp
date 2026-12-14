extends RefCounted
## Presentation-only guarantees for the Duet replacement tiles and moving shadows.
const Terrain := preload("res://scripts/world/terrain_view.gd")
const GLB := preload("res://scripts/glb.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const MapGen := preload("res://scripts/map_gen.gd")


func run(g, t) -> void:
	t.context = "world_astra"
	for biome in ["meadow", "mountain", "glacier", "canyon", "volcanic"]:
		var def := RunV3.biome_def(biome)
		var prefix := str(def.get("tiles_prefix", "tiles/"))
		var valid := true
		for id in ["path_straight", "path_straight_specks", "path_corner", "path_t", "path_cross", "path_end",
				"river_straight", "river_corner", "river_t", "river_cross", "river_end", "bridge_crossing",
				"camp_ground_inner", "camp_ground_edge", "camp_ground_corner", "camp_ground_inner_corner"]:
			var key: String = prefix + id + ".glb"
			var node := GLB.instance(key)
			var parts := node.find_children("*", "MeshInstance3D", true, false)
			valid = valid and GLB.Duet.binding(key).is_empty() and parts.size() == 1
			if parts.size() == 1:
				var mesh: Mesh = parts[0].mesh
				valid = valid and is_equal_approx(mesh.get_aabb().size.x, 2.0) and is_equal_approx(mesh.get_aabb().size.z, 2.0)
				if id.begins_with("river") or id == "bridge_crossing":
					var uv = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
					valid = valid and uv != null and uv.size() > 100
			node.free()
		t.check(valid, biome + " native tiles cover one cell and preserve channel UV")
	t.check("deco_tree_palm_med" not in RunV3.biome_def("canyon").decor.trees_medium, "no desert palms")
	var c := Vector2i(2, 2)
	var signs := true
	for k in 4:
		for reverse in [false, true]:
			var exit_side: Vector2i = MapGen.DIRECTIONS[posmod((1 if reverse else 0) - k, 4)]
			var m := {"size": Vector2i(5, 5), "river": [c, c + exit_side], "tiles": [{"id": "river_corner_b", "cell": c, "rot": k}]}
			var flow: Image = Terrain._flow_image(m)
			signs = signs and is_equal_approx(flow.get_pixelv(c).r, (-2.0 if reverse else 2.0) / PI)
	t.check(signs, "eight oriented elbow flows follow the ordered river")
	var end := Vector2i(2, 0)
	var other := Vector2i(4, 4)
	var ends := Terrain._flow_image({"size": Vector2i(5, 5), "river": [end, other],
		"tiles": [{"id": "river_straight", "cell": end, "rot": 1}, {"id": "bridge_crossing", "cell": other, "rot": 1}]})
	t.check(ends.get_pixelv(end).r == -0.5 and ends.get_pixelv(other).r == -0.5, "both river ends continue south into the apron")
	var camp := Terrain.camp_tiles(c, [c - Vector2i.ONE, c + Vector2i.ONE, c + Vector2i(1, -1)])
	t.check(camp.size() == 8 and camp[c][0] == "camp_ground_inner_corner" and camp[c - Vector2i.ONE] == ["camp_ground_corner", 0],
		"camp joins both wings, keeps its notch and turns the southwest edge")
	var tree := Terrain._prop_material("props/deco_tree_box_small.glb")
	var projected := tree.next_pass as ShaderMaterial
	t.check(projected != null and projected.get_shader_parameter("sway") == tree.get_shader_parameter("sway"),
		"moving tree and its projected shadow share the same bend amplitude")
	t.check(Terrain._prop_material("props/deco_boulder_large.glb").next_pass == null, "rock keeps only the static shadow")
	t.check(g.wb.terrain != null, "runtime terrain present")
	t.finish()
