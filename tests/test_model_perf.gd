extends RefCounted
## Model performance pipeline (tools/model_perf, user 13 Dec 2026): pre-rendered footprints match the game's sun and
## replace mesh shadows, Duet tile side mosaics certify hidden faces, and the reduced GLBs still load with every node.

const Fp := preload("res://scripts/world/footprints.gd")
const Faces := preload("res://scripts/world/terrain_faces.gd")
const GLB := preload("res://scripts/glb.gd")
const BodyView := preload("res://scripts/body_view.gd")


func run(g, t) -> void:
	t.context = "model_perf"
	Fp.disabled = false
	# --- footprint atlas
	t.check(Fp.available(), "footprint atlas loads (assets/shadows/footprints.json + png)")
	t.check(Fp.sun_dir().distance_to((-g.sun.global_transform.basis.z).normalized()) < 0.001,
		"atlas sun direction is the game's sun")
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/duet_models.json"))
	var missing := []
	var checked := 0
	for key: String in catalog:
		if str(catalog[key].mode) not in ["prop", "structure"]:
			continue
		var root := GLB.instance(key, true)
		var i := 0
		for mi: MeshInstance3D in Fp.static_meshes(root):
			var fk := str(mi.mesh.get_meta("footprint", ""))
			if fk != Fp.static_key(key, i) or not Fp.has(fk):
				missing.append(key)
			i += 1
			checked += 1
		root.free()
	t.check(checked > 100 and missing.is_empty(), "every Duet prop / structure mesh carries a pre-rendered footprint",
		"%d meshes, missing %s" % [checked, str(missing.slice(0, 5))])
	var bad_rect := 0
	for key in ["units/enemies/bob_a.glb", "units/enemies/baron_p1.glb"]:
		if not Fp.has(key) or Fp.yaws(key) != 16:
			bad_rect += 1
			continue
		for b in 16:
			var uv := Fp.uv_rect(key, b)
			var q := Fp.quad_local(key, b)
			if uv.b <= 0.0 or uv.a <= 0.0 or uv.r + uv.b > 1.0001 or uv.g + uv.a > 1.0001 or q.basis.x.x <= 0.0 or q.basis.z.z <= 0.0:
				bad_rect += 1
	t.check(bad_rect == 0, "enemy footprints: 16 yaw buckets with valid atlas and ground rectangles")
	# yaw buckets: quarter turns are exact for static casters; anything skewed falls back to the mesh path
	t.check(Fp.yaw_bucket(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 1.3), 4) == 1, "quarter turn with uniform scale picks its bucket")
	t.check(Fp.yaw_bucket(Basis(Vector3.UP, 0.3), 4) == -1, "a non-quarter turn refuses the static footprint")
	t.check(Fp.yaw_bucket(Basis(Vector3.RIGHT, 0.2), 16) == -1, "a tilted caster refuses the footprint")
	t.check(Fp.yaw_bucket(Basis.from_scale(Vector3(1, 2, 1)), 4) == -1, "non-uniform scale refuses the footprint")
	# --- tower bodies: one footprint instead of a planar copy per part
	var body_key := ""
	for key: String in catalog:
		if str(catalog[key].mode) == "body":
			body_key = key
			break
	var stem := body_key.get_file().get_basename()
	var grade := int(stem.get_slice("_g", stem.get_slice_count("_g") - 1))
	var view := BodyView.make(stem.trim_suffix("_g%d" % grade), grade)
	t.check(view.find_children("PlanarShadow", "", true, false).is_empty() and view.get_node_or_null("FootprintShadow") != null,
		"tower body draws one pre-rendered footprint and no per-part planar shadows", stem)
	view.free()
	# --- baked ground mask stamps footprints instead of re-drawing static meshes
	if g.baked_shadows == null:
		g.baked_shadows = preload("res://scripts/world/baked_shadows.gd").new()
		g.baked_shadows.setup(g)
		g.add_child(g.baked_shadows)
	g.baked_shadows.set_enabled(true)
	g.baked_shadows._rebuild(g.baked_shadows._casters())
	var proxies: int = g.baked_shadows._proxies.get_child_count()
	t.check(g.baked_shadows.stamped > 0, "baked ground mask stamps pre-rendered footprints", str(g.baked_shadows.stamped))
	t.check(g.baked_shadows._proxies.get_node_or_null("FootprintStamps") != null and proxies < g.baked_shadows._casters().size() + 1,
		"stamped casters draw no mesh proxy", "%d proxies" % proxies)
	g.baked_shadows.set_enabled(false)
	# --- Duet tile sides: a full-width mosaic of strips certifies, any gap does not
	var mosaic := [[Vector2(-1, 0), Vector2(0, 0), Vector2(0, 1)], [Vector2(-1, 0), Vector2(0, 1), Vector2(-1, 1)],
		[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)], [Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]]
	t.check(Faces.full_spans(mosaic) == [Vector2(0, 1)], "two colour strips side by side cover the full width")
	var gap := [[Vector2(-1, 0), Vector2(-0.1, 0), Vector2(-0.1, 1)], [Vector2(-1, 0), Vector2(-0.1, 1), Vector2(-1, 1)],
		[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)], [Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]]
	t.check(Faces.full_spans(gap).is_empty(), "a vertical gap between strips never certifies")
	var notch := mosaic.duplicate() + [[Vector2(-1, 1), Vector2(0.5, 1), Vector2(0.5, 1.5)], [Vector2(-1, 1), Vector2(0.5, 1.5), Vector2(-1, 1.5)]]
	t.check(Faces.full_spans(notch) == [Vector2(0, 1)], "a partial-width top band certifies only the full rows below it")
	# --- reduced GLBs keep their node structure (animated parts, pivots)
	var reduced_ok := true
	for key in ["units/enemies/gruk_p1.glb", "props/duet/chests/chest_rune_s.glb"]:   # both carry animations
		var n := GLB.instance(key, true)
		reduced_ok = reduced_ok and not n.find_children("*", "MeshInstance3D", true, false).is_empty() \
			and not n.find_children("*", "AnimationPlayer", true, false).is_empty()
		n.free()
	t.check(reduced_ok, "reduced animated GLBs keep meshes and their AnimationPlayer")
	t.finish()
