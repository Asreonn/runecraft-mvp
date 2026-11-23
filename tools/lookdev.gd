extends "res://tests/run_all.gd"
## Look-dev bench (D8): one frozen castle + camp scene, every variant captured and GPU-timed in ONE run.
##   gamescope --backend headless -w 1920 -h 1080 -- godot [--rendering-method forward_plus] --path . --resolution 1920x1080 \
##     --script res://tools/lookdev.gd -- --out DIR [--variants a,b,c] [--frames 90]
## Variants are dictionaries of Environment / sun / viewport properties applied on top of the game's own look
## (scripts/graphics.gd presets once they exist). Output: DIR/<place>_<zoom>_<variant>.png + DIR/lookdev.json (GPU ms).
const Scenes := preload("res://tests/fixtures/visual_scenarios.gd")
const VW := preload("res://tests/fixtures/visual_world.gd")

const VARIANTS := {
	"base": {},
	"ssao": {"env": {"ssao_enabled": true, "ssao_radius": 0.6, "ssao_intensity": 2.4, "ssao_power": 1.6, "ssao_detail": 0.6}},
	"ssil": {"env": {"ssao_enabled": true, "ssao_radius": 0.6, "ssao_intensity": 2.4, "ssao_power": 1.6, "ssil_enabled": true, "ssil_radius": 2.0, "ssil_intensity": 0.8}},
	"agx": {"env": {"tonemap_mode": Environment.TONE_MAPPER_AGX, "tonemap_exposure": 1.25}},
	"fog": {"env": {"fog_enabled": true, "fog_mode": Environment.FOG_MODE_DEPTH, "fog_light_color": Color("#c9d6e3"), "fog_density": 0.6, "fog_depth_begin": 40.0, "fog_depth_end": 140.0, "fog_sky_affect": 0.0}},
	"soft": {"sun": {"light_angular_distance": 1.2, "shadow_blur": 1.2}},
	"grade": {"env": {"adjustment_saturation": 0.86, "adjustment_contrast": 1.08, "adjustment_brightness": 1.0}},
	"ssao2": {"env": {"ssao_enabled": true, "ssao_radius": 1.2, "ssao_intensity": 4.0, "ssao_power": 2.0, "ssao_detail": 1.0, "ssao_horizon": 0.06, "ssao_light_affect": 0.15}},
	"ssil2": {"env": {"ssil_enabled": true, "ssil_radius": 3.0, "ssil_intensity": 1.2, "ssil_sharpness": 0.98}},
	"agx2": {"env": {"tonemap_mode": Environment.TONE_MAPPER_AGX, "tonemap_exposure": 1.45, "adjustment_contrast": 1.14, "adjustment_saturation": 1.08}},
	"grade2": {"env": {"adjustment_saturation": 0.9, "adjustment_contrast": 1.1}},
	"blur": {"sun": {"shadow_blur": 1.6}},
	# 2026-11-18 reference diorama look (user image): brighter key light with distinct soft shadows, deep contact AO,
	# sky-tinted fill. Combine with "+", e.g. ref_sun+ref_ao+ref_amb.
	"ref_sun": {"sun": {"light_energy": 1.05, "light_angular_distance": 2.0, "shadow_blur": 1.4, "shadow_opacity": 0.85}},
	"ref_sun2": {"sun": {"light_energy": 1.15, "light_angular_distance": 3.0, "shadow_blur": 1.8, "shadow_opacity": 0.8, "rotation_degrees": Vector3(-42, -38, 0)}},
	"ref_ao": {"env": {"ssao_enabled": true, "ssao_radius": 1.6, "ssao_intensity": 4.5, "ssao_power": 2.2, "ssao_detail": 1.0, "ssao_horizon": 0.05, "ssao_light_affect": 0.25}},
	"ref_amb": {"env": {"ambient_light_color": Color("#C4DCF5"), "ambient_light_energy": 0.42}},
	"ref_grade": {"env": {"tonemap_mode": Environment.TONE_MAPPER_AGX, "tonemap_exposure": 1.15, "adjustment_saturation": 1.18, "adjustment_contrast": 1.06}},
	# VN2 candidates: brighter key with only slight penumbra (large angular distance = grainy PCSS), ultra soft-shadow
	# filter ("shadow_q", RenderingServer directional soft shadow quality), deeper contact AO, sky-tinted fill.
	"vn2a": {"shadow_q": 5, "sun": {"light_energy": 0.85, "light_angular_distance": 0.6, "shadow_blur": 1.2},
		"env": {"ambient_light_color": Color("#BFD6F2"), "ambient_light_energy": 0.30, "ssao_intensity": 4.0, "ssao_radius": 1.0, "ssao_power": 2.0}},
	"vn2b": {"shadow_q": 5, "sun": {"light_energy": 1.0, "light_angular_distance": 0.8, "shadow_blur": 1.3},
		"env": {"ambient_light_color": Color("#B6D0F0"), "ambient_light_energy": 0.32, "tonemap_exposure": 0.9, "ssao_intensity": 4.5, "ssao_radius": 1.2, "ssao_power": 2.2, "adjustment_saturation": 1.15}},
	"rot_a": {"sun": {"rotation_degrees": Vector3(-40, -65, 0)}},
	"rot_b": {"sun": {"rotation_degrees": Vector3(-40, 15, 0)}},
	"rot_c": {"sun": {"rotation_degrees": Vector3(-38, 70, 0)}},
	"vn2c": {"shadow_q": 5, "sun": {"light_energy": 0.85, "light_angular_distance": 0.0, "shadow_blur": 2.0},
		"env": {"ambient_light_color": Color("#BFD6F2"), "ambient_light_energy": 0.30, "ssao_intensity": 4.0, "ssao_radius": 1.0, "ssao_power": 2.0}},
}

const Graphics := preload("res://scripts/graphics.gd")
var out := ""
var wanted: Array = []
var frames := 90
var report := {}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size(): out = a[i + 1]
		if a[i] == "--variants" and i + 1 < a.size(): wanted = Array(a[i + 1].split(","))
		if a[i] == "--frames" and i + 1 < a.size(): frames = int(a[i + 1])
	if wanted.is_empty(): wanted = VARIANTS.keys()
	_run.call_deferred()


func _apply(g, v: Dictionary, base_env: Environment, base_sun: Dictionary) -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(int(v.get("shadow_q", ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"))))
	if v.has("preset"):
		g.world_env = base_env.duplicate()
		for child in g.get_children():
			if child is WorldEnvironment: child.environment = g.world_env
		Graphics.apply(v.preset, g.world_env, g.sun, g.get_viewport())
		return
	for child in g.get_children():
		if child is WorldEnvironment:
			child.environment = base_env.duplicate()
			for k in v.get("env", {}): child.environment.set(k, v.env[k])
		if child is DirectionalLight3D:
			for k in base_sun: child.set(k, base_sun[k])
			for k in v.get("sun", {}): child.set(k, v.sun[k])


func _variant(name: String) -> Dictionary:
	if name in Graphics.PRESETS: return {"preset": name}
	if VARIANTS.has(name): return VARIANTS[name]
	# "a+b": merge
	var merged := {"env": {}, "sun": {}}
	for part in name.split("+"):
		var p: Dictionary = VARIANTS.get(part, {})
		if p.has("shadow_q"): merged["shadow_q"] = p.shadow_q
		merged.env.merge(p.get("env", {}), true)
		merged.sun.merge(p.get("sun", {}), true)
	return merged


func _run() -> void:
	var g = await fresh_game()
	if g == null or out == "":
		check(false, "lookdev needs --out and a game")
		_done_lookdev()
		return
	DirAccess.make_dir_recursive_absolute(out)
	var vp := g.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var base_env: Environment
	var base_sun := {}
	for child in g.get_children():
		if child is WorldEnvironment: base_env = child.environment.duplicate()
		if child is DirectionalLight3D:
			for k in ["light_angular_distance", "shadow_blur", "light_energy", "rotation_degrees", "shadow_opacity"]: base_sun[k] = child.get(k)
	report["renderer"] = RenderingServer.get_current_rendering_method()
	report["device"] = RenderingServer.get_video_adapter_name()
	for place: String in ["castle", "camp"]:
		for e in g.enemies: e.free()
		g.enemies.clear()
		var center_s: float = g.camps.camps[0].s if place == "camp" else g.map.path.size() - 2.5
		var center: Vector3 = g.cell_world(g.camps.camps[0].cell) if place == "camp" else g.wb.castle_pos
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(center.x, -center.z) * 0.5, 14.0))
		Scenes.crowd(g, center_s)
		g.camps.update_visibility()
		var cells: Array = g.wb.buildable.keys()
		cells.sort_custom(func(a, b): return g.cell_world(a).distance_squared_to(center) < g.cell_world(b).distance_squared_to(center))
		if not cells.is_empty(): g.try_build(cells[0])
		for _i in 10: g.world_rt.process(0.1, 0.0)
		VW.freeze_tree(g)
		for zoom: float in [14.0, 30.0]:
			g.cam_rig.focus(center, zoom)
			g.cam_rig.snap_now()
			for name in wanted:
				_apply(g, _variant(name), base_env, base_sun)
				await Scenes.settle(self)
				var gpu := 0.0
				var cpu := 0.0
				for f in frames:
					await process_frame
					gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
					cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
				var key := "%s_%s_%s" % [place, "near" if zoom == 14.0 else "far", name]
				report[key] = {"gpu_ms": snappedf(gpu / frames, 0.001), "cpu_ms": snappedf(cpu / frames, 0.001)}
				root.get_texture().get_image().save_png("%s/%s.png" % [out, key])
			if zoom == 14.0 and OS.get_cmdline_user_args().has("--fx"):
				# ground fields along the route + the built tower's range circle
				var tw = g.towers[0] if not g.towers.is_empty() else null
				var fid := 9000
				for i in 6:
					var p: Vector3 = g.path_point(center_s - 1.0 - float(i) * 1.0)
					g.vfx.field_start({"fid": fid + i, "kind": ["fire_trail", "lava_pool", "crater"][i % 3], "pos": Vector2(p.x * 0.5, p.z * 0.5), "left": 2.0, "dur": 2.0})
				if tw != null:
					g.range_ov.show_circles([[tw.cell, tw.range_tiles()]], func(cc): return g.cell_height(cc), Color(1.0, 0.93, 0.7, 0.13), Color(1.0, 0.93, 0.7, 0.75))
				g.vfx._process(0.05)
				await Scenes.settle(self)
				root.get_texture().get_image().save_png("%s/%s_fx.png" % [out, place])
				for i in 6: g.vfx.field_end({"fid": fid + i})
				g.range_ov.clear()
	_done_lookdev()


func _done_lookdev() -> void:
	if out != "":
		var f := FileAccess.open(out + "/lookdev.json", FileAccess.WRITE)
		if f != null: f.store_string(JSON.stringify(report, "  "))
	print(JSON.stringify(report))
	quit(0)
