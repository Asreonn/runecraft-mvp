extends SceneTree
## Tower build block statistics (quality pass 2026-11-27, contract §3): for every tower body at G1/G3/G5, how many
## falling boxes the build makes and how many are in the air at once (peak), for the old 2³-voxel bricks
## (FALL 0.20 / SPAN 1.00 / JIT 0.22) and the current scripts/vfx/voxel_build.gd UNIT with its shader timing.
##   godot --headless --path . --script res://tools/voxel_build_stats.gd -- --out tests/artifacts/voxel_build/stats.json
const VoxelBuild := preload("res://scripts/vfx/voxel_build.gd")
const BodyView := preload("res://scripts/body_view.gd")
const Bodies := preload("res://scripts/bodies.gd")

var out_path := "tests/artifacts/voxel_build/stats.json"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out": out_path = a[i + 1]
	_run.call_deferred()


static func _hash(c: Vector3) -> float:         # vb_hash (GLSL sin hash, same formula)
	var v := sin(c.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453
	return v - floorf(v)


## [count, peak in the air] for `unit`-voxel blocks of a model with the given timing.
static func _measure(model: Node3D, unit: int, fall: float, span: float, jit: float, rune_after: float) -> Array:
	var lands: Array = []
	var top := 1.0
	var rows: Array = []
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null: continue
		var y0: float = VoxelBuild._rel(mi, model).origin.y / VoxelBuild.VOXEL
		var vx := VoxelBuild.voxels(mi.mesh)
		var seen := {}
		for k in vx.cell.size():
			var c: Vector3 = vx.cell[k]
			var glow: bool = rune_after >= 0.0 and VoxelBuild._is_glow(vx.col[k])
			var b := Vector3i(floori(c.x / unit), floori(c.y / unit), floori(c.z / unit))
			var key := [b, glow]
			if seen.has(key): continue
			seen[key] = true
			rows.append([Vector3(b), (b.y + 0.5) * unit + y0, glow])
			top = maxf(top, (b.y + 1.0) * unit + y0)
	for r in rows:
		var land: float = (fall + span + jit + rune_after + _hash(r[0]) * 0.06) if r[2] else (fall + clampf(float(r[1]) / top, 0.0, 1.0) * span + _hash(r[0]) * jit)
		lands.append(land)
	var peak := 0
	var t := 0.0
	while t < fall + span + jit + 0.5:
		var n := 0
		for l in lands:
			if t > float(l) - fall and t <= float(l): n += 1
		peak = maxi(peak, n)
		t += 1.0 / 60.0
	return [rows.size(), peak]


func _run() -> void:
	var rows: Array = []
	var tot := {"old_count": 0, "new_count": 0, "old_peak": 0, "new_peak": 0}
	for body in Bodies.ids():
		for grade in [1, 3, 5]:
			var view := BodyView.make(str(body), grade)
			if view == null: continue
			var old := _measure(view, 2, 0.20, 1.00, 0.22, -1.0)
			var new := _measure(view, VoxelBuild.UNIT, 0.26, 0.92, 0.12, 0.10)
			rows.append({"body": body, "grade": grade, "old_count": old[0], "old_peak": old[1], "new_count": new[0], "new_peak": new[1]})
			tot.old_count += old[0]; tot.new_count += new[0]
			tot.old_peak = maxi(tot.old_peak, old[1]); tot.new_peak = maxi(tot.new_peak, new[1])
			view.free()
	var summary := {"models": rows.size(), "unit": VoxelBuild.UNIT, "old_count_mean": snappedf(float(tot.old_count) / maxf(1, rows.size()), 0.1),
		"new_count_mean": snappedf(float(tot.new_count) / maxf(1, rows.size()), 0.1), "old_peak_max": tot.old_peak, "new_peak_max": tot.new_peak,
		"count_ratio": snappedf(float(tot.new_count) / maxf(1, tot.old_count), 0.001)}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_path.get_base_dir()))
	var f := FileAccess.open("res://" + out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"summary": summary, "rows": rows}, " "))
	f.close()
	print("VOXEL_BUILD_STATS ", JSON.stringify(summary))
	quit(0)
