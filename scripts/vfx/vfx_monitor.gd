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
## R9 (GLM r8-4): the haste aura uses the authored arcane palette and owns a turning rune sigil on
## the ground at its TRUE radius; _drop_aura releases both nodes together with the mage.
## It never writes gameplay state and never consumes the game's RNG.

const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const TowerScript := preload("res://scripts/tower.gd")
const Support := preload("res://scripts/enemy_support.gd")
const Waves := preload("res://scripts/vfx/vfx_waves.gd")
const StatusSkin := preload("res://scripts/vfx/status_skin.gd")

var vfx
var kit: Kit
var game
var waves: Waves
var _status_t := 0.0
var _field_t := 0.0
var _castle_hp := -1
var _seen_ids: Dictionary = {}        # eid -> true once the spawn was shown (or skipped)
var _route_samples: Dictionary = {}  # eid -> last observed route progress
var _stream_visits: Dictionary = {}  # sid -> copied visited eids from the last cosmetic observation
var _pending_push: Array = []         # pre-move facade calls resolved after gameplay moves
var route_events: Dictionary = {}   # diagnostic emission evidence keyed by runtime event
var support_contacts: Array = []     # observed pulse contacts, diagnostic only
var _support: Dictionary = {}         # eid -> last support_next_at
var _shields: Dictionary = {}         # eid -> {node, e}
var _auras: Dictionary = {}           # eid -> {node, e}
var _traps: Dictionary = {}           # trap node id -> {pos, el, left}
var _tower_attacks: Dictionary = {}   # tid -> attacks
var _onset: Dictionary = {}           # "eid|kind" -> time shown
var _loops: Dictionary = {}           # "eid|kind" -> attached looping status effect (statuses.<kind>.loop)
var _cue_t: Dictionary = {}           # "eid|kind" -> next periodic status cue (statuses.<kind>.cue flipbook)
var status_emits := 0
var skin: StatusSkin = StatusSkin.new()           # status body shader + screen-constant glyph (Claude 23 Kas)
var status_last: Dictionary = {}      # eid -> Array of kinds drawn last tick (tests / showcase)


func _init(v, k, g) -> void:
	vfx = v
	kit = k
	game = g
	waves = Waves.new(k, g)


func active() -> bool:
	return kit.cosmetics and game != null and game.get("enemies") != null


## R12 (REVIEW_11-6): the cosmetics-off path. The step() gate above would otherwise leave the
## status skin, glyph, halo and loops frozen on every carrier for as long as the front is
## closed; a status that ends meanwhile would leave stale body paint behind. Closing strips
## everything at once; reopening rebuilds ONLY the statuses that are still live (the loop
## pool and _onset records make that cheap), because status_last is forgotten here too.
func cosmetics_off() -> void:
	skin.clear_carriers()
	status_last.clear()
	for key in _loops.keys():
		_release_loop(_loops[key])
	_loops.clear()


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


## Prefer a live runtime record; authored status palettes remain the legacy fallback.
static func status_element(e, kind: String) -> String:
	var best := ""
	var strength := -1.0
	for key in e.st:
		if str(key).get_slice("|", 0) != kind:
			continue
		var rec = e.st[key]
		if not rec is Dictionary or float(rec.get("left", 1.0)) <= 0.0:
			continue
		var el := str(rec.get("element", ""))
		var power := float(rec.get("stacks", rec.get("int", 1)))
		if el != "" and power > strength:
			best = el
			strength = power
	return best if best != "" else str(Styles.status(kind).get("element", "arcane"))


func _on_screen(p: Vector3) -> bool:
	var cam = game.get("cam")
	if cam == null or not (cam is Camera3D) or not cam.is_inside_tree():
		return true
	if not cam.is_position_in_frustum(p):
		return false
	return true


func step(dt: float) -> void:
	waves.step()
	skin.step(kit.time)
	_sample_stream_visits()
	if not active():
		return
	var now: float = float(game.now)
	_status_t += dt
	var period: float = float(kit.q.get("status_period", 0.12))
	var do_status := _status_t >= period
	if do_status:
		_status_t = 0.0
	_resolve_pushes()
	var alive_ids := {}
	for e in game.enemies:
		if not is_instance_valid(e) or not e.alive or e.leaked:
			continue
		alive_ids[e.eid] = true
		_route_samples[e.eid] = float(e.s)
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
		if (do_status or not status_last.has(e.eid) or kinds_of(e, now) != status_last[e.eid]) and _on_screen(e.global_position):
			_statuses(e, now, period)
	for id in _route_samples.keys():
		if not alive_ids.has(id): _route_samples.erase(id)
	# drop records of gone enemies
	for id in _shields.keys():
		if not alive_ids.has(id):
			_drop_shield(id, false)
	for key in _loops.keys():
		if not alive_ids.has(int(str(key).get_slice("|", 0))):
			_release_loop(_loops[key])
			_loops.erase(key)
	for id in _auras.keys():
		if not alive_ids.has(id):
			_drop_aura(id)
	if _seen_ids.size() > 4096:
		for id in _seen_ids.keys():
			if not alive_ids.has(id): _seen_ids.erase(id)
	for id in _support.keys():
		if not alive_ids.has(id): _support.erase(id)
	if _cue_t.size() > 2048:
		for key in _cue_t.keys():
			if kit.time - float(_cue_t[key]) > 3.0: _cue_t.erase(key)
	if _onset.size() > 2048:
		for key in _onset.keys():
			if now - float(_onset[key]) > 2.0: _onset.erase(key)
	_castle()
	_towers(dt)
	_fields(dt)


## Presentation samples only: no navigation, damage or gameplay clocks are written.
func watch_push(actor) -> void:
	_pending_push.append({"actor": actor, "s": float(actor.s)})


func _resolve_pushes() -> void:
	for rec in _pending_push:
		var actor = rec.actor
		if is_instance_valid(actor) and actor.visible:
			_play_route(Styles.layers("water", "push"), actor, float(rec.s), float(actor.s), "water")
	_pending_push.clear()


func _play_route(layers: Array, actor, start: float, finish: float, el: String) -> void:
	if actor.path == null or absf(finish - start) < 0.00001: return
	var points: Array = []
	var count: int = mini(48, maxi(2, ceili(absf(finish - start) / 0.08)))
	for i in range(count + 1):
		var along: float = lerpf(start, finish, float(i) / float(count))
		var point: Vector3 = actor.navigation.position_at(along, actor.lateral_offset) if actor.navigation != null else actor.path.sample_baked(clampf(along * 2.0, 0.0, actor.path.get_baked_length()))
		points.append(point)
	kit.play(layers, points[0], el, {"mode": "world", "points": points})


## Copy, never alias gameplay's visited dictionaries. Sampling also drops expired
## streams, including while cosmetics are disabled or no enemy can be drawn.
func _sample_stream_visits() -> void:
	var live := {}
	if game != null and game.get("combat") != null:
		for stream in game.combat.route_streams:
			live[int(stream.sid)] = stream.visited.duplicate()
	_stream_visits = live


func route_event(event_name: String, at: Vector3, el: String) -> void:
	var before: int = kit.total_emits()
	for actor in game.enemies:
		if not is_instance_valid(actor) or not actor.alive or not actor.visible: continue
		if actor.world_pos().distance_squared_to(at) > 0.000001: continue
		if event_name == "route_gather":
			# An immediate event updates its sample too, so successive gathers do not
			# reuse the old origin. No direction is invented before the first sample.
			var start: float = float(_route_samples.get(actor.eid, actor.s))
			_play_route(Styles.event(event_name), actor, start, float(actor.s), el)
			_route_samples[actor.eid] = float(actor.s)
		else:
			# Gameplay marks this visit immediately before its synchronous callback.
			# Older streams may still contain the same eid, so only a new (sid, eid)
			# pair identifies the current contact and its authoritative direction.
			for stream in game.combat.route_streams:
				var observed: Dictionary = _stream_visits.get(int(stream.sid), {})
				var seed: int = int(stream.get("ctx", {}).get("route_seed_eid", -1))
				if stream.visited.has(actor.eid) and not observed.has(actor.eid) and actor.eid != seed and str(stream.route_id) == (str(actor.route_id) if str(actor.route_id) != "" else str(actor.path.get_instance_id())):
					var direction: float = float(stream.direction)
					_play_route(Styles.event(event_name), actor, float(actor.s) - direction * 0.3, float(actor.s) + direction * 0.3, el)
					break
		var emitted: int = kit.total_emits() - before
		if emitted > 0: route_events[event_name] = {"emitted": emitted, "age": game.now, "eid": actor.eid}
		break
	# Even an invisible or unmatched callback consumes its visit observation, so
	# an old skipped contact cannot supply the direction of a later visible one.
	_sample_stream_visits()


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
			var el0: String = status_element(e, s)
			if el0 != "":
				kit.play(Styles.layers(el0, "onset"), hit, el0, {"mode": "target", "b": b, "limit": lim, "intensity": 0.8})
		if shown.size() >= max_kinds:
			continue
		shown.append(s)
		# State loop (user 22 Nov: show the function): the status is drawn ON the enemy for its whole duration —
		# burning = real fire on the body, charged = a crackling ball, poisoned = a toxic cloud, marked = a ground sigil.
		var lp = row.get("loop", {})
		if lp is Dictionary and not lp.is_empty() and kit.packfx != null:
			if not _loops.has(key) or not is_instance_valid(_loops[key]):
				if _loops.size() < int(kit.q.get("status_loops", 48)):
					var el_l: String = status_element(e, s) if str(lp.get("el", "")) == "" else str(lp.el)
					var local := Vector3(0, b * float(lp.get("up", 0.5)), 0) if not bool(lp.get("ground", false)) else Vector3(0, 0.03, 0)
					var n = _flip_loop(e, el_l, b, local, lp) if lp.has("tex") or lp.has("cards") else kit.packfx.attach_loop(str(lp.fx), e, el_l, b * float(lp.get("size", 0.6)), local, lp)
					if n != null:
						_loops[key] = n
			status_emits += 1
			continue
		# compact periodic cue (toon flipbook) so an ongoing status stays readable on the enemy itself
		var cue = row.get("cue", {})
		if cue is Dictionary and not cue.is_empty() and kit.time >= float(_cue_t.get(key, -1.0)):
			# scheduled on the VFX clock (game-speed aware, keeps running while the sim is paused / in the showcase)
			_cue_t[key] = kit.time + float(cue.get("every", 1.0)) * kit.rng.randf_range(0.85, 1.15)
			kit.play([cue], hit + Vector3(0, b * float(cue.get("up", 0.0)), 0), status_element(e, s), {"mode": "target", "b": b, "limit": lim, "intensity": 0.75})
			status_emits += 1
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
		var el: String = status_element(e, s)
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
	if not e.has_meta("st_skin_bounds"):
		e.set_meta("st_skin_bounds", status_model_bounds(e))
	skin.apply(e, kinds, func(s): return status_element(e, s), e.get_meta("st_skin_bounds"))
	# statuses that ended (or dropped out of the shown set) give their loop back to the pool
	for key in _loops.keys():
		if str(key).begins_with(str(e.eid) + "|") and not shown.has(str(key).get_slice("|", 1)):
			_release_loop(_loops[key])
			_loops.erase(key)


## Flipbook status loop: `n` looping toon cards (e.g. tapered flames climbing the body, drops, sparks) held by a small
## root on the enemy; the cards play on their own clock (loop_fps) and face the camera.
## Local bounds from the actual approved model, including its import scale.
## Unconfigured headless enemies have no model and use a documented fallback.
static func status_model_bounds(e) -> Vector2:
	var lo := INF
	var hi := -INF
	if e.get("model") != null:
		for node in e.model.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = node.get_aabb()
			var xf: Transform3D = e.global_transform.affine_inverse() * node.global_transform
			for i in 8:
				var y: float = (xf * box.get_endpoint(i)).y
				lo = minf(lo, y)
				hi = maxf(hi, y)
	if not is_finite(lo) or hi - lo < .05:
		return Vector2(0., Kit.body(e.kind) * 2.)
	return Vector2(lo, hi)


func _flip_loop(e, el: String, b: float, local: Vector3, lp: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "StatusLoop"
	e.add_child(root)
	if not lp.has("cards"):
		# Legacy loop recipe support; authored round 8 loops use model dimensions.
		root.position = local
	var bounds := status_model_bounds(e)
	var h: float = bounds.y - bounds.x
	var cards: Array = lp.get("cards", [{"tex": lp.get("tex", "flames"), "height":1.5, "width":.85, "center":.85}])
	root.set_meta("model_height", h)
	for row in cards:
		var mat: ShaderMaterial = kit.flip_mat(str(row.tex), el, true, 1.0,
			bool(row.get("ground", false)), str(lp.get("tone", "duo")), 1., float(lp.get("fps", 10.)))
		var n := maxi(1, int(row.get("n", 1)))
		for i in n:
			var card: MeshInstance3D = kit.take("quad", mat)
			kit.remove_child(card)
			root.add_child(card)
			var angle := TAU * float(i) / float(n)
			var spread: float = h * float(row.get("spread", .0))
			card.position = Vector3(cos(angle) * spread, bounds.x + h * float(row.get("center", .85)), sin(angle) * spread)
			card.scale = Vector3(h * float(row.get("width", .85)), h * float(row.get("height", 1.5)), 1.)
			if bool(row.get("ground", false)):
				card.basis = Basis(Vector3.RIGHT, -PI * .5).scaled_local(card.scale)
			card.set_instance_shader_parameter("fade", 1.)
			card.set_instance_shader_parameter("roll", float(row.get("roll", 0.)))
			card.set_instance_shader_parameter("mirror", 1. if i % 2 == 0 else -1.)
			card.set_instance_shader_parameter("loop_phase", float(i) / float(n) + (.5 if float(row.get("center", .0)) > 1. else .0))
			card.set_instance_shader_parameter("loop_first", float(row.get("first", 0)))
			card.set_instance_shader_parameter("loop_last", float(row.get("last", -1)))
			var crop: Array = row.get("crop", [0.,0.,1.,1.])
			card.set_instance_shader_parameter("uv_crop", Vector4(crop[0], crop[1], crop[2], crop[3]))
	var native: Dictionary = lp.get("pack", {})
	if not native.is_empty():
		kit.packfx.attach_loop(str(native.fx), root, el, h * float(native.get("radius_height", .4)), Vector3(0, bounds.x + h * .6, 0), native)
	# R11 (REVIEW_10-1): `orbit` turns the whole root around the enemy's axis, so head
	# cards with a spread genuinely circle (stun stars) instead of spinning in place.
	if vfx != null and lp.has("orbit"):
		vfx.fx.append({"node": root, "age": 0.0, "life": INF, "kind": "orbit", "speed": float(lp.get("orbit", 1.0))})
	return root


func _release_loop(n) -> void:
	if n == null or not is_instance_valid(n):
		return
	# drop any held fx record driving this root before the pool takes the children back
	if vfx != null:
		for fr in vfx.fx.duplicate():
			if fr.get("node", null) == n:
				vfx.fx.erase(fr)
	if n.has_meta("loop_key"):
		kit.packfx.release_loop(n)
		return
	for card in n.get_children():
		if card.has_meta("loop_key"):
			kit.packfx.release_loop(card)
		else:
			kit.release(card)          # back to the kit pool (release re-parents it)
	n.queue_free()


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
		kit.play(Styles.layers("shield", "break"), vfx.hit_point(e), "shield", {"mode": "target", "b": Kit.body(e.kind), "limit": Kit.aura_limit(e.kind)})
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
	# Haste is authored arcane (status_recipes): the teal palette, never a fixed purple literal (GLM r8-4),
	# and the aura now has an inside action: the pack rune sigil turning on the ground at the TRUE radius.
	var el := str(aura.get("element", "arcane"))
	var mi: MeshInstance3D = kit.take("plane", kit.aura_mat(Styles.color(el, "core"), 0.16, 48.0, 0.08))
	kit.remove_child(mi)
	e.add_child(mi)
	mi.position = Vector3(0, 0.05, 0)
	mi.scale = Vector3(r * 2.0, 1.0, r * 2.0)
	var sigil: MeshInstance3D = kit.take("quad", kit.flip_mat("rune_ring", el, true, 1.0, true, "duo", 0.85, 9.0))
	kit.remove_child(sigil)
	e.add_child(sigil)
	sigil.basis = Basis(Vector3.RIGHT, -PI * 0.5).scaled_local(Vector3.ONE * r * 2.0)
	sigil.position = Vector3(0, 0.035, 0)
	sigil.set_instance_shader_parameter("fade", 1.0)
	var roll0: float = kit.rng.randf() * TAU
	sigil.set_instance_shader_parameter("roll", roll0)
	sigil.set_instance_shader_parameter("mirror", 1.0)
	vfx.fx.append({"node": sigil, "age": 0.0, "life": INF, "kind": "loop_flip", "roll0": roll0, "spin": 0.9})
	_auras[e.eid] = {"node": mi, "sigil": sigil, "e": e}


func _drop_aura(id: int) -> void:
	var rec = _auras.get(id)
	if rec == null:
		return
	_auras.erase(id)
	kit.release(rec.node)
	for f in vfx.fx.duplicate():
		if f.node == rec.sigil:
			vfx.fx.erase(f)
			kit.release(f.node)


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
	kit.play(Styles.event("support_cast"), e.global_position, "arcane", {"mode": "area", "R": r})
	support_contacts.clear()
	for ally in game.enemies:
		if ally == e or not is_instance_valid(ally) or not ally.alive or ally.leaked or not ally.visible:
			continue
		if ally.world_pos().distance_squared_to(e.world_pos()) <= r * r + 1e-9:
			# Poison heal suppression reads as a sickly fizzle instead of the green heal motes.
			var supp: float = Support.heal_suppression(ally, now)
			var ev2 := "support_suppressed" if supp >= 0.5 else "support_heal"
			var before: int = kit.total_emits()
			kit.play(Styles.event(ev2), vfx.hit_point(ally), "poison" if supp >= 0.5 else "arcane", {"mode": "target", "b": Kit.body(ally.kind), "limit": Kit.limit(ally.kind)})
			support_contacts.append({"eid": ally.eid, "event": ev2, "distance": ally.world_pos().distance_to(e.world_pos()), "radius": r,
				"emitted": kit.total_emits() - before, "at": now})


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
			# A short pre-play of the cast scene at the rune muzzle (<= 0.22 s window,
			# probability-gated so a pooled instance never floods the shot cadence).
			if kit.rng.randf() < dt * 12.0 * float(kit.q.get("particles", 1.0)):
				kit.play(Styles.event("charge"), muzzle, el, {"mode": "target", "b": .3, "limit": .5, "intensity": .8, "glow": glow})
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
		var el: String = str(fn.f.get("element", {"fire_trail": "fire", "fire_field": "fire", "lava_pool": "lava"}.get(kind, "")))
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
			if fn.f.has("route_flow"):
				p = game.path_point(float(fn.f.anchor_s) + kit.rng.randf_range(-float(fn.f.route_radius), float(fn.f.route_radius))) + Vector3(0, 0.06, 0)
			kit.mote(p, Vector3(0, float(amb.get("up", 0.5)), 0), Vector3.ZERO, float(amb.get("life", 0.5)), float(amb.get("size", 0.08)),
				str(amb.get("shape", "ember")), Styles.color(el, str(amb.get("color", "core"))), 1.5, false, 0.0, 0.02, 0.4)
		if kit.rng.randf() < float(amb.get("soft_per_s", 0.0)) * dt * fade:
			var p2: Vector3 = root.global_position + Vector3(kit.rng.randf_range(-0.4, 0.4), 0.15, kit.rng.randf_range(-0.4, 0.4))
			if fn.f.has("route_flow"):
				p2 = game.path_point(float(fn.f.anchor_s) + kit.rng.randf_range(-float(fn.f.route_radius), float(fn.f.route_radius))) + Vector3(0, 0.15, 0)
			kit.mote(p2, Vector3(0, 0.35, 0), Vector3.ZERO, 1.1, 0.4, str(amb.get("soft", "smoke")), Styles.color(el, "smoke"), 0.35, true, 0.0, 0.03, 1.8)


func clear() -> void:
	cosmetics_off()
	route_events.clear()
	_route_samples.clear()
	_stream_visits.clear()
	_pending_push.clear()
	support_contacts.clear()
	waves.clear()
	for id in _shields.keys():
		_drop_shield(id, false)
	for id in _auras.keys():
		_drop_aura(id)
	_auras.clear()
	_traps.clear()
	_seen_ids.clear()
	_support.clear()
	_onset.clear()
	_cue_t.clear()
	for key in _loops.keys():
		_release_loop(_loops[key])
	_loops.clear()
