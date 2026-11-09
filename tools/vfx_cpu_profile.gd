extends "res://tests/run_all.gd"
## Headless CPU profile of the VFX layer under the attacksN stress (cosmetics forced on under the dummy renderer):
## per-frame microseconds of movers / kit / monitor / fx / ribbons / emission, plus emit counts.
##   godot --headless --path . --script res://tools/vfx_cpu_profile.gd -- [--attacks 100] [--frames 300]
const ELEMENTS := ["fire", "ice", "electric", "poison", "water", "physical", "blood", "arcane"]

func _initialize() -> void:
	_run_profile.call_deferred()


func _run_profile() -> void:
	var a := OS.get_cmdline_user_args()
	var want := 100
	var frames := 300
	for i in a.size():
		if a[i] == "--attacks" and i + 1 < a.size(): want = int(a[i + 1])
		if a[i] == "--frames" and i + 1 < a.size(): frames = int(a[i + 1])
	seed(3)
	var g = await fresh_game(true)
	var v = g.vfx
	v.set_process(false)
	if v.has_method("set_cosmetics"): v.set_cosmetics(true)
	g.paused = false
	var s0: float = float(g.map.path.size()) * 0.55
	var c: Vector3 = g.path_point(s0)
	g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(c.x, -c.z) * 0.5, 16.0))
	var crowd: Array = preload("res://tests/fixtures/visual_scenarios.gd").crowd(g, s0, 48)
	for e in crowd: e.visible = true
	g.cam_rig.focus(c, 22.0); g.cam_rig.snap_now()
	var flights := []
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	var t := {"movers": 0, "kit": 0, "monitor": 0, "fx": 0, "links": 0, "launch": 0}
	var n := 0
	for f in frames:
		var b0 := Time.get_ticks_usec()
		for fl in flights.duplicate():
			if fl[0]: flights.erase(fl)
		while flights.size() < want:
			var i := flights.size() + f
			var e = crowd[rng.randi() % crowd.size()]
			var done := [false]
			var el: String = ELEMENTS[i % ELEMENTS.size()]
			var tgt = e
			v.projectile(e.global_position + Vector3(cos(i) * 5.0, 1.5, sin(i) * 5.0), e, el, el, func():
				done[0] = true
				v.burst(tgt.global_position, el, 0.6)
				v.damage_number(tgt, 12.0, el))
			flights.append(done)
		var b1 := Time.get_ticks_usec()
		g.now += 1.0 / 60.0
		if v.get("kit") != null: v.kit.step(1.0 / 60.0)
		var b2 := Time.get_ticks_usec()
		if v.get("monitor") != null: v.monitor.step(1.0 / 60.0)
		var b3 := Time.get_ticks_usec()
		v._update_movers(1.0 / 60.0)
		var b4 := Time.get_ticks_usec()
		v._update_fx(1.0 / 60.0)
		var b5 := Time.get_ticks_usec()
		v._draw_links(1.0 / 60.0)
		var b6 := Time.get_ticks_usec()
		if f >= 60:
			n += 1
			t.launch += b1 - b0; t.kit += b2 - b1; t.monitor += b3 - b2; t.movers += b4 - b3; t.fx += b5 - b4; t.links += b6 - b5
	var out := {}
	for k in t: out[k + "_us"] = int(t[k] / maxi(n, 1))
	out["attacks"] = want
	out["stats"] = v.stats() if v.has_method("stats") else {}
	print("VFX_CPU ", JSON.stringify(out))
	quit(0)
