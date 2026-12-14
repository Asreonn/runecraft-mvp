extends "res://tests/run_all.gd"
## VFX frame-cost bench: rendered GPU/frame timing or --cpu-only headless simulation/VFX/camera timing.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
##     --script res://tools/vfx_bench.gd -- --out tests/artifacts/vfx_bench/after.json [--presets low,high] \
##     [--scenarios wave,attacks1,attacks10,attacks30,attacks50,attacks100,statuses,aoe] [--frames 600] [--shots DIR]
## --cpu-only --max-zoom --repeats 5: headless fixed-step CPU comparison, cosmetics enabled, no GPU/FPS claim.
## --zoom-size 40: compare the historical zoom limit on the same source and deterministic fixture.
## --zoom-sizes 40,52: alternate both sizes in one process; reverse their order on every repeat.
## Scenarios:
##   wave       real W25 sandbox fight: 14 towers (every rune family, deep grafts, every tower class) and the
##              lane-admitted army. The simulation runs with a fixed dt, so its trace hash must be identical for
##              every preset and before/after the VFX change (VFX is view-only).
##   attacksN   frozen crowd of 48 enemies; N projectile attacks are kept in flight at all times (each lands,
##              impacts, and is replaced), drawn through the public VFX API only.
##   statuses   48 enemies, every one carrying three statuses (burn / poison / cold / frozen / wet / bleed …).
##   aoe        12 simultaneous ground areas + 18 ground fields re-triggered continuously.
## Only the public VFX API is used, so the same bench measures the pre-overhaul vfx.gd (the "before" numbers).

const World := preload("res://tests/fixtures/visual_world.gd")
const Graphics := preload("res://scripts/graphics.gd")
const PerfS := preload("res://scripts/perf_sections.gd")
const RECIPES := [
	"fire5{fire_hit:[electric3, ice3], burn:[poison3]}",
	"electric5{electric_hit:[water2], chain:[ice3, fire3]}",
	"ice5{freeze:[mana3], ice_shards:[electric3{chain:[ice3]}]}",
	"fire3{fire_hit:[golem3{golem_punch:[ice3]}]}",
	"poison5{poison_tick:[fire2]}", "water5{water_hit:[electric2]}", "stone5{stone_hit:[blood2]}", "light5",
	"blood5{bleed:[poison2]}", "meteor5{meteor_strike:[fire3]}", "volcano5", "golem5", "hive5", "mana5{mana_siphon:[ice2]}",
]
const CLASSES := ["sharpshooter", "volley", "siege", "nova", "focus", "trapper"]
const ELEMENTS := ["fire", "ice", "electric", "poison", "water", "physical", "light", "blood", "arcane", "lava"]
const RUNES := ["fire", "ice", "electric", "poison", "water", "stone", "light", "blood", "mana", "fire"]

var out := "res://tests/artifacts/vfx_bench/bench.json"
var shots := ""
var presets: Array = Graphics.PRESETS.duplicate()
var scenarios: Array = ["wave", "attacks1", "attacks10", "attacks30", "attacks50", "attacks100", "statuses", "aoe"]
var frames := 600
var warmup := 90
var wave_warmup := 420
var cpu_only := false
var max_zoom := false
var repeats := 1
var zoom_size := 22.0
var zoom_sizes: Array[float] = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	cpu_only = a.has("--cpu-only")
	max_zoom = a.has("--max-zoom")
	for i in a.size():
		if i + 1 >= a.size(): break
		match a[i]:
			"--out": out = a[i + 1]
			"--shots": shots = a[i + 1]
			"--presets": presets = Array(a[i + 1].split(","))
			"--scenarios": scenarios = Array(a[i + 1].split(","))
			"--frames": frames = int(a[i + 1])
			"--repeats": repeats = int(a[i + 1])
			"--zoom-size": zoom_size = float(a[i + 1])
			"--zoom-sizes":
				for value in a[i + 1].split(","): zoom_sizes.append(float(value))
	_run.call_deferred()


func _stats(samples: Array) -> Dictionary:
	if samples.is_empty(): return {}
	var s := samples.duplicate()
	s.sort()
	var total := 0.0
	for x in s: total += float(x)
	return {"mean": snappedf(total / s.size(), 0.001), "p50": snappedf(s[s.size() / 2], 0.001), "p95": snappedf(s[int(s.size() * 0.95)], 0.001), "p99": snappedf(s[int(s.size() * 0.99)], 0.001), "max": snappedf(s.back(), 0.001)}


func _run() -> void:
	if frames < 1 or repeats < 1 or not is_finite(zoom_size) or zoom_size <= 0.0 or zoom_sizes.any(func(value): return not is_finite(value) or value <= 0.0) or (max_zoom and not zoom_sizes.is_empty()) or (cpu_only and shots != ""):
		push_error("Use positive frames/repeats/zoom sizes; --max-zoom and --zoom-sizes are exclusive; CPU-only mode cannot capture screenshots")
		quit(2)
		return
	if DisplayServer.get_name() == "headless" and not cpu_only:
		print("HOST_GATE: a real renderer is required for frame-time measurements")
		quit(77)
		return
	if cpu_only:
		root.size = Vector2i(1920, 1080)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var report := {"renderer": RenderingServer.get_current_rendering_method(), "device": RenderingServer.get_video_adapter_name(),
		"mode": "headless_cpu" if cpu_only else "rendered", "repeats": repeats,
		"viewport": str(root.size), "frames": frames, "warmup": warmup, "vfx_has_kit": false, "rows": []}
	if zoom_sizes.is_empty(): zoom_sizes.append(zoom_size)
	for repeat in repeats:
		var sizes := zoom_sizes.duplicate()
		if repeat % 2 == 1: sizes.reverse()
		for scenario: String in scenarios:
			for preset: String in presets:
				for size: float in sizes:
					var row: Dictionary = await _measure(scenario, preset, size)
					row["repeat"] = repeat + 1
					report.vfx_has_kit = row.get("vfx_has_kit", false)
					report.rows.append(row)
					print("VFX_BENCH ", JSON.stringify(row))
	# The fixed-step fight is deterministic: every preset must produce the identical simulation trace.
	var traces := {}
	for row in report.rows:
		if row.scenario == "wave": traces[row.trace_sha256] = true
	if not traces.is_empty():
		check(traces.size() == 1, "wave simulation trace identical for every quality preset", str(traces.keys()))
	report["checks"] = checks
	report["passed"] = passed
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out).get_base_dir())
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "\t"))
	f.close()
	quit(0 if checks == passed else 1)


func _measure(scenario: String, preset: String, requested_size: float) -> Dictionary:
	seed(3)
	var g = await fresh_game(true)
	World.freeze_tree(g)
	g.sandbox = true
	g.settings["graphics"] = preset
	g.settings["numbers"] = true
	Graphics.apply(preset, g.world_env, g.sun, g.get_viewport())
	if g.vfx.has_method("set_quality"): g.vfx.set_quality(preset)
	if cpu_only: g.vfx.set_cosmetics(preset != "off")
	var vp: RID = g.get_viewport().get_viewport_rid()
	if not cpu_only: RenderingServer.viewport_set_measure_render_time(vp, true)
	var center: Vector3
	var crowd: Array = []
	if scenario == "wave":
		g.wave = 24
		g.start_wave()
		# Towers stand a few tiles down the route from the active camp, so the army is fought on screen.
		center = g.path_point(maxf(0.0, float(g.camps.camps[g.camps.active].s) - 7.0))
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(center.x, -center.z) * 0.5, 22.0))
		var cells: Array = g.wb.buildable.keys()
		cells.sort_custom(func(a, b): return g.cell_world(a).distance_squared_to(center) < g.cell_world(b).distance_squared_to(center))
		var built := 0
		for c in cells:
			if built >= RECIPES.size(): break
			if not g.try_build(c): continue
			var t = g.towers.back()
			t.configure(CLASSES[built % CLASSES.size()], "rare", {})
			t.set_rune(g.rl.parse(RECIPES[built]))
			built += 1
		check(built == RECIPES.size(), "bench builds every recipe tower", str(built))
	else:
		var s0: float = float(g.map.path.size()) * 0.55
		center = g.path_point(s0 - 3.0)
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(center.x, -center.z) * 0.5, 16.0))
		crowd = preload("res://tests/fixtures/visual_scenarios.gd").crowd(g, s0, 48)
		if scenario == "statuses":
			for i in crowd.size():
				var e = crowd[i]
				e.st.clear()
				for k in [["burn", "poison", "cold"], ["wet", "bleed", "shred"], ["slow", "blind", "lit"], ["poison", "charge", "mana_mark"]][i % 4]:
					e.st[k + "|bench"] = {"left": 1e9, "stacks": 4, "int": 3, "pct": 0.2}
				if i % 5 == 0: e.frozen_until = 1e9
				if i % 7 == 0: e.stun_until = 1e9
	g.cam_rig.focus(center, g.cam_rig.max_size if max_zoom else requested_size)
	g.cam_rig.snap_now()
	check(is_equal_approx(g.cam.size, g.cam_rig.max_size if max_zoom else requested_size), "bench reaches requested camera size", str(g.cam.size))
	World.freeze_tree(g)
	g.paused = false
	var gpu := []
	var draws := []
	var cpu := []
	var wall := []
	var sec_samples: Dictionary = {}
	var anims_peak := 0
	var trace := HashingContext.new()
	trace.start(HashingContext.HASH_SHA256)
	var flights: Array = []
	var aoe_t := 0.0
	var peak_nodes := 0
	var last: int = Time.get_ticks_usec()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var warm: int = wave_warmup if scenario == "wave" else warmup
	PerfS.enabled = true
	PerfS.take()
	for frame in frames + warm:
		PerfS.take()
		var begin := Time.get_ticks_usec()
		var dt := 1.0 / 60.0
		PerfS.begin("sim_drive")
		if scenario == "wave":
			g._process(dt)
		else:
			g.now += dt
			_drive(g, scenario, crowd, flights, rng, frame)
			if scenario == "aoe":
				aoe_t -= dt
				if aoe_t <= 0.0:
					aoe_t = 0.5
					for i in 12:
						var e = crowd[(i * 4 + frame) % crowd.size()]
						g.vfx.area(e.global_position, [0.6, 0.8, 1.2][i % 3], ELEMENTS[i % ELEMENTS.size()])
					if frame % 120 == 0:
						for i in 18:
							var p: Vector3 = crowd[(i * 2) % crowd.size()].global_position
							g.vfx.field_end({"fid": 7000 + i})
							g.vfx.field_start({"fid": 7000 + i, "kind": ["fire_trail", "lava_pool", "fire_field"][i % 3], "pos": Vector2(p.x * 0.5, -p.z * 0.5), "left": 3.0, "dur": 3.0})
			for e in crowd:
				if is_instance_valid(e): e.refresh_visual(g.now, dt)
		PerfS.end("sim_drive")
		g.vfx._process(dt)
		PerfS.begin("cam_freeze")
		g.cam_rig._process(dt)
		World.freeze_tree(g)
		PerfS.end("cam_freeze")
		var cpu_ms := (Time.get_ticks_usec() - begin) / 1000.0
		var frame_secs := PerfS.take()
		if scenario == "wave":
			var state := []
			for e in g.enemies: state.append([e.eid, snappedf(e.s, 0.0001), snappedf(e.hp, 0.0001), e.alive])
			trace.update(JSON.stringify([state, g.combat.damage_real, g.combat.stats.get("kill", 0)]).to_utf8_buffer())
		if cpu_only:
			await process_frame
		else:
			await RenderingServer.frame_post_draw
		var now_us := Time.get_ticks_usec()
		if frame >= warm:
			cpu.append(cpu_ms)
			for sk in frame_secs.keys():
				if not sec_samples.has(sk):
					sec_samples[sk] = []
				sec_samples[sk].append(float(frame_secs[sk]) / 1000.0)
			if g.vfx.kit != null:
				anims_peak = maxi(anims_peak, g.vfx.kit.anims.size())
			if not cpu_only:
				draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
				wall.append((now_us - last) / 1000.0)
			peak_nodes = maxi(peak_nodes, g.vfx.get_child_count())
		last = now_us
		if shots != "" and frame == warm + frames / 2:
			DirAccess.make_dir_recursive_absolute(shots)
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [shots, scenario, preset])
	PerfS.enabled = false
	var sec_summary := {}
	for sk in sec_samples.keys():
		var arr: Array = sec_samples[sk]
		while arr.size() < cpu.size():
			arr.append(0.0)
		sec_summary[sk] = _stats(arr)
	var on_screen := 0
	for e in g.enemies:
		if e.visible and root.get_visible_rect().has_point(g.cam.unproject_position(e.global_position)): on_screen += 1
	var row := {"draw_calls": _stats(draws), "on_screen_enemies": on_screen, "scenario": scenario, "preset": preset, "gpu_ms": _stats(gpu), "sim_vfx_cpu_ms": _stats(cpu), "cpu_sections_ms": sec_summary, "anims_peak": anims_peak, "frame_ms": _stats(wall),
		"camera_max_size": g.cam_rig.max_size, "camera_size": g.cam.size, "vfx_lod": g.vfx.kit.lod,
		"samples": cpu.size(), "warmup_frames": warm, "cosmetics": g.vfx.kit.cosmetics,
		"enemies": g.enemies.size(), "towers": g.towers.size(), "vfx_nodes_peak": peak_nodes, "vfx_has_kit": g.vfx.has_method("set_quality"),
		"orphan_nodes": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}
	if scenario == "wave":
		row["trace_sha256"] = trace.finish().hex_encode()
		row["damage_real"] = snappedf(g.combat.damage_real, 0.01)
		row["kills"] = g.combat.stats.get("kill", 0)
	if g.vfx.has_method("stats"): row["vfx_stats"] = g.vfx.stats()
	return row


func _drive(g, scenario: String, crowd: Array, flights: Array, rng: RandomNumberGenerator, frame: int) -> void:
	if not scenario.begins_with("attacks"): return
	var want := int(scenario.trim_prefix("attacks"))
	# Each projectile flies ~0.35 s; keep `want` in flight. Origins: tower-height points around the crowd.
	for f in flights.duplicate():
		if f.done[0]: flights.erase(f)
	var guard := 0
	while flights.size() < want and guard < want:
		guard += 1
		var i := flights.size() + frame
		var e = crowd[rng.randi() % crowd.size()]
		var a := TAU * float(i % 12) / 12.0
		var from: Vector3 = e.global_position + Vector3(cos(a) * 5.0, 1.5, sin(a) * 5.0)
		var done := [false]
		var el: String = ELEMENTS[i % 9]
		var rid: String = RUNES[i % 9]
		var target = e
		var vfx = g.vfx
		if el == "light":
			vfx.beam(from, vfx.hit_point(e), el)
			flights.append({"done": [true]})
			continue
		vfx.projectile(from, target, el, rid, func():
			done[0] = true
			if is_instance_valid(target):
				vfx.burst(target.global_position, el, 0.6)
				vfx.damage_number(target, 12.0, el)
				if i % 5 == 0: vfx.link(target.global_position, crowd[(i * 7) % crowd.size()].global_position, el, "seker")
		)
		flights.append({"done": done})
