extends "res://tests/run_all.gd"
## Equal-step status regression captures. No gameplay clock or RNG depends on rendering.
const World := preload("res://tests/fixtures/visual_world.gd")
const Scenes := preload("res://tests/fixtures/visual_scenarios.gd")
const Graphics := preload("res://scripts/graphics.gd")
const CAPTURES := [1, 4, 11, 22, 60, 90, 120, 160, 179]
const SKIN_PARAMS := ["st_mode", "st_a", "st_b", "st_h", "st_y0", "st_seed", "st_pulse", "st_tick", "st_tick_mode"]
const ICON_PARAMS := ["ic_count", "ic_focus", "ic_icon", "ic_onset", "ic_tick", "ic_end", "ic_total", "ic_tint0", "ic_tint1", "ic_tint2", "ic_tint3"]
var output: String = "res://tests/artifacts/combo_perf/status_shots" # lint:ignore res_path

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i in args.size() - 1:
		if args[i] == "--out": output = args[i + 1]
	_run.call_deferred()

func _run() -> void:
	if not output.is_absolute_path(): output = "res://".path_join(output)
	output = ProjectSettings.globalize_path(output).simplify_path()
	var artifact_root: String = ProjectSettings.globalize_path("res://tests/artifacts").simplify_path().trim_suffix("/")
	if not output.begins_with(artifact_root + "/"):
		push_error("COMBO_PERF: outputs must stay in tests/artifacts")
		quit(2)
		return
	if DisplayServer.get_name() == "headless":
		push_error("HOST_GATE: equal-frame images require a renderer")
		quit(77)
		return
	seed(3)
	var g = await fresh_game(true)
	World.freeze_tree(g)
	g.sandbox = true
	g.settings["graphics"] = "high"
	Graphics.apply("high", g.world_env, g.sun, g.get_viewport())
	g.vfx.set_quality("high")
	var s0: float = float(g.map.path.size()) * 0.55
	var center: Vector3 = g.path_point(s0 - 3.0)
	g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(center.x, -center.z) * 0.5, 16.0))
	var crowd: Array = Scenes.crowd(g, s0, 48)
	g.cam_rig.focus(center, 22.0)
	g.cam_rig.snap_now()
	for i in crowd.size():
		var e = crowd[i]
		e.st.clear()
		for k in [["burn", "poison", "cold"], ["wet", "bleed", "shred"], ["slow", "blind", "lit"], ["poison", "charge", "mana_mark"]][i % 4]:
			e.st[k + "|probe"] = {"left": 3.0, "stacks": 4, "int": 3, "pct": 0.2}
	g.paused = false
	World.freeze_tree(g)
	DirAccess.make_dir_recursive_absolute(output)
	var snapshots: Array = []
	for frame in 180:
		g.now += 1.0 / 60.0
		for i in crowd.size():
			var e = crowd[i]
			for key in e.st: e.st[key].left -= 1.0 / 60.0
			if frame == 45 and i % 4 == 0: e.st["burn|probe"]["element"] = "electric"
			if frame == 65 and i % 4 == 1: e.st["wet|probe"].left = 5.0
			if frame == 80 and i % 4 == 2: e.st.clear()
			if frame == 100 and i % 4 == 2: e.st["burn|new"] = {"left": 2.0, "element": "fire"}
			e.frozen_until = g.now + 0.1 if frame >= 110 and frame < 140 and i % 5 == 0 else -1.0
			e.stun_until = g.now + 0.1 if frame >= 140 and i % 7 == 0 else -1.0
			if frame in [20, 70, 125, 155]: g.vfx.tick(e, ["fire", "poison", "blood", "electric"][i % 4])
			e.refresh_visual(g.now, 1.0 / 60.0)
		g.vfx._process(1.0 / 60.0)
		World.freeze_tree(g)
		await RenderingServer.frame_post_draw
		if frame in CAPTURES:
			root.get_texture().get_image().save_png("%s/status_%03d.png" % [output, frame])
			var states: Array = []
			for e in crowd:
				var state: Array = []
				for mesh in g.vfx.monitor.skin._meshes(e):
					var values: Array = [mesh.material_overlay == g.vfx.monitor.skin.mat]
					for key in SKIN_PARAMS: values.append(mesh.get_instance_shader_parameter(key))
					state.append(values)
				var icon: MeshInstance3D = e.get_node_or_null("StatusIcons")
				var icons: Array = [icon != null and icon.visible]
				if icon != null:
					for key in ICON_PARAMS: icons.append(icon.get_instance_shader_parameter(key))
				state.append(icons)
				states.append(state)
			snapshots.append({"frame": frame, "states": states, "emits": g.vfx.kit.total_emits(), "status_emits": g.vfx.monitor.status_emits, "rng": str(g.vfx.kit.rng.state)})
	var f: FileAccess = FileAccess.open(output.path_join("state.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(snapshots, "\t"))
	f.close()
	print("COMBO_STATUS_SHOTS captures=", snapshots.size())
	quit(0)
