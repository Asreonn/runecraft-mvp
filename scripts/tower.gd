extends Node3D
## A tower: the approved tower model + one floating main rune. The rune's compiled program
## (rune_lib.compile_recipe) decides the attack: projectile / beam / meteor / volcano / golem / hive.

const RuneModes := preload("res://scripts/rune_modes.gd")
const Towers := preload("res://scripts/towers.gd")
const Bodies := preload("res://scripts/bodies.gd")
const GLB := preload("res://scripts/glb.gd")
const BodyView := preload("res://scripts/body_view.gd")
const Targeting := preload("res://scripts/targeting.gd")
const SpecTowers := preload("res://scripts/meta/spec_towers.gd")
const SummonRuntime := preload("res://scripts/summon_runtime.gd")
const CombatGeometry := preload("res://scripts/combat_geometry.gd")
const Crit := preload("res://scripts/crit.gd")
const SupportData := preload("res://scripts/support/support_data.gd")
## View only (user, 2026-11-08: "towers and runes are far too big next to the enemies"): the tower model and its rune
## orbit are drawn at ×0.72. Simulation never reads it: projectile flight time still uses SIM_RUNE_Y.
const VIEW_SCALE := 0.72
const SIM_RUNE_Y := 2.05
const RUNE_Y := SIM_RUNE_Y * VIEW_SCALE
const RUNE_SCALE := 0.5
## Lighter stone (user, 2026-11-01): every tower colour moves this far toward LIGHT_STONE. The approved tower
## model is unchanged; one lighter copy of its mesh (vertex colours) is made once and shared by all towers.
const LIGHTEN := 0.42
const LIGHT_STONE := Color(0.93, 0.92, 0.95)
static var _light_meshes: Dictionary = {}

var game
var tid := 0
var cell := Vector2i.ZERO
var rune = null                 # node dict {rune, grade, grafts} or null
var compiled: Dictionary = {}
var rdef: Dictionary = {}
var kind := ""
var hit_ops: Array = []
var summon = null               # summon op dict
var artifact_echo_count := 0
var timer := 0.4
var target = null
var target_policy := "first"       # F7 / Grace DT15: how a NEW target is chosen (scripts/targeting.gd)
var entity = null               # volcano / golem / hive state
var beetles: Array = []
var rune_node: Node3D
var orbit: Node3D
var bob := 0.0
var _fire_kick := 0.0
var model: Node3D
var tower_class := "sharpshooter"
var rarity := "common"
var rolls: Dictionary = {}       # empty = neutral legacy/default tower
## VN3-2b: legacy save-migration carrier ONLY (pre-v12 socketed passives ride here from save_system.restore
## into migrate_bodies_v12, which refunds them and clears it). Always empty in live play; nothing reads it.
var passives: Array = []
var attacks := 0
var lock_id := -1
var lock_time := 0.0
var traps: Array = []
var body_id := ""                # VN3: tower body (data/tower_bodies_v2.json); "" = neutral legacy tower (sims, old fixtures)
var body_grade := 1
var body_timer := 0.4
var body_attacks := 0
var body_focus_eid := -1
var body_focus_stacks := 0
## ST3 crit: attacks rolled so far (deterministic roll stream) and the snapshot of the attack being created now.
var crit_serial := 0
var attack_snap: Dictionary = {}
var support_mode := "ally"       # Supporter (2026-11-24): "ally" (buff attackers) | "enemy" (debuff enemies); never both
var support_program: Dictionary = {}   # compiled SupportProgram of a supporter's rune (scripts/support/support_data.gd)
var rune_gen := 0               # bumped on every rune change; in-flight lava/meteors of an old rune do nothing


func setup(g, id: int, c: Vector2i) -> void:
	game = g
	tid = id
	cell = c
	model = GLB.instance("units/tower.glb")
	model.scale = Vector3.ONE * VIEW_SCALE
	add_child(model)
	_lighten(model)
	orbit = Node3D.new()
	orbit.position.y = RUNE_Y
	orbit.scale = Vector3.ONE * VIEW_SCALE      # rune, donor runes and the +N tag together
	add_child(orbit)
	bob = float(id) * 1.3


static func _lighten(root: Node) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var src: Mesh = mi.mesh
		if not _light_meshes.has(src):
			var out := ArrayMesh.new()
			for i in src.get_surface_count():
				var a: Array = src.surface_get_arrays(i)
				var mat = src.surface_get_material(i)
				if a[Mesh.ARRAY_COLOR] != null:
					var cols: PackedColorArray = a[Mesh.ARRAY_COLOR]
					for k in cols.size():
						cols[k] = cols[k].lerp(LIGHT_STONE, LIGHTEN)
					a[Mesh.ARRAY_COLOR] = cols
				elif mat is BaseMaterial3D:
					mat = mat.duplicate()
					mat.albedo_color = mat.albedo_color.lerp(LIGHT_STONE, LIGHTEN)
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				out.surface_set_material(i, mat)
			_light_meshes[src] = out
		mi.mesh = _light_meshes[src]


## Build animation in real time (independent of game speed / pause): rises from the cell with a squash.
func pop_in() -> void:
	model.scale = Vector3(1.25, 0.05, 1.25) * VIEW_SCALE
	var tw := create_tween()
	tw.tween_property(model, "scale", Vector3(0.9, 1.15, 0.9) * VIEW_SCALE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(model, "scale", Vector3.ONE * VIEW_SCALE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Subtle selection acknowledgement in real time (never fights pop_in()).
func select_pulse() -> void:
	if model == null or not is_inside_tree() or not model.scale.is_equal_approx(Vector3.ONE * VIEW_SCALE):
		return
	var tw := create_tween()
	tw.tween_property(model, "scale", Vector3(1.06, 0.95, 1.06) * VIEW_SCALE, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(model, "scale", Vector3.ONE * VIEW_SCALE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if model.has_meta("body"):
		BodyView.pulse(model)


## Crisp rune-socket arrival pop on the floating 3D rune + tower glow channel flash.
func rune_socket_pop() -> void:
	if model != null and model.has_meta("body"):
		BodyView.pulse(model)
	if rune_node == null or not is_inside_tree():
		return
	rune_node.scale = Vector3.ONE * RUNE_SCALE * 0.25
	var tw := create_tween()
	tw.tween_property(rune_node, "scale", Vector3.ONE * RUNE_SCALE * 1.18, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(rune_node, "scale", Vector3.ONE * RUNE_SCALE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## While a rune is dragged over this tower, its own rune hides so the incoming one reads clearly.
func preview_hide(on := false) -> void:
	if is_instance_valid(orbit):
		orbit.visible = not on


## "attacker" or "supporter" (scripts/bodies.gd role registry); the neutral legacy tower is an attacker.
func role() -> String:
	return Bodies.role(body_id)


## Supporter mode switch (the player's only targeting choice). Old support records clear on the next refresh.
func set_support_mode(m: String) -> bool:
	if role() != "supporter" or not SupportData.valid_mode(m) or m == support_mode:
		return false
	support_mode = m
	ui_version += 1
	_support_changed()
	return true


func _support_program() -> void:
	support_program = SupportData.compile(game.spec, game.rl, rune) if role() == "supporter" and rune != null else {}


func _support_changed() -> void:
	if game != null and game.combat != null and game.combat.get("support") != null:
		game.combat.support.invalidate()


func range_tiles() -> float:
	var r: float = (game.tower_range(game.cell_level(cell)) + float(class_def().get("range_add", 0.0)) + float(rolls.get("range_add", 0.0))) * float(class_def().get("range_mult", 1.0))
	r = _mod("range", r)                           # ST3 Specialization range (flat tiles / inc)
	if game != null and game.combat != null and game.combat.get("support") != null:
		r += game.combat.support.range_add(tid)    # supporter range extension (ally mode)
	return r


var ui_version := 0


func set_rune(node) -> void:
	ui_version += 1
	cleanup()                        # the old rune's volcano / golem / hive / beetles leave with it
	rune_gen += 1
	rune = node
	orbit.visible = true             # a drag preview never outlives a rune change
	for ch in orbit.get_children():
		ch.queue_free()
	_body_tint()
	if rune == null:
		compiled = {}
		kind = ""
		support_program = {}
		_support_changed()
		return
	compiled = game.rl.compile_recipe(rune)      # VN3-2b: no passive transform layer any more
	_support_program()
	_support_changed()
	rdef = game.spec.runes[rune.rune]
	kind = rdef.kind
	_program()
	rune_node = GLB.instance("runes/%s_g%d.glb" % [game.color_id(rune.rune), int(RuneModes.effective_root(rune).grade)], true)
	rune_node.scale = Vector3.ONE * RUNE_SCALE
	orbit.add_child(rune_node)
	# grafted donors: at most 4 direct donors orbit the main rune (canonical order, so a recipe always looks the
	# same); every further graft node is summarised by one small "+N" tag instead of more models (no clutter).
	var donors := []
	for a in rdef.abilities:
		donors.append_array(game.rl.sorted_kids(rune.grafts.get(a.id, [])))
	var shown := mini(donors.size(), 4)
	for i in shown:
		var d = donors[i]
		var mc := GLB.instance("runes/%s_g%d.glb" % [game.color_id(d.rune), int(d.grade)], true)
		mc.scale = Vector3.ONE * 0.16
		mc.set_meta("orbit_i", i)
		mc.set_meta("orbit_n", shown)
		orbit.add_child(mc)
	var extra: int = game.rl.node_size(rune) - 1 - shown
	if extra > 0:
		var tag := Label3D.new()
		tag.text = "+%d" % extra
		tag.font = game.font_bold
		tag.font_size = 40
		tag.pixel_size = 0.008
		tag.outline_size = 10
		tag.modulate = Color("#D8FBFF")
		tag.outline_modulate = Color(0.06, 0.06, 0.08, 0.9)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = Vector3(0.55, 0.42, 0)
		orbit.add_child(tag)
	timer = 0.3


## Changing supports recompiles from the source, never from an already modified program.
func refresh_program() -> void:
	ui_version += 1
	if rune != null:
		compiled = game.rl.compile_recipe(rune)
		_program()
	_support_program()
	_support_changed()


func _program() -> void:
	# depth-0 summon / armour ops drive this tower's own summon; grafted (mini) summons stay in the event ops
	hit_ops = compiled.ops.filter(func(o): return int(o.depth) > 0 or not (o.family in game.rl.SUMMONS or o.family == "ModifyIncomingDamage"))
	summon = null
	for o in compiled.ops:
		if o.family in game.rl.SUMMONS and int(o.depth) == 0:
			summon = o


func configure(cls: String, quality: String, rolled: Dictionary = {}) -> void:
	tower_class = cls
	rarity = quality
	rolls = rolled.duplicate(true)
	refresh_program()


## VN3: make this tower a body (its own basic attack, APS, mechanic). Legacy class multipliers and rolls stop applying.
func configure_body(id: String, grade: int) -> void:
	body_id = id
	body_grade = clampi(grade, 1, 5)
	body_attacks = 0
	body_focus_eid = -1
	body_focus_stacks = 0
	refresh_program()
	_body_look()


## VN3-6a view: the body's own model replaces the standard tower (same cell origin, same view scale); the rune floats
## at the body's socket and paints its glow parts. Bodies without a model keep the standard tower.
func _body_look() -> void:
	if model == null or not BodyView.has_model(body_id):
		return
	if model.has_meta("body") and str(model.get_meta("body")) == body_id and int(model.get_meta("grade")) == body_grade:
		return
	var old := model
	model = BodyView.make(body_id, body_grade)
	model.scale = Vector3.ONE * VIEW_SCALE
	add_child(model)
	move_child(model, old.get_index())
	old.queue_free()
	if not old.scale.is_equal_approx(Vector3.ONE * VIEW_SCALE) and is_inside_tree():
		pop_in()                                   # the build pop was running on the replaced model
	orbit.position.y = BodyView.rune_y(body_id, body_grade) * VIEW_SCALE
	_body_tint()


func _body_tint() -> void:
	if model != null and model.has_meta("body"):
		BodyView.set_rune_color(model, Color(game.rune_colors(rune.rune).glow) if rune != null else Color(0.85, 0.8, 0.7))


func class_def() -> Dictionary:
	if body_id != "":
		return {}
	# Only the historical default has no class multipliers; explicit classes always use their table.
	return {} if tower_class == "sharpshooter" and rolls.is_empty() else Towers.data().classes[tower_class]


func attack_speed() -> float:
	var ramp: float = game.combat.cadence_mult(tid) if game != null and game.combat != null else 1.0
	ramp *= _mod("attack_speed")                   # ST3 Specialization (1.0 without a build)
	if game != null and game.combat != null and game.combat.get("support") != null:
		ramp *= game.combat.support.speed_mult(tid)  # supporter attack-speed projection (ally mode)
	if body_id != "":
		return Bodies.speed_mult(self) * ramp
	return game.artifacts.attack_speed_mult(self) * float(class_def().get("attack", 1.0)) * float(rolls.get("attack", 1.0)) * ramp


func power_mult() -> float:
	var spec := SpecTowers.power(game, self) * _mod("rune_power")       # F7 UT15 / UT22 / UT23; ST3 rune_power
	if body_id != "":
		return Bodies.rune_mult(body_id, body_grade) * spec
	return float(class_def().get("power", 1.0)) * float(rolls.get("power", 1.0)) * spec


## ST3: a tower-level Specialization modifier for this tower (body / mechanic / rune context).
func _mod(stat: String, base := 1.0) -> float:
	var m = game.get("mods") if game != null else null
	if m == null or not m.any(stat):
		return base
	return m.value(stat, base, {"body": body_id, "mechanic": Bodies.mechanic(body_id) if body_id != "" else "", "rune": str(rune.rune) if rune != null else ""})


func _lock(t, dt: float) -> void:
	var id: int = t.eid if t != null else -1
	if lock_id != id:
		lock_id = id
		lock_time = 0.0
	elif id >= 0:
		lock_time += dt


func _begin_attack() -> void:
	attacks += 1
	attack_snap = Crit.roll(game, self)            # ST3: the attack's one crit roll (empty when crits are off)
	_fire_kick = 1.0
	if model != null and model.has_meta("body"):
		BodyView.pulse(model)
	game.combat.count("attack.%d" % tid)


func _process(dt: float) -> void:
	bob += dt
	if _fire_kick > 0.0:
		_fire_kick = maxf(0.0, _fire_kick - dt * 6.5)
	if model != null and model.has_meta("body"):
		BodyView.step(model, bob, dt)
	if rune_node:
		rune_node.position.y = sin(bob * 1.9) * 0.05 + _fire_kick * 0.10
		rune_node.rotation.y = bob * 0.6 + _fire_kick * 0.35
		if _fire_kick > 0.001:
			rune_node.scale = Vector3.ONE * RUNE_SCALE * (1.0 + _fire_kick * 0.12)
		elif not rune_node.scale.is_equal_approx(Vector3.ONE * RUNE_SCALE):
			rune_node.scale = rune_node.scale.lerp(Vector3.ONE * RUNE_SCALE, clampf(dt * 12.0, 0.0, 1.0))
	for ch in orbit.get_children():
		if ch.has_meta("orbit_i"):
			var n: int = ch.get_meta("orbit_n")
			var a := bob * 1.4 + TAU * float(ch.get_meta("orbit_i")) / n
			ch.position = Vector3(cos(a) * 0.62, 0.05 + sin(a * 2.0) * 0.08, sin(a) * 0.62)
			ch.rotation.y = -a


## Grid targeting: an enemy is in range when the cell it stands on is inside this tower's range cells
## (cell-centre distance <= range), exactly the squares shown by the range overlay.
func in_range() -> Array:
	var r := range_tiles() + 0.01
	# True radius from the tower's cell centre to the enemy's actual position (user, 2026-11-08, stage 2: ranges are
	# circles, not cell discs). Fog visibility still uses the enemy's cell.
	var c := Vector2(cell)
	var es: Array = game.combat.alive().filter(func(e): return Vector2(e.global_position.x * 0.5, -e.global_position.z * 0.5).distance_to(c) <= r + SpecTowers.range_bonus(game, self, e) and game.cell_visible(e.cell()))
	es.sort_custom(func(a, b): return a.s > b.s if a.s != b.s else a.eid < b.eid)
	return es


func pick():
	var tg := in_range()
	var forced = game.priority_target(self, tg)       # F7 Specialization UT13 / UT01 overrides (null when none)
	if forced != null:
		target = forced
		return target
	if target != null and is_instance_valid(target) and target in tg:
		return target
	var avoid: Dictionary = SpecTowers.avoid(game, self)          # F7 UT16: far towers spread their targets
	if not avoid.is_empty():
		var rest: Array = tg.filter(func(e): return not avoid.has(e.eid))
		if not rest.is_empty() and rest.size() < tg.size():
			game.combat.count("tower.spread_watch")
			tg = rest
	target = Targeting.choose(tg, target_policy)
	if target != null and target_policy != Targeting.DEFAULT:
		game.combat.count("target.pick.%s" % target_policy)
	return target


## Every attack event of this tower starts at the global hit power (spec "scale": faster, lighter hits).
func root_ctx() -> Dictionary:
	var power: float = game.pace("hit_damage") * power_mult()
	var ctx: Dictionary = game.combat.ctx_new(tid, 0, null, power)
	ctx["element"] = str(rdef.get("element", "physical"))
	if Crit.enabled(game):
		# an attack created in this same simulation instant shares the snapshot; a later, independent one rolls anew
		if attack_snap.is_empty() or float(attack_snap.get("t", -1.0)) != float(game.now):
			attack_snap = Crit.roll(game, self)
		ctx["crit"] = attack_snap
	if kind in ["volcano", "golem", "hive"]:
		ctx["summon_attack"] = true
	ctx["direct_hit"] = kind in ["projectile", "beam", "meteor"]
	return ctx


func period() -> float:
	return float(rdef.get("attack_s", game.spec.reference.attack_period_s)) / (game.pace("attack_speed") * attack_speed()) * _tower_interval()


func _tower_interval() -> float:
	return game.combat.aura_interval(tid, global_position, true)


## Leftover of a cooldown that ran out: the overshoot inside this step when it crossed zero
## now, or half a step when it had already been waiting (the trigger came somewhere inside
## the step). Attack rates then do not depend on the simulation step.
static func carry(t: float, dt: float) -> float:
	return SummonRuntime.carry(t, dt)

func step(dt: float) -> void:
	if role() == "supporter":
		return                                     # a supporter never attacks (no hit, projectile, summon or field)
	if body_id != "":
		var interval: float = _tower_interval() / game.combat.cadence_mult(tid)
		var attacks_before := body_attacks
		Bodies.step(self, dt)                          # basic attack; projectile/beam runes ride on it
		# Adjust the cooldown after the attack so the body's other clocks still use the original dt.
		if body_attacks != attacks_before and interval < 1.0:
			body_timer -= Bodies.period(self) * (1.0 - interval)
		if rune == null or kind in ["projectile", "beam"]:
			return
	if rune == null:
		return
	timer -= dt
	if kind in ["projectile", "beam"]:
		var shape := str(class_def().get("shape", "single"))
		var tracking: bool = shape == "beam_ramp"
		var t = _attack_target(shape) if tracking else null
		if tracking:
			_lock(t, dt)
		_update_traps(dt)
		if timer <= 0.0:
			if not tracking:
				t = _attack_target(shape)
			if t != null:
				_begin_attack()
				timer = period() + carry(timer, dt)
				_deliver(t)
		return
	if game.combat.Artifact.has(game, "L03") and kind in ["volcano", "golem", "hive", "meteor"]:
		_legion_step()
		return
	# Summons and meteors keep their native delivery, including their own target selection.
	match kind:
		"meteor":
			var t = pick()
			if timer <= 0.0 and t != null:
				_begin_attack()
				timer = float(summon.params.period) / (game.pace("attack_speed") * attack_speed()) * _tower_interval() + carry(timer, dt)
				_meteor(t)
		"volcano":
			_volcano(dt)
		"golem":
			_golem(dt)
		"hive":
			_hive(dt)


func _attack_target(shape: String):
	if shape in ["volley", "nova", "trap"]:
		var front := in_range()
		return front[0] if not front.is_empty() else null
	return pick()


func _deliver(t) -> void:
	var d := class_def()
	match str(d.get("shape", "single")):
		"single", "splash":
			_fire(t)
		"volley", "nova":
			var targets := in_range()
			for i in mini(targets.size(), int(d.targets)):
				_fire(targets[i])
		"beam_ramp":
			var ctx := root_ctx()
			ctx.power *= lerpf(float(d.ramp_from), float(d.ramp_to), clampf(lock_time / float(d.ramp_s), 0.0, 1.0))
			game.vfx.beam(_muzzle(), game.vfx.hit_point(t), rdef.element)
			game.combat.run_event(hit_ops, t, t.tile_pos(), ctx)
		"trap":
			_lay_trap(t)


func _lay_trap(t) -> void:
	var d := class_def()
	if traps.size() >= int(d.trap_cap):
		return
	var at: Vector2i = game.wb.world_to_cell(game.path_point(t.s + float(d.trap_ahead)))
	if traps.any(func(x): return x.cell == at):
		return
	# The existing rune model is the trap marker; it is world art, never a generated UI texture.
	var marker := GLB.instance("runes/%s_g%d.glb" % [game.color_id(rune.rune), int(rune.grade)], true)
	game.add_child(marker)
	marker.position = game.cell_world(at) + Vector3(0, 0.2, 0)
	marker.scale = Vector3.ONE * 0.18
	traps.append({"cell": at, "left": float(d.trap_life), "node": marker, "ctx": root_ctx(), "ops": hit_ops})


func _update_traps(dt: float) -> void:
	for trap in traps.duplicate():
		trap.left -= dt
		var victim = null
		for e in game.combat.alive():
			if e.cell() == trap.cell:
				victim = e
				break
		if trap.left <= 0.0 or victim != null:
			if victim != null and trap.left > 0.0:
				game.combat.run_event(trap.ops, victim, victim.tile_pos(), trap.ctx)
			trap.node.queue_free()
			traps.erase(trap)


func _muzzle() -> Vector3:
	return global_position + Vector3(0, orbit.position.y, 0)


func _fire(t) -> void:
	var ops := hit_ops
	var d := class_def()
	if d.get("shape") == "splash":
		ops = hit_ops + [{"family": "AreaImpact", "params": {"r": d.radius, "frac": d.fraction}, "slots": {}, "uid": "class.siege", "depth": 0}]
	var ctx := root_ctx()
	var g := rune_gen
	var el: String = rdef.element
	if kind == "beam":
		game.vfx.beam(_muzzle(), game.vfx.hit_point(t), el)
		game.combat.run_event(ops, t, t.tile_pos(), ctx)
		return
	var fx = game.spec_fx
	if fx != null and fx.has("tower.no_empty_shot") and not _in_range_at_impact(t):
		# UT10: a target that will have left the range when the bolt lands is skipped for one that stays in it
		for e in in_range():
			if e != t and _in_range_at_impact(e):
				game.combat.count("target.no_empty_shot")
				t = e
				break
	_bolt(_muzzle(), t, el, ops, ctx, g, fx != null and fx.has("tower.long_aim"))


## Flight time of a bolt from this tower (vfx.projectile: max(0.18 s, distance / 15 units per second)).
func _flight_s(e) -> float:
	return maxf(0.18, (global_position + Vector3(0, SIM_RUNE_Y, 0)).distance_to(e.global_position) / 15.0)


func _in_range_at_impact(e) -> bool:
	var s_at: float = e.s + e.base_speed * e.speed_factor(game.now) * _flight_s(e)
	var p: Vector3 = game.path_point(s_at)
	return Vector2(p.x * 0.5, -p.z * 0.5).distance_to(Vector2(cell)) <= range_tiles() + 0.01


## A bolt; with UT06 (`retarget`) one that loses its target mid-flight flies on once to a new target in range.
func _bolt(from: Vector3, t, el: String, ops: Array, ctx: Dictionary, g: int, retarget: bool) -> void:
	# capture the target's id, not the target: the enemy may be freed while the bolt flies
	var tid: int = t.get_instance_id()
	game.vfx.projectile(from, t, el, rune.rune, func():
		var tt = instance_from_id(tid)
		if not is_instance_valid(self) or g != rune_gen:
			return
		if tt != null and tt.alive and not tt.leaked:
			game.combat.run_event(ops, tt, tt.tile_pos(), ctx)
		elif retarget:
			var nxt = Targeting.choose(in_range(), target_policy)
			if nxt != null:
				game.combat.count("target.long_aim")
				var at: Vector3 = tt.global_position if tt != null and is_instance_valid(tt) else from
				_bolt(at + Vector3(0, 0.4, 0), nxt, el, ops, ctx, g, false)
	, global_position + Vector3(0, SIM_RUNE_Y, 0) if from == _muzzle() else from)


func _meteor(t) -> void:
	var P: Dictionary = summon.params
	var lead_raw: Vector3 = game.path_point(t.s + t.base_speed * t.speed_factor(game.now) * float(P.delay) * 0.9)
	var lead: Vector3 = game.cell_world(game.wb.world_to_cell(lead_raw))     # meteors land on cell centres
	var g := rune_gen
	var ctx := root_ctx()
	var ops := hit_ops
	game.vfx.meteor(lead, float(P.delay), func():
		if not is_instance_valid(self) or g != rune_gen:
			return
		var at := Vector2(lead.x, lead.z) * 0.5
		var n = game.combat.nearest(at, {}, SummonRuntime.METEOR_VICTIM_RADIUS)
		game.combat.count("meteor.native.impact" if n != null else "meteor.native.miss")
		game.combat.run_event(ops, n, at, ctx)
	)


# ---------------------------------------------------------------- summons

## Summons stand on a free grid cell next to the path, ahead of the target (cell centre, on its level).
func _side_point(t) -> Vector3:
	var ahead: Vector3 = game.path_point(t.s + 1.0)
	return game.cell_world(game.summon_cell(ahead))


func _volcano(dt: float) -> void:
	var P: Dictionary = summon.params
	if entity == null:
		_lock(null, 0.0)
		if timer <= 0.0:
			var tg := in_range()
			if not tg.is_empty():
				var pos := _side_point(tg[0])
				entity = {"pos": pos, "left": float(P.life), "next": 0.6, "born": game.now, "node": game.vfx.summon("summons/volcano.glb", pos, 0.9, tid)}
		return
	entity.left -= dt
	entity.next -= dt
	if entity.left <= 0.0:
		entity["alive"] = false
		game.vfx.unsummon(entity.node)
		timer = 1.0 + carry(entity.left, dt)
		entity = null
		return
	var vp := Vector2(entity.pos.x, entity.pos.z) * 0.5
	var near: Array = game.combat.alive().filter(func(e): return (e.tile_pos() - vp).length() <= float(P.reach) and game.cell_visible(e.cell()))
	near = CombatGeometry.focus_prioritize(near, vp)
	_lock(near[0] if not near.is_empty() else null, dt)
	if entity.next <= 0.0:
		entity.next = float(P.period) / (game.pace("attack_speed") * attack_speed()) / SummonRuntime.ramp_mult(P, game.now - float(entity.get("born", game.now))) * game.combat.aura_interval(tid, entity.pos) + carry(entity.next, dt)
		if near.is_empty():
			return
		_begin_attack()
		var extra: Array = summon.slots.get("extra_blobs", [])
		game.vfx.eruption(entity.pos)
		var g := rune_gen
		var ctx := root_ctx()
		for i in int(P.blobs):
			var tgt = near[i % near.size()]
			var ops: Array = hit_ops + (extra if i > 0 else [])
			var tid: int = tgt.get_instance_id()
			game.vfx.lava_blob(entity.pos + Vector3(0, 1.0, 0), tgt, float(P.flight), func():
				var tt = instance_from_id(tid)
				if g == rune_gen and tt != null and tt.alive and not tt.leaked:
					game.combat.run_event(ops, tt, tt.tile_pos(), ctx)
			)


func _golem(dt: float) -> void:
	var P: Dictionary = summon.params
	if entity == null:
		_lock(null, 0.0)
		if timer <= 0.0 and not in_range().is_empty():
			var pos: Vector3 = game.cell_world(game.summon_cell(global_position + Vector3(0, 0, 2.0)))
			entity = {"pos": pos, "left": float(P.life), "cd": 0.0, "n": 0, "target": null,
				"node": game.vfx.summon("summons/golem.glb", pos, 1.0, tid)}
			game.combat.golem_defense.start(entity, P, compiled.ops)
		return
	entity.left -= dt
	entity.cd -= dt
	if entity.left <= 0.0:
		game.combat.golem_defense.ended(entity)
		game.vfx.unsummon(entity.node)
		timer = 1.5 + carry(entity.left, dt)
		entity = null
		return
	var t = entity.target
	if t == null or not t.alive or t.leaked:
		t = game.combat.nearest(Vector2(entity.pos.x, entity.pos.z) * 0.5, {}, 4.0)
		entity.target = t
	if t == null:
		_lock(null, 0.0)
		return
	var tp: Vector3 = t.global_position
	var d := Vector3(tp.x - entity.pos.x, 0, tp.z - entity.pos.z)
	if d.length() > 0.6:
		entity.pos += d.normalized() * minf(d.length() - 0.5, float(P.speed) * 2.0 * dt)
	var n: Node3D = entity.node
	n.position = entity.pos
	if d.length() > 0.05:
		n.rotation.y = atan2(-d.z, d.x)
	if not game.combat.golem_defense.step(entity, dt, tid, game.pace("hit_damage") * power_mult()):
		game.combat.golem_defense.ended(entity)
		game.vfx.unsummon(n)
		entity = null
		timer = 1.5
		_lock(null, 0.0)
		return
	if not t.alive or t.leaked:
		return
	_lock(t, dt)
	if d.length() <= 1.0 and entity.cd <= 0.0:
		_begin_attack()
		entity.cd = float(P.attack_s) / (game.pace("attack_speed") * attack_speed()) * game.combat.aura_interval(tid, entity.pos) + carry(entity.cd, dt)
		entity.n += 1
		game.vfx.punch(n)
		var ctx := root_ctx()
		if not SummonRuntime.ground_slam(game.combat, entity, summon, hit_ops, t, ctx):
			game.combat.run_event(hit_ops, t, t.tile_pos(), ctx)
		if float(P.get("intercept", 0)) > 0 and t.alive:
			game.combat.minis.hold(t, float(P.intercept), tid, str(summon.uid))


func _hive(dt: float) -> void:
	var P: Dictionary = summon.params
	if entity == null:
		_lock(null, 0.0)
		if timer <= 0.0:
			var tg := in_range()
			if not tg.is_empty():
				var pos := _side_point(tg[0])
				entity = {"pos": pos, "left": float(P.life), "spawn": 0.0, "extra": 0, "mark": null,
					"node": game.vfx.summon("summons/hive.glb", pos, 0.9, tid)}
				_clear_beetles()
		return
	entity.left -= dt
	entity.spawn -= dt
	if entity.left <= 0.0:
		entity["alive"] = false
		game.vfx.unsummon(entity.node)
		_clear_beetles()
		timer = 1.5 + carry(entity.left, dt)
		entity = null
		return
	var cap := int(P.beetles) + int(entity.extra)
	if entity.spawn <= 0.0 and beetles.size() < cap:
		entity.spawn = float(P.spawn_s) / attack_speed() + carry(entity.spawn, dt)
		_spawn_beetle()
	var hp := Vector2(entity.pos.x, entity.pos.z) * 0.5
	var mark = null
	if float(P.get("focus", 0)) > 0:
		mark = entity.mark
		if mark == null or not mark.alive or mark.leaked:
			mark = game.combat.nearest(hp, {}, 2.5)
			entity.mark = mark
			if mark != null:
				game.vfx.focus(mark)
				var ms: Array = summon.slots.get("mark", [])
				if not ms.is_empty():
					game.combat.run_event(ms, mark, mark.tile_pos(), root_ctx())
	for b in beetles:
		b.cd -= dt
		var t = mark
		if t == null:
			t = b.t if (b.t != null and b.t.alive and not b.t.leaked) else game.combat.nearest(Vector2(b.pos.x, b.pos.z) * 0.5, {}, 2.5)
		b.t = t
		var n: Node3D = b.node
		if t == null:
			b.pos = b.pos.lerp(entity.pos + Vector3(0, 0.8, 0), dt * 2.0)
		else:
			var tp: Vector3 = t.global_position + Vector3(0, 0.5, 0)
			var d: Vector3 = tp - b.pos
			if d.length() > 0.3:
				b.pos += d.normalized() * minf(d.length() - 0.2, float(P.speed) * 2.0 * dt)
			if d.length() <= 0.6 and b.cd <= 0.0:
				_begin_attack()
				var mother := float(P.get("mother", 0.0))
				b.cd = float(P.bite_s) * (mother if mother > 0.0 else 1.0) / (game.pace("attack_speed") * attack_speed()) * game.combat.aura_interval(tid, b.pos) + carry(b.cd, dt)
				game.combat.first_contact(b, t, root_ctx())
				var was: bool = t.alive
				game.combat.run_event(hit_ops, t, t.tile_pos(), root_ctx())
				b["n"] = int(b.get("n", 0)) + 1
				# Swarm Relay: a beetle's first hit lets another beetle strike at once.
				if float(P.get("relay", 0)) > 0 and int(b.n) == 1 and t.alive and beetles.size() > 1:
					game.combat.count("unit.hive.relay")
					game.combat.run_event(hit_ops, t, t.tile_pos(), root_ctx())
				# Reproduction: a kill adds one beetle; offspring never reproduce again (lineage, no count cap).
				if was and not t.alive and float(P.get("brood", 0)) > 0 and not b.get("offspring", false):
					entity.extra += 1
					game.combat.count("unit.hive.reproduce")
					_spawn_beetle(true)
		n.position = b.pos + Vector3(0, sin(game.now * 14.0 + b.ph) * 0.06, 0)

	var primary = mark if mark != null else (beetles[0].t if not beetles.is_empty() else null)
	_lock(primary, dt)


func _spawn_beetle(offspring := false) -> void:
	var pos: Vector3 = entity.pos + Vector3(0, 0.9, 0)
	var b := {"pos": pos, "cd": 0.0, "t": null, "ph": randf() * 6.0, "offspring": offspring, "node": game.vfx.summon("summons/bug.glb", pos, 0.8, tid)}
	b["pending_birth"] = game.combat.birth_pending(summon, Vector2(pos.x, pos.z) * 0.5, root_ctx())
	beetles.append(b)


func _clear_beetles() -> void:
	for b in beetles:
		b["alive"] = false
		game.vfx.unsummon(b.node)
	beetles.clear()


## Remove every summon this tower owns (rune change, sell, unsocket). Safe to call repeatedly.
func cleanup() -> void:
	for trap in traps:
		trap.node.queue_free()
	traps.clear()
	lock_id = -1
	lock_time = 0.0
	game.combat.minis.clear_owner(tid)
	for aura in game.combat.auras.duplicate():
		if int(aura.tower) == tid:
			game.combat.auras.erase(aura)
	game.combat.tower_wards.erase(tid)
	if entity != null:
		entity["alive"] = false
		if entity.has("node"):
			game.vfx.unsummon(entity.node)
	entity = null
	_clear_beetles()
	target = null


## L03 uses the existing summon actor runtime, with full host lifetime/program.
## One admitted summon event fans out once; the shared mini quota still governs every child.
func _legion_step() -> void:
	if entity != null:
		entity["alive"] = false
		game.vfx.unsummon(entity.node)
		entity = null
		_clear_beetles()
	if timer > 0.0: return
	var t = pick()
	if t == null or not game.combat.minis.can_spawn(tid): return
	var op: Dictionary = summon.duplicate(true)
	op.params.picked = 1
	op.params.native_legion = true
	op.slots.attack = hit_ops
	if kind == "golem":
		op.slots.incoming = compiled.ops.filter(func(o): return o.family == "ModifyIncomingDamage")
	game.combat.minis.spawn(op, t, t.tile_pos(), root_ctx())
	timer = (float(summon.params.period) if kind == "meteor" else float(summon.params.life) + 1.5) / attack_speed() * _tower_interval()
