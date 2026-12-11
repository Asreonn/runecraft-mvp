extends SceneTree
## Where do the ~70–150 ms frames of real play go? (6 Dec: the user's logs show ~1 hitch/s during waves that no script
## section explains.) Loads a real save, runs waves on the GPU and splits every frame into: process (first → last
## node), script sections (PerfS, same frame), render (process end → frame_post_draw) and rest (physics, frame pacing,
## swap / GPU wait). Prints the hitch frames and a summary.
##   gamescope --backend headless -w 2560 -h 1440 -- godot --audio-driver Dummy --path . --resolution 2560x1440 \
##     --script res://tools/hitch_probe.gd -- --save PATH [--seconds 90] [--speed 1] [--upscale fsr2_balanced]

const PerfS := preload("res://scripts/perf_sections.gd")
var save_path := ""
var seconds := 90.0
var speed := 1.0
var upscale := ""
var novfx := false
var gpu_particles_off := false
var frames: Array = []
var _t_start := 0
var _t_end := 0
var _secs := {}
var _prev_start := 0
var _added: Array = []


func _on_added(n: Node) -> void:
	if n is GeometryInstance3D or n is GPUParticles3D or n is Label3D:
		var mat := ""
		if n is GeometryInstance3D and (n as GeometryInstance3D).material_override != null:
			var m: Material = (n as GeometryInstance3D).material_override
			mat = m.get_class() + ":" + (m.resource_path if m.resource_path != "" else (str((m as ShaderMaterial).shader.resource_path) if m is ShaderMaterial and (m as ShaderMaterial).shader != null else ""))
		_added.append("%s<%s>%s" % [n.name, n.get_class(), (" " + mat) if mat != "" else ""])
const PC := [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
	RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
	RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]


class Edge extends Node:
	var cb: Callable
	func _process(_dt: float) -> void:
		cb.call()


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--save" and i + 1 < a.size(): save_path = a[i + 1]
		if a[i] == "--seconds" and i + 1 < a.size(): seconds = float(a[i + 1])
		if a[i] == "--speed" and i + 1 < a.size(): speed = float(a[i + 1])
		if a[i] == "--upscale" and i + 1 < a.size(): upscale = a[i + 1]
		if a[i] == "--novfx": novfx = true
	_run.call_deferred()


func _run() -> void:
	var gs = load("res://scripts/game.gd")
	if save_path != "":
		var d = JSON.parse_string(FileAccess.get_file_as_string(save_path))
		gs.pending_load = preload("res://scripts/save_system.gd").ints(d)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for _i in 60: await process_frame
	if upscale != "": g.apply_setting("upscale", upscale)
	g.apply_setting("max_fps", "144")
	if g.intros != null:
		g.intros.normal_enabled = false
		g.intros.cancel_all()
	if g.telemetry != null: g.telemetry.set_process(false)
	if novfx and g.vfx != null and g.vfx.kit != null:
		g.vfx.kit.cosmetics = false
	var first := Edge.new(); first.process_priority = -100000; first.cb = func(): _on_first()
	var last := Edge.new(); last.process_priority = 100000; last.cb = func(): _on_last()
	root.add_child(first); root.add_child(last)
	RenderingServer.frame_post_draw.connect(_on_drawn)
	node_added.connect(_on_added)
	PerfS.enabled = true
	PerfS.take()
	g.set_speed(speed)
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if g.wave_state in ["build", "countdown"]:
			g.start_wave()
		if g.wave_state == "lost":
			break
		await process_frame
	_report(g)
	quit(0)


func _on_first() -> void:
	var now := Time.get_ticks_usec()
	if _prev_start > 0 and not frames.is_empty() and not frames.back().has("total"):
		frames.back()["total"] = (now - _prev_start) / 1000.0
	_prev_start = now
	_t_start = now


func _on_last() -> void:
	_t_end = Time.get_ticks_usec()
	_secs = PerfS.take()


func _on_drawn() -> void:
	var now := Time.get_ticks_usec()
	var sum := 0
	for k in _secs: sum += int(_secs[k])
	var pc := []
	for k in PC: pc.append(RenderingServer.get_rendering_info(k))
	var vm := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	frames.append({"process": (_t_end - _t_start) / 1000.0, "scripts": sum / 1000.0, "render": (now - _t_end) / 1000.0,
		"secs": _secs.duplicate(), "pc": pc, "vm": vm, "added": _added.duplicate()})
	_added.clear()


func _report(g) -> void:
	var done := frames.filter(func(f): return f.has("total"))
	var hitches := done.filter(func(f): return f.total > 50.0)
	var tot := done.map(func(f): return f.total)
	tot.sort()
	print("FRAMES %d  p50 %.1f  p95 %.1f  max %.1f  hitches>50ms %d  enemies now %d" % [done.size(), tot[tot.size() / 2],
		tot[int(tot.size() * 0.95)], tot.back(), hitches.size(), g.enemies.size()])
	var agg := {"process": 0.0, "scripts": 0.0, "render": 0.0, "rest": 0.0}
	for f in hitches:
		var rest: float = f.total - f.process - f.render
		agg.process += f.process; agg.scripts += f.scripts; agg.render += f.render; agg.rest += rest
	if not hitches.is_empty():
		for k in agg: agg[k] = snappedf(agg[k] / hitches.size(), 0.1)
		print("HITCH MEAN ms: ", agg)
	var idx := {}
	for i in done.size(): idx[done[i]] = i
	for f in hitches.slice(0, 25):
		var i: int = frames.find(f)
		if i > 0:
			var d := []
			for j in 5: d.append(int(f.pc[j]) - int(frames[i - 1].pc[j]))
			print("   pipeline compiles canvas/mesh/surface/draw/spec: %s  vram +%.1f MB" % [str(d), (int(f.vm) - int(frames[i - 1].vm)) / 1048576.0])
			var adds: Array = frames[i - 1].added + f.added
			var cnt := {}
			for a in adds: cnt[a] = int(cnt.get(a, 0)) + 1
			print("   added: ", ", ".join(cnt.keys().slice(0, 12).map(func(k): return "%s×%d" % [k, cnt[k]])))
		var top := (f.secs as Dictionary).keys()
		top.sort_custom(func(a, b): return f.secs[a] > f.secs[b])
		print("HITCH %.1f  process %.1f (scripts %.1f: %s)  render %.1f  rest %.1f" % [f.total, f.process, f.scripts,
			", ".join(top.slice(0, 3).map(func(k): return "%s %.1f" % [k, f.secs[k] / 1000.0])), f.render, f.total - f.process - f.render])
