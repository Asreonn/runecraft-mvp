extends Node
## Playtest telemetry (user 3 Dec: "while I play, a setting that is on by default collects every piece of data that can
## be taken, in an orderly way — telemetry, resource use, skill damage, enemy drawing, enemy balance, camps, map
## exploration, inventory… — and can be switched off, so I test by playing instead of running tests").
## Writes into the same session file as the game log (scripts/run_log.gd, `user://logs/run_*.jsonl`) and obeys the same
## switch (Settings → game log, default on; off in script runs, tests, sandbox, developer map, tutorial). Rows:
##   session   once: hardware (CPU, GPU, OS, renderer), window, graphics settings, game settings
##   perf      every PERF_WINDOW s: fps, real frame ms p50/p95/max, CPU process/physics ms, GPU + render-CPU ms,
##             draw calls / primitives / objects, video + static memory, nodes / orphans, live / on-screen / batched
##             enemies, towers, VFX counters, sim speed, camera zoom, and the CPU section breakdown (scripts/perf_sections.gd)
##   hitch     a real frame above HITCH_MS: its length, the scene size and that frame's CPU sections
##   director  wave start: the planned roads, camps, ranks (what the front badges show)
##   wave_end  (run_log) gets `enemies` (per kind: spawned, killed, leaked, HP, damage taken, life time, progress at
##             death, castle damage), `economy` (mana / stones income by source), `map` (explored %, structures used),
##             `camps` (state of every camp)
## Display-free: it only reads state. Cost: a few dictionary writes per frame and one row per PERF_WINDOW seconds.

const PerfS := preload("res://scripts/perf_sections.gd")
const PERF_WINDOW := 5.0
const HITCH_MS := 50.0
const TOP_SECTIONS := 8

var game
var _on := false
var _vp_rid: RID
var _win_t := 0.0
var _frames: PackedFloat32Array = []
var _sec_sum: Dictionary = {}           # section -> µs in this window
var _draws_max := 0
var _gpu_sum := 0.0
var _gpu_n := 0
var _session_done := false
var _perf_owned := false
var _unfocused_s := 0.0                 # background (alt-tab) time in this window                # we switched the section timer on (a probe tool may own it instead)
# per-wave aggregates
var _enemy_live: Dictionary = {}        # eid -> {kind, t0, max_hp}
var _kinds: Dictionary = {}             # kind -> counters
var _income: Dictionary = {}            # "mana.kill" -> amount
var _structures_used := 0


func setup(g) -> void:
	game = g
	name = "Telemetry"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _active() -> bool:
	return game != null and game.runlog != null and game.runlog.active()


func _process(dt: float) -> void:
	var on := _active()
	if on != _on:
		_on = on
		if on and not PerfS.enabled:
			PerfS.enabled = true
			_perf_owned = true
		elif not on and _perf_owned:
			PerfS.enabled = false
			_perf_owned = false
		if on:
			_vp_rid = get_viewport().get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	if not _on:
		return
	if not _session_done:
		_session()
	var real_ms := dt * 1000.0
	# unfocused windows run at FramePacing.BACKGROUND_FPS on purpose: never count those frames (4 Dec playtest:
	# 4,000 "hitches" were alt-tab time)
	var focused := Engine.max_fps != preload("res://scripts/frame_pacing.gd").BACKGROUND_FPS
	if not focused:
		_unfocused_s += dt
		PerfS.take()
		_win_t += dt
		if _win_t >= PERF_WINDOW:
			_perf_row()
		return
	_frames.append(real_ms)
	var secs: Dictionary = PerfS.take()
	for k in secs:
		_sec_sum[k] = int(_sec_sum.get(k, 0)) + int(secs[k])
	_draws_max = maxi(_draws_max, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid)
	if gpu > 0.0:
		_gpu_sum += gpu
		_gpu_n += 1
	if real_ms > HITCH_MS and _frames.size() > 3:
		game.runlog.add("hitch", {"ms": snappedf(real_ms, 0.1), "enemies": game.enemies.size(), "towers": game.towers.size(),
			"speed": float(game.speed), "sections_ms": _top(secs, 1)})
	_stuck_t += dt
	if _stuck_t >= 1.0:
		_stuck_t = 0.0
		_check_stuck()
	_win_t += dt
	if _win_t >= PERF_WINDOW:
		_perf_row()


## An enemy that should walk but has not advanced along its route for STUCK_S seconds (user 4 Dec: "a boss got stuck
## in my save" — not reproducible from the wave-12 autosave, so the next one is caught live): one `stuck` row per
## enemy with everything needed to replay it.
const STUCK_S := 5.0
var _stuck_t := 0.0
var _progress: Dictionary = {}          # eid -> [s, game time it last advanced]
var _stuck_logged: Dictionary = {}

func _check_stuck() -> void:
	var now := float(game.now)
	var alive := {}
	for e in game.enemies:
		var id := int(e.eid)
		alive[id] = true
		var rec: Array = _progress.get(id, [float(e.s), now])
		var held: bool = now < float(e.stun_until) or now < float(e.frozen_until) or float(e.speed_factor(now)) <= 0.02
		if absf(float(e.s) - float(rec[0])) > 0.02 or held or game.time_mult() == 0.0:
			_progress[id] = [float(e.s), now]
			continue
		_progress[id] = rec
		if now - float(rec[1]) >= STUCK_S and not _stuck_logged.has(id):
			_stuck_logged[id] = true
			game.runlog.add("stuck", {"eid": id, "kind": str(e.kind), "s": snappedf(float(e.s), 0.01),
				"lane": int(e.lane), "camp": int(e.get("camp_id")) if e.get("camp_id") != null else -1,
				"pos": [snappedf(e.global_position.x, 0.01), snappedf(e.global_position.z, 0.01)],
				"hp": snappedf(float(e.hp), 0.1), "max_hp": snappedf(float(e.max_hp), 0.1), "since_s": snappedf(now - float(rec[1]), 0.1),
				"enemies": game.enemies.size(), "wave_state": str(game.wave_state)})
			game.runlog.flush()
	for id in _progress.keys():
		if not alive.has(id):
			_progress.erase(id)


func _top(secs: Dictionary, frames: int) -> Dictionary:
	var keys := secs.keys()
	keys.sort_custom(func(a, b): return int(secs[a]) > int(secs[b]))
	var out := {}
	for i in mini(TOP_SECTIONS, keys.size()):
		out[str(keys[i])] = snappedf(float(secs[keys[i]]) / 1000.0 / float(maxi(1, frames)), 0.01)
	return out


func _perf_row() -> void:
	var n := _frames.size()
	if n == 0:
		game.runlog.add("perf_background", {"window_s": snappedf(_win_t, 0.01)})
		_win_t = 0.0
		_unfocused_s = 0.0
		return
	var sorted := Array(_frames)
	sorted.sort()
	var on_screen := 0
	var node_models := 0
	for e in game.enemies:
		if e.visible: on_screen += 1
		if e.get("model") != null: node_models += 1
	var cam_size: float = float(game.cam.size) if game.get("cam") != null else 0.0
	game.runlog.add("perf", {
		"window_s": snappedf(_win_t, 0.01), "frames": n, "background_s": snappedf(_unfocused_s, 0.01),
		"fps": snappedf(float(n) / maxf(_win_t - _unfocused_s, 0.001), 0.1),
		"frame_ms": {"p50": snappedf(float(sorted[n / 2]), 0.01), "p95": snappedf(float(sorted[mini(n - 1, int(n * 0.95))]), 0.01),
			"max": snappedf(float(sorted[n - 1]), 0.01)},
		"cpu_process_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
		"cpu_physics_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01),
		"gpu_ms": snappedf(_gpu_sum / float(maxi(1, _gpu_n)), 0.01),
		"render_cpu_ms": snappedf(RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid), 0.01),
		"draw_calls_max": _draws_max,
		"primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"objects": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		"video_mem_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"static_mem_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"enemies": game.enemies.size(), "enemies_on_screen": on_screen, "enemies_node_drawn": node_models,
		"towers": game.towers.size(), "speed": float(game.speed), "zoom": snappedf(cam_size, 0.1),
		"wave": int(game.wave), "wave_state": str(game.get("wave_state")),
		"vfx": game.runlog._safe(game.vfx.stats()) if game.vfx != null else {},
		"sections_ms_per_frame": _top(_sec_sum, n)})
	_frames.clear()
	_sec_sum.clear()
	_draws_max = 0
	_gpu_sum = 0.0
	_gpu_n = 0
	_win_t = 0.0
	_unfocused_s = 0.0


func _session() -> void:
	_session_done = true
	var win := get_window()
	game.runlog.add("session", {
		"os": OS.get_name(), "os_version": OS.get_version(), "cpu": OS.get_processor_name(), "cpu_threads": OS.get_processor_count(),
		"gpu": RenderingServer.get_video_adapter_name(), "gpu_vendor": RenderingServer.get_video_adapter_vendor(),
		"gpu_api": RenderingServer.get_video_adapter_api_version(),
		"renderer": str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "")),
		"window": [win.size.x, win.size.y], "screen": [DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y],
		"vsync": DisplayServer.window_get_vsync_mode(), "max_fps": Engine.max_fps,
		"engine": Engine.get_version_info().get("string", ""),
		"settings": game.runlog._safe(game.settings)})


# ---- enemies (called by game.gd) ---------------------------------------------------------------------------------
func _k(kind: String) -> Dictionary:
	if not _kinds.has(kind):
		_kinds[kind] = {"spawned": 0, "killed": 0, "leaked": 0, "hp": 0.0, "damage_taken": 0.0, "life_s": 0.0,
			"progress_at_death": 0.0, "castle_damage": 0}
	return _kinds[kind]


func enemy_spawned(e) -> void:
	if not _on:
		return
	var k := _k(str(e.kind))
	k.spawned += 1
	k.hp += float(e.max_hp)
	_enemy_live[int(e.eid)] = {"kind": str(e.kind), "t0": float(game.now)}


func enemy_removed(e) -> void:
	if not _on:
		return
	var rec: Dictionary = _enemy_live.get(int(e.eid), {})
	_enemy_live.erase(int(e.eid))
	var k := _k(str(e.kind))
	var life := float(game.now) - float(rec.get("t0", game.now))
	k.life_s += life
	k.damage_taken += clampf(float(e.max_hp) - maxf(0.0, float(e.hp)), 0.0, float(e.max_hp))
	if e.leaked:
		k.leaked += 1
		k.castle_damage += 2 if str(e.kind) == "boss" else 1
	else:
		k.killed += 1
		var length := 1.0
		if e.path != null and e.path.has_method("get_baked_length"):
			length = maxf(0.001, e.path.get_baked_length())
		k.progress_at_death += clampf(float(e.s) / length, 0.0, 1.0)


func income(currency: String, why: String, amount: float) -> void:
	if not _on or amount == 0.0:
		return
	var key := "%s.%s" % [currency, why if why != "" else "other"]
	_income[key] = float(_income.get(key, 0.0)) + amount


func structure_used() -> void:
	_structures_used += 1


# ---- wave rows (called by run_log.gd) ----------------------------------------------------------------------------
func wave_start_rows() -> void:
	if not _on or game.camps == null:
		return
	var plan: Array = []
	var markers = game.get_node_or_null("FrontMarkers")
	if game.camps.get("roads_v1") and game.camps.has_method("plan"):
		for id in game.camps.plan(int(game.wave)):
			var c: Dictionary = game.camps.camps[id]
			plan.append({"camp": int(id), "road": int(c.get("road", -1)), "archetype": str(c.get("archetype", "")),
				"rank": markers.rank_for(int(c.get("road", -1)), int(game.wave)) if markers != null else -1})
	game.runlog.add("director", {"plan": plan})


func wave_end_fields() -> Dictionary:
	if not _on:
		return {}
	var kinds := {}
	for kind in _kinds:
		var k: Dictionary = _kinds[kind]
		var done := maxi(1, int(k.killed) + int(k.leaked))
		kinds[kind] = {"spawned": k.spawned, "killed": k.killed, "leaked": k.leaked, "hp_total": snappedf(k.hp, 1.0),
			"damage_taken": snappedf(k.damage_taken, 1.0), "life_s_avg": snappedf(k.life_s / float(done), 0.01),
			"progress_at_death_avg": snappedf(k.progress_at_death / float(maxi(1, int(k.killed))), 0.001),
			"castle_damage": k.castle_damage}
	var econ := {}
	for key in _income:
		econ[key] = snappedf(float(_income[key]), 0.1)
	var explored := 0.0
	var vis = game.world_rt.vis if game.get("world_rt") != null and game.world_rt != null and game.world_rt.get("vis") != null else null
	if vis != null and vis.rect.get_area() > 0:
		explored = float(vis.explored_count) / float(vis.rect.get_area())
	var camps: Array = []
	if game.camps != null and game.camps.get("roads_v1"):
		for id in game.camps.camps.size():
			var c: Dictionary = game.camps.camps[id]
			camps.append({"camp": id, "archetype": str(c.get("archetype", "")), "road": int(c.get("road", -1)),
				"attacks_left": int(c.get("attacks_left", 0)), "attacks_total": int(c.get("attacks_total", 0)),
				"status": str(c.get("status", ""))})
	var out := {"enemies": kinds, "economy": econ, "map": {"explored_pct": snappedf(explored * 100.0, 0.01),
		"structures_used": _structures_used}, "camps": camps, "enemies_alive_at_end": _enemy_live.size()}
	_kinds.clear()
	_income.clear()
	_structures_used = 0
	return out
