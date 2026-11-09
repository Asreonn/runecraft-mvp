extends Node
## VFX showcase / test lab on the REAL game scene (main.tscn: same camera rig, sun, environment, terrain, towers,
## enemy models and scales). Run it interactively:
##   godot --path . res://tests/visual/vfx_showcase.tscn
## or capture every effect automatically (real renderer required):
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
##     res://tests/visual/vfx_showcase.tscn -- --shots tests/artifacts/vfx_showcase [--quality high] [--only fire]
## Controls: effect list (click = play), Replay, Auto-cycle, Live fight (real crafted towers vs a W25 army),
## speed, zoom, concurrency (1-100 simultaneous copies), quality preset, and a live readout of FPS, CPU frame time,
## GPU frame time, particles emitted per second, live VFX nodes and draw-relevant counts.

const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const ELEMENTS := ["fire", "ice", "electric", "poison", "water", "physical", "light", "blood", "arcane", "impact", "lava"]
const RUNE_OF := {"fire": "fire", "ice": "ice", "electric": "electric", "poison": "poison", "water": "water", "physical": "stone",
	"light": "light", "blood": "blood", "arcane": "mana", "impact": "meteor", "lava": "volcano"}
const RECIPES := ["fire5{fire_hit:[electric3, ice3], burn:[poison3]}", "electric5{electric_hit:[water2], chain:[ice3, fire3]}",
	"ice5{freeze:[mana3], ice_shards:[electric3{chain:[ice3]}]}", "fire3{fire_hit:[golem3{golem_punch:[ice3]}]}",
	"poison5{poison_tick:[fire2]}", "water5{water_hit:[electric2]}", "stone5{stone_hit:[blood2]}", "light5",
	"blood5{bleed:[poison2]}", "meteor5{meteor_strike:[fire3]}", "volcano5", "golem5", "hive5", "mana5{mana_siphon:[ice2]}"]

var game
var center := Vector3.ZERO
var crowd: Array = []
var towers: Array = []
var catalog: Array = []          # [{name, group, fn: Callable}]
var current := -1
var concurrency := 1
var auto_cycle := false
var auto_t := 0.0
var live := false
var zoom := 13.0
var ui_list: ItemList
var ui_info: Label
var ui_quality: OptionButton
var shots := ""
var only := ""
var quality := "high"
var emitted_last := 0
var eps := 0.0
var eps_t := 0.0
var t_live := 0.0
var queue: Array = []             # [{at, fn}] scheduled on the VFX clock (game.now), never on wall time


func _later(sec: float, fn: Callable) -> void:
	queue.append({"at": game.now + sec, "fn": fn})


func _run_queue() -> void:
	for q in queue.duplicate():
		if game.now >= float(q.at):
			queue.erase(q)
			q.fn.call()


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if i + 1 < a.size():
			match a[i]:
				"--shots": shots = a[i + 1]
				"--quality": quality = a[i + 1]
				"--only": only = a[i + 1]
	seed(3)
	game = load("res://main.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	_setup_world()
	_build_catalog()
	if shots == "":
		_build_ui()
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		await _capture_all()
		get_tree().quit(0)


func _setup_world() -> void:
	game.sandbox = true
	game.paused = false
	game.set_process(false)           # the showcase owns time: enemies stand still, the VFX clock runs
	game.mana = 1e6
	game.stones = 99999
	game.vfx.set_quality(quality)
	game.vfx.set_cosmetics(true)
	if game.get("hud") != null: game.hud.visible = false
	var s: float = float(game.map.path.size()) * 0.5
	center = game.path_point(s)
	game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(center.x, -center.z) * 0.5, 16.0))
	var kinds := ["normal", "fast", "brute", "shielded", "support", "mage", "normal", "fast", "brute"]
	for i in 18:
		var ss: float = s + 1.5 - float(i / 3) * 0.55
		game._spawn(kinds[i % kinds.size()], ss)
		var e = game.enemies.back()
		e.lateral_offset = float(i % 3 - 1) * 0.16
		e.sync_position()
		e.refresh_visual(game.now, 0.0)
		game.world_rt.update_enemy(e)
		e.visible = true
		crowd.append(e)
	var cells: Array = game.wb.buildable.keys()
	cells.sort_custom(func(x, y): return game.cell_world(x).distance_squared_to(center) < game.cell_world(y).distance_squared_to(center))
	for c in cells:
		if towers.size() >= 4: break
		if game.try_build(c):
			var t = game.towers.back()
			t.set_rune(game.rl.parse(["fire5", "ice5", "electric5", "mana5"][towers.size()]))
			towers.append(t)
	game.select_tower(null)
	game.cam_rig.focus(center, zoom)
	game.cam_rig.snap_now()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


## Crowd member i, counted from the middle of the crowd (index 7 is the capture centre).
func _target(i: int):
	var alive := crowd.filter(func(e): return is_instance_valid(e) and e.alive)
	return alive[(i + 7) % alive.size()] if not alive.is_empty() else null


func _muzzle(i: int) -> Vector3:
	var t = towers[i % towers.size()]
	return t.global_position + Vector3(0, preload("res://scripts/tower.gd").RUNE_Y, 0)


func _add(group: String, name: String, fn: Callable) -> void:
	catalog.append({"group": group, "name": name, "fn": fn})


func _build_catalog() -> void:
	var v = game.vfx
	for el in ELEMENTS:
		if el in ["light", "impact", "lava"]: continue
		_add("projectile", el, func(i): var e = _target(i); v.projectile(_muzzle(i), e, el, RUNE_OF[el], Callable()))
	_add("projectile", "lava blob", func(i): var e = _target(i); v.lava_blob(_muzzle(i), e, 0.6, Callable()))
	_add("beam", "light beam", func(i): v.beam(_muzzle(i), v.hit_point(_target(i)), "light"))
	_add("chain", "chain lightning", func(i): v.link(_target(i).global_position, _target(i + 4).global_position, "electric", "seker"); v.link(_target(i + 4).global_position, _target(i + 2).global_position, "electric", "seker"))
	_add("chain", "contagion arc", func(i): v.link(_target(i).global_position, _target(i + 3).global_position, "poison", "bulaşma"))
	_add("chain", "pierce beam", func(i): v.link(_target(i).global_position, _target(i + 3).global_position, "light", "ışın deler"))
	_add("chain", "ice shards", func(i):
		for k in 3:
			v.shard(_target(i).global_position, _target(i + k + 1), k, "ice"))
	_add("chain", "stone fragments", func(i):
		for k in 3:
			v.shard(_target(i).global_position, _target(i + k + 1), k, "physical"))
	for el in ELEMENTS:
		_add("area", el, func(i): v.area(_target(i * 5).global_position, 0.8, el))
	for s in ["burn", "poison", "bleed", "charge", "cold", "slow", "wet", "lit", "blind", "shred", "mana_mark", "support_buff"]:
		_add("status", s, func(i):
			for k in 6:
				var e = _target(i * 6 + k)
				e.st[s + "|showcase"] = {"left": 1e6, "stacks": 5, "int": 3, "pct": 0.2, "op": {"params": {}}}
		)
	_add("status", "frozen", func(i):
		for k in 4:
			var e = _target(i * 4 + k); e.frozen_until = game.now + 3.0; v.freeze(e, 3.0))
	_add("status", "stun", func(i):
		for k in 4:
			var e = _target(i * 4 + k); e.stun_until = game.now + 3.0; v.stun(e))
	_add("status", "clear all", func(_i):
		for e in crowd:
			if is_instance_valid(e):
				e.st.clear(); e.frozen_until = -1.0; e.stun_until = -1.0)
	_add("tick", "burn / poison / bleed ticks", func(i): v.tick(_target(i), "fire"); v.tick(_target(i + 1), "poison"); v.tick(_target(i + 2), "blood"))
	for cause in ["poof", "ash", "shatter", "melt", "spark", "blood"]:
		_add("death", cause, func(i):
			var e = _target(i)
			var hold := {}
			match cause:
				"ash": hold = {"burn|d": {"left": 1.0}}
				"melt": hold = {"poison|d": {"left": 1.0}}
				"blood": hold = {"bleed|d": {"left": 1.0}}
				"spark": hold = {"charge|d": {"left": 1.0}}
			var keep: Dictionary = e.st.duplicate()
			var fz: float = e.frozen_until
			e.st = hold
			if cause == "shatter": e.frozen_until = game.now + 1.0
			v.death(e)
			e.st = keep; e.frozen_until = fz)
	_add("enemy", "spawn puff", func(i): v.kit.play(Styles.event("spawn"), _target(i).global_position + Vector3(0, 0.1, 0), "arcane", {"mode": "target", "b": Kit.body("normal"), "limit": Kit.limit("normal")}))
	_add("enemy", "champion arrival", func(i): v.kit.play(Styles.event("boss_spawn"), _target(i).global_position, "arcane", {"mode": "target", "b": Kit.body("boss"), "limit": 99.0}))
	_add("enemy", "champion death", func(i): v.kit.play(Styles.death("boss"), v.hit_point(_target(i)), "physical", {"mode": "world"}))
	_add("enemy", "shield hit / break", func(i):
		for e in crowd:
			if is_instance_valid(e) and e.kind == "shielded":
				v.damage_number(e, 5.0, "shield"); e.shield = 0.0
		)
	_add("enemy", "support pulse", func(i):
		for e in crowd:
			if is_instance_valid(e) and e.kind == "support":
				e.support_next_at += 4.0
		)
	_add("enemy", "castle hit", func(_i): game.castle_hp -= 1)
	_add("summon", "golem + punch + slam", func(i):
		var p: Vector3 = _target(i).global_position + Vector3(1.0, 0, 0.6)
		var n = v.summon("summons/golem.glb", p, 1.0, -1)
		_later(0.45, func(): v.punch(n); v.area(p, 0.9, "physical"))
		_later(1.6, func(): v.unsummon(n)))
	_add("summon", "volcano eruption + blobs", func(i):
		var p: Vector3 = _target(i).global_position + Vector3(-1.2, 0, 1.0)
		var n = v.summon("summons/volcano.glb", p, 0.9, -1)
		_later(0.4, func():
			v.eruption(p)
			for k in 3:
				v.lava_blob(p + Vector3(0, 1.0, 0), _target(i + k), 0.7, Callable()))
		_later(2.0, func(): v.unsummon(n)))
	_add("summon", "hive + beetles + focus", func(i):
		var p: Vector3 = _target(i).global_position + Vector3(1.2, 0, -1.0)
		var n = v.summon("summons/hive.glb", p, 0.9, -1)
		var bugs := []
		for k in 3:
			bugs.append(v.summon("summons/bug.glb", p + Vector3(k * 0.3 - 0.3, 0.9, 0), 0.8, -1))
		v.focus(_target(i))
		_later(2.0, func():
			v.unsummon(n)
			for b in bugs:
				v.unsummon(b)))
	_add("summon", "meteor strike", func(i): v.meteor(_target(i).global_position, 0.9, func(): v.area(_target(i).global_position, 1.0, "impact")))
	_add("summon", "meteor shower", func(i):
		for k in 4:
			v.mini_meteor(_target(i).global_position + Vector3(k * 0.7 - 1.0, 0, (k % 2) * 0.6)))
	_add("field", "fire trail", func(i):
		for k in 3:
			var p: Vector3 = _target(i + k * 3).global_position
			v.field_start({"fid": 9000 + k + i * 10, "kind": "fire_trail", "pos": Vector2(p.x * 0.5, -p.z * 0.5), "left": 4.0, "dur": 4.0}))
	_add("field", "lava pool", func(i):
		var p: Vector3 = _target(i).global_position
		v.field_start({"fid": 9500 + i, "kind": "lava_pool", "pos": Vector2(p.x * 0.5, -p.z * 0.5), "left": 4.0, "dur": 4.0}))
	_add("field", "clear fields", func(_i):
		for id in v.field_nodes.keys():
			v.field_end({"fid": id}))
	_add("tower", "charge + muzzle (all elements)", func(i):
		for k in towers.size():
			v.projectile(_muzzle(k), _target(i + k), ["fire", "ice", "electric", "arcane"][k], ["fire", "ice", "electric", "mana"][k], Callable()))
	_add("live", "crafting combos: real towers vs W25 army", func(_i): _start_live())


func _start_live() -> void:
	live = true
	for e in crowd:
		if is_instance_valid(e): e.queue_free()
	crowd.clear()
	game.enemies.clear()
	game.wave = 24
	game.start_wave()
	var c2: Vector3 = game.path_point(maxf(0.0, float(game.camps.camps[game.camps.active].s) - 7.0))
	game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(c2.x, -c2.z) * 0.5, 22.0))
	var cells: Array = game.wb.buildable.keys()
	cells.sort_custom(func(x, y): return game.cell_world(x).distance_squared_to(c2) < game.cell_world(y).distance_squared_to(c2))
	var built := 0
	for c in cells:
		if built >= RECIPES.size(): break
		if not game.try_build(c): continue
		game.towers.back().configure(["sharpshooter", "volley", "siege", "nova", "focus", "trapper"][built % 6], "rare", {})
		game.towers.back().set_rune(game.rl.parse(RECIPES[built]))
		built += 1
	center = c2
	game.cam_rig.focus(center, 20.0)
	game.cam_rig.snap_now()
	game.set_process(true)


func _play(index: int) -> void:
	if index < 0 or index >= catalog.size():
		return
	current = index
	for k in concurrency:
		catalog[index].fn.call(k)


func _process(dt: float) -> void:
	if game == null or not is_instance_valid(game) or game.vfx == null:
		return
	if not live and shots == "":
		game.now += dt * game.time_mult()
		_run_queue()
		for e in crowd:
			if is_instance_valid(e): e.refresh_visual(game.now, 0.0)
	if auto_cycle and shots == "":
		auto_t -= dt
		if auto_t <= 0.0:
			auto_t = 1.6
			_play((current + 1) % catalog.size())
	eps_t += dt
	if eps_t >= 0.5:
		var total: int = game.vfx.kit.add.emitted + game.vfx.kit.soft.emitted + game.vfx.kit.ground.emitted + game.vfx.kit.ground_soft.emitted
		eps = float(total - emitted_last) / eps_t
		emitted_last = total
		eps_t = 0.0
	if ui_info != null:
		var vp := get_viewport().get_viewport_rid()
		ui_info.text = "FPS %d   CPU %.2f ms   GPU %.2f ms\nparticles/s %d   VFX nodes %d   movers %d   links %d\nquality %s   speed x%.2f   zoom %.0f   concurrency %d\n%s" % [
			Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			RenderingServer.viewport_get_measured_render_time_gpu(vp), int(eps), _count_nodes(game.vfx), game.vfx.movers.size(),
			game.vfx.links.size(), game.vfx.kit.quality, game.speed, zoom, concurrency,
			(catalog[current].group + " / " + catalog[current].name) if current >= 0 else "pick an effect"]


func _count_nodes(n: Node) -> int:
	var c := 1
	for ch in n.get_children(): c += _count_nodes(ch)
	return c


# ------------------------------------------------------------------ UI (test tool only, not game UI)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.custom_minimum_size = Vector2(380, 0)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	ui_info = Label.new()
	box.add_child(ui_info)
	ui_list = ItemList.new()
	ui_list.custom_minimum_size = Vector2(360, 520)
	for c in catalog: ui_list.add_item("%s · %s" % [c.group, c.name])
	ui_list.item_selected.connect(func(i): _play(i))
	box.add_child(ui_list)
	var row := HBoxContainer.new()
	box.add_child(row)
	var replay := Button.new(); replay.text = "Replay"; replay.pressed.connect(func(): _play(current)); row.add_child(replay)
	var auto := CheckButton.new(); auto.text = "Auto-cycle"; auto.toggled.connect(func(on): auto_cycle = on; auto_t = 0.0); row.add_child(auto)
	ui_quality = OptionButton.new()
	for q in ["low", "medium", "high", "ultra"]: ui_quality.add_item(q)
	ui_quality.select(["low", "medium", "high", "ultra"].find(quality))
	ui_quality.item_selected.connect(func(i):
		var qn: String = ["low", "medium", "high", "ultra"][i]
		quality = qn
		game.settings["graphics"] = qn
		preload("res://scripts/graphics.gd").apply(qn, game.world_env, game.sun, game.get_viewport())
		game.vfx.set_quality(qn))
	row.add_child(ui_quality)
	box.add_child(_slider("speed", 0.1, 3.0, 1.0, func(x): game.speed = x))
	box.add_child(_slider("zoom", 6.0, 40.0, zoom, func(x): zoom = x; game.cam_rig.focus(center, zoom)))
	box.add_child(_slider("concurrency", 1.0, 100.0, 1.0, func(x): concurrency = int(x)))


func _slider(label: String, lo: float, hi: float, val: float, cb: Callable) -> Control:
	var row := HBoxContainer.new()
	var l := Label.new(); l.text = label; l.custom_minimum_size = Vector2(100, 0); row.add_child(l)
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = 0.05 if hi <= 3.0 else 1.0; s.value = val
	s.custom_minimum_size = Vector2(240, 0)
	s.value_changed.connect(cb)
	row.add_child(s)
	return row


# ------------------------------------------------------------------ automatic captures

## Deterministic captures: the VFX clock is stepped by hand (1/60 s steps), so every shot shows an effect at an exact
## age instead of whatever the wall clock happened to give. Each effect is captured at 2-3 ages (anticipation /
## peak / dissolve) at a close zoom; the contact sheets are built from these files.
const AGES := {"projectile": [0.12, 0.30], "tower": [0.12, 0.30], "beam": [0.03, 0.12], "chain": [0.05, 0.18], "area": [0.05, 0.16, 0.42],
	"status": [0.8], "tick": [0.06, 0.2], "death": [0.06, 0.22], "enemy": [0.08, 0.35], "summon": [0.3, 0.6, 1.0], "field": [0.5, 1.5]}

func _step_vfx(seconds: float) -> void:
	var steps := int(round(seconds * 60.0))
	for k in steps:
		game.now += 1.0 / 60.0
		_run_queue()
		game.vfx._process(1.0 / 60.0)


func _capture_all() -> void:
	DirAccess.make_dir_recursive_absolute(shots)
	var index := []
	var vp := get_viewport().get_viewport_rid()
	game.vfx.set_process(false)
	zoom = 8.0
	game.cam_rig.focus(_target(0).global_position, zoom)
	game.cam_rig.snap_now()
	_step_vfx(1.0)
	for i in catalog.size():
		var c: Dictionary = catalog[i]
		if only != "" and not (c.group + " " + c.name).contains(only): continue
		if c.group == "live": continue
		game.vfx.kit.clear_all()
		_play(i)
		var age := 0.0
		var ages: Array = AGES.get(c.group, [0.15])
		if c.group in ["projectile", "tower"] and not game.vfx.movers.is_empty():
			var dur: float = game.vfx.movers[0].dur          # mid-flight, impact, dissolve
			ages = [dur * 0.55, dur + 0.04, dur + 0.2]
		for target_age in ages:
			_step_vfx(target_age - age)
			age = target_age
			for e in crowd:
				if is_instance_valid(e): e.refresh_visual(game.now, 0.0)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var file := "%02d_%s_%s_t%03d.png" % [i, c.group, c.name.replace(" ", "_").replace("/", "-").replace("+", "and"), int(target_age * 100)]
			get_viewport().get_texture().get_image().save_png(shots + "/" + file)
			index.append({"file": file, "group": c.group, "name": c.name, "age": target_age, "gpu_ms": RenderingServer.viewport_get_measured_render_time_gpu(vp), "stats": game.vfx.stats()})
		_step_vfx(2.5)          # let it finish so the next capture starts clean
		for e in crowd:
			if is_instance_valid(e): e.st.clear(); e.frozen_until = -1.0; e.stun_until = -1.0
		_step_vfx(0.5)
	game.vfx.set_process(true)
	# Live crafting fight: real towers, real army, real composition.
	if only == "" or "live".contains(only) or only == "live":
		_start_live()
		for f in 420:
			await get_tree().process_frame
		for k in 3:
			await RenderingServer.frame_post_draw
			var file := "live_combo_%d.png" % k
			get_viewport().get_texture().get_image().save_png(shots + "/" + file)
			index.append({"file": file, "group": "live", "name": "crafting combos %d" % k, "gpu_ms": RenderingServer.viewport_get_measured_render_time_gpu(vp), "stats": game.vfx.stats()})
			for f in 40: await get_tree().process_frame
	var fh := FileAccess.open(shots + "/index.json", FileAccess.WRITE)
	fh.store_string(JSON.stringify({"quality": quality, "device": RenderingServer.get_video_adapter_name(), "renderer": RenderingServer.get_current_rendering_method(), "shots": index}, "\t"))
	fh.close()
	print("VFX_SHOWCASE %d shots -> %s" % [index.size(), shots])
