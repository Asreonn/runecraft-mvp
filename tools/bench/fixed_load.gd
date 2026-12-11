extends SceneTree
## Fixed-load benchmark (final polish 2026-11-27; review: "aynı düşman sayısı, aynı kuleler, aynı rünler, aynı status
## efektleri ve aynı kamera ile karşılaştırma"). One deterministic map; each scenario holds a CONSTANT crowd: every
## enemy that dies or leaks is replaced at a seeded point of the path, so the load never drains (the old stress probe
## compared 33 vs 9 enemies). Towers: a fixed rune rotation (AoE, chain, DoT, control, beam, summon) on attacker
## bodies plus supporters. The castle cannot fall. Camera fixed (zoom 24 by default, `--zoom 48` for the far view).
##
##   godot --path . --script res://tools/bench/fixed_load.gd -- --out DIR [--scenarios S25,S50,...] [--zoom 24]
##         [--warm 4] [--secs 12] [--seed 7] [--base-map]
##   (GPU numbers need a real renderer: run under gamescope; headless gives CPU-only numbers, GPU = 0)
## Scenarios: S25 (25 enemies / 5 towers), S50/15, S100/30, S200/50, S500/100; FOG (reveal the whole map in one frame);
## BUILD10 / BUILD30 (10 / 30 towers placed in one frame — the voxel build animation); REWARD (4 rewards fly to the HUD).
## Per scenario: frame ms mean/p50/p95/p99/max, hitches > 33 ms, process / physics ms, render CPU / GPU ms (viewport
## measurement), draw calls, primitives, static memory MB, video memory MB, node count, live enemies / towers.
## Output: DIR/bench.json + DIR/bench.md. Compare two trees by running the same command in each (tools/bench/README.md).

const KINDS := ["normal", "fast", "normal", "brute", "normal", "shielded", "fast", "normal", "mage", "brute", "normal", "support"]
const RUNES := ["meteor3", "electric3", "fire3", "ice3", "poison3", "light3", "stone3", "water3", "golem3", "hive3"]
const SUPPORT := ["support_pulse", "support_horizon", "support_tracker", "support_twins"]
const SCEN := {"S25": [25, 5], "S50": [50, 15], "S100": [100, 30], "S200": [200, 50], "S500": [500, 100]}

var out_dir := "tests/artifacts/bench"
var scenarios: Array = ["S25", "S50", "S100", "S200", "S500", "FOG", "BUILD10", "BUILD30", "REWARD"]
var zoom := 24.0
var warm := 4.0
var secs := 12.0
var map_seed := 7
var base_map := false            # --base-map: the map every tree can build (layout v2, 64x64) for like-for-like compares
var g
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		match a[i]:
			"--out": out_dir = a[i + 1]
			"--scenarios": scenarios = Array(a[i + 1].split(","))
			"--zoom": zoom = float(a[i + 1])
			"--warm": warm = float(a[i + 1])
			"--secs": secs = float(a[i + 1])
			"--seed": map_seed = int(a[i + 1])
			"--base-map": base_map = true
	_run.call_deferred()


func _boot() -> void:
	seed(map_seed)
	rng.seed = map_seed
	if base_map:
		var GS = load("res://scripts/game.gd")
		for k in ["new_runs_layout_v3", "new_runs_layout_v4", "new_runs_compact_world"]:
			if GS.get(k) != null: GS.set(k, false)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for _i in 3: await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	g.castle_hp = 1000000000
	g.mana = 1e9
	g.stones = 10000000
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)


func _reveal_all() -> void:
	if g.world_rt == null: return
	var vis = g.world_rt.vis
	var cells: Array[Vector2i] = []
	for y in range(vis.rect.position.y, vis.rect.end.y):
		for x in range(vis.rect.position.x, vis.rect.end.x):
			if vis.explore(Vector2i(x, y)): cells.append(Vector2i(x, y))
	g.world_rt._on_revealed(cells)


func _path_len() -> float:
	return (float(g.wb.curve.get_baked_length()) - 0.4) * 0.5


## `n` towers on the free buildable cells nearest to evenly spaced path points (fixed order → same towers every run).
func _towers(n: int) -> void:
	var L := _path_len()
	var taken := {}
	for i in n:
		var want: Vector3 = g.path_point(L * (0.08 + 0.84 * (float(i) + 0.5) / float(n)))
		var best = null
		var bd := INF
		for c in g.wb.buildable.keys():
			if taken.has(c) or g.tower_at_cell(c) != null: continue
			var d: float = (g.cell_world(c) - want).length()
			if d < bd: bd = d; best = c
		if best == null: continue
		taken[best] = true
		var t = g.place_tower(best, 0)
		if i % 5 == 4:
			t.configure_body(SUPPORT[(i / 5) % SUPPORT.size()], 2)
		else:
			t.configure_body("hunter", 3)
		t.set_rune(g.rl.parse(RUNES[i % RUNES.size()]))


func _spawn_one() -> void:
	var L := _path_len()
	g._spawn(KINDS[rng.randi() % KINDS.size()], rng.randf_range(0.0, L * 0.85), rng.randi() % 3)


## Refill to `n` live enemies; at most `cap` spawns per frame inside the measuring window (a real wave releases about
## one per cadence slot — refilling dozens in one frame measured spawn cost, not crowd cost).
func _keep_crowd(n: int, cap := 40) -> void:
	var guard := 0
	while g.enemies.filter(func(e): return e.alive and not e.leaked).size() < n and guard < cap:
		_spawn_one()
		guard += 1


func _clear() -> void:
	for t in g.towers.duplicate():
		t.rune = null                 # no rune back into the (finite) inventory
		g.sell_tower(t)
	for e in g.enemies: e.alive = false
	g._cleanup_dead()


func _measure(name: String, crowd: int, hold := true, setup := Callable()) -> Dictionary:
	var vp := root.get_viewport_rid()
	var t_end := warm + secs
	var t := 0.0
	var frames: Array = []
	var proc: Array = []
	var phys: Array = []
	var rcpu: Array = []
	var rgpu: Array = []
	var draws: Array = []
	var prims: Array = []
	var last := Time.get_ticks_usec()
	var did_setup := false
	var live_sum := 0.0
	while t < t_end:
		Engine.max_fps = 0                       # the game's settings re-apply the 60 fps cap after boot
		if hold and crowd > 0: _keep_crowd(crowd, 40 if t < warm else 3)
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := float(now - last) / 1000.0
		last = now
		t += ms / 1000.0
		if t < warm: continue
		if not did_setup and setup.is_valid():
			did_setup = true
			setup.call()
		frames.append(ms)
		live_sum += g.enemies.filter(func(e): return e.alive and not e.leaked).size()
		proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		rcpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		rgpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		prims.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var row := {"scenario": name, "frames": frames.size(),
		"frame_mean": _mean(frames), "frame_p50": _pct(frames, 0.5), "frame_p95": _pct(frames, 0.95), "frame_p99": _pct(frames, 0.99),
		"frame_max": snappedf(frames.max() if not frames.is_empty() else 0.0, 0.01), "hitches_33": frames.filter(func(x): return x > 33.3).size(),
		"process_ms": _mean(proc), "physics_ms": _mean(phys), "render_cpu_ms": _mean(rcpu), "render_gpu_ms": _mean(rgpu),
		"draw_calls": _mean(draws), "primitives_k": snappedf(_mean(prims) / 1000.0, 0.1),
		"static_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"video_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"enemies": g.enemies.size(), "enemies_mean": snappedf(live_sum / maxf(1.0, frames.size()), 0.1), "towers": g.towers.size()}
	print("BENCH ", JSON.stringify(row))
	return row


func _run() -> void:
	await _boot()
	_reveal_all()
	g.cam_rig.focus(g.path_point(_path_len() * 0.55), zoom)
	g.cam_rig.snap_now()
	g.wave_state = "fighting"
	var rows: Array = []
	for sc in scenarios:
		var key := str(sc)
		if SCEN.has(key):
			_clear()
			_towers(int(SCEN[key][1]))
			rows.append(await _measure(key, int(SCEN[key][0])))
		elif key == "FOG":
			_clear()
			rows.append(await _measure(key, 0, false, func(): _reveal_all()))
		elif key.begins_with("BUILD"):
			_clear()
			var n := int(key.trim_prefix("BUILD"))
			rows.append(await _measure(key, 25, true, func(): _towers(n)))
		elif key == "REWARD":
			_clear()
			rows.append(await _measure(key, 25, true, func():
				if g.hud != null and g.hud.reward_fly != null:
					g.hud.reward_fly.play_rewards([{"kind": "mana", "amount": 120}, {"kind": "stones", "amount": 14},
						{"kind": "rune", "item": {"rune": "fire", "grade": 3, "grafts": {}}}, {"kind": "relic", "rarity": "epic", "icon": "icon_ar_E02"}])))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	var meta := {"tool": "tools/bench/fixed_load.gd", "seed": map_seed, "zoom": zoom, "warm_s": warm, "secs": secs,
		"renderer": RenderingServer.get_video_adapter_name(), "size": root.get_visible_rect().size, "rows": rows}
	var f := FileAccess.open("res://%s/bench.json" % out_dir, FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, " "))
	f.close()
	var md := "| scenario | live enemies (mean)/towers | frame mean / p95 / p99 / max ms | hitches>33 | process | render CPU | GPU | draws | prims k | static MB | VRAM MB |\n|---|---|---|---|---|---|---|---|---|---|---|\n"
	for r in rows:
		md += "| %s | %.0f/%d | %.2f / %.2f / %.2f / %.1f | %d | %.2f | %.2f | %.2f | %d | %.1f | %.1f | %.1f |\n" % [r.scenario, r.enemies_mean, r.towers,
			r.frame_mean, r.frame_p95, r.frame_p99, r.frame_max, r.hitches_33, r.process_ms, r.render_cpu_ms, r.render_gpu_ms,
			int(r.draw_calls), r.primitives_k, r.static_mb, r.video_mb]
	var f2 := FileAccess.open("res://%s/bench.md" % out_dir, FileAccess.WRITE)
	f2.store_string(md)
	f2.close()
	print("BENCH_OK ", out_dir)
	quit(0)


static func _mean(a: Array) -> float:
	if a.is_empty(): return 0.0
	return snappedf(a.reduce(func(x, y): return x + y, 0.0) / a.size(), 0.01)


static func _pct(a: Array, q: float) -> float:
	if a.is_empty(): return 0.0
	var b := a.duplicate()
	b.sort()
	return snappedf(float(b[clampi(int(q * (b.size() - 1)), 0, b.size() - 1)]), 0.01)
