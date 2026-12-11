extends RefCounted
## Task B: shared-data, generic combat modifiers. Ownership has exactly one entry point.
const DATA_PATH := "res://data/artifacts_v1.json"
static var _data: Dictionary = {}
var _combat: WeakRef
var combat:
	get: return _combat.get_ref()
var game:
	get: return combat.game
var echo_counts: Dictionary = {}
var hits: Dictionary = {}
var hit_icd: Dictionary = {}
var last_appliers: Dictionary = {}
var sparks: Dictionary = {}
var spark_icd: Dictionary = {}
var death_seq := 0

func _init(cb = null) -> void:
	_combat = weakref(cb) if cb != null else null

static func owned(game) -> Array:
	if game != null and game.get("artifacts") != null: return preload("res://scripts/meta/spec_artifacts.gd").ordered(game, game.artifacts.ids())   # F7 UA03/UA07
	if game != null and game.has_meta("test_artifacts"): return game.get_meta("test_artifacts")
	return []

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	return _data

static func has(game, id: String) -> bool:
	return id in owned(game)

static func param(game, id: String, key: String, fallback = null):
	if not has(game, id):
		return fallback
	var v = data().artifacts.get(id, {}).get("params", {}).get(key, fallback)
	if preload("res://scripts/run_v3.gd").active(game):
		var o = preload("res://scripts/v3_artifacts.gd").param_override(id, key)
		if o != null: v = o                                              # run v3 numbers of a kept artifact
	return preload("res://scripts/meta/spec_artifacts.gd").scale(game, owned(game), id, key, v)       # F7 UA05

func duration(value: float) -> float:
	return value * float(param(game, "R02", "status_duration_mult", 1.0))

func status_op(o: Dictionary, ctx: Dictionary) -> Dictionary:
	var mult := float(ctx.get("artifact_status_mult", 1.0))
	if mult == 1.0: return o
	var copy: Dictionary = o.duplicate(true)
	for key in game.spec.coefficients.damage_params:
		if copy.params.has(key): copy.params[key] = float(copy.params[key]) * mult
	if copy.has("echo_canon"):
		copy.echo_canon = status_op(o.echo_canon, ctx)
	return copy

func status_params(o: Dictionary) -> Dictionary:
	if owned(game).is_empty(): return o.params
	var p: Dictionary = o.params.duplicate()
	if p.has("dur"): p.dur = duration(float(p.dur))
	if p.status == "cold":
		p.per_hit = int(p.get("artifact_stacks", int(p.per_hit) * int(param(game, "L02", "chill_cold_mult", 1))))
		p.threshold = int(p.threshold) + int(param(game, "L01", "freeze_threshold_bonus", 0))
	if p.status == "poison": p.max_stacks = int(p.get("max_stacks", 1)) + int(param(game, "L01", "poison_cap_bonus", 0))
	return p

static func real(v: Dictionary) -> int:
	if float(v.get("left", 0.0)) <= 0.0:
		return 0
	var stacks := int(v.get("stacks", v.get("int", 0)))
	if v.get("op", {}).get("params", {}).get("status", "") == "bleed":
		stacks += maxi(0, int(v.get("int", 1)) - 1)
	return stacks

func shared_total(e) -> int:
	var total := 0
	for v in e.st.values(): total += real(v)
	return total

func effective(e, actual: int, cap := 0) -> int:
	if not has(game, "L04") or actual <= 0: return actual
	var total := shared_total(e)
	return mini(cap, total) if cap > 0 else total

func applied(e, o: Dictionary, ctx: Dictionary, before: int) -> void:
	if owned(game).is_empty(): return
	var s: String = o.params.status
	if s == "stun" and e.stun_until > game.now:
		e.set_meta("artifact_stun_source", {"op":o, "tower":int(ctx.tower), "artifact_child":ctx.get("artifact_child",false) or o.params.get("artifact_child",false)})
	var key: String = "%s|t%d|%s" % [s, int(ctx.tower), o.uid] if s in ["burn", "poison", "bleed", "mana_mark"] else s + "|" + str(o.uid)
	if not e.st.has(key): return
	var v: Dictionary = e.st[key]
	v.tower = int(ctx.tower)
	if has(game, "E05") and (v.has("stacks") or v.has("int")):
		last_appliers[str(e.eid) + "|" + s] = int(ctx.tower)
	if o.params.has("artifact_left"): v.left = float(o.params.artifact_left)
	if s == "bleed" and o.params.has("artifact_stacks"): v.int = int(o.params.artifact_stacks)
	if o.params.get("artifact_child", false) or ctx.get("artifact_child", false): v.artifact_child = true
	if s == "poison" and has(game, "L01"):
		var added := maxi(0, int(v.stacks) - before)
		if added > 0 and e.alive:
			var p: Dictionary = data().artifacts.L01.params
			var chill := {"family": "ApplyStatus", "uid": "artifact.chill." + str(o.uid), "depth": 0, "slots": {},
				"params": {"status": "cold", "per_hit": int(p.poison_chill), "threshold": int(p.cold_threshold),
				"freeze": float(p.cold_freeze_s), "artifact_child": bool(v.get("artifact_child", false))}}
			for _i in added:
				if not e.alive: break
				var contact: Dictionary = combat.child_ctx(ctx, int(ctx.gen), float(ctx.power))
				contact.hit_uid = combat.next_hit_uid("artifact.chill", int(e.eid))
				contact.valid_hit_uid = contact.hit_uid
				combat.apply_status(e, chill, contact)
			combat.count("artifact.chill", added)

func expiring(e, key: String, v: Dictionary) -> void:
	if not has(game, "E05") or not e.alive or int(v.get("stacks", v.get("int", 0))) <= 0: return
	var family := key.get_slice("|", 0)
	for other in e.st:
		if other != key and other.get_slice("|", 0) == family and real(e.st[other]) > 0: return
	var guard := str(e.eid) + "|" + family
	var tower := int(last_appliers.get(guard, v.get("tower", -1)))
	var owner = combat.tower_owner(tower)
	if sparks.has(guard) or game.now < float(spark_icd.get(tower, -INF)) or owner == null: return
	sparks[guard] = true
	spark_icd[tower] = game.now + float(param(game, "E05", "spark_icd_s"))
	owner.timer = 0.0
	owner.body_timer = 0.0
	combat.count("artifact.spark")

func hit_bonus(e, ctx: Dictionary) -> float:
	if not has(game, "R07") or not ctx.get("direct_hit", false) or ctx.get("artifact_repeat", false) or int(ctx.gen) != 0 or ctx.get("mini_attack", false): return 1.0
	var tower := int(ctx.tower)
	var previous: Dictionary = hits.get(e.eid, {})
	var bonus := 1.0
	if not previous.is_empty() and previous.tower != tower and game.now - float(previous.time) <= float(param(game, "R07", "shared_target_window_s")) and game.now >= float(hit_icd.get(tower, -INF)):
		bonus += float(param(game, "R07", "shared_target_bonus"))
		hit_icd[tower] = game.now + float(param(game, "R07", "shared_target_icd_s"))
		combat.count("artifact.shared_target")
	hits[e.eid] = {"tower": tower, "time": game.now}
	return bonus

func graft(o: Dictionary, target, ctx: Dictionary) -> void:
	if not o.has("family") or not o.has("params") or int(o.get("depth", 0)) <= 0: return
	if o.params.get("mini", 0) and not combat.minis.can_spawn(int(ctx.tower)): return
	if not has(game, "E02") or ctx.get("artifact_repeat", false) or ctx.budget.get("artifact_repeating", false) or int(ctx.budget.left) <= 0 or int(ctx.gen) >= int(combat.BUD.max_generation_hard): return
	if not ctx.has("artifact_grafts"):
		ctx.artifact_grafts = {}
		ctx.artifact_repeats = []
	var uid := str(o.uid)
	var node := uid.substr(0, uid.rfind(".")) if uid.contains(".") else uid
	if ctx.artifact_grafts.has(node):
		ctx.artifact_grafts[node].ops.append(o)
		return
	var tid := int(ctx.tower)
	var group := {"ops": [o], "target": target,
		"pos": ctx.get("artifact_position", target.tile_pos() if target != null else Vector2.ZERO),
		"ctx": {"tower": tid, "gen": ctx.gen, "power": ctx.power, "element": ctx.get("element", ""), "status_mult": ctx.get("artifact_status_mult",1.0), "child":ctx.get("artifact_child",false)}}
	ctx.artifact_grafts[node] = group
	var owner = combat.tower_owner(tid)
	var n := int(owner.artifact_echo_count) if owner != null else int(echo_counts.get(tid, 0))
	n += 1
	echo_counts[tid] = n
	if owner != null: owner.artifact_echo_count = n
	if n % int(param(game, "E02", "echo_every")) == 0: ctx.artifact_repeats.append(group)

func flush(ctx: Dictionary) -> void:
	if not ctx.has("artifact_repeats") or ctx.budget.get("artifact_repeating", false): return
	while not ctx.artifact_repeats.is_empty():
		var repeat: Dictionary = ctx.artifact_repeats.pop_front()
		if int(ctx.budget.left) <= 0: continue
		var e = repeat.target
		if e != null and (not is_instance_valid(e) or not e.alive): continue
		var c: Dictionary = combat.ctx_new(repeat.ctx.tower, repeat.ctx.gen, ctx.budget, repeat.ctx.power, str(repeat.ctx.get("element", "")))
		c.artifact_repeat = true
		c.artifact_status_mult = repeat.ctx.status_mult
		c.artifact_child = repeat.ctx.child
		combat.count("artifact.echo_seed_repeat")
		ctx.budget.artifact_repeating = true
		combat.run_event(repeat.ops, e, repeat.pos, c)
		ctx.budget.erase("artifact_repeating")

## Grid coordinates use -Z; select the actual successor, never a curve tangent through grass.
func next_path_cell(pos: Vector2) -> Variant:
	var cells: Array = game.map.get("path", [])
	var at := Vector2i(roundi(pos.x), -roundi(pos.y))
	var i := cells.find(at)
	if i < 0 or i + 1 >= cells.size(): return null
	var c: Vector2i = cells[i + 1]
	return Vector2(c.x, -c.y)

func prepare_field(f: Dictionary) -> void:
	if f.get("artifact_prepared", false): return
	f.artifact_prepared = true
	var mult := float(param(game, "R04", "field_duration_mult", 1.0))
	f.left *= mult
	f.dur *= mult

func extend_field(f: Dictionary, budget) -> void:
	if not has(game, "R03") or (f.get("artifact_child", false) and f.kind != "artifact_garden") or f.get("r03_child", false): return
	var pos: Vector2 = f.pos
	for _i in int(param(game, "R03", "field_cells_add")):
		var next = next_path_cell(pos)
		if next == null: return
		var ext: Dictionary = clean_field(f)
		ext.pos = next
		ext.r03_child = true
		combat.add_field(ext, budget)
		combat.count("artifact.field_extend")
		pos = next

func clean_field(f: Dictionary) -> Dictionary:
	var copy: Dictionary = f.duplicate(true)
	for key in ["fid", "members", "reentry", "admitted"]: copy.erase(key)
	return copy

func field_expired(f: Dictionary) -> void:
	if not has(game, "E03") or f.get("artifact_child", false) or int(f.gen) >= int(combat.BUD.max_generation_hard): return
	var next = next_path_cell(f.pos)
	if next == null: return
	var echo := clean_field(f)
	echo.pos = next
	echo.left = float(f.dur) * float(param(game, "E03", "echo_dur_mult"))
	echo.dur = echo.left
	echo.power = float(f.get("power", 1.0)) * float(param(game, "E03", "echo_power_mult"))
	echo.gen = int(f.gen) + 1
	echo.artifact_child = true
	echo.artifact_status_mult = float(f.get("artifact_status_mult", 1.0)) * float(param(game, "E03", "echo_power_mult"))
	echo.next_tick = game.now
	combat.add_field(echo)
	combat.count("artifact.field_echo")

func snapshot(e) -> Array:
	var seen := {}
	var out: Array = []
	for key in e.st:
		var v: Dictionary = e.st[key]
		var family: String = key.get_slice("|", 0)
		if not v.has("op") or family == "trailing" or seen.has(family) or float(v.get("left", 0)) <= 0: continue
		if (v.has("stacks") or v.has("int")) and real(v) <= 0: continue
		seen[family] = true
		out.append({"family": family, "rec": v.duplicate(true)})
	if game.now < e.frozen_until and e.frozen_by != null:
		out.append({"family":"frozen", "rec":{"op":e.frozen_by.duplicate(true), "left":e.frozen_until-game.now,
			"tower":e.frozen_tower, "artifact_child":e.get_meta("artifact_frozen_child",false)}})
	if game.now < e.stun_until and e.has_meta("artifact_stun_source"):
		var stun: Dictionary = e.get_meta("artifact_stun_source").duplicate(true)
		stun.left = e.stun_until-game.now
		out.append({"family":"stun", "rec":stun})
	return out

func death(e, snap: Array, ctx: Dictionary) -> void:
	if snap.is_empty() or ctx.get("artifact_child", false) or snap.any(func(x): return x.rec.get("artifact_child", false)): return
	if int(ctx.gen) >= int(combat.BUD.max_generation_hard) or int(ctx.budget.left) <= 0: return
	death_seq += 1
	var index: int = posmod(int(e.eid) * 1103515245 + death_seq * 12345, 2147483647) % snap.size()
	var pick: Dictionary = snap[index]
	var rec: Dictionary = pick.rec
	var op: Dictionary = rec.op.duplicate(true)
	op.params.artifact_child = true
	op.slots = {} # a copied state never copies its graft event program
	var owner := int(rec.get("tower", ctx.tower))
	if pick.family == "frozen":
		op.params = {"status":"cold", "per_hit":1, "threshold":1, "freeze":float(rec.left) / float(param(game,"R02","status_duration_mult",1.0)), "artifact_child":true}
	if has(game, "L05"):
		var dur := float(param(game, "L05", "garden_dur"))
		var base_r := float(param(game, "L05", "garden_radius"))
		var factors: Vector2 = combat.CombatFields.field_factors(combat, {"tower": owner}, str(op.get("rune", "")), "artifact_garden")
		var radius := base_r * factors.x
		dur *= factors.y
		var seed_op := op.duplicate(true)
		if seed_op.params.has("dur"):
			seed_op.params.dur = float(rec.left) / float(param(game, "R02", "status_duration_mult", 1.0))
		combat.add_field({"pos": e.tile_pos(), "r": radius, "expand": radius, "vis_base_r": base_r, "left": dur, "dur": dur,
			"native": [seed_op], "subs": [], "gen": int(ctx.gen) + 1, "kind": "artifact_garden", "tower": owner,
			"next_tick": game.now, "artifact_child": true}, ctx.budget)
		combat.count("artifact.garden")
	if has(game, "E01") and snap.size() >= 2:
		var excluded := {e.eid: true}
		for candidate in game.enemies:
			if candidate.shield > 0: excluded[candidate.eid] = true
		var target = combat.nearest(e.tile_pos(), excluded, float(param(game, "E01", "mirage_radius")))
		if target == null: return
		var frac := float(param(game, "E01", "mirage_frac"))
		var c: Dictionary = combat.child_ctx(ctx, int(ctx.gen) + 1, 1.0)
		c.tower = owner
		c.artifact_child = true
		ctx.budget.left -= 1
		# apply_status owns R02: transfer remaining time through its inverse, then multiply once.
		op.params.dur = float(rec.left) * frac / float(param(game, "R02", "status_duration_mult", 1.0))
		var stacks := maxi(1, ceili(float(rec.get("stacks", rec.get("int", 1))) * frac))
		op.params.artifact_stacks = stacks
		op.params.artifact_left = float(rec.left) * frac
		if pick.family == "frozen":
			combat.freeze(target, op, float(rec.left) * frac / float(param(game,"R02","status_duration_mult",1.0)), c, false)
		else:
			combat.apply_status(target, op, c, stacks)
		combat.count("artifact.mirage")

func summon_units() -> int:
	return int(param(game, "L03", "summon_units", 1))

func summon_damage() -> float:
	return float(param(game, "L03", "summon_damage_mult", 1.0))

func summon_scale() -> float:
	return float(param(game, "L03", "summon_scale_mult", 1.0))

func tower_damage_mult(ctx: Dictionary) -> float:
	if game == null or game.get("artifacts") == null: return 1.0
	var mult: float = 1.0
	var tid := int(ctx.get("tower", -1))
	if tid >= 0 and has(game, "N25"):
		var owner = combat.tower_owner(tid)
		if owner != null:
			mult *= float(game.artifacts.covenant_damage_mult(owner))
	return mult
