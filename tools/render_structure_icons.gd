extends SceneTree
## Renders real in-game 3D structure models (assets/props/v2/* + structures_meta.json moving parts)
## and the 3 voxel caravan chests (assets/props/chests/chest_*_full.glb) into crisp 256x256 RGBA UI renders.
## Uses the game's approved orthographic angle (45 deg pitch, 45 deg diagonal yaw), 4x MSAA, 3x supersampling,
## warm cozy voxel lighting, continuous anti-aliased carved dark outline, and Lanczos downscale.
##
## Run under gamescope (real GPU renderer):
##   XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data-gpu" flock work/locks/godot.lock timeout 240 \
##     gamescope --backend headless -w 800 -h 800 -- godot --path . --script res://tools/render_structure_icons.gd

const Assets := preload("res://scripts/runtime_assets.gd")
const GLB := preload("res://scripts/glb.gd")
const Pieces := preload("res://tools/mesh_pieces.gd")
const OUT := 256
const SS := OUT * 3 # 768x768 supersampled render

## Structure renders: exact v2 in-game models (same pieces & facing as scripts/structure_dressing.gd).
const STRUCTURES := [
	{"id": "altar", "glb": "props/v2/altar2.glb", "meta": "altar2", "yaw": 270.0, "pad": 1.10},
	{"id": "cave", "glb": "props/v2/cave2.glb", "meta": "cave2", "yaw": 270.0, "pad": 1.10},
	{"id": "caravan", "glb": "props/v2/caravan3.glb", "meta": "caravan3", "yaw": 270.0, "pad": 1.12},
	{"id": "tribe", "glb": "props/v2/tribe3.glb", "meta": "tribe3", "yaw": 270.0, "pad": 1.10},
	{"id": "runestone", "glb": "props/v2/runestone2.glb", "meta": "runestone2", "yaw": 270.0, "pad": 1.12},
	{"id": "seraph", "glb": "props/v2/seraph_standard.glb", "meta": "seraph_standard", "yaw": 90.0, "pad": 1.14},
	{"id": "stall_castle", "glb": "props/v2/stall_castle.glb", "meta": "stall_castle", "yaw": 270.0, "pad": 1.12},
	{"id": "stall_rune_trader", "glb": "props/v2/stall_rune_trader.glb", "meta": "stall_rune_trader", "yaw": 270.0, "pad": 1.12},
	{"id": "stall_tower_architect", "glb": "props/v2/stall_tower_architect.glb", "meta": "stall_tower_architect", "yaw": 270.0, "pad": 1.12},
	{"id": "stall_relic_dealer", "glb": "props/v2/stall_relic_dealer.glb", "meta": "stall_relic_dealer", "yaw": 270.0, "pad": 1.12},
	{"id": "stall_gambler", "glb": "props/v2/stall_gambler.glb", "meta": "stall_gambler", "yaw": 270.0, "pad": 1.12},
	{"id": "stall_priest", "glb": "props/v2/stall_priest.glb", "meta": "stall_priest", "yaw": 270.0, "pad": 1.12},
	{"id": "stall_blacksmith", "glb": "props/v2/stall_blacksmith.glb", "meta": "stall_blacksmith", "yaw": 270.0, "pad": 1.12},
	{"id": "stall_money_changer", "glb": "props/v2/stall_money_changer.glb", "meta": "stall_money_changer", "yaw": 270.0, "pad": 1.12},
]

const CHESTS := [
	{"id": "supply", "glb": "props/chests/chest_supply_full.glb", "yaw": 0.0, "pad": 1.14},
	{"id": "merchant", "glb": "props/chests/chest_merchant_full.glb", "yaw": 0.0, "pad": 1.14},
	{"id": "sealed", "glb": "props/chests/chest_sealed_full.glb", "yaw": 0.0, "pad": 1.14},
	{"id": "satchel", "glb": "props/chests/chest_satchel_full.glb", "yaw": 0.0, "pad": 1.14},
	{"id": "crate", "glb": "props/chests/chest_crate_full.glb", "yaw": 0.0, "pad": 1.14},
	{"id": "tower", "glb": "props/chests/chest_tower_full.glb", "yaw": 0.0, "pad": 1.14},
	{"id": "relic", "glb": "props/chests/chest_relic_full.glb", "yaw": 0.0, "pad": 1.14},
	{"id": "warchest", "glb": "props/chests/chest_warchest_full.glb", "yaw": 0.0, "pad": 1.14},
	{"id": "mystery", "glb": "props/chests/chest_mystery_full.glb", "yaw": 0.0, "pad": 1.14},
	# chests v4 (9 Dec 2026): tower / rune / artifact × small / large / mega
	{"id": "tower_s", "glb": "props/chests/chest_tower_s_full.glb", "yaw": 0.0, "pad": 1.55},
	{"id": "tower_l", "glb": "props/chests/chest_tower_l_full.glb", "yaw": 0.0, "pad": 1.32},
	{"id": "tower_m", "glb": "props/chests/chest_tower_m_full.glb", "yaw": 0.0, "pad": 1.12},
	{"id": "rune_s", "glb": "props/chests/chest_rune_s_full.glb", "yaw": 0.0, "pad": 1.55},
	{"id": "rune_l", "glb": "props/chests/chest_rune_l_full.glb", "yaw": 0.0, "pad": 1.32},
	{"id": "rune_m", "glb": "props/chests/chest_rune_m_full.glb", "yaw": 0.0, "pad": 1.12},
	{"id": "artifact_s", "glb": "props/chests/chest_artifact_s_full.glb", "yaw": 0.0, "pad": 1.55},
	{"id": "artifact_l", "glb": "props/chests/chest_artifact_l_full.glb", "yaw": 0.0, "pad": 1.32},
	{"id": "artifact_m", "glb": "props/chests/chest_artifact_m_full.glb", "yaw": 0.0, "pad": 1.12},
]

var vp: SubViewport
var cam: Camera3D
var holder: Node3D
var warmed := false
var _post_filter := preload("res://tools/portrait_post.gd").new()
var v2_meta: Dictionary = {}


func _init() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("structure/chest icon renderer requires a real GPU renderer")
		quit(1)
		return
	if Assets.exists("res://assets/props/v2/structures_meta.json"):
		v2_meta = JSON.parse_string(Assets.text("res://assets/props/v2/structures_meta.json")).get("models", {})
	_setup()
	_run.call_deferred()


func _setup() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(SS, SS)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8E98B0")
	env.ambient_light_energy = 0.50
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.90
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var key := DirectionalLight3D.new()
	key.light_color = Color("#FFF0D6")
	key.light_energy = 0.92
	key.rotation_degrees = Vector3(-48, -34, 0)
	vp.add_child(key)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#9EC0FF")
	fill.light_energy = 0.36
	fill.rotation_degrees = Vector3(-16, 112, 0)
	vp.add_child(fill)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#E4F2FF")
	rim.light_energy = 0.62
	rim.rotation_degrees = Vector3(-22, 162, 0)
	vp.add_child(rim)

	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)

	holder = Node3D.new()
	vp.add_child(holder)


func _aabb(n: Node, xf: Transform3D, acc: Array) -> void:
	var t := xf * (n as Node3D).transform if n is Node3D else xf
	if n is MeshInstance3D and n.mesh != null:
		var b: AABB = t * n.mesh.get_aabb()
		acc[0] = b if acc[0] == null else (acc[0] as AABB).merge(b)
	for c in n.get_children():
		_aabb(c, t, acc)


func _render_one(glb_rel: String, meta_key: String, yaw_deg: float, pad: float) -> Image:
	for c in holder.get_children():
		holder.remove_child(c)
		c.queue_free()
	var m := GLB.instance(glb_rel)
	if m == null:
		push_error("missing model: " + glb_rel)
		return null
	m.rotation_degrees.y = yaw_deg
	# user 2026-11-27: "binaların render'ında etraflarındaki zemin dekorasyonlarını render etme" — the UI render shows
	# the building alone: loose ground scatter (grass tufts, flowers, pebbles) baked into the model is left out
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null and not m.has_meta("duet_file"): mi.mesh = Pieces.without_scatter(mi.mesh)
	holder.add_child(m)
	if m.has_meta("duet_file") and glb_rel.begins_with("props/chests/"):
		var player := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if player != null:
			player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			player.play(&"closed")
			player.seek(0.0, true)
	# Attach static rest-pose moving parts (flame, ring, lantern, lid, floating rune, coin)
	if not m.has_meta("duet_file") and meta_key != "" and v2_meta.has(meta_key):
		for pt: Dictionary in v2_meta[meta_key].get("parts", []):
			var prel := "props/v2/%s.glb" % str(pt.file)
			if Assets.exists("res://assets/" + prel):
				var part := GLB.instance(prel)
				part.position = Vector3(float(pt.get("x", 0.0)), float(pt.get("y", 0.0)), float(pt.get("z", 0.0)))
				m.add_child(part)

	var acc := [null]
	_aabb(m, Transform3D.IDENTITY, acc)
	var box: AABB = acc[0]
	var ctr := box.get_center()
	# Exact game camera: 45 deg pitch, 45 deg diagonal yaw
	var dir := Vector3(0.70710678, 1.0, 0.70710678).normalized()
	# Tightly fit projected ortho bounds of all 8 AABB corners so models fill the 256px frame cleanly!
	var cam_xf := Transform3D().looking_at(-dir, Vector3.UP)
	var right := cam_xf.basis.x
	var up := cam_xf.basis.y
	var max_proj := 0.01
	for i in 8:
		var corner := box.get_endpoint(i) - ctr
		max_proj = maxf(max_proj, maxf(absf(corner.dot(right)), absf(corner.dot(up))))
	cam.size = max_proj * 2.0 * pad
	var radius := box.size.length() * 0.5
	cam.position = ctr + dir * (radius * 4.0 + 4.0)
	cam.look_at(ctr, Vector3.UP)
	cam.near = 0.05
	cam.far = radius * 12.0 + 12.0
	# Warm up the renderer once. All subsequent poses are static before the
	# next frame, including the manually sampled closed chest animation.
	if not warmed:
		for _i in 4:
			await process_frame
		warmed = true
	else:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return _post_filter.process(img, _post)


func _sha256_file(path: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(FileAccess.get_file_as_bytes(path))
	return ctx.finish().hex_encode()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://assets/ui")
	var staged := OS.get_cmdline_user_args().has("--duet-stage")
	if staged:
		out_dir = ProjectSettings.globalize_path("res://tests/artifacts/soft15/stage/structures")
	var art_dir := ProjectSettings.globalize_path("res://tests/artifacts")
	DirAccess.make_dir_recursive_absolute(out_dir)
	DirAccess.make_dir_recursive_absolute(art_dir)

	var receipt := {"renderer": "tools/render_structure_icons.gd", "camera": "45 deg pitch, 45 deg diagonal yaw, ortho, 3x SS -> 256px Lanczos", "structures": {}, "chests": {}}

	var only_chests := OS.get_cmdline_user_args().has("--only-chests")
	var s_sheet := Image.create(OUT * STRUCTURES.size(), OUT, false, Image.FORMAT_RGBA8)
	for i in (0 if only_chests else STRUCTURES.size()):
		var row: Dictionary = STRUCTURES[i]
		var icon := await _render_one(str(row.glb), str(row.meta), float(row.yaw), float(row.pad))
		if icon == null:
			quit(1)
			return
		var out_p := "%s/structure_%s.png" % [out_dir, str(row.id)]
		if icon.get_used_rect().size == Vector2i.ZERO or icon.save_png(out_p) != OK:
			push_error("Missing portrait pixels or output " + out_p)
			quit(1)
			return
		GLB.clear_cache()
		print("PORTRAIT ", row.id, " ", icon.get_used_rect())
		s_sheet.blit_rect(icon, Rect2i(0, 0, OUT, OUT), Vector2i(i * OUT, 0))
		receipt.structures[str(row.id)] = {
			"source": "assets/" + GLB.Duet.source(str(row.glb)),
			"source_sha256": _sha256_file("res://assets/" + GLB.Duet.source(str(row.glb))),
			"output": "assets/ui/structure_%s.png" % str(row.id),
			"output_sha256": _sha256_file(out_p),
		}
	s_sheet.save_png(art_dir.path_join("structure_icons_sheet.png"))

	var c_sheet := Image.create(OUT * CHESTS.size(), OUT, false, Image.FORMAT_RGBA8)
	for i in CHESTS.size():
		var row: Dictionary = CHESTS[i]
		if staged and GLB.Duet.binding(str(row.glb)).is_empty(): continue
		var icon := await _render_one(str(row.glb), "", float(row.yaw), float(row.pad))
		if icon == null:
			quit(1)
			return
		var out_p := "%s/chest_%s.png" % [out_dir, str(row.id)]
		if icon.get_used_rect().size == Vector2i.ZERO or icon.save_png(out_p) != OK:
			push_error("Missing portrait pixels or output " + out_p)
			quit(1)
			return
		GLB.clear_cache()
		print("PORTRAIT ", row.id, " ", icon.get_used_rect())
		c_sheet.blit_rect(icon, Rect2i(0, 0, OUT, OUT), Vector2i(i * OUT, 0))
		receipt.chests[str(row.id)] = {
			"source": "assets/" + GLB.Duet.source(str(row.glb)),
			"source_sha256": _sha256_file("res://assets/" + GLB.Duet.source(str(row.glb))),
			"output": "assets/ui/chest_%s.png" % str(row.id),
			"output_sha256": _sha256_file(out_p),
		}
	c_sheet.save_png(art_dir.path_join("chest_icons_sheet.png"))

	var rf := FileAccess.open(out_dir.path_join("structure_chest_renders.receipt.json"), FileAccess.WRITE)
	rf.store_string(JSON.stringify(receipt, "  ") + "\n")
	rf.close()
	print("STRUCTURE_CHEST_RENDERS_OK structures=%d chests=%d" % [receipt.structures.size(), receipt.chests.size()])
	quit(0)


## Same continuous anti-aliased carved outline + restrained luminance polish as tools/render_rune_icons.gd.
func _post(src: Image) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var bytes := src.get_data()

	var alpha := PackedFloat32Array()
	alpha.resize(w * h)
	for i in w * h:
		alpha[i] = float(bytes[i * 4 + 3]) / 255.0

	var rad := 5
	var h_dil := PackedFloat32Array()
	h_dil.resize(w * h)
	for y in h:
		var row_off := y * w
		for x in w:
			var best := 0.0
			for xx in range(maxi(0, x - rad), mini(w - 1, x + rad) + 1):
				var a := alpha[row_off + xx]
				if a > best:
					best = a
					if best >= 0.99:
						break
			h_dil[row_off + x] = best

	var r_inner := 3.4
	var r_outer := 5.0
	var out_bytes := PackedByteArray()
	out_bytes.resize(w * h * 4)
	for y in h:
		var row_off := y * w
		for x in w:
			var idx := row_off + x
			var bi := idx * 4
			var ca := alpha[idx]
			var out_a := 0.0
			if ca < 0.99 and h_dil[idx] > 0.02:
				var min_d2 := 9999.0
				for yy in range(maxi(0, y - rad), mini(h - 1, y + rad) + 1):
					var dy := float(yy - y)
					var dy2 := dy * dy
					var ro := yy * w
					for xx in range(maxi(0, x - rad), mini(w - 1, x + rad) + 1):
						if alpha[ro + xx] > 0.35:
							var dx := float(xx - x)
							var d2 := dx * dx + dy2
							if d2 < min_d2:
								min_d2 = d2
				if min_d2 <= r_outer * r_outer:
					out_a = clampf((r_outer - sqrt(min_d2)) / maxf(0.001, r_outer - r_inner), 0.0, 1.0) * 0.88

			var cr := clampf((float(bytes[bi]) / 255.0 - 0.5) * 1.05 + 0.5, 0.0, 1.0)
			var cg := clampf((float(bytes[bi + 1]) / 255.0 - 0.5) * 1.05 + 0.5, 0.0, 1.0)
			var cb := clampf((float(bytes[bi + 2]) / 255.0 - 0.5) * 1.05 + 0.5, 0.0, 1.0)

			var br := 0.063
			var bg := 0.067
			var bb := 0.102
			var ba := out_a
			if ca > 0.0:
				var inv := 1.0 - ca
				var fin_a := ca + ba * inv
				if fin_a > 0.0001:
					br = (cr * ca + br * ba * inv) / fin_a
					bg = (cg * ca + bg * ba * inv) / fin_a
					bb = (cb * ca + bb * ba * inv) / fin_a
				ba = fin_a

			out_bytes[bi] = int(roundf(clampf(br, 0.0, 1.0) * 255.0))
			out_bytes[bi + 1] = int(roundf(clampf(bg, 0.0, 1.0) * 255.0))
			out_bytes[bi + 2] = int(roundf(clampf(bb, 0.0, 1.0) * 255.0))
			out_bytes[bi + 3] = int(roundf(clampf(ba, 0.0, 1.0) * 255.0))

	var out := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out_bytes)
	out.resize(OUT, OUT, Image.INTERPOLATE_LANCZOS)
	return out
