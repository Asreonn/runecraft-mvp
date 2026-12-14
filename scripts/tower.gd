extends Node3D

const ENEMY_STATUS_ICON_IDS := {"stopped": "icon.ui.st_stopped", "slow_attack": "icon.ui.st_slowed_fire"}
## A tower: the approved tower model + one floating main rune. The rune's compiled program
## (rune_lib.compile_recipe) decides the attack: projectile / beam / meteor / volcano / golem / hive.

const RuneModes := preload("res://scripts/rune_modes.gd")
const T := preload("res://ui/i18n.gd")
const VoxelSnap := preload("res://scripts/voxel_snap.gd")
const Towers := preload("res://scripts/towers.gd")
const Bodies := preload("res://scripts/bodies.gd")
const GLB := preload("res://scripts/glb.gd")
const BodyView := preload("res://scripts/body_view.gd")
const VoxelBuild := preload("res://scripts/vfx/voxel_build.gd")
const Targeting := preload("res://scripts/targeting.gd")
const SpecTowers := preload("res://scripts/meta/spec_towers.gd")
const V3Terrain := preload("res://scripts/v3_terrain.gd")
const V3Artifacts := preload("res://scripts/v3_artifacts.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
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
const V3_RAFT_BASE_Y := -0.24
const V3_RAFT_FOAM_Y := -0.12
const V3_RAFT_DECK_Y := 0.16
const V3_ROCK_RIDGE_Y := 0.88
const V3_OLD_FOUNDATION_Y := 0.0 # Duet ruins have an open centre without a floor slab.
## Lighter stone (user, 2026-11-01): every tower colour moves this far toward LIGHT_STONE. The approved tower
## model is unchanged; one lighter copy of its mesh (vertex colours) is made once and shared by all towers.
const LIGHTEN := 0.42
const LIGHT_STONE := Color(0.93, 0.92, 0.95)
static var _light_meshes: Dictionary = {}

var game
var tid := 0:
	set(value):
		tid = value
		if game != null:
			var rng := Towers.rng_for(int(game.campaign.run.seed), tid, 315)
			name_index = rng.randi_range(0, T.tower_name_count() - 1)
var name_index := 0
var visual_root: Node3D
var cell := Vector2i.ZERO
var rune = null                 # node dict {rune, grade, grafts} or null
var compiled: Dictionary = {}
var rdef: Dictionary = {}
var kind := ""
var hit_ops: Array = []
var summon = null               # summon op dict
var artifact_echo_count := 0
var timer := 0.4
var enemy_slow_attack := 0.0
var enemy_slow_until := -1.0
var enemy_stopped_until := -1.0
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
var _build_t0 := -1.0           # real time (s) the voxel build started; < 0 = built
var _build_fx: MultiMeshInstance3D
var rune_gen := 0               # bumped on every rune change; in-flight lava/meteors of an old rune do nothing


func setup(g, id: int, c: Vector2i) -> void:
	game = g
	tid = id
	cell = c
	visual_root = Node3D.new()
	add_child(visual_root)
	model = GLB.instance("units/tower.glb")
	model.scale = Vector3.ONE * VIEW_SCALE
	visual_root.add_child(model)
	_lighten(model)
	orbit = Node3D.new()
	orbit.position.y = RUNE_Y
	orbit.scale = Vector3.ONE * VIEW_SCALE      # rune, donor runes and the +N tag together
	visual_root.add_child(orbit)
	_setup_v3_base()
	bob = float(id) * 1.3


## View only (Run v3 İP 9 / A7): water towers sit on their biome's water base + collar (raft on meadow/mountain,
## frost pedestal on glacier, basalt pedestal on volcanic, sandstone pier on canyon); towers on
## rock_ridge / old_foundation stand on top of the element model without altering simulation coords.
func _setup_v3_base() -> void:
	var v3 := V3Terrain.data(game)
	if v3.is_empty():
		return
	if V3Terrain.on_water(game, cell):
		var bdef := RunV3.biome_def(str(v3.get("biome", RunV3.default_biome())))
		var base_id := str(bdef.get("water_base", "v3_raft_base"))
		var collar_id := str(bdef.get("water_collar", "v3_raft_foam"))
		var raft := GLB.instance("props/%s.glb" % base_id)
		raft.name = "V3RaftBase"
		raft.set_meta("model_id", base_id)
		raft.position.y = -0.08 if raft.has_meta("duet_file") else V3_RAFT_BASE_Y
		add_child(raft)
		VoxelSnap.node(raft)
		if collar_id != "" and not (base_id == "v3_raft_base" and raft.has_meta("duet_file")):
			var foam := GLB.instance("props/%s.glb" % collar_id)
			foam.name = "V3RaftFoam"
			foam.set_meta("model_id", collar_id)
			foam.position.y = -0.08 if foam.has_meta("duet_file") else V3_RAFT_FOAM_Y
			for mi: MeshInstance3D in foam.find_children("*", "MeshInstance3D", true, false):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(foam)
			VoxelSnap.node(foam)
		visual_root.position.y = V3_RAFT_DECK_Y
		return
	for el in v3.get("elements", []):
		if cell in el.get("cells", []):
			var etype := str(el.get("type", ""))
			if etype == "rock_ridge":
				visual_root.position.y = V3_ROCK_RIDGE_Y
				return
			if etype == "old_foundation":
				visual_root.position.y = V3_OLD_FOUNDATION_Y
				return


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


## Build animation in real time (independent of game speed / pause): the model assembles voxel by voxel, bottom
## up, each voxel falling into place (scripts/vfx/voxel_build.gd). Display only; the tower works from the start.
func pop_in() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_t0 = Time.get_ticks_msec() * 0.001
	_build_begin()


func is_building() -> bool:
	return _build_t0 >= 0.0


func _build_begin() -> void:
	if is_instance_valid(_build_fx):
		visual_root.remove_child(_build_fx)
		_build_fx.queue_free()
	_build_fx = VoxelBuild.start(visual_root, model, _build_color())
	orbit.visible = false                          # the rune drops into its socket once the body stands
	_build_step()


func _build_color() -> Color:
	return Color(game.rune_colors(rune.rune).glow) if rune != null and game != null else Color(0.85, 0.8, 0.7)


func _build_step() -> void:
	var t := Time.get_ticks_msec() * 0.001 - _build_t0
	if t >= VoxelBuild.DURATION:
		VoxelBuild.finish(model, _build_fx)
		_build_fx = null
		_build_t0 = -1.0
		orbit.visible = true
		rune_socket_pop()
	else:
		VoxelBuild.set_time(model, _build_fx, t)


## Subtle selection acknowledgement in real time (never fights pop_in()).
func select_pulse() -> void:
	if model == null or not is_inside_tree() or is_building() or not model.scale.is_equal_approx(Vector3.ONE * VIEW_SCALE):
		return
	var tw := create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(model, "scale", Vector3(1.06, 0.95, 1.06) * VIEW_SCALE, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(model, "scale", Vector3.ONE * VIEW_SCALE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if model.has_meta("body"):
		BodyView.pulse(model)


func display_name() -> String:
	return T.tower_name(name_index)


var _spot_tw: Tween
var _spotlight_on := false


## The damage-table hover scales the view without changing simulation coordinates.
func spotlight(on: bool) -> void:
	if not is_inside_tree() or visual_root == null or on == _spotlight_on:
		return
	_spotlight_on = on
	if _spot_tw != null and _spot_tw.is_valid():
		_spot_tw.kill()
	var goal := Vector3.ONE * (1.06 if on else 1.0)
	_spot_tw = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_spot_tw.tween_property(visual_root, "scale", goal, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Crisp rune-socket arrival pop on the floating 3D rune + tower glow channel flash.
func rune_socket_pop() -> void:
	if model != null and model.has_meta("body"):
		BodyView.pulse(model)
	if rune_node == null or not is_inside_tree():
		return
	rune_node.scale = Vector3.ONE * RUNE_SCALE * 0.25
	var tw := create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(rune_node, "scale", Vector3.ONE * RUNE_SCALE * 1.18, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(rune_node, "scale", Vector3.ONE * RUNE_SCALE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## While a rune is dragged over this tower, its own rune hides so the incoming one reads clearly.
func preview_hide(on := false) -> void:
	if is_instance_valid(orbit):
		orbit.visible = not on and not is_building()


## "attacker" or "supporter" (scripts/bodies.gd role registry); the neutral legacy tower is an attacker.
func role() -> String:
	return Bodies.role(body_id)


## Supporter mode switch (the player's only targeting choice). Old support records clear on the next refresh.
func set_support_mode(m: String) -> bool:
	if role() != "supporter" or not SupportData.valid_mode(m) or m == support_mode:
		return false
	support_mode = m
	ui_version += 1
	_support_changed(true)
	return true


func _support_program() -> void:
	support_program = SupportData.compile(game.spec, game.rl, rune) if role() == "supporter" and rune != null else {}


func _support_changed(changed_mode := false) -> void:
	if game != null and game.combat != null and game.combat.get("support") != null:
		if changed_mode:
			game.combat.support.mode_changed(tid)
		else:
			game.combat.support.invalidate()


func range_tiles() -> float:
	if role() == "supporter":                      # a supporter shows its coverage reach, not an attack range
		var bm = game.get("mods") if game != null else null
		return SupportData.reach(body_id) + (float(bm.flat("support_radius")) if bm != null and bm.any("support_radius") else 0.0)
	var r: float = (game.tower_range(game.cell_level(cell)) + float(class_def().get("range_add", 0.0)) + float(rolls.get("range_add", 0.0))) * float(class_def().get("range_mult", 1.0))
	r = _mod("range", r)                           # ST3 Specialization range (flat tiles / inc)
	r += V3Terrain.range_add(game, self)           # run v3: rock ridge
	if game != null and game.combat != null and game.combat.get("support") != null:
		r += game.combat.support.range_add(tid)    # supporter range extension (ally mode)
	if game.events != null: r += game.events.ledger_delta("tower_range")
	return maxf(0.0, r)


var ui_version := 0
var early_master_rune_grade := 0
var early_master_body_grade := 0


func inventory_rune():
	if rune == null or early_master_rune_grade == 0:
		return rune
	var item: Dictionary = rune.duplicate(true)
	item.grade = early_master_rune_grade
	return item


func inventory_body_grade() -> int:
	return early_master_body_grade if early_master_body_grade > 0 else body_grade


func set_rune(node, prepared_program: Dictionary = {}) -> void:
	ui_version += 1
	cleanup()                        # the old rune's volcano / golem / hive / beetles leave with it
	rune_gen += 1
	rune = node
	early_master_rune_grade = 0
	orbit.visible = not is_building()   # a drag preview never outlives a rune change
	for ch in orbit.get_children():
		orbit.remove_child(ch)
		ch.queue_free()
	rune_node = null
	_orbit_cached_count = -1
	_body_tint()
	if rune == null:
		compiled = {}
		kind = ""
		support_program = {}
		_support_changed()
		return
	var boost_grade := int(V3Artifacts.param("V3S_EARLY_MASTER", "grade", 2.0))
	if V3Artifacts.consume_early_master_rune(game, self) and int(rune.get("grade", 1)) < boost_grade:
		early_master_rune_grade = int(rune.get("grade", 1))
		rune = rune.duplicate(true)
		rune["grade"] = boost_grade
		prepared_program = {}
	compiled = game.rl.compile_recipe(rune) if prepared_program.is_empty() else prepared_program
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
	var satellites := 0
	for i in shown:
		var d = donors[i]
		var mc := GLB.instance("runes/%s_g%d.glb" % [game.color_id(d.rune), int(d.grade)], true)
		mc.scale = Vector3.ONE * 0.16
		mc.set_meta("orbit_i", i)
		mc.set_meta("orbit_n", shown)
		var bounds := VoxelSnap.world_bounds(mc).size
		orbit.add_child(mc)
		# user 6 Dec notes: no copy of the donor circles the donor any more. A satellite only shows a REAL third-depth
		# graft: the donor's own first grafted rune, smaller, circling it.
		var sub = _first_kid(d)
		if sub != null and bounds.length_squared() > 0.0:
			var donor_size := maxf(bounds.x, maxf(bounds.y, bounds.z))
			var satellite := GLB.instance("runes/%s_g%d.glb" % [game.color_id(sub.rune), int(sub.grade)], true)
			satellite.scale = Vector3.ONE * (0.16 * 0.45)
			orbit.add_child(satellite)
			mc.set_meta("satellite", satellite)
			mc.set_meta("satellite_radius", donor_size * 1.6)
			satellites += 1
	var extra: int = game.rl.node_size(rune) - 1 - shown - satellites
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


## The first graft a donor carries itself (canonical order), or null.
func _first_kid(d):
	if d == null or not (d.grafts is Dictionary) or d.grafts.is_empty():
		return null
	var ddef: Dictionary = game.spec.runes.get(d.rune, {})
	for a in ddef.get("abilities", []):
		var kids: Array = game.rl.sorted_kids(d.grafts.get(a.id, []))
		if not kids.is_empty():
			return kids[0]
	return null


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
	early_master_body_grade = 0
	var boost_grade := int(V3Artifacts.param("V3S_EARLY_MASTER", "grade", 2.0))
	if V3Artifacts.consume_early_master_body(game, self) and grade < boost_grade:
		early_master_body_grade = grade
		grade = boost_grade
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
	visual_root.add_child(model)
	visual_root.move_child(model, old.get_index())
	old.queue_free()
	if is_building():
		_build_begin()                             # the voxel build was running on the replaced model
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


func attack_speed(target = null) -> float:
	var ramp: float = game.combat.cadence_mult(tid) if game != null and game.combat != null else 1.0
	ramp *= _mod("attack_speed")                   # ST3 Specialization (1.0 without a build)
	ramp *= V3Terrain.speed_mult(game, self)       # run v3: forest edge
	if game != null and game.combat != null and game.combat.get("support") != null:
		ramp *= game.combat.support.speed_mult(tid, target)  # supporter attack-speed projection (ally mode)
	if body_id != "":
		return Bodies.speed_mult(self) * ramp
	return game.artifacts.attack_speed_mult(self) * float(class_def().get("attack", 1.0)) * float(rolls.get("attack", 1.0)) * ramp


func enemy_status_icon_id() -> String:
	if game != null and game.now < enemy_stopped_until:
		return ENEMY_STATUS_ICON_IDS.stopped
	if game != null and game.now < enemy_slow_until and enemy_slow_attack > 0.0:
		return ENEMY_STATUS_ICON_IDS.slow_attack
	return ""


func power_mult() -> float:
	var spec := SpecTowers.power(game, self) * _mod("rune_power") * V3Terrain.power_mult(game, self)   # F7 UT15/22/23; ST3; v3 rune spring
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
	if _build_t0 >= 0.0:
		_build_step()                              # moving parts rest while the voxels land on them
	elif model != null and model.has_meta("body"):
		BodyView.step(model, bob, dt)
	if rune_node:
		rune_node.position.y = sin(bob * 1.9) * 0.05 + _fire_kick * 0.10
		rune_node.rotation.y = bob * 0.6 + _fire_kick * 0.35
		if _fire_kick > 0.001:
			rune_node.scale = Vector3.ONE * RUNE_SCALE * (1.0 + _fire_kick * 0.12)
		elif not rune_node.scale.is_equal_approx(Vector3.ONE * RUNE_SCALE):
			rune_node.scale = rune_node.scale.lerp(Vector3.ONE * RUNE_SCALE, clampf(dt * 12.0, 0.0, 1.0))
	if _orbit_cached_count != orbit.get_child_count():
		_orbit_cached_count = orbit.get_child_count()
		_orbit_cached.clear()
		for ch in orbit.get_children():
			if ch.has_meta("orbit_i"):
				_orbit_cached.append([ch, int(ch.get_meta("orbit_i")), int(ch.get_meta("orbit_n"))])
	for rec in _orbit_cached:
		var ch: Node3D = rec[0]
		var a := bob * 1.4 + TAU * float(rec[1]) / float(rec[2])
		ch.position = Vector3(cos(a) * 0.62, 0.05 + sin(a * 2.0) * 0.08, sin(a) * 0.62)
		ch.rotation.y = -a
		var satellite: Node3D = ch.get_meta("satellite") if ch.has_meta("satellite") else null
		if satellite != null:
			var phase := a * 2.5
			var radius: float = ch.get_meta("satellite_radius")
			satellite.position = ch.position + Vector3(cos(phase), 0.0, sin(phase)) * radius
			satellite.rotation.y = -phase


var _orbit_cached: Array = []
var _orbit_cached_count := -1


## Grid targeting: an enemy is in range when the cell it stands on is inside this tower's range cells
## (cell-centre distance <= range), exactly the squares shown by the range overlay.
func in_range() -> Array:
	var r := range_tiles() + 0.01
	# True radius from the tower's cell centre to the enemy's actual position (user, 2026-11-08, stage 2: ranges are
	# circles, not cell discs). Fog visibility still uses the enemy's cell.
	var cx := float(cell.x)
	var cy := float(cell.y)
	var es: Array = []
	for e in game.enemies:
		if not e.alive or e.leaked:
			continue
		var ep: Vector3 = e.global_position
		var dx: float = ep.x * 0.5 - cx
		var dy: float = -ep.z * 0.5 - cy
		var lim: float = r + SpecTowers.range_bonus(game, self, e)
		if dx * dx + dy * dy <= lim * lim and game.cell_visible(e.cell()):
			es.append(e)
	if es.size() > 1:
		es.sort_custom(func(a, b):
			var sa := Targeting.RoadRoute.progress(a)
			var sb := Targeting.RoadRoute.progress(b)
			return sa > sb if sa != sb else a.eid < b.eid)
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
	if game.now < enemy_stopped_until:
		if entity != null and kind in ["golem", "hive"]:
			_wear_summon(dt)
		return
	var attack_dt := dt * (1.0 - clampf(enemy_slow_attack, 0.0, 0.95))
	if role() == "supporter":
		return                                     # a supporter never attacks (no hit, projectile, summon or field)
	if body_id != "":
		var interval: float = _tower_interval()
		var attacks_before := body_attacks
		Bodies.step(self, dt, attack_dt)                          # basic attack; projectile/beam runes ride on it
		# Adjust the cooldown after the attack so the body's other clocks still use the original dt.
		if body_attacks != attacks_before and interval < 1.0:
			body_timer -= Bodies.period(self) * (1.0 - interval)
		if rune == null or kind in ["projectile", "beam"]:
			return
	if rune == null:
		return
	timer -= attack_dt
	if kind in ["projectile", "beam"]:
		var shape := str(class_def().get("shape", "single"))
		var tracking: bool = shape == "beam_ramp"
		var t = _attack_target(shape) if tracking else null
		if tracking:
			_lock(t, attack_dt)
		_update_traps(dt)
		if timer <= 0.0:
			var prefetched: Array = []
			if not tracking:
				if shape in ["volley", "nova", "trap"]:
					prefetched = in_range()
					t = prefetched[0] if not prefetched.is_empty() else null
				else:
					t = pick()
			if t != null:
				_begin_attack()
				timer = period() + carry(timer, attack_dt)
				_deliver(t, prefetched)
		return
	if game.combat.Artifact.has(game, "L03") and kind in ["volcano", "golem", "hive", "meteor"]:
		_legion_step()
		return
	# Summons and meteors keep their native delivery, including their own target selection.
	match kind:
		"meteor":
			if timer <= 0.0:
				var t = _meteor_pick()
				if t != null:
					_begin_attack()
					var mp_mult: float = game.mods.value("v3_summon_period", 1.0, {"rune": "meteor"}) if game.get("mods") != null and game.mods.any("v3_summon_period") else 1.0
					timer = float(summon.params.period) * mp_mult / (game.pace("attack_speed") * attack_speed()) * _tower_interval() + carry(timer, attack_dt)
					_meteor(t)
		"volcano":
			_volcano(dt, attack_dt)
		"golem":
			_golem(dt, attack_dt)
		"hive":
			_hive(dt, attack_dt)


func _attack_target(shape: String):
	if shape in ["volley", "nova", "trap"]:
		var front := in_range()
		return front[0] if not front.is_empty() else null
	return pick()


func _deliver(t, prefetched: Array = []) -> void:
	var d := class_def()
	match str(d.get("shape", "single")):
		"single", "splash":
			_fire(t)
		"volley", "nova":
			var targets: Array = prefetched if not prefetched.is_empty() else in_range()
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
	var at: Vector2i = game.wb.world_to_cell(Targeting.RoadRoute.actor_point(game, t, t.s + float(d.trap_ahead)))
	if traps.any(func(x): return x.cell == at):
		return
	# The existing rune model is the trap marker; it is world art, never a generated UI texture.
	var marker := GLB.instance("runes/%s_g%d.glb" % [game.color_id(rune.rune), int(rune.grade)], true)
	game.add_child(marker)
	marker.position = game.cell_world(at) + Vector3(0, 0.2, 0)
	marker.scale = Vector3.ONE * 0.18
	traps.append({"cell": at, "left": float(d.trap_life), "node": marker, "ctx": root_ctx(), "ops": hit_ops})


func _update_traps(dt: float) -> void:
	if traps.is_empty():
		return
	for trap in traps.duplicate():
		trap.left -= dt
		var victim = null
		for e in game.enemies:
			if e.alive and not e.leaked and e.cell() == trap.cell:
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
	var p: Vector3 = Targeting.RoadRoute.actor_point(game, e, s_at)
	return Vector2(p.x * 0.5, -p.z * 0.5).distance_to(Vector2(cell)) <= range_tiles() + 0.01


## A bolt; with UT06 (`retarget`) one that loses its target mid-flight flies on once to a new target in range.
func _bolt(from: Vector3, t, el: String, ops: Array, ctx: Dictionary, g: int, retarget: bool) -> void:
	# capture the target's id, not the target: the enemy may be freed while the bolt flies
	var tid: int = t.get_instance_id()
	# L4 (30 Nov): the hit lands from the simulation scheduler after the bolt's flight time; the VFX bolt is display
	# only (same duration formula as vfx.projectile), so a dropped, paused or slowed visual never moves damage.
	var timing_from: Vector3 = global_position + Vector3(0, SIM_RUNE_Y, 0) if from == _muzzle() else from
	game.vfx.projectile(from, t, el, rune.rune, Callable(), timing_from)
	game.combat.schedule(maxf(0.18, timing_from.distance_to(t.global_position) / 15.0), func():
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
	)


func _meteor_pick():
	var candidates := in_range()
	if candidates.is_empty():
		return null
	target = V3Artifacts.meteor_target(game.combat, pick(), Vector2.ZERO, candidates)
	return target


func _meteor(t) -> void:
	var P: Dictionary = summon.params
	var lead_raw: Vector3 = Targeting.RoadRoute.actor_point(game, t, t.s + t.base_speed * t.speed_factor(game.now) * float(P.delay) * 0.9)
	var lead: Vector3 = game.cell_world(game.wb.world_to_cell(lead_raw))     # meteors land on cell centres
	var g := rune_gen
	var ctx := root_ctx()
	var ops := hit_ops
	var radius: float = SummonRuntime.METEOR_VICTIM_RADIUS * game.combat.area_radius_factor("meteor", "MeteorFall")
	game.vfx.meteor(lead, float(P.delay), Callable(), "impact", radius, tid)      # L4: view only; the impact is scheduled below
	game.combat.schedule(float(P.delay), func():
		if not is_instance_valid(self) or g != rune_gen:
			return
		var at := Vector2(lead.x, lead.z) * 0.5
		var n = game.combat.nearest(at, {}, radius)
		game.combat.count("meteor.native.impact" if n != null else "meteor.native.miss")
		game.combat.run_event(ops, n, at, ctx)
		V3Artifacts.on_meteor_impact(game.combat, at, ops, ctx, tid)
	)


# ---------------------------------------------------------------- summons

## Summons stand on a free grid cell next to the path, ahead of the target (cell centre, on its level).
func _side_point(t) -> Vector3:
	var ahead: Vector3 = Targeting.RoadRoute.actor_point(game, t, t.s + 1.0)
	return game.cell_world(game.summon_cell(ahead))


func _volcano(dt: float, attack_dt: float = -1.0) -> void:
	if attack_dt < 0.0: attack_dt = dt
	var P: Dictionary = summon.params
	if entity == null:
		_lock(null, 0.0)
		if timer <= 0.0:
			var tg := in_range()
			if not tg.is_empty():
				var pos := _side_point(tg[0])
				entity = {"pos": pos, "left": float(P.life), "next": 0.6, "born": game.now, "node": game.vfx.summon("summons/volcano.glb", pos, 0.9, tid)}
		return
	var bm_v = game.get("mods") if game != null else null
	var v_perm: bool = bm_v != null and bool(bm_v.has_entry("v3_volcano_permanent", {"rune": "volcano"}))
	if not v_perm:
		entity.left -= dt
	entity.next -= attack_dt
	if not v_perm and entity.left <= 0.0:
		entity["alive"] = false
		game.vfx.unsummon(entity.node)
		timer = 1.0 + carry(entity.left, dt)
		entity = null
		return
	var vp := Vector2(entity.pos.x, entity.pos.z) * 0.5
	var reach_sq := float(P.reach) * float(P.reach)
	var near: Array = []
	for e in game.enemies:
		if e.alive and not e.leaked and e.tile_pos().distance_squared_to(vp) <= reach_sq and game.cell_visible(e.cell()):
			near.append(e)
	near = CombatGeometry.focus_prioritize(near, vp)
	_lock(near[0] if not near.is_empty() else null, attack_dt)
	if entity.next <= 0.0:
		var perm_mult := float(bm_v.entry_params("v3_volcano_permanent", {"rune": "volcano"}).get("period_mult", 2.0)) if v_perm else 1.0
		entity.next = float(P.period) * perm_mult / (game.pace("attack_speed") * attack_speed()) / SummonRuntime.ramp_mult(P, game.now - float(entity.get("born", game.now))) * game.combat.aura_interval(tid, entity.pos) + carry(entity.next, attack_dt)
		if near.is_empty():
			return
		_begin_attack()
		var extra: Array = summon.slots.get("extra_blobs", [])
		game.vfx.eruption(entity.pos)
		var g := rune_gen
		var ctx := root_ctx()
		var blobs := int(P.blobs) + (int(bm_v.flat("v3_volcano_extra_splash", {"rune": "volcano"})) if bm_v != null and bm_v.any("v3_volcano_extra_splash") else 0)
		if blobs > 1:
			game.combat.ability_sound(summon, near[0], vp, ctx, "extra_blobs")
		if SummonRuntime.ramp_mult(P, game.now - float(entity.born)) > 1.0:
			game.combat.ability_sound(summon, near[0], vp, ctx, "ramp")
		for i in blobs:
			var tgt = near[i % near.size()]
			var ops: Array = hit_ops + (extra if i > 0 else [])
			var tid: int = tgt.get_instance_id()
			game.vfx.lava_blob(entity.pos + Vector3(0, 1.0, 0), tgt, float(P.flight), Callable(), "lava", self.tid)   # L4: view only
			game.combat.schedule(float(P.flight), func():
				var tt = instance_from_id(tid)
				if g == rune_gen and tt != null and tt.alive and not tt.leaked:
					game.combat.run_event(ops, tt, tt.tile_pos(), ctx)
			)


## HP wears with simulation time even when the tower's attack clock is stopped.
func _wear_summon(dt: float) -> bool:
	var alive: bool
	if kind == "golem":
		alive = game.combat.golem_defense.decay(entity, dt)
	else:
		alive = SummonRuntime.decay(entity, dt)
		game.vfx.summon_health(entity.node, float(entity.hp) / float(entity.max_hp), false)
	if not alive:
		if kind == "golem":
			game.combat.golem_defense.ended(entity)
		game.vfx.unsummon(entity.node)
		if kind == "hive":
			_clear_beetles()
		timer = 1.5
		entity = null
		_lock(null, 0.0)
	return alive


func _golem(dt: float, attack_dt: float = -1.0) -> void:
	if attack_dt < 0.0: attack_dt = dt
	var P: Dictionary = summon.params
	if entity == null:
		_lock(null, 0.0)
		if timer <= 0.0 and not in_range().is_empty():
			var pos: Vector3 = game.cell_world(game.summon_cell(global_position + Vector3(0, 0, 2.0)))
			entity = {"pos": pos, "cd": 0.0, "n": 0, "target": null,
				"node": game.vfx.summon("summons/golem.glb", pos, 1.0, tid)}
			game.combat.golem_defense.start(entity, P, compiled.ops, summon.slots.get("intercept", []))
		return
	entity.cd -= attack_dt
	if not _wear_summon(dt):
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
		var step_w := minf(d.length() - 0.5, float(P.speed) * 2.0 * dt)
		entity.pos += d.normalized() * step_w
		var acc := float(entity.get("v3_walk_acc", 0.0)) + step_w * 0.5
		if acc >= 1.0:
			var whole := floori(acc)
			entity["v3_walk_acc"] = acc - float(whole)
			V3Artifacts.on_golem_step(game.combat, entity, Vector2(entity.pos.x, entity.pos.z) * 0.5, tid, whole)
		else:
			entity["v3_walk_acc"] = acc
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
	_lock(t, attack_dt)
	if d.length() <= 1.0 and entity.cd <= 0.0:
		_begin_attack()
		entity.cd = float(P.attack_s) / (game.pace("attack_speed") * attack_speed()) * game.combat.aura_interval(tid, entity.pos) + carry(entity.cd, attack_dt)
		entity.n += 1
		game.vfx.punch(n)
		var ctx := root_ctx()
		if not SummonRuntime.ground_slam(game.combat, entity, summon, hit_ops, t, ctx):
			var attack_ops: Array = hit_ops.duplicate()
			for op in summon.slots.get("attack", []):
				if not attack_ops.any(func(existing): return str(existing.get("uid", "")) == str(op.get("uid", ""))):
					attack_ops.append(op)
			game.combat.run_event(attack_ops, t, Vector2(entity.pos.x, entity.pos.z) * 0.5, ctx)
		if float(P.get("intercept", 0)) > 0 and t.alive:
			game.combat.minis.hold(t, float(P.intercept), tid, str(summon.uid), summon, entity, float(ctx.power))


func _hive(dt: float, attack_dt: float = -1.0) -> void:
	if attack_dt < 0.0: attack_dt = dt
	var P: Dictionary = summon.params
	var bm_h = game.get("mods") if game != null else null
	var giant: bool = bm_h != null and bool(bm_h.has_entry("v3_hive_giant_beetle", {"rune": "hive"}))
	var giant_p: Dictionary = bm_h.entry_params("v3_hive_giant_beetle", {"rune": "hive"}) if giant else {}
	var bonus_b := 0 if giant else V3Artifacts.hive_beetle_bonus(game)
	if entity == null:
		_lock(null, 0.0)
		if timer <= 0.0:
			var tg := in_range()
			if not tg.is_empty():
				var pos := _side_point(tg[0])
				entity = {"pos": pos, "spawn": float(P.spawn_s) / attack_speed(), "extra": 0, "mark": null,
					"node": game.vfx.summon("summons/hive.glb", pos, 0.9, tid)}
				if giant:
					entity["max_hp"] = float(game.spec.summon_decay.hive_hp) * float(giant_p.get("hp_mult", 4.0))
				SummonRuntime.start_decay(entity, game.spec, float(P.life))
				game.vfx.summon_health(entity.node, 1.0, false)
				_clear_beetles()
				var cap0 := maxi(1, int(giant_p.get("count", 1))) if giant else int(P.get("beetles", 1)) + bonus_b
				var initial: int = mini(cap0, maxi(1, int(P.get("initial_beetles", 1))))
				for _i in maxi(0, initial):
					_spawn_beetle()
				game.combat.ability_sound(summon, null, Vector2(pos.x, pos.z) * 0.5, {"tower": tid}, "command")
		return
	entity.spawn -= attack_dt
	if not _wear_summon(dt):
		return
	var cap := maxi(1, int(giant_p.get("count", 1))) if giant else int(P.beetles) + int(entity.extra) + bonus_b
	if entity.spawn <= 0.0 and beetles.size() < cap:
		entity.spawn = float(P.spawn_s) / attack_speed() + carry(entity.spawn, attack_dt)
		_spawn_beetle()
	var hp := Vector2(entity.pos.x, entity.pos.z) * 0.5
	var mark = null
	var force_focus: bool = bm_h != null and bool(bm_h.has_entry("v3_hive_swarm_focus", {"rune": "hive"}))
	if float(P.get("focus", 0)) > 0 or force_focus:
		mark = entity.mark
		if mark == null or not mark.alive or mark.leaked:
			mark = game.combat.nearest(hp, {}, 2.5)
			entity.mark = mark
			if mark != null:
				game.vfx.focus(mark)
				game.combat.ability_sound(summon, mark, mark.tile_pos(), {"tower": tid}, "mark")
				var ms: Array = summon.slots.get("mark", [])
				if not ms.is_empty():
					game.combat.run_event(ms, mark, mark.tile_pos(), root_ctx())
	for b in beetles:
		b.cd -= attack_dt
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
				b.cd = float(P.bite_s) * (mother if mother > 0.0 else 1.0) / (game.pace("attack_speed") * attack_speed()) * game.combat.aura_interval(tid, b.pos) + carry(b.cd, attack_dt)
				game.combat.first_contact(b, t, root_ctx())
				var was: bool = t.alive
				game.combat.run_event(hit_ops, t, t.tile_pos(), root_ctx())
				b["n"] = int(b.get("n", 0)) + 1
				# Swarm Relay: a beetle's first hit lets another beetle strike at once.
				if float(P.get("relay", 0)) > 0 and int(b.n) == 1 and t.alive and beetles.size() > 1:
					game.combat.count("unit.hive.relay")
					game.combat.ability_sound(summon, t, t.tile_pos(), {"tower": tid}, "relay")
					game.combat.run_event(hit_ops, t, t.tile_pos(), root_ctx())
				# Reproduction: a kill adds one beetle; offspring never reproduce again (lineage, no count cap).
				if was and not t.alive and float(P.get("brood", 0)) > 0 and not b.get("offspring", false) and not giant:
					entity.extra += 1
					game.combat.count("unit.hive.reproduce")
					game.combat.ability_sound(summon, t, t.tile_pos(), {"tower": tid}, "birth")
					_spawn_beetle(true)
		n.position = b.pos + Vector3(0, sin(game.now * 14.0 + b.ph) * 0.06, 0)

	var primary = mark if mark != null else (beetles[0].t if not beetles.is_empty() else null)
	_lock(primary, dt)


func _spawn_beetle(offspring := false) -> void:
	var pos: Vector3 = entity.pos + Vector3(0, 0.9, 0)
	# HIVE_KEY giant beetle looks giant (×4 HP/damage; effect audit 11 Dec 2026: it spawned at normal size)
	var bm_g = game.get("mods") if game != null else null
	var gs := 1.0
	if not offspring and bm_g != null and bool(bm_g.has_entry("v3_hive_giant_beetle", {"rune": "hive"})):
		gs = float(bm_g.entry_params("v3_hive_giant_beetle", {"rune": "hive"}).get("scale", 1.6))
	var b := {"pos": pos, "cd": 0.0, "t": null, "ph": randf() * 6.0, "offspring": offspring, "node": game.vfx.summon("summons/bug.glb", pos, 0.8 * gs, tid)}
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
	var lp_mult: float = game.mods.value("v3_summon_period", 1.0, {"rune": "meteor"}) if kind == "meteor" and game.get("mods") != null and game.mods.any("v3_summon_period") else 1.0
	timer = (float(summon.params.period) * lp_mult if kind == "meteor" else float(summon.params.life) + 1.5) / attack_speed() * _tower_interval()
