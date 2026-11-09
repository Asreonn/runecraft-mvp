extends RefCounted
## Read-only observer of the game state that turns ongoing states into VFX without any combat hook:
##   * status auras: every visible enemy's active statuses (burn, poison, bleed, charge, cold, slow, wet, lit,
##     blind, shred, mana mark, trailing, support buff, haste, stun) emit a few pooled GPU motes per tick,
##     deduplicated per enemy and capped by priority (quality: 1-3 kinds per enemy); onset accents when a
##     status first appears; nothing is emitted for fogged / off-screen enemies; visuals end with the status
##   * shield bubbles on shielded enemies (removed the frame the shield breaks, with a shatter)
##   * mage haste aura ring, support heal pulses (detected from support_next_at advancing)
##   * enemy spawns (camp exit / champion), castle hits (castle_hp falling)
##   * towers: pre-shot charge anticipation, nova cast rings, trap glyphs and trap triggers
##   * ground-field ambience (embers, bubbles, smoke) for every live field node
## It never writes gameplay state and never consumes the game's RNG.

const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const TowerScript := preload("res://scripts/tower.gd")
const Support := preload("res://scripts/enemy_support.gd")

var vfx
var kit: Kit
var game
var _status_t := 0.0
var _field_t := 0.0
var _castle_hp := -1
var _seen_ids: Dictionary = {}        # eid -> true once the spawn was shown (or skipped)
var _support: Dictionary = {}         # eid -> last support_next_at
var _shields: Dictionary = {}         # eid -> {node, e}
var _auras: Dictionary = {}           # eid -> {node, e}
var _traps: Dictionary = {}           # trap node id -> {pos, el, left}
var _tower_attacks: Dictionary = {}   # tid -> attacks
var _onset: Dictionary = {}           # "eid|kind" -> time shown
var status_emits := 0
var status_last: Dictionary = {}      # eid -> Array of kinds drawn last tick (tests / showcase)


func _init(v, k, g) -> void:
	vfx = v
	kit = k
	game = g


func active() -> bool:
	return kit.cosmetics and game != null and game.get("enemies") != null


## Active status kinds of an enemy, strongest visual priority first.
static func kinds_of(e, now: float) -> Array:
	var out: Dictionary = {}
	for key in e.st:
		var s: String = str(key).get_slice("|", 0)
		var v = e.st[key]
		if v is Dictionary and float(v.get("left", 1.0)) <= 0.0:
			continue
		out[s] = true
	if now < float(e.frozen_until):
		out["frozen"] = true
	if now < float(e.stun_until):
		out["stun"] = true
	if float(e.get("haste") if e.get("haste") != null else 0.0) > 0.0:
		out["haste"] = true
	var list: Array = out.keys().filter(func(s): return not Styles.status(s).is_empty())
	list.sort_custom(func(a, b): return int(Styles.status(a).get("priority", 0)) > int(Styles.status(b).get("priority", 0)))
	return list


func _on_screen(p: Vector3) -> bool:
	var cam = game.get("cam")
	if cam == null or not (cam is Camera3D) or not cam.is_inside_tree():
		return true
	if not cam.is_position_in_frustum(p):
		return false
	return true


func step(dt: float) -> void:
	if not active():
		return
	var now: float = float(game.now)
	_status_t += dt
	var period: float = float(kit.q.get("status_period", 0.12))
	var do_status := _status_t >= period
	if do_status:
		_status_t = 0.0
	var alive_ids := {}
	for e in game.enemies:
		if not is_instance_valid(e) or not e.alive or e.leaked:
			continue
		alive_ids[e.eid] = true
		var vis: bool = e.visible and e.is_inside_tree()
		if not _seen_ids.has(e.eid):
			_seen_ids[e.eid] = true
			if vis and _on_screen(e.global_position):
				var ev: String = "boss_spawn" if e.kind == "boss" else "spawn"
				kit.play(Styles.event(ev), e.global_position + Vector3(0, 0.1, 0), "arcane", {"mode": "target", "b": Kit.body(e.kind), "limit": Kit.limit(e.kind) if ev == "spawn" else 99.0})
		if not vis:
			continue
		_shield(e)
		_support_cast(e, now)
		_aura(e)
		if do_status and _on_screen(e.global_position):
			_statuses(e, now, period)
	# drop records of gone enemies
	for id in _shields.keys():
		if not alive_ids.has(id):
			_drop_shield(id, false)
	for id in _auras.keys():
		if not alive_ids.has(id):
			kit.release(_auras[id].node)
			_auras.erase(id)
	if _seen_ids.size() > 4096:
		for id in _seen_ids.keys():
			if not alive_ids.has(id): _seen_ids.erase(id)
	for id in _support.keys():
		if not alive_ids.has(id): _support.erase(id)
	if _onset.size() > 2048:
		for key in _onset.keys():
			if now - float(_onset[key]) > 2.0: _onset.erase(key)
	_castle()
	_towers(dt)
	_fields(dt)


# ------------------------------------------------------------------ statuses

func _statuses(e, now: float, period: float) -> void:
	var kinds := kinds_of(e, now)
	var shown: Array = []
	var b: float = Kit.body(e.kind)
	var lim: float = Kit.aura_limit(e.kind)
	var hit: Vector3 = vfx.hit_point(e)
	var max_kinds: int = int(kit.q.get("status_kinds", 2))
	for s in kinds:
		var row: Dictionary = Styles.status(s)
		var key := "%d|%s" % [e.eid, s]
		if not _onset.has(key):
			_onset[key] = now
			var el0: String = str(row.get("element", ""))
			if el0 != "":
				kit.play(Styles.layers(el0, "onset"), hit, el0, {"mode": "target", "b": b, "limit": lim, "intensity": 0.8})
		if shown.size() >= max_kinds:
			continue
		shown.append(s)
		var visual: String = str(row.get("visual", ""))
		if visual == "shell":
			# The ice shell node is the frozen visual (vfx.freeze); add a slow frost breath.
			if kit.rng.randf() < 0.5:
				kit.mote(hit + Vector3(kit.rng.randf_range(-0.5, 0.5) * b, -0.2 * b, kit.rng.randf_range(-0.5, 0.5) * b), Vector3(0, 0.06, 0), Vector3.ZERO,
					0.5, b * 0.3, "snow", Styles.color("ice", "hot"), 1.2, false, 0.0, 0.0, 0.3)
				status_emits += 1
			continue
		if visual == "stars":
			for i in 2:
				var a: float = kit.time * 7.0 + float(i) * PI
				var p: Vector3 = e.global_position + Vector3(cos(a) * b * 0.55, b * 1.55, sin(a) * b * 0.55)
				kit.mote(p, Vector3(-sin(a), 0, cos(a)) * b * 2.0, Vector3.ZERO, 0.2, b * 0.38, "star", Color(1.0, 0.88, 0.45), 1.6, false, 0.0, 0.0, 0.6)
				status_emits += 1
			continue
		var el: String = str(row.get("element", "arcane"))
		var st: Dictionary = Styles.element(el).get("status", {})
		if st.is_empty():
			continue
		var rate: float = float(st.get("per_s", 4.0)) * float(row.get("rate", 1.0)) * float(kit.q.get("particles", 1.0)) * kit.lod
		var stacks := 1
		for key2 in e.st:
			if str(key2).begins_with(s + "|"):
				var v = e.st[key2]
				if v is Dictionary:
					stacks = maxi(stacks, int(v.get("stacks", v.get("int", 1))))
		rate *= 1.0 + float(st.get("stack_rate", 0.0)) * float(mini(stacks, 8) - 1)
		var expect: float = rate * period
		var n := int(floor(expect))
		if kit.rng.randf() < expect - float(n):
			n += 1
		var shape: String = str(row.get("shape", st.get("shape", "glow")))
		var c := Styles.color(el, str(st.get("color", "core")))
		var life: float = float(st.get("life", 0.5))
		var size: float = float(st.get("size", 0.3)) * b
		var up: float = float(st.get("up", 0.3)) * b * 2.0
		var grav: float = float(st.get("gravity", 0.0)) * b
		var wob: float = float(st.get("wobble", 0.0)) * b / 0.2
		# Bound the mote's whole life inside the drawn body + margin around the hit point.
		var travel: float = absf(up) * life + 0.5 * absf(grav) * life * life + wob
		var start_r: float = b * 0.55
		var room: float = maxf(0.0, lim - size * 0.5 - start_r * 0.75)
		var k := 1.0 if travel <= room or travel <= 0.0 else room / travel
		for i in n:
			var off: Vector3 = Vector3(kit.rng.randf_range(-1, 1), kit.rng.randf_range(-0.8, 0.6), kit.rng.randf_range(-1, 1)).normalized() * start_r * kit.rng.randf_range(0.3, 0.75)
			kit.mote(hit + off, Vector3(0, up * k, 0), Vector3(0, grav * k, 0), life, size, shape, c, float(st.get("hdr", 1.4)), false, 0.0, wob * k, 0.5)
			status_emits += 1
			kit.extent = maxf(kit.extent, start_r * 0.75 + travel * k + size * 0.5)
	status_last[e.eid] = shown


# ------------------------------------------------------------------ shields, auras, support

func _shield(e) -> void:
	var has := float(e.get("shield") if e.get("shield") != null else 0.0) > 0.0
	var rec = _shields.get(e.eid)
	if has and rec == null:
		var b: float = Kit.body(e.kind)
		var mi: MeshInstance3D = kit.take("sphere", kit.energy_mat("shield", 6, 0.75))
		kit.remove_child(mi)
		e.add_child(mi)
		mi.position = vfx.hit_point(e) - e.global_position
		mi.scale = Vector3.ONE * minf(b * 2.0, Kit.aura_limit(e.kind) * 2.0 - 0.01)
		_shields[e.eid] = {"node": mi, "e": e}
	elif not has and rec != null:
		_drop_shield(e.eid, true)


func _drop_shield(id: int, broke: bool) -> void:
	var rec = _shields.get(id)
	_shields.erase(id)
	if rec == null:
		return
	var e = rec.e
	if broke and is_instance_valid(e) and e.visible:
		kit.play(Styles.layers("shield", "break"), vfx.hit_point(e), "shield", {"mode": "target", "b": Kit.body(e.kind), "limit": Kit.limit(e.kind)})
	kit.release(rec.node)


func shield_hit(e) -> void:
	if not active() or not is_instance_valid(e) or not e.visible:
		return
	kit.play(Styles.layers("shield", "impact"), vfx.hit_point(e), "shield", {"mode": "target", "b": Kit.body(e.kind), "limit": Kit.limit(e.kind), "intensity": 0.7})


func _aura(e) -> void:
	var aura = e.get("aura")
	if not (aura is Dictionary) or aura.is_empty() or str(aura.get("type", "haste")) != "haste":
		return
	if _auras.has(e.eid):
		return
	var r: float = float(aura.get("radius", 3.0)) * 2.0
	var mi: MeshInstance3D = kit.take("plane", kit.aura_mat(Color("#C49CFF"), 0.16, 48.0, 0.0))
	kit.remove_child(mi)
	e.add_child(mi)
	mi.position = Vector3(0, 0.05, 0)
	mi.scale = Vector3(r * 2.0, 1.0, r * 2.0)
	_auras[e.eid] = {"node": mi, "e": e}


func _support_cast(e, now: float) -> void:
	var sup = e.get("support")
	if not (sup is Dictionary) or sup.is_empty():
		return
	var nxt: float = float(e.support_next_at)
	var last = _support.get(e.eid)
	_support[e.eid] = nxt
	if last == null or nxt <= float(last) + 1e-6 or float(last) < 0.0:
		return
	# The pulse just happened: true radius ring + a heal mote on every ally inside it.
	var r: float = float(sup.get("radius", 0.0)) * 2.0
	kit.play(Styles.event("support_cast"), e.global_position, "arcane", {"mode": "world", "R": r})
	for ally in game.enemies:
		if ally == e or not is_instance_valid(ally) or not ally.alive or not ally.visible:
			continue
		if ally.global_position.distance_to(e.global_position) <= r:
			# Poison heal suppression reads as a sickly fizzle instead of the green heal motes.
			var supp: float = Support.heal_suppression(ally)
			var ev2 := "support_suppressed" if supp >= 0.5 else "support_heal"
			kit.play(Styles.event(ev2), vfx.hit_point(ally), "poison" if supp >= 0.5 else "arcane", {"mode": "target", "b": Kit.body(ally.kind), "limit": Kit.limit(ally.kind)})


func _castle() -> void:
	var hp = game.get("castle_hp")
	if hp == null:
		return
	if _castle_hp >= 0 and int(hp) < _castle_hp and game.get("wb") != null:
		kit.play(Styles.event("castle_hit"), game.wb.castle_pos + Vector3(0, 0.9, 0), "physical", {"mode": "world"})
	_castle_hp = int(hp)


# ------------------------------------------------------------------ towers

func _towers(dt: float) -> void:
	var towers = game.get("towers")
	if towers == null:
		return
	var charge: bool = kit.q.get("charge", true)
	for t in towers:
		if not is_instance_valid(t) or t.get("rune") == null:
			continue
		var el: String = str(t.rdef.get("element", "arcane")) if t.get("rdef") is Dictionary else "arcane"
		var glow: Color = Styles.color(el, "core")
		var muzzle: Vector3 = t.global_position + Vector3(0, TowerScript.RUNE_Y, 0)
		# 1) charge-up anticipation in the last 0.22 s before a projectile/beam/meteor shot
		if charge and str(t.kind) in ["projectile", "beam", "meteor"] and t.target != null and float(t.timer) > 0.0 and float(t.timer) < 0.22 and _on_screen(muzzle):
			var ev: Dictionary = Styles.event("charge")
			if kit.rng.randf() < dt * 30.0 * float(kit.q.get("particles", 1.0)):
				var a: float = kit.rng.randf() * TAU
				var rr: float = float(ev.get("radius", 0.35))
				var off: Vector3 = Vector3(cos(a), kit.rng.randf_range(-0.6, 0.6), sin(a)).normalized() * rr
				var life: float = float(ev.get("life", 0.22))
				kit.mote(muzzle + off, -off / life, Vector3.ZERO, life, float(ev.get("size", 0.05)), str(ev.get("shape", "glow")), glow, float(ev.get("hdr", 1.6)), false, 0.0, 0.0, 0.3)
		# 2) nova class: one cast ring at the true (reduced) range per volley
		var attacks := int(t.get("attacks"))
		var last := int(_tower_attacks.get(t.tid, attacks))
		_tower_attacks[t.tid] = attacks
		if attacks > last and t.has_method("class_def") and str(t.class_def().get("shape", "")) == "nova":
			kit.play(Styles.event("cast_ring"), t.global_position, el, {"mode": "world", "R": float(t.range_tiles()) * 2.0, "glow": glow})
		# 3) traps: glyph when laid, burst when sprung (the trap disappears before its life ran out)
		var traps = t.get("traps")
		if traps is Array:
			var live := {}
			for tr in traps:
				if not is_instance_valid(tr.node):
					continue
				var id: int = tr.node.get_instance_id()
				live[id] = true
				if not _traps.has(id):
					kit.play(Styles.event("trap_set"), tr.node.global_position, el, {"mode": "world", "glow": glow})
				_traps[id] = {"pos": tr.node.global_position, "el": el, "left": float(tr.left), "tower": t.tid}
			for id in _traps.keys():
				if int(_traps[id].tower) == int(t.tid) and not live.has(id):
					var rec: Dictionary = _traps[id]
					_traps.erase(id)
					if float(rec.left) > 0.15:
						kit.play(Styles.event("trap_fire"), rec.pos, rec.el, {"mode": "world", "glow": Styles.color(rec.el, "core")})


# ------------------------------------------------------------------ ground fields

func _fields(dt: float) -> void:
	var nodes = vfx.get("field_nodes")
	if not (nodes is Dictionary) or nodes.is_empty():
		return
	for id in nodes:
		var fn: Dictionary = nodes[id]
		if not is_instance_valid(fn.node) or not fn.node.visible:
			continue
		var kind: String = str(fn.f.get("kind", ""))
		var el: String = {"fire_trail": "fire", "fire_field": "fire", "lava_pool": "lava"}.get(kind, "")
		if el == "":
			continue
		var amb: Dictionary = Styles.element(el).get("field", {})
		var root: Node3D = fn.node
		var fade: float = clampf(float(fn.f.get("left", 1.0)) / maxf(float(fn.f.get("dur", 1.0)), 0.01) * 3.0, 0.0, 1.0)
		var expect: float = float(amb.get("per_s", 4.0)) * dt * float(kit.q.get("particles", 1.0)) * kit.lod * fade
		var n := int(floor(expect))
		if kit.rng.randf() < expect - float(n):
			n += 1
		for i in n:
			var a: float = kit.rng.randf() * TAU
			var r: float = sqrt(kit.rng.randf()) * 0.7
			var p: Vector3 = root.global_position + Vector3(cos(a) * r, 0.06, sin(a) * r)
			kit.mote(p, Vector3(0, float(amb.get("up", 0.5)), 0), Vector3.ZERO, float(amb.get("life", 0.5)), float(amb.get("size", 0.08)),
				str(amb.get("shape", "ember")), Styles.color(el, str(amb.get("color", "core"))), 1.5, false, 0.0, 0.02, 0.4)
		if kit.rng.randf() < float(amb.get("soft_per_s", 0.0)) * dt * fade:
			var p2: Vector3 = root.global_position + Vector3(kit.rng.randf_range(-0.4, 0.4), 0.15, kit.rng.randf_range(-0.4, 0.4))
			kit.mote(p2, Vector3(0, 0.35, 0), Vector3.ZERO, 1.1, 0.4, str(amb.get("soft", "smoke")), Styles.color(el, "smoke"), 0.35, true, 0.0, 0.03, 1.8)


func clear() -> void:
	for id in _shields.keys():
		_drop_shield(id, false)
	for id in _auras.keys():
		kit.release(_auras[id].node)
	_auras.clear()
	_traps.clear()
	_seen_ids.clear()
	_support.clear()
	_onset.clear()
