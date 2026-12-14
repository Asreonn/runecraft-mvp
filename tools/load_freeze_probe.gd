extends SceneTree
## Loading freeze probe (Claude, 13 Dec 2026; user: "the loading screen must not freeze"). Starts a new run v3 game the
## way the menu does (unified loading screen on top, then main.tscn), records the wall time between consecutive
## frames for `--seconds`, and prints the longest stalls with the loading stage shown at that moment.
##   RC_FORCE_LOADING=1 gamescope --backend headless -w 1920 -h 1080 -- godot --path . --audio-driver Dummy \
##     --resolution 1920x1080 --script res://tools/load_freeze_probe.gd -- [--seconds 25] [--out FILE.json]

var _frames: Array = []          # [usec since start, frame gap usec, stage]
var _t0 := 0
var _last := 0
var _seconds := 25.0
var _out := "res://tests/artifacts/load_freeze.json"
var _shot := ""                  # --shot FILE.png: the screen right after the cover closed (+0.3 s)
var _shot_done := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--seconds" and i + 1 < args.size(): _seconds = float(args[i + 1])
		if args[i] == "--out" and i + 1 < args.size(): _out = args[i + 1]
		if args[i] == "--shot" and i + 1 < args.size(): _shot = args[i + 1]
	process_frame.connect(_tick)
	_start.call_deferred()


func _start() -> void:
	var G := preload("res://scripts/game.gd")
	G.new_runs_v3 = true
	G.menu_new_run = true
	G.pending_load = null
	preload("res://ui/v3_transition.gd").open_root(self, 1)
	_t0 = Time.get_ticks_usec()
	_last = _t0
	await process_frame
	await process_frame
	change_scene_to_file("res://main.tscn")


func _tick() -> void:
	if _t0 == 0:
		return
	var now := Time.get_ticks_usec()
	var stage := ""
	var ls = preload("res://ui/v3_transition.gd").current_root(self)
	if ls != null and is_instance_valid(ls):
		stage = "%s %.2f" % [str(ls.get("_stage")), float(ls.get("_progress"))] if ls.visible else "closed"
	_frames.append([now - _t0, now - _last, stage])
	if _shot != "" and not _shot_done and _frames.size() > 30 and (stage == "closed" or stage == ""):
		_shot_done = true                         # the first frames after the cover is gone (or freed)
		get_root().get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(_shot))
	_last = now
	if float(now - _t0) / 1e6 >= _seconds:
		_report()


func _report() -> void:
	process_frame.disconnect(_tick)
	var gaps := _frames.duplicate()
	gaps.sort_custom(func(a, b): return a[1] > b[1])
	var top: Array = []
	for g in gaps.slice(0, 15):
		top.append({"at_s": snappedf(g[0] / 1e6, 0.01), "stall_ms": snappedf(g[1] / 1000.0, 0.1), "stage": g[2]})
	var closed_at := -1.0
	for f in _frames:
		if f[2] == "closed":
			closed_at = f[0] / 1e6
			break
	var total_stall := 0.0
	for f in _frames:
		if f[1] > 100000 and (closed_at < 0.0 or f[0] / 1e6 <= closed_at): total_stall += f[1] / 1e6
	var g = current_scene
	var timing := {}
	if g != null and g.get("campaign") != null:
		timing = {"generation_ms": g.campaign.generation_ms, "build_ms": g.campaign.build_ms}
	var report := {"timing": timing, "frames": _frames.size(), "screen_closed_s": closed_at, "stall_over_100ms_s": snappedf(total_stall, 0.01), "top": top}
	var f := FileAccess.open(_out, FileAccess.WRITE)
	f.store_string(JSON.stringify(report, " "))
	f.close()
	print("load_freeze: closed at %.2f s, %.2f s in stalls > 100 ms; %s; worst %s" % [closed_at, total_stall, str(timing), str(top.slice(0, 5))])
	quit()
