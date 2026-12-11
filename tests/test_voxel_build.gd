extends RefCounted
## Voxel-by-voxel tower build (Claude 2026-11-26, user: "kule inşa animasyonu istiyorum, voxel by voxel").
## scripts/vfx/voxel_build.gd + tower.gd pop_in(): surface voxels of the real model fall into place, the model
## reveals cell by cell (tower_body.gdshader build_*), the rune drops in at the end. Display only.

const VoxelBuild := preload("res://scripts/vfx/voxel_build.gd")
const BodyView := preload("res://scripts/body_view.gd")


func _free_cell(g) -> Vector2i:
	for c in g.wb.buildable:
		if g.tower_at_cell(c) == null and g.merchants.at_cell(c) == "":
			return c
	return Vector2i(-1, -1)


func run(g, t) -> void:
	t.context = "voxel_build"
	# 1. voxelisation of a greedy-meshed body model
	var view := BodyView.make("hunter", 3)
	var mi: MeshInstance3D = view.find_children("*", "MeshInstance3D", true, false)[0]
	var vx := VoxelBuild.voxels(mi.mesh)
	var cells: PackedVector3Array = vx.cell
	var aabb := mi.mesh.get_aabb()
	var inside := true
	var unique := {}
	for c in cells:
		unique[c] = true
		var centre := (c + Vector3.ONE * 0.5) * VoxelBuild.VOXEL
		if not aabb.grow(0.001).has_point(centre):
			inside = false
	t.check(cells.size() > 200, "body mesh voxelises into many surface voxels (%d)" % cells.size())
	t.check(unique.size() == cells.size(), "each voxel appears once")
	t.check(inside, "every voxel centre lies inside the mesh bounds")
	t.check(VoxelBuild.voxels(mi.mesh) == vx, "voxels are cached per shared mesh")
	view.free()

	# 2. building a tower assembles it, then hands back the normal model
	var c := _free_cell(g)
	var tw = g.place_tower(c, 0)
	tw.pop_in()
	var original_fx: MultiMeshInstance3D = tw._build_fx
	tw.configure_body("hunter", 1)                    # try_build order: pop_in first, then the body replaces the model
	t.check(tw.is_building(), "a new tower is building")
	var fx: MultiMeshInstance3D = tw.visual_root.get_node_or_null("VoxelBuild")
	t.check(is_instance_valid(original_fx) and original_fx.get_parent() == null and fx == tw._build_fx,
		"rebuilding hands the visual root to the replacement cube batch immediately")
	t.check(fx != null and fx.multimesh.instance_count > 60, "falling voxel bricks created for the body model",
		str(fx.multimesh.instance_count if fx != null else -1))
	t.check(fx != null and fx.multimesh.use_custom_data and fx.multimesh.use_colors, "cubes carry cell + colour")
	var meshes: Array = tw.model.find_children("*", "MeshInstance3D", true, false)
	var hidden_ok := true
	for m: MeshInstance3D in meshes:
		if float(m.get_instance_shader_parameter("build_t")) > 100.0:
			hidden_ok = false
	t.check(hidden_ok, "the body model reveals cell by cell (build_t running on every mesh)")
	t.check(float(meshes[0].get_instance_shader_parameter("build_layers")) > 20.0, "build height spans the model")
	t.check(not tw.orbit.visible, "rune waits until the body stands")
	t.check(tw.position.y == g.cell_world(c).y and tw.model.scale.is_equal_approx(Vector3.ONE * tw.VIEW_SCALE),
		"no squash: the model keeps its view scale while building")
	tw._build_t0 -= VoxelBuild.DURATION + 0.1         # jump past the end (real-time animation)
	tw._process(0.016)
	t.check(not tw.is_building(), "build ends after DURATION")
	var built_ok := true
	for m: MeshInstance3D in tw.model.find_children("*", "MeshInstance3D", true, false):
		if float(m.get_instance_shader_parameter("build_t")) < 100.0 or not m.visible:
			built_ok = false
	t.check(built_ok, "finished model is whole and visible")
	t.check(fx == null or fx.is_queued_for_deletion(), "cubes removed at the end")
	t.check(tw.orbit.visible, "rune shown again")

	# 3. the neutral standard tower (no body shader) hides until the cubes are done
	var c2 := _free_cell(g)
	var plain = g.place_tower(c2, 0)
	plain.pop_in()
	var vis := false
	for m: MeshInstance3D in plain.model.find_children("*", "MeshInstance3D", true, false):
		vis = vis or m.visible
	t.check(not vis and plain.visual_root.get_node_or_null("VoxelBuild") != null, "standard tower: model hidden, cubes build it")
	plain._build_t0 -= VoxelBuild.DURATION + 0.1
	plain._process(0.016)
	var vis2 := true
	for m: MeshInstance3D in plain.model.find_children("*", "MeshInstance3D", true, false):
		vis2 = vis2 and m.visible
	t.check(vis2, "standard tower visible after the build")
	for x in [tw, plain]:
		x.cleanup()
		g.towers.erase(x)
		g.wb.release_cell(x.cell)
		x.queue_free()
	g.combat.support.invalidate()
	t.finish()
