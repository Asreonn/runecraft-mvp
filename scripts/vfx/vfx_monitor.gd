extends RefCounted
## Read-only observation of combat, body states, routes and towers.
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const TowerScript := preload("res://scripts/tower.gd")
const Support := preload("res://scripts/enemy_support.gd")
const Waves := preload("res://scripts/vfx/vfx_waves.gd")
const StatusSkin := preload("res://scripts/vfx/status_skin.gd")

var vfx
var kit: Kit
var game
var waves: Waves
var _generation := 0
var _trap_generation := 0
var _expired: Array = []
var _charging := {}
var _status_t := 0.0
var _castle_hp := -1
var _seen_ids: Dictionary = {}        # eid -> last observation generation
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
var status_emits := 0
var skin: StatusSkin = StatusSkin.new()           # status body shader + overhead status badges (Claude 23/26 Kas)
var status_last: Dictionary = {}      # eid -> Array of kinds drawn last tick (tests / showcase)


func _init(v, k, g) -> void:
	vfx = v
	kit = k
	game = g
	_castle_hp = int(g.castle_hp)
	waves = Waves.new(k, g)


func active() -> bool:
	return kit.cosmetics and game != null and game.get("enemies") != null


func cosmetics_off() -> void:
	skin.clear_carriers()
	status_last.clear()
	for id in _shields.keys(): _drop_shield(id)
	for id in _auras.keys(): _drop_aura(id)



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
	if out.is_empty():
		return []
	var list: Array = []
	for s in out:
		if not Styles.status(s).is_empty():
			list.append(s)
	if list.size() > 1:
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
	var cam = game.get("cam") if game != null else null
	if cam != null and cam is Camera3D:
		skin.set_zoom(cam.size, game.get("selected_enemy"))
	_sample_stream_visits()
	observe_castle()
	if not active():
		return
	var now: float = float(game.now)
	_status_t += dt
	var period: float = float(kit.q.get("status_period", 0.12))
	var do_status := _status_t >= period
	if do_status:
		_status_t = 0.0
	_resolve_pushes()
	_generation += 1
	for e in game.enemies:
		if not is_instance_valid(e) or not e.alive or e.leaked:
			continue
		_route_samples[e.eid] = float(e.s)
		var vis: bool = e.visible and e.is_inside_tree()
		if not _seen_ids.has(e.eid):
			if vis and _on_screen(e.global_position):
				vfx.spawn_appear(e.global_position, "arcane", e.kind == "boss", e.kind)
		_seen_ids[e.eid] = _generation
		if not vis:
			continue
		_shield(e)
		_support_cast(e, now)
		_aura(e)
		if (do_status or not status_last.has(e.eid) or (e.st.is_empty() and not status_last[e.eid].is_empty())) and _on_screen(e.global_position):
			_statuses(e, now, period)
	for id in _seen_ids:
		if _seen_ids[id]!=_generation: _expired.append(id)
	for id in _expired:
		_route_samples.erase(id)
		status_last.erase(id)
		_seen_ids.erase(id)
		_support.erase(id)
		_drop_shield(id)
		_drop_aura(id)
	_expired.clear()
	_towers(dt)


## Presentation samples only: no navigation, damage or gameplay clocks are written.
func watch_push(actor) -> void:
	_pending_push.append({"actor": actor, "s": float(actor.s)})


func _resolve_pushes() -> void:
	for rec in _pending_push:
		var actor = rec.actor
		if is_instance_valid(actor) and actor.visible:
			_play_route("push", actor, float(rec.s), float(actor.s), "water")
	_pending_push.clear()


func _play_route(_kind: String, actor, start: float, finish: float, el: String, mask := 0) -> void:
	if actor.path == null or absf(finish - start) < 0.00001: return
	var points: Array = []
	var count: int = mini(48, maxi(2, ceili(absf(finish - start) / 0.08)))
	for i in range(count + 1):
		var along: float = lerpf(start, finish, float(i) / float(count))
		var point: Vector3 = actor.navigation.position_at(along, actor.lateral_offset) if actor.navigation != null else actor.path.sample_baked(clampf(along * 2.0, 0.0, actor.path.get_baked_length()))
		points.append(point)
	kit.follow(points,el,vfx._seam(el,mask))


## Copy, never alias gameplay's visited dictionaries. Sampling also drops expired
## streams, including while cosmetics are disabled or no enemy can be drawn.
func _sample_stream_visits() -> void:
	if game == null or game.get("combat") == null or game.combat.route_streams.is_empty():
		if not _stream_visits.is_empty():
			_stream_visits.clear()
		return
	var live := {}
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
			_play_route(event_name, actor, start, float(actor.s), el)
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
					_play_route(event_name, actor, float(actor.s) - direction * 0.3, float(actor.s) + direction * 0.3, el, vfx.palette.carrier(stream))
					break
		var emitted: int = kit.total_emits() - before
		if emitted > 0: route_events[event_name] = {"emitted": emitted, "age": game.now, "eid": actor.eid}
		break
	# Even an invisible or unmatched callback consumes its visit observation, so
	# an old skipped contact cannot supply the direction of a later visible one.
	_sample_stream_visits()


func _statuses(e, now: float, _period: float, precomputed_kinds = null) -> void:
	var kinds: Array = kinds_of(e,now) if precomputed_kinds==null else precomputed_kinds
	if kinds.is_empty() and status_last.has(e.eid) and status_last[e.eid].is_empty(): return
	var shown := kinds.slice(0,int(kit.q.status_kinds))
	var previous: Array = status_last.get(e.eid,[])
	var bounds := status_model_bounds(e)
	var lim := Kit.aura_limit(e.kind)
	for kind in shown:
		var el := status_element(e,kind)
		if not previous.has(kind):
			kit.play("onset",vfx.hit_point(e),el,{"limit":lim})
		elif int(kit.time*10+e.eid)%5==0:
			kit.stroke("gem",Vector3.UP*bounds.y,Styles.color(el,"core"),minf(0.12,lim*0.35),0.19,Kit.UP,0,lim*0.44,kit.time,e)
		status_emits += 1
	status_last[e.eid] = shown
	skin.time = kit.time
	var top := StatusSkin.top_status(kinds)
	var mask := 0
	if top!="":
		for key in e.st:
			if str(key).get_slice("|",0)!=top: continue
			var row = e.st[key]
			if row is Dictionary and row.get("op") is Dictionary and row.get("left",1.0)>0:
				mask |= vfx.palette.branch(row.op)
	var seam: Color = vfx.palette.accent(status_element(e,top),mask) if mask else Color.TRANSPARENT
	skin.apply(e,kinds,func(s): return status_element(e,s),bounds,now,seam)


static func status_model_bounds(e) -> Vector2:
	# Prefer rest-pose bounds computed at setup time so walk bob/lean/flinch never shifts status anchors.
	var cached = e.get("model_bounds")
	if cached is Vector2 and cached.y - cached.x >= 0.05:
		return cached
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
		return EnemyScript.bounds_of(e)
	return Vector2(lo, hi)


func _shield(e) -> void:
	var has := float(e.get("shield") if e.get("shield") != null else 0.0) > 0.0
	var rec = _shields.get(e.eid)
	if has and rec == null:
		var b: float = Kit.body(e.kind)
		var bounds := status_model_bounds(e)
		var mi := kit.attach(e,"swirl","shield",Vector3.UP*(bounds.x+0.07),Vector3(b,bounds.y-bounds.x,b))
		_shields[e.eid] = {"node":mi,"e":e}
	elif not has and rec != null:
		# Scripted previews can drain a shield without delivering a combat hit.
		if not e.shield_broken:
			vfx.shield_break(e)
		_drop_shield(e.eid)


func _drop_shield(id: int) -> void:
	var rec = _shields.get(id)
	_shields.erase(id)
	if rec == null:
		return
	kit.release(rec.node)


func shield_hit(e) -> void:
	if not active() or not is_instance_valid(e) or not e.visible:
		return
	kit.play("impact", vfx.hit_point(e), "shield", {"mode": "target", "b": Kit.body(e.kind), "limit": Kit.limit(e.kind), "intensity": 0.7})


func _aura(e) -> void:
	var aura = e.get("aura")
	if not (aura is Dictionary) or aura.is_empty() or str(aura.get("type", "haste")) != "haste":
		return
	if _auras.has(e.eid):
		return
	game.audio.play("enemy.mage_haste", e.global_position)
	var r: float = float(aura.get("radius", 3.0)) * 2.0
	var el := str(aura.get("element","arcane"))
	var mi := kit.attach(e,"rim",el,Vector3.UP*0.05,Vector3(r,0.45,r))
	_auras[e.eid] = {"node":mi,"e":e}


func _drop_aura(id: int) -> void:
	if _auras.has(id):
		kit.release(_auras[id].node)
		_auras.erase(id)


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
	kit.play("support_cast", e.global_position, "arcane", {"mode": "area", "R": r})
	support_contacts.clear()
	for ally in game.enemies:
		if ally == e or not is_instance_valid(ally) or not ally.alive or ally.leaked or not ally.visible:
			continue
		if ally.world_pos().distance_squared_to(e.world_pos()) <= r * r + 1e-9:
			# Poison heal suppression reads as a sickly fizzle instead of the green heal motes.
			var supp: float = Support.heal_suppression(ally, now)
			var ev2 := "support_suppressed" if supp >= 0.5 else "support_heal"
			if ev2 == "support_heal":
				game.audio.play("enemy.support_heal", vfx.hit_point(ally))
			var before: int = kit.total_emits()
			kit.play(ev2, vfx.hit_point(ally), "poison" if supp >= 0.5 else "arcane", {"mode": "target", "b": Kit.body(ally.kind), "limit": Kit.limit(ally.kind)})
			support_contacts.append({"eid": ally.eid, "event": ev2, "distance": ally.world_pos().distance_to(e.world_pos()), "radius": r,
				"emitted": kit.total_emits() - before, "at": now})


func observe_castle() -> void:
	var hp = game.get("castle_hp")
	if hp == null:
		return
	if _castle_hp >= 0 and int(hp) < _castle_hp and game.get("wb") != null:
		game.audio.play("castle.hit", game.wb.castle_pos)
		if active():
			kit.play("castle_hit", game.wb.castle_pos + Vector3(0, 0.9, 0), "physical", {"mode": "world"})
	_castle_hp = int(hp)


# ------------------------------------------------------------------ towers

func _towers(_dt: float) -> void:
	_trap_generation += 1
	var towers = game.get("towers")
	if towers == null:
		return
	var charge: bool = kit.q.get("charge", true)
	for t in towers:
		if not is_instance_valid(t) or t.get("rune") == null:
			continue
		var el: String = str(t.rdef.get("element", "arcane")) if t.get("rdef") is Dictionary else "arcane"
		# The first observation inside a charge window starts a single pinch.
		if charge and t.kind in ["projectile","beam","meteor"] and t.target!=null and 0.0<t.timer and t.timer<0.22:
			if not _charging.has(t.tid):
				_charging[t.tid] = true
				var muzzle: Vector3 = t.global_position + Vector3.UP*t.orbit.position.y
				if _on_screen(muzzle): kit.play("charge",muzzle,el)
		else: _charging.erase(t.tid)
		# 2) nova class: one cast ring at the true (reduced) range per volley
		var attacks := int(t.get("attacks"))
		var last := int(_tower_attacks.get(t.tid, attacks))
		_tower_attacks[t.tid] = attacks
		if attacks > last and t.has_method("class_def") and str(t.class_def().get("shape", "")) == "nova":
			kit.play("cast_ring", t.global_position, el, {"mode": "world", "R": float(t.range_tiles()) * 2.0})
		# 3) traps: glyph when laid, burst when sprung (the trap disappears before its life ran out)
		var traps = t.get("traps")
		if not traps is Array: continue
		for tr in traps:
			if not is_instance_valid(tr.node): continue
			var id: int = tr.node.get_instance_id()
			if not _traps.has(id):
				kit.play("trap_set",tr.node.global_position,el)
				_traps[id] = {"el":el}
			var rec: Dictionary = _traps[id]
			rec.pos = tr.node.global_position
			rec.left = float(tr.left)
			rec.generation = _trap_generation
	for id in _traps:
		if _traps[id].generation != _trap_generation: _expired.append(id)
	for id in _expired:
		var rec: Dictionary = _traps[id]
		_traps.erase(id)
		if rec.left>0.15: kit.play("trap_fire",rec.pos,rec.el)
	_expired.clear()


func clear() -> void:
	cosmetics_off()
	route_events.clear()
	_route_samples.clear()
	_stream_visits.clear()
	_pending_push.clear()
	support_contacts.clear()
	waves.clear()
	for id in _shields.keys():
		_drop_shield(id)
	for id in _auras.keys():
		_drop_aura(id)
	_auras.clear()
	_charging.clear()
	_tower_attacks.clear()
	_traps.clear()
	_seen_ids.clear()
	_support.clear()
