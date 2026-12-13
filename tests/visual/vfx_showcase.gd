extends Node
## VFX showcase / test lab on the REAL game scene (main.tscn: same camera rig, sun, environment, terrain, towers,
## enemy models and scales). Run it interactively:
##   godot --path . res://tests/visual/vfx_showcase.tscn
## or capture every effect automatically (real renderer required):
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
##     res://tests/visual/vfx_showcase.tscn -- --shots tests/artifacts/vfx_showcase [--quality high] [--only fire]
## Camp cleared captures age 0.05..1.75 s so the six frames cover the loot ladder's END state (REVIEW_8-8).
## Controls: effect list (click = play), Replay, Auto-cycle, Live fight (real crafted towers vs a W25 army),
## speed, zoom, concurrency (1-100 simultaneous copies), quality preset, and a live readout of FPS, CPU frame time,
## GPU frame time, particles emitted per second, live VFX nodes and draw-relevant counts.

const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Routes := preload("res://scripts/combat_routes.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Support := preload("res://scripts/enemy_support.gd")
const Geometry := preload("res://scripts/combat_geometry.gd")
const TowerScript := preload("res://scripts/tower.gd")
const ELEMENTS := ["fire", "ice", "electric", "poison", "water", "physical", "light", "blood", "arcane", "impact", "lava", "wind"]
const RUNE_OF := {"fire": "fire", "ice": "ice", "electric": "electric", "poison": "poison", "water": "water", "physical": "stone",
	"light": "light", "blood": "blood", "arcane": "mana", "impact": "meteor", "lava": "volcano", "wind": "wind"}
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
var capture_camera := "close"       # --camera close|game|both (game is zoom 24)
var capture_zoom := 8.0          # closest actual gameplay zoom; game captures use 24
var ui_list: ItemList
var ui_info: Label
var ui_quality: OptionButton
var shots := ""
var only := ""
var capture_group := ""
var fixture_walk := false
var quality := "high"
var emitted_last := 0
var eps := 0.0
var eps_t := 0.0
var t_live := 0.0
var queue: Array = []             # [{at, fn}] scheduled on the VFX clock (game.now), never on wall time
var fixture_events: Dictionary = {}  # actual emitted layers, not catalogue labels
var fixture_tower_state: Dictionary = {}
var fixture_actor_state: Dictionary = {}
var fixture_started := 0.0
var capture_clock_samples: Array[float] = []
var capture_clock_measuring := false


func _later(sec: float, fn: Callable) -> void:
	queue.append({"at": game.now + sec, "fn": fn})


func _run_queue() -> void:
	for q in queue.duplicate():
		if game.now >= float(q.at):
			queue.erase(q)
			q.fn.call()


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var clock_check_only: bool = "--clock-check-only" in a
	for i in a.size():
		if i + 1 < a.size():
			match a[i]:
				"--shots": shots = a[i + 1]
				"--quality": quality = a[i + 1]
				"--only": only = a[i + 1]
				"--group": capture_group = a[i + 1]
				"--camera": capture_camera = a[i + 1]
	if shots != "" or clock_check_only:
		# Godot consumes engine switches before exposing command-line arguments.
		# Verify the engine's actual process clock, shared by particles and tweens.
		capture_clock_measuring = true
		while capture_clock_samples.size() < 8:
			await get_tree().process_frame
		capture_clock_measuring = false
		if not capture_clock_valid(capture_clock_samples):
			push_error("VFX capture requires measured engine --fixed-fps 60: " + str(capture_clock_samples))
			get_tree().quit(2)
			return
		print("VFX_CAPTURE_CLOCK 8/8 deltas match 1/60: ", capture_clock_samples)
		if clock_check_only:
			get_tree().quit(0)
			return
	seed(3)
	game = load("res://main.tscn").instantiate()
	# The capture owns simulation time. An encounter intro in the first two frames can lock fixture building.
	game.sandbox = true
	game.set_process(false)
	game.set_physics_process(false)
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	_setup_world()
	_build_catalog()
	var problems := catalog_errors()
	if not problems.is_empty():
		push_error("VFX catalogue mismatch: " + str(problems))
		get_tree().quit(1)
		return
	if "--selection-check-only" in a:
		var selected: Array = catalog.filter(func(row): return matches_capture(row, capture_group, only))
		print("VFX_SELECTION " + JSON.stringify(selected.map(func(row): return {"group":row.group, "name":row.name})))
		get_tree().quit(0)
		return
	if shots == "":
		_build_ui()
	else:
		# Fixed engine frames advance AnimationPlayer, GPU/CPU particles and tweens
		# together with our explicit game/VFX clock. A render cap is insufficient.
		if capture_camera not in ["close", "game", "both"]:
			push_error("--camera must be close, game or both")
			get_tree().quit(2)
			return
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		var captured: bool = await _capture_all()
		get_tree().quit(0 if captured else 1)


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
		# 4 Dec (ENEMIES_V3 §3): live support / drummer are area-aura kinds now (scripts/vfx/enemy_fx.gd); the showcase
		# keeps exercising the legacy pulse / haste-aura visuals that old saves can still carry
		if e.kind == "support":
			e.support = LEGACY_SUPPORT.duplicate()
			e.support_next_at = -1.0
		elif e.kind == "mage":
			e.aura = LEGACY_MAGE_AURA.duplicate()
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
	return t.global_position + Vector3(0, t.orbit.position.y, 0)


const LEGACY_SUPPORT := {"period": 4.0, "radius": 2.5, "heal_fraction": 0.025, "heal_flat": 0.0, "status_shorten": 0.2,
	"buff_duration": 2.5, "armor_up": 0.1, "control_resist_up": 0.12}
const LEGACY_MAGE_AURA := {"type": "haste", "radius": 3, "haste": 0.1}


func _enemy(kind: String):
	for actor in crowd:
		if is_instance_valid(actor) and actor.alive and actor.kind == kind:
			return actor
	return null


func _record_fixture_event(name: String, actor, emit: Callable) -> void:
	var before: int = game.vfx.kit.total_emits()
	emit.call()
	fixture_events[name] = {"emitted": game.vfx.kit.total_emits() - before,
		"age": game.now - fixture_started, "eid": actor.eid}


## R10 (REVIEW_9-5): the unsummon beat recorded with its emission evidence (a summon node has
## no eid; the validator requires an ACTIVE frame inside this event's dissolve window).
func _record_unsummon(n) -> void:
	var before: int = game.vfx.kit.total_emits()
	game.vfx.unsummon(n)
	fixture_events["unsummon"] = {"emitted": game.vfx.kit.total_emits() - before,
		"age": game.now - fixture_started, "eid": -1}


func _stage_shield() -> void:
	var e = _enemy("shielded")
	assert(e != null, "shield capture needs a live shielded actor")
	e.shield = 25.0
	game.vfx.monitor._shield(e)  # observe intact state before the timed hit/break
	_later(0.04, func(): _record_fixture_event("shield_hit", e, func(): game.vfx.damage_number(e, 5.0, "shield")))
	_later(0.20, func():
		e.shield = 0.0
		_record_fixture_event("shield_break", e, func(): game.vfx.monitor._shield(e)))


func _stage_support(radius := -1.0, suppressed := false) -> void:
	var e = _enemy("support")
	assert(e != null and not e.support.is_empty(), "support capture needs a live support actor")
	if radius > 0.0: e.support["radius"] = radius
	if suppressed:
		var ally = _target(0)
		if ally == e: ally = _target(1)
		ally.s = float(e.s) + 0.3
		ally.sync_position()
		ally.hp = ally.max_hp * 0.5
		ally.st["poison|fixture"] = {"left": 2.0, "op": {"params": {"heal_supp": 0.8}}}
	e.support_next_at = game.now + 0.16
	game.vfx.monitor._support_cast(e, game.now)
	_later(0.16, func():
		Support.step(e, game.enemies, game.now)
		_record_fixture_event("support_cast", e, func(): game.vfx.monitor._support_cast(e, game.now)))


## Real runtime handlers, empty payloads: only the fixture world is rearranged.
func _stage_control(kind: String, direction: float) -> void:
	var e = _target(0)
	var anchor: float = float(e.s)
	for other in crowd:
		if other != e: other.route_id = "vfx_fixture_other"
	e.spawn_s = 0.0
	e.rewind_credit = 1.0
	game.vfx.monitor._route_samples[e.eid] = float(e.s)
	if kind == "push":
		_record_fixture_event("push", e, func():
			game.vfx.push(e)
			game.combat.move(e, -direction * 0.4, true)
			game.vfx.monitor._resolve_pushes())
		return
	var compiled: Dictionary = game.rl.compile_recipe("wind5")
	var family: String = "PathGather" if kind == "gather" else "PathStream"
	var ops: Array = game.rl.walk(compiled.ops).filter(func(op): return op.family == family)
	assert(not ops.is_empty(), "compiled wind control fixture")
	var op: Dictionary = ops[0].duplicate(true)
	op.slots = {}
	var ctx: Dictionary = game.combat.ctx_new(-960, 0, null, 1.0, "wind")
	ctx.path_s = anchor + direction * 0.5 if kind == "gather" else anchor - direction * 0.2
	ctx.route_id = Routes.route_of(e)
	ctx.route_seed_eid = -1
	if kind == "gather":
		_record_fixture_event("route_gather", e, func(): Routes.gather(game.combat, op, null, Vector2.ZERO, ctx, 1.0))
	else:
		op.params.direction = direction
		Routes.stream(game.combat, op, [], null, Vector2.ZERO, ctx, 1.0)



func _stage_route_field(kind: String) -> void:
	var e = _target(0)
	var compiled: Dictionary = game.rl.compile_recipe("wind5")
	var ops: Array = game.rl.walk(compiled.ops).filter(func(op): return op.family == "CreateGroundField" and op.params.get("kind", "") == kind)
	assert(not ops.is_empty(), "compiled route field fixture: " + kind)
	var op: Dictionary = ops[0].duplicate(true)
	op.slots = {}
	var ctx: Dictionary = game.combat.ctx_new(-970, 0, null, 1.0, "wind")
	Routes.capture(game.combat, e, e.tile_pos(), ctx)
	_record_fixture_event(kind, e, func(): Routes.make_field(game.combat, e.tile_pos(), op, ctx))


func _stage_trap() -> void:
	var tower = towers[0]
	var e = _target(0)
	tower.configure_body("trapper", 1)
	Bodies._lay_trap(tower, e)
	assert(not tower.traps.is_empty(), "real trap marker was laid")
	var trap: Dictionary = tower.traps.back()
	var trigger_s: float = float(e.s) + 1.0
	_record_fixture_event("trap_set", e, func(): game.vfx.monitor._towers(0.0))
	_later(0.2, func():
		e.s = trigger_s
		e.lateral_offset = 0.0
		e.sync_position()
		assert(e.cell() == trap.cell, "actor must enter the actual trap cell")
		# The real body trigger runs; actors are made durable only in this fixture.
		e.hp = maxf(e.hp, 1000000.0)
		Bodies._update_traps(tower, 0.0)
		_record_fixture_event("trap_fire", e, func(): game.vfx.monitor._towers(0.0)))




func _refresh_fixture_evidence() -> void:
	for event_name in game.vfx.monitor.route_events:
		var rec: Dictionary = game.vfx.monitor.route_events[event_name].duplicate()
		rec.age = float(rec.age) - fixture_started
		fixture_events[event_name] = rec
	for rec in game.vfx.monitor.support_contacts:
		if rec.event == "support_suppressed":
			fixture_events["support_suppressed"] = {"emitted": rec.emitted, "age": float(rec.at) - fixture_started, "eid": rec.eid}


func _fixture_evidence_valid(name: String) -> bool:
	_refresh_fixture_evidence()
	var required: Array = {"shield hit / break": ["shield_hit", "shield_break"],
		"support pulse": ["support_cast"], "support small radius": ["support_cast"],
		"support suppressed": ["support_cast", "support_suppressed"],
		"trap set / trigger": ["trap_set", "trap_fire"],
		"route_current": ["route_current"], "route_vortex": ["route_vortex"],
		"golem + punch + slam": ["unsummon"], "volcano eruption + blobs": ["unsummon"],
		"hive + beetles + focus": ["unsummon"]}.get(name, [])
	if name.begins_with("water push"): required = ["push"]
	if name.begins_with("route gather"): required = ["route_gather"]
	if name.begins_with("route stream"): required = ["route_stream"]
	for event_name in required:
		if int(fixture_events.get(event_name, {}).get("emitted", 0)) <= 0:
			return false
	return true


func _add(group: String, name: String, fn: Callable) -> void:
	catalog.append({"group": group, "name": name, "fn": fn})


func _build_catalog() -> void:
	var v = game.vfx
	for el in ELEMENTS:
		if el in ["light", "impact", "lava"]: continue
		_add("projectile", el, func(i): var e = _target(i); v.projectile(_muzzle(i), e, el, RUNE_OF[el], Callable()))
	_add("projectile", "lava blob", func(i): var e = _target(i); v.lava_blob(_muzzle(i), e, 0.6, Callable()))
	_add("beam", "light beam", func(i): v.beam(_muzzle(i), v.hit_point(_target(i)), "light"))
	_add("chain", "chain lightning", func(i): v.link(_target(i).global_position, _target(i + 4).global_position, "electric", "seker"); _later(0.12, func(): v.link(_target(i + 4).global_position, _target(i + 2).global_position, "electric", "seker")))
	_add("chain", "contagion arc", func(i): v.link(_target(i).global_position, _target(i + 3).global_position, "poison", "bulaşma"))
	_add("chain", "pierce beam", func(i): v.link(_target(i).global_position, _target(i + 3).global_position, "light", "ışın deler"))
	_add("chain", "ice shards", func(i):
		for k in 3:
			v.shard(_target(i).global_position, _target(i + k + 1), k, "ice"))
	_add("chain", "stone fragments", func(i):
		for k in 3:
			v.shard(_target(i).global_position, _target(i + k + 1), k, "physical"))
	for el in ELEMENTS + ["shield"]:
		_add("area", el, func(i): v.area(_target(i * 5).global_position, 0.8, el))
	_add("area", "frost ring", func(i): _stage_ring("ice5:frost_nova", "ice", i))
	_add("area", "heat wave", func(i): _stage_ring("fire5:heat_wave", "fire", i))
	_add("area", "aftershock", func(i): _stage_ring("meteor4:aftershock", "impact", i))
	catalog.back()["ages"] = [0.75, 0.86, 1.12]  # includes the real 0.7 s scheduled delay
	for el in ELEMENTS + ["shield"]:
		_add("burst", el, func(i): v.burst(_target(i).global_position, el, 1.0))
		_add("burst", "contact " + el, func(i): v.damage_number(_target(i), 5.0, el))
	for s in ["burn", "poison", "bleed", "charge", "cold", "slow", "wet", "lit", "blind", "shred", "mana_mark", "support_buff", "imprint", "prime", "trailing", "haste", "blessed", "marching"]:
		_add("status", s, func(i):
			var e = _target(i)
			e.st[s + "|showcase"] = {"left": 1.4, "stacks": 5, "int": 3, "pct": 0.2, "op": {"params": {}}}
		)
	_add("status", "frozen", func(i):
		for k in 4:
			var e = _target(i * 4 + k); e.frozen_until = game.now + 3.0; v.freeze(e, 3.0))
	catalog.back()["ages"] = [0.05, 0.2, 0.8, 1.7, 2.9, 3.2]
	_add("status", "stun", func(i):
		for k in 4:
			var e = _target(i * 4 + k); e.stun_until = game.now + 3.0; v.stun(e))
	catalog.back()["ages"] = [0.05, 0.2, 0.8, 1.7, 2.9, 3.2]
	_add("status", "clear all", func(_i):
		for e in crowd:
			if is_instance_valid(e):
				e.st.clear(); e.frozen_until = -1.0; e.stun_until = -1.0)
	_add("burst", "steam extinguish", func(i): _record_fixture_event("steam", _target(i), func(): v.puff(_target(i).global_position, v.col("water"))))
	_add("area", "cast ring", func(i): _record_fixture_event("cast_ring", _target(i), func(): v.event("cast_ring", _target(i).global_position, "arcane", {"mode": "area", "R": 1.6})))
	for kind in ["fire_field", "ash", "ash_crown", "crater"]:
		_add("field", kind, func(i): _stage_field(kind, i, 1.8))
	# R13: every single-element and mixed tick gets exactly ONE live target, at both
	# real camera zooms; its persistent skin/badge returns after the tick pulse.
	for pair in [["burn", "fire"], ["poison", "poison"], ["bleed", "blood"], ["charge", "electric"]]:
		_add("tick", pair[0] + " tick", func(i):
			var e = _target(i)
			e.st[pair[0] + "|showcase"] = {"left": 2.0, "stacks": 5, "int": 3, "pct": 0.2, "element": pair[1], "op": {"params": {}}}
			v.monitor._statuses(e, game.now, .12)
			v.tick(e, pair[1]))
		catalog.back()["single"] = true
	# R12 mixed fixtures expose tick identity independently of the persistent skin priority.
	for pair in [["burn", "poison", "poison"], ["stun", "bleed", "blood"]]:
		_add("tick", pair[0] + " + " + pair[1] + " tick", func(i):
			var e = _target(i)
			for status in [pair[0], pair[1]]:
				if status == "stun": e.stun_until = game.now + 2.0
				else: e.st[status + "|mixed"] = {"left": 2.0, "element": "fire" if status == "burn" else pair[2]}
			v.monitor._statuses(e, game.now, .12)
			v.tick(e, pair[2]))
		catalog.back()["single"] = true
	# 26 Kas badges: four statuses at once, rings drained to different points, the poison badge bounces on its tick.
	_add("tick", "four badges + poison tick", func(i):
		var e = _target(i)
		var rows := [["burn", "fire", 0.8], ["poison", "poison", 0.35], ["wet", "water", 0.6], ["slow", "ice", 0.95]]
		for r in rows:
			e.st[r[0] + "|multi"] = {"left": 2.0, "element": r[1], "op": {"params": {}}}
		v.monitor._statuses(e, game.now, .12)
		for r in rows:
			e.st[r[0] + "|multi"].left = 2.0 * float(r[2])
		v.monitor._statuses(e, game.now, .12)
		v.tick(e, "poison"))
	catalog.back()["single"] = true
	for cause in ["poof", "ash", "shatter", "melt", "spark", "blood", "crystal"]:
		_add("death", cause, func(i):
			var e = _target(i)
			var hold := {}
			match cause:
				"ash": hold = {"burn|d": {"left": 1.0}}
				"melt": hold = {"poison|d": {"left": 1.0}}
				"blood": hold = {"bleed|d": {"left": 1.0}}
				"crystal": hold = {"mana_mark|d": {"left": 1.0, "op": {"params": {"crystal": 1}}}}
				"spark": hold = {"charge|d": {"left": 1.0}}
			var keep: Dictionary = e.st.duplicate()
			var fz: float = e.frozen_until
			e.st = hold
			if cause == "shatter": e.frozen_until = game.now + 1.0
			v.death(e)
			e.st = keep; e.frozen_until = fz
			# the game removes a dead enemy; hide the body for the capture so the death resolves as it does in play
			e.visible = false
			if shots == "": _later(0.5, func(): if is_instance_valid(e): e.visible = true))
	_add("enemy", "spawn puff", func(i): v.kit.play(Styles.event("spawn"), _target(i).global_position + Vector3(0, 0.1, 0), "arcane", {"mode": "target", "b": Kit.body("normal"), "limit": Kit.limit("normal")}))
	_add("enemy", "champion arrival", func(i): v.kit.play(Styles.event("boss_spawn"), _target(i).global_position, "arcane", {"mode": "target", "b": Kit.body("boss"), "limit": 99.0}))
	_add("enemy", "champion death", func(i): v.kit.play(Styles.death("boss"), v.hit_point(_target(i)), "physical", {"mode": "world"}))
	_add("enemy", "shield hit / break", func(_i): _stage_shield())
	catalog.back()["ages"] = [0.02, 0.08, 0.24, 0.5, 0.9]
	_add("enemy", "support pulse", func(_i): _stage_support())
	catalog.back()["ages"] = [0.08, 0.20, 0.40, 0.85]
	for config in [{"name": "support small radius", "radius": 1.0}, {"name": "support suppressed", "radius": 3.0}]:
		_add("enemy", config.name, func(_i): _stage_support(float(config.radius), config.name == "support suppressed"))
		catalog.back()["ages"] = [0.08, 0.20, 0.40, 0.85]
		catalog.back()["focus_support"] = true
	_add("enemy", "castle hit", func(_i): game.castle_hp -= 1)
	_add("summon", "golem + punch + slam", func(i):
		var p: Vector3 = _target(i).global_position + Vector3(1.0, 0, 0.6)
		var n = v.summon("summons/golem.glb", p, 1.0, -1)
		_later(0.45, func(): v.punch(n); v.area(p, 0.9, "physical"))
		# R10 (REVIEW_9-5): the dissolve (1.60 s + 0.45 s pack) now has its OWN frames —
		# the old ages jumped 1.10 -> 2.30 and no captured frame showed the unsummon at all.
		_later(1.6, func(): _record_unsummon(n)))
	catalog.back()["ages"] = [0.05, 0.30, 0.60, 1.10, 1.70, 2.05]
	_add("summon", "volcano eruption + blobs", func(i):
		var p: Vector3 = _target(i).global_position + Vector3(-1.2, 0, 1.0)
		var n = v.summon("summons/volcano.glb", p, 0.9, -1)
		_later(0.4, func():
			v.eruption(p)
			for k in 3:
				v.lava_blob(p + Vector3(0, 1.0, 0), _target(i + k), 0.7, Callable()))
		_later(2.0, func(): _record_unsummon(n)))
	catalog.back()["ages"] = [0.05, 0.30, 0.60, 1.20, 2.15, 2.50]
	_add("summon", "hive + beetles + focus", func(i):
		var p: Vector3 = _target(i).global_position + Vector3(1.2, 0, -1.0)
		var n = v.summon("summons/hive.glb", p, 0.9, -1)
		var bugs := []
		for k in 3:
			bugs.append(v.summon("summons/bug.glb", p + Vector3(k * 0.3 - 0.3, 0.9, 0), 0.8, -1))
		v.focus(_target(i))
		_later(2.0, func():
			_record_unsummon(n)
			for b in bugs:
				v.unsummon(b)))
	catalog.back()["ages"] = [0.05, 0.30, 0.60, 1.20, 2.15, 2.50]
	_add("summon", "meteor strike", func(i): v.meteor(_target(i).global_position, 0.9, func(): v.area(_target(i).global_position, 1.0, "impact")))
	_add("summon", "meteor shower", func(i):
		for k in 4:
			v.mini_meteor(_target(i).global_position + Vector3(k * 0.7 - 1.0, 0, (k % 2) * 0.6)))
	_add("field", "fire trail", func(i):
		for k in 3:
			_stage_field("fire_trail", i + k * 3, 4.0))
	catalog.back()["ages"] = [0.5, 1.5, 3.8, 4.2, 5.8]
	_add("field", "lava pool", func(i): _stage_field("lava_pool", i, 4.0))
	catalog.back()["ages"] = [0.5, 1.5, 3.8, 4.2]
	_add("field", "clear fields", func(i):
		_stage_field("lava_pool", i, 4.0)
		_stage_field("fire_trail", i + 3, 4.0)
		_later(0.8, func():
			# Explicit clear exercises the same field_end used by real expiry.
			for f in game.combat.fields.duplicate():
				game.combat.membership.remove(f, "showcase_clear")
				v.field_end(f)
			game.combat.fields.clear()))
	catalog.back()["ages"] = [0.5, 0.9, 1.5]
	for kind in ["push", "gather", "stream"]:
		for direction in [-1.0, 1.0]:
			for yaw in [0, 1]:
				var label: String = ("water push" if kind == "push" else "route " + kind) + (" backward" if direction < 0.0 else " forward") + (" turned" if yaw == 1 else "")
				_add("chain", label, func(_i): _stage_control(kind, direction))
				catalog.back()["yaw_index"] = yaw
				catalog.back()["ages"] = [0.05, 0.20, 0.34, 0.65]
	for kind in ["route_current", "route_vortex"]:
		_add("field", kind, func(_i): _stage_route_field(kind))
		catalog.back()["ages"] = [0.05, 0.55, 1.50, 2.20, 2.70]
	_add("tower", "trap set / trigger", func(_i): _stage_trap())
	catalog.back()["ages"] = [0.05, 0.24, 0.40, 0.85]
	_add("tower", "charge + muzzle (all elements)", func(i):
		for k in towers.size():
			v.projectile(_muzzle(k), _target(i + k), ["fire", "ice", "electric", "arcane"][k], ["fire", "ice", "electric", "mana"][k], Callable()))
	# tower actions (function-first, user 22 Nov 23:40): build claims the tile, sell collapses it, socket / unsocket a rune
	_add("tower", "build", func(i):
		v.event("tower_build", _target(i).global_position + Vector3(1.6, 0, -1.2), "light"))
	_add("tower", "sell", func(i):
		v.event("tower_sell", _target(i).global_position + Vector3(1.6, 0, -1.2), "physical"))
	for tower_index in mini(2, towers.size()):
		var tower = towers[tower_index]
		var suffix := "" if tower_index == 0 else " prism"
		for action in ["socket", "unsocket"]:
			_add("tower", "rune " + action + suffix, func(_i):
				v.event("rune_" + action, tower.global_position, "fire", {"tower": tower}))
			catalog.back()["tower"] = tower
			catalog.back()["ages"] = [0.05, 0.20, 0.40, 0.70]
	_add("tower", "camp cleared", func(i):
		var p: Vector3 = _target(i).global_position + Vector3(1.6, 0, -1.2)
		v.event("camp_cleared", p, "poison")
		v.event("camp_collapse", p, "physical"))
	# REVIEW_8-8: the loot ladder lives until ~1.68 s; the six frames must cover the whole
	# ceremony INCLUDING its end state (last loot pop dead by >= 1.70 s), not stop at 1.20 s.
	catalog.back()["ages"] = [0.05, 0.35, 0.85, 1.25, 1.55, 1.75]
	_add("tower", "death wave", func(i):
		v.event("death_wave", _target(i).global_position, "poison", {"mode": "area", "R": 1.6}))
	_add("tower", "castle hurt", func(i):
		game.hurt_flash = 0.9
		game.post_mat.set_shader_parameter("hurt", 0.9))
	_add("live", "crafting combos: real towers vs W25 army", func(_i): _start_live())


func catalog_errors() -> Array:
	var inventory: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/visual/vfx_inventory.json"))
	var errors: Array = []
	for status in Styles.status_kinds():
		if status not in inventory.groups.status: errors.append("missing authored status: " + status)
	for group in inventory.groups:
		var actual: Array = catalog.filter(func(row): return row.group == group).map(func(row): return row.name)
		var expected: Array = inventory.groups[group].duplicate()
		actual.sort()
		expected.sort()
		if actual != expected: errors.append(group + " expected=" + str(expected) + " actual=" + str(actual))
	return errors


## Real field storage + real update_fields expiry, with no damaging payload.
func _stage_field(kind: String, i: int, duration: float) -> void:
	var p: Vector3 = _target(i).global_position
	game.combat.add_field({"kind": kind, "pos": Vector2(p.x, p.z) * 0.5,
		"left": duration, "dur": duration, "r": 0.8, "expand": 0.0,
		"tower": -950 - i, "gen": 0, "native": [], "subs": [],
		"next_tick": game.now + 1.0, "tick_interval": 1.0,
		"element": {"lava_pool": "lava", "crater": "impact", "ash": "fire", "ash_crown": "fire"}.get(kind, "fire")})


## Compile the shipped donor, then run its REAL geometry handler (empty payload so
## the stage actors survive). Radius, speed, width and delay stay compiler-authored.
func _stage_ring(donor: String, el: String, i: int) -> void:
	var compiled: Dictionary = game.rl.compile_recipe("fire5{fire_hit:[%s]}" % donor)
	var rings: Array = game.rl.walk(compiled.get("ops", [])).filter(func(op): return op.family == "ExpandingRing")
	assert(not rings.is_empty(), "stage donor must compile an ExpandingRing: " + donor)
	if rings.is_empty():
		return
	var op: Dictionary = rings[0]
	var target = _target(i)
	Geometry.expanding_ring(game.combat, op, op.params, [], target, target.tile_pos(),
		game.combat.ctx_new(-950, 0, null, 1.0), [], [], el, 1.0)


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
	if capture_clock_measuring:
		capture_clock_samples.append(dt)
	if game == null or not is_instance_valid(game) or game.vfx == null:
		return
	if not live and shots == "":
		game.now += dt * game.time_mult()
		_run_queue()
		game.combat.step_scheduled(dt * game.time_mult())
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

static func capture_clock_valid(deltas: Array[float]) -> bool:
	if deltas.size() < 8:
		return false
	for delta in deltas:
		if not is_finite(delta) or absf(delta - 1.0 / 60.0) > 0.0000001:
			return false
	return true

## Capture clock: --fixed-fps 60 engine frames, one actual frame per explicit
## simulation tick. Ages are quantized up to 1/60 and reported as measured ticks.
static func capture_frames(seconds: float) -> int:
	return maxi(0, ceili(seconds * 60.0 - 0.000001))


const AGES := {"burst": [0.017, 0.05, 0.14, 0.28, 0.5, 1.1], "projectile": [0.017, 0.06, 0.12, 0.2, 0.35, 0.9],
	"tower": [0.017, 0.05, 0.12, 0.3, 0.55, 1.2], "beam": [0.017, 0.05, 0.12, 0.22, 0.4, 0.7],
	"chain": [0.017, 0.05, 0.15, 0.24, 0.45, 0.8], "area": [0.017, 0.05, 0.16, 0.3, 0.42, 0.9],
	"status": [0.05, 0.2, 0.5, 0.8, 1.3, 1.7], "tick": [0.017, 0.06, 0.12, 0.2, 0.35, 0.7],
	"death": [0.017, 0.06, 0.22, 0.4, 0.65, 1.1], "enemy": [0.017, 0.08, 0.2, 0.35, 0.6, 1.1],
	"summon": [0.05, 0.3, 0.6, 1.0, 2.3, 3.0], "field": [0.05, 0.3, 0.5, 1.0, 1.5, 2.5]}


static func matches_capture(row: Dictionary, group_filter: String, text_filter: String) -> bool:
	# Backward compatibility for the orchestrator's --only "death " command.
	# A complete known group followed by the separator is an exact group request.
	if group_filter == "" and AGES.has(text_filter.strip_edges()):
		group_filter = text_filter.strip_edges()
		text_filter = ""
	return (group_filter == "" or str(row.group) == group_filter) and (text_filter == "" or (str(row.group) + " " + str(row.name)).contains(text_filter))


## All authored timelines get six distinct measured engine frames, including expiry.
static func capture_ages(row: Dictionary) -> Array:
	var ages: Array = row.get("ages", AGES.get(str(row.group), AGES.burst)).duplicate()
	while ages.size() < 6:
		var widest := 0.0
		var slot := 0
		var previous := 0.0
		for j in ages.size():
			var gap: float = float(ages[j]) - previous
			if gap > widest:
				widest = gap
				slot = j
			previous = float(ages[j])
		ages.insert(slot, (float(ages[slot]) + (float(ages[slot - 1]) if slot > 0 else 0.0)) * 0.5)
	return ages


func _capture_actor(row: Dictionary):
	if row.get("focus_support", false) or (row.group == "enemy" and str(row.name).begins_with("support")): return _enemy("support")
	if row.group == "enemy" and row.name == "shield hit / break": return _enemy("shielded")
	return _target(0)


func _prepare_capture_actors(row: Dictionary) -> void:
	fixture_walk = row.group == "status" and row.name != "frozen" and row.name != "stun"
	var single: bool = bool(row.get("single", false)) or row.group in ["projectile", "burst", "status", "death", "beam", "tick"] or (row.group == "enemy" and row.name == "shield hit / break")
	var target = _capture_actor(row)
	for e in crowd:
		# Spawn tween was killed by isolation before completion, freezing the model
		# at (0.2,0.05,0.2). Restore the real runtime actor transform, never its source.
		e.scale = Vector3.ONE
		e.visible = not single or e == target
		# Authored Duet rigs open on the spawn clip, whose first frame is scaled to
		# ~0.001. A capture shows the actor after it, so play the clip out once.
		var spawn_left := 0.0
		if e._rig != null and e._clip == &"spawn":
			spawn_left = maxf(0.0, e._rig.duration(&"spawn") - e._clip_time) + 0.001
		e.refresh_visual(game.now, spawn_left)
		e.refresh_visual(game.now, 0.0)


## R10 (REVIEW_9-3): every tower capture proves it photographed the REAL body — full view
## scale, visible meshes, and the socket anchor in world units — never a flat pop leftover.
## R11 (REVIEW_10-5): meshes count with is_visible_in_tree() and the evidence carries the
## model's real 3D world bounds; the validator no longer guesses a fixed "three meshes".
func _tower_evidence(tw) -> Dictionary:
	if tw == null or not is_instance_valid(tw):
		return {}
	var meshes := 0
	var model_scale: Array = []
	var socket_world: Array = []
	var rune_scale: Array = []
	var model_bounds: Array = []
	if is_instance_valid(tw.model):
		model_scale = [tw.model.scale.x, tw.model.scale.y, tw.model.scale.z]
		var lo := Vector3(INF, INF, INF)
		var hi := Vector3(-INF, -INF, -INF)
		for n in tw.model.find_children("*", "MeshInstance3D", true, false):
			if not (n as MeshInstance3D).is_visible_in_tree():
				continue
			meshes += 1
			var box: AABB = n.get_aabb()
			for i in 8:
				var point: Vector3 = n.global_transform * box.get_endpoint(i)
				lo = lo.min(point)
				hi = hi.max(point)
		if is_finite(lo.x):
			model_bounds = [hi.x - lo.x, hi.y - lo.y, hi.z - lo.z]
	if is_instance_valid(tw.orbit):
		socket_world = [tw.global_position.x, tw.global_position.y + tw.orbit.position.y, tw.global_position.z]
	if is_instance_valid(tw.rune_node):
		rune_scale = [tw.rune_node.scale.x, tw.rune_node.scale.y, tw.rune_node.scale.z]
	return {"body": str(tw.body_id), "grade": int(tw.body_grade), "model_scale": model_scale,
		"view_scale": TowerScript.VIEW_SCALE, "visible_meshes": meshes, "model_bounds": model_bounds,
		"socket_world": socket_world, "rune_scale": rune_scale}


func _actor_evidence(actor) -> Dictionary:
	var minimum := Vector3(INF, INF, INF)
	var maximum := Vector3(-INF, -INF, -INF)
	for pair in preload("res://tests/fixtures/visual_scale.gd").mesh_poses(actor):
		var box: AABB = pair[0].get_aabb()
		for i in 8:
			var point: Vector3 = pair[1] * box.get_endpoint(i)
			minimum = minimum.min(point)
			maximum = maximum.max(point)
	var size: Vector3 = maximum - minimum
	var sc: Vector3 = actor.model.scale if actor.model != null else actor._model_pose.basis.get_scale()
	return {"eid": actor.eid, "kind": actor.kind, "scale": [actor.scale.x, actor.scale.y, actor.scale.z],
		"model_scale": [sc.x, sc.y, sc.z],
		"world_bounds": [size.x, size.y, size.z], "ground_gap": minimum.y - game.cell_height(actor.cell()),
		"path_s": actor.s, "visible_actors": crowd.filter(func(e): return e.visible).size()}


## Each tick ends after an actual rendered engine frame. No screenshot-only
## process_frame waits are allowed: those would age packs without game.now.
func _step_vfx(seconds: float) -> void:
	var frames: int = capture_frames(seconds)
	for frame in frames:
		var step: float = 1.0 / 60.0
		game.now += step
		if fixture_walk:
			var walker = _target(0)
			if walker.visible and walker.alive:
				walker.s += walker.base_speed * walker.speed_factor(game.now) * step
				walker.sync_position()
		_run_queue()
		game.combat.step_scheduled(step)
		game.combat.update_fields(step)
		game.vfx._process(step)
		_refresh_fixture_evidence()
		for e in crowd:
			if is_instance_valid(e):
				for status in e.st.values():
					if status is Dictionary and status.has("left"):
						status.left = maxf(0.0, float(status.left) - step)
				e.refresh_visual(game.now, 0.0)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw


## Isolation is deliberately independent of elapsed cosmetic lifetimes.
func _reset_capture() -> void:
	queue.clear()
	fixture_walk = false
	fixture_events.clear()
	game.combat.reset()  # drops movers without callbacks, fields, waves, minis and scheduled payloads
	for id in game.vfx.field_nodes.keys():
		game.vfx.field_end({"fid": id})
	game.vfx.monitor.clear()
	for tower in towers:
		for trap in tower.traps:
			if is_instance_valid(trap.node): trap.node.queue_free()
		tower.traps.clear()
	for actor in crowd:
		if is_instance_valid(actor): game.vfx.monitor._seen_ids[actor.eid] = true
	game.vfx.kit.clear_all()
	game.vfx.links.clear()
	game.vfx.link_mesh.clear_surfaces()
	game.vfx.ribbon_mesh.clear_surfaces()
	game.vfx.numbers.clear()
	for record in game.vfx.fx + game.vfx.floaters:
		if is_instance_valid(record.node): record.node.queue_free()
	game.vfx.fx.clear()
	game.vfx.floaters.clear()
	# Includes already-unsummoning nodes, which no longer belong to the group.
	for child in game.vfx.get_children():
		if child.has_meta("vfx_rel"): child.queue_free()
	for tween in get_tree().get_processed_tweens():
		tween.kill()  # this is the isolated test world; prevents old delayed tween callbacks
	for e in crowd:
		if is_instance_valid(e):
			e.st.clear()
			e.frozen_until = -1.0
			e.stun_until = -1.0
			e.visible = true
			e.scale = Vector3.ONE
	_reset_enemy_fixtures()
	game.hurt_flash = 0.0
	game.post_mat.set_shader_parameter("hurt", 0.0)
	# Drain queued frees with no fixture running; do not let the monitor respawn accents.
	await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _reset_enemy_fixtures() -> void:
	for tower in towers:
		if not fixture_tower_state.has(tower.tid): fixture_tower_state[tower.tid] = {"body": tower.body_id, "grade": tower.body_grade}
		var state: Dictionary = fixture_tower_state[tower.tid]
		if tower.body_id != state.body: tower.configure_body(state.body, state.grade)
		# R10 (REVIEW_9-3): isolation kills the build/body pop tween mid-rise and nothing
		# restored the towers — the tower captures showed a flat platform instead of the
		# real body. This is the isolated fixture world only: bring the model back to the
		# runtime constants (never the sources) and re-expose the real socket anchor.
		if is_instance_valid(tower.model):
			tower.model.scale = Vector3.ONE * TowerScript.VIEW_SCALE
			tower.model.visible = true
		if is_instance_valid(tower.orbit):
			tower.orbit.visible = true
		if is_instance_valid(tower.rune_node):
			tower.rune_node.scale = Vector3.ONE * TowerScript.RUNE_SCALE
			tower.rune_node.visible = true
	fixture_events.clear()
	fixture_started = game.now
	for e in crowd:
		if is_instance_valid(e):
			if not fixture_actor_state.has(e.eid):
				fixture_actor_state[e.eid] = {"s": e.s, "spawn_s": e.spawn_s, "route_id": e.route_id, "lateral_offset": e.lateral_offset, "support": e.support.duplicate(true), "hp": e.hp}
			var state: Dictionary = fixture_actor_state[e.eid]
			e.s = state.s
			e.spawn_s = state.spawn_s
			e.route_id = state.route_id
			e.lateral_offset = state.lateral_offset
			e.support = state.support.duplicate(true)
			e.hp = state.hp
			e.rewind_credit = 1.0
			e.sync_position()
			e.shield = 0.0
			e.support_next_at = -1.0


func _capture_all() -> bool:
	DirAccess.make_dir_recursive_absolute(shots)
	var index: Array = []
	var vp: RID = get_viewport().get_viewport_rid()
	game.vfx.set_process(false)
	# Keep the actual gameplay zoom limits. Close=8, opening game view=24.
	game.speed = 1.0
	var cameras: Array = ["close", "game"] if capture_camera == "both" else [capture_camera]
	for i in catalog.size():
		var c: Dictionary = catalog[i]
		if not matches_capture(c, capture_group, only): continue
		if c.group == "live": continue
		for camera_mode in cameras:
			await _reset_capture()
			_prepare_capture_actors(c)
			var fpos: Vector3 = _capture_actor(c).global_position
			var fz: float = 24.0 if camera_mode == "game" else capture_zoom
			if c.has("tower"):
				fpos = c.tower.global_position + Vector3(0, c.tower.orbit.position.y * 0.5, 0)
			elif c.get("focus_support", false) or (c.group == "enemy" and c.name in ["shield hit / break", "support pulse"]):
				fpos = _enemy("shielded" if c.name == "shield hit / break" else "support").global_position
			elif c.group == "tower" and str(c.name) in ["build", "sell", "camp cleared", "death wave", "castle hurt"]:
				fpos = _target(0).global_position + Vector3(1.6, 0, -1.2)
			elif c.group in ["tower", "projectile", "beam"] and not towers.is_empty():
				fpos = (_muzzle(0) + _target(0).global_position) * 0.5
			elif str(c.name).begins_with("volcano"):
				fpos = _target(0).global_position + Vector3(-0.6, 0, 0.5)
			var turn: int = posmod(int(c.get("yaw_index", 0)) - game.cam_rig.yaw_index, 4)
			if turn != 0: game.cam_rig.rotate_step(turn)
			game.cam_rig.focus(fpos, fz)
			game.cam_rig.snap_now()
			_play(i)
			var engine_start: int = Engine.get_process_frames()
			var game_start: float = game.now
			var kit_start: float = game.vfx.kit.time
			var age: float = 0.0
			var ages: Array = capture_ages(c)
			if c.group in ["projectile", "tower"] and not game.vfx.movers.is_empty():
				var dur: float = game.vfx.movers[0].dur
				ages = [dur * 0.10, dur * 0.3, dur * 0.55, dur * 0.85, dur + 0.10, dur + 0.9]
			for target_age in ages:
				var target_frame: int = capture_frames(float(target_age))
				await _step_vfx(float(target_frame) / 60.0 - age)
				age = float(target_frame) / 60.0
				var engine_frames: int = Engine.get_process_frames() - engine_start
				var game_age: float = game.now - game_start
				var kit_age: float = game.vfx.kit.time - kit_start
				if engine_frames != target_frame or absf(game_age - age) > 0.00001 or absf(kit_age - age) > 0.00001:
					push_error("VFX capture clock mismatch: " + str(c.name))
					return false
				var file: String = "%02d_%s_%s_%s_f%04d.png" % [i, c.group, c.name.replace(" ", "_").replace("/", "-").replace("+", "and"), camera_mode, target_frame]
				var save_error: Error = get_viewport().get_texture().get_image().save_png(shots + "/" + file)
				assert(save_error == OK, "GPU frame write failed: " + file)
				var basis: Basis = game.cam.global_basis
				var row_ev: Dictionary = {"file": file, "group": c.group, "name": c.name,
					"age": age, "requested_age": target_age, "frame": target_frame,
					"camera_basis": [[basis.x.x, basis.x.y, basis.x.z], [basis.y.x, basis.y.y, basis.y.z], [basis.z.x, basis.z.y, basis.z.z]],
					"camera_yaw": atan2(-basis.x.z, basis.x.x), "actor": _actor_evidence(_capture_actor(c)),
					"camera": camera_mode, "zoom": game.cam.size, "requested_zoom": fz, "yaw_index": game.cam_rig.yaw_index, "clock": "engine_fixed_fps_60",
					"engine_frames": engine_frames, "game_age": game_age, "kit_age": kit_age,
					"fixture_events": fixture_events.duplicate(true),
					"support_contacts": game.vfx.monitor.support_contacts.duplicate(true),
					"support_radius": float(_enemy("support").support.get("radius", 0.0)) * 2.0,
					"flow_paths": game.vfx.kit.anims.filter(func(row): return row.kind == "flow").map(func(row):
						var a: Vector3 = row.points[0]
						var b: Vector3 = row.points.back()
						return {"from": [a.x, a.y, a.z], "to": [b.x, b.y, b.z]}),
					"fields": game.vfx.field_nodes.size(), "logical_fields": game.combat.fields.size(),
					"gpu_ms": RenderingServer.viewport_get_measured_render_time_gpu(vp), "stats": game.vfx.stats()}
				if c.has("tower"):
					# R10 (REVIEW_9-3): the tower fixture's real body + socket anchor evidence.
					row_ev["tower_evidence"] = _tower_evidence(c.tower)
				index.append(row_ev)
			if not _fixture_evidence_valid(c.name):
				push_error("VFX capture missing actual fixture emission: " + str(c.name))
				return false
	await _reset_capture()
	game.vfx.set_process(true)
	# Live crafting fight: real towers, real army, real composition.
	if capture_group == "" and (only == "" or "live".contains(only) or only == "live"):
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
	fh.store_string(JSON.stringify({"quality": quality, "device": RenderingServer.get_video_adapter_name(), "renderer": RenderingServer.get_current_rendering_method(), "clock_deltas": capture_clock_samples, "shots": index}, "\t"))
	fh.close()
	print("VFX_SHOWCASE %d shots -> %s" % [index.size(), shots])
	return true
