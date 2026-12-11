extends RefCounted
## Per-frame CPU/GPU sampler for tools/sandbox.gd `--perf OUT.json` (3 Dec, user: "the biggest FPS drop is a big wave at
## 3× speed"). Run the sandbox RENDERED (gamescope, no --fixed-fps) to get real frame times. Records the wall frame
## interval, engine process time, the viewport's own CPU/GPU render time, alive enemies / towers / grafted units, and the
## scripts/perf_sections.gd breakdown; writes percentiles and per-section means after warm-up.

const PerfS := preload("res://scripts/perf_sections.gd")
var rows: Array = []
var _last := 0
var _vp := RID()


func start(root: Viewport) -> void:
	PerfS.enabled = true
	PerfS.take()
	_vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	_last = Time.get_ticks_usec()


func sample(game) -> void:
	var now := Time.get_ticks_usec()
	var frame_ms := (now - _last) / 1000.0
	_last = now
	rows.append({"frame": frame_ms,
		"process": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"render_cpu": RenderingServer.viewport_get_measured_render_time_cpu(_vp),
		"gpu": RenderingServer.viewport_get_measured_render_time_gpu(_vp),
		"enemies": game.enemies.size(), "towers": game.towers.size(),
		"minis": game.combat.minis.list.size() if game.combat != null else 0,
		"draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"sections": PerfS.take()})


static func _pct(v: Array, p: float) -> float:
	if v.is_empty(): return 0.0
	var s := v.duplicate()
	s.sort()
	return float(s[mini(s.size() - 1, int(s.size() * p))])


func write(path: String, skip := 60) -> Dictionary:
	var use := rows.slice(mini(skip, rows.size()))
	var out := {"frames": use.size()}
	for k in ["frame", "process", "render_cpu", "gpu", "enemies", "minis", "draws", "objects"]:
		var v: Array = use.map(func(r): return float(r[k]))
		out[k] = {"p50": snappedf(_pct(v, 0.5), 0.01), "p95": snappedf(_pct(v, 0.95), 0.01), "p99": snappedf(_pct(v, 0.99), 0.01),
			"max": snappedf(_pct(v, 1.0), 0.01), "mean": snappedf(v.reduce(func(a, b): return a + b, 0.0) / maxf(1.0, v.size()), 0.01)}
	var sec := {}
	for r in use:
		for k in r.sections:
			sec[k] = float(sec.get(k, 0.0)) + float(r.sections[k])
	var means := {}
	for k in sec:
		means[k] = snappedf(sec[k] / 1000.0 / maxf(1.0, use.size()), 0.001)     # ms per frame
	out["sections_ms_per_frame"] = means
	# the worst 5 % frames: what dominated them
	var worst := use.duplicate()
	worst.sort_custom(func(a, b): return a.frame > b.frame)
	worst = worst.slice(0, maxi(1, int(worst.size() * 0.05)))
	var wsec := {}
	for r in worst:
		for k in r.sections:
			wsec[k] = float(wsec.get(k, 0.0)) + float(r.sections[k])
	var wmeans := {}
	for k in wsec:
		wmeans[k] = snappedf(wsec[k] / 1000.0 / maxf(1.0, worst.size()), 0.001)
	out["worst5pct_sections_ms"] = wmeans
	# the single worst frames, with their own sections and the frame index (first-use stalls show up here)
	var top: Array = []
	for r in worst.slice(0, 6):
		top.append({"frame_ms": snappedf(float(r.frame), 0.1), "index": rows.find(r), "enemies": r.enemies, "minis": r.minis,
			"sections": r.sections})
	out["worst_frames"] = top
	out["worst5pct_enemies_mean"] = snappedf(worst.map(func(r): return float(r.enemies)).reduce(func(a, b): return a + b, 0.0) / maxf(1.0, worst.size()), 0.1)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " "))
	f.close()
	return out
