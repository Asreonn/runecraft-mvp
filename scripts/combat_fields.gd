extends RefCounted
## Stateless ground-field lifecycle, cell merging and periodic tick execution extracted from scripts/combat.gd.
## Operates directly on `cb.fields` so callers/tests reading `combat.fields` share the exact array with zero RefCounted cycles.

const CombatRoutes := preload("res://scripts/combat_routes.gd")
const SpecTowers := preload("res://scripts/meta/spec_towers.gd")
const SpecCombat := preload("res://scripts/meta/spec_combat.gd")
const V3Artifacts := preload("res://scripts/v3_artifacts.gd")
const V3Terrain := preload("res://scripts/v3_terrain.gd")

const STRIP_POINT_STEP := 0.18


## Fields are grid cells: a field covers exactly the cell it was created in (tile_pos space,
## cell centres are integer coordinates). Same kind + same tower on the same cell refreshes instead of stacking.
static func cellv(p: Vector2) -> Vector2:
	return Vector2(roundf(p.x), roundf(p.y))


static func _seg_dist_sq(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 <= 1e-8:
		return p.distance_squared_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_squared_to(a + ab * t)


static func _sync_strip_bounds(f: Dictionary) -> void:
	var pts: Array = f.get("points", [])
	var r: float = float(f.get("r", 0.5))
	if pts.is_empty():
		var p: Vector2 = f.get("pos", Vector2.ZERO)
		f["aabb_min"] = p - Vector2(r, r)
		f["aabb_max"] = p + Vector2(r, r)
		return
	var p0: Vector2 = pts[0].pos
	var lo := p0
	var hi := p0
	for i in range(1, pts.size()):
		var pt: Vector2 = pts[i].pos
		lo.x = minf(lo.x, pt.x)
		lo.y = minf(lo.y, pt.y)
		hi.x = maxf(hi.x, pt.x)
		hi.y = maxf(hi.y, pt.y)
	f["aabb_min"] = lo - Vector2(r, r)
	f["aabb_max"] = hi + Vector2(r, r)
	f["pos"] = cellv(pts[-1].pos)


static func point_in_strip(f: Dictionary, tp: Vector2) -> bool:
	var pts: Array = f.get("points", [])
	if pts.is_empty():
		return false
	var lo: Vector2 = f.get("aabb_min", Vector2(-INF, -INF))
	var hi: Vector2 = f.get("aabb_max", Vector2(INF, INF))
	if tp.x < lo.x or tp.x > hi.x or tp.y < lo.y or tp.y > hi.y:
		return false
	var r_sq := float(f.r) * float(f.r)
	if pts.size() == 1:
		return tp.distance_squared_to(pts[0].pos) <= r_sq
	for i in range(pts.size() - 1):
		if _seg_dist_sq(tp, pts[i].pos, pts[i + 1].pos) <= r_sq:
			return true
	return false


static func inside_field(f: Dictionary, e) -> bool:
	if f.has("route_flow"):
		return CombatRoutes.inside(f, e)
	if bool(f.get("strip", false)):
		return point_in_strip(f, e.tile_pos())
	var tp: Vector2 = e.tile_pos()
	return cellv(tp) == f.pos or (float(f.get("expand", 0.0)) > 0.0 and tp.distance_squared_to(f.pos) <= float(f.r) * float(f.r))


## Append or refresh a point on a continuous trail strip (one strip field per status instance).
static func drop_strip(cb, strip_key: String, pos: Vector2, r: float, dur: float, template: Dictionary, event_budget = null) -> Dictionary:
	var now: float = cb.game.now
	for x in cb.fields:
		if bool(x.get("strip", false)) and str(x.get("strip_key", "")) == strip_key:
			var raw_dur := maxf(0.001, float(x.get("raw_dur", dur)))
			var eff_dur := dur * (float(x.get("prepared_dur", x.dur)) / raw_dur) * V3Terrain.field_duration_mult(cb.game, cellv(pos))
			var pts: Array = x.points
			if pts.is_empty() or (pts[-1].pos as Vector2).distance_to(pos) >= STRIP_POINT_STEP:
				pts.append({"pos": pos, "t": now, "exp": now + eff_dur})
			else:
				pts[-1]["exp"] = maxf(float(pts[-1].exp), now + eff_dur)
				pts[-1]["t"] = now
			if r > float(x.r):
				x.r = r
				x["base_r"] = maxf(float(x.get("base_r", r)), r)
				x.expand = maxf(float(x.get("expand", r)), r)
			x.left = maxf(float(x.left), eff_dur)
			x.dur = maxf(float(x.dur), eff_dur)
			_sync_strip_bounds(x)
			return x
	var f := template.duplicate(false)
	f["strip"] = true
	f["strip_key"] = strip_key
	f["pos"] = cellv(pos)
	f["r"] = r
	f["base_r"] = r
	f["expand"] = maxf(r, float(f.get("expand", 0.0)))
	f["left"] = dur
	f["dur"] = dur
	f["raw_dur"] = dur
	f["points"] = [{"pos": pos, "t": now, "exp": now + dur}]
	add_field(cb, f, event_budget)
	return f


## Any ground-field producer (including status trails) carries authored lifecycle slots.
static func field_event_data(o: Dictionary) -> Dictionary:
	var event_ops: Dictionary = {}
	var event_meta: Dictionary = {}
	var event_entries: Dictionary = {}
	for slot in o.slots:
		var meta: Dictionary = o.get("slot_meta", {}).get(slot, {})
		var carrier: String = str(meta.get("carrier", slot))
		if carrier in ["field_enter", "field_exit"]:
			if not event_ops.has(carrier):
				event_ops[carrier] = []
				event_entries[carrier] = []
			event_entries[carrier].append({"ops": o.slots[slot], "meta": meta, "source_uid": str(o.get("uid", "")), "slot": slot})
			event_ops[carrier].append_array(o.slots[slot])
			event_meta[carrier] = meta
	return {"event_ops": event_ops, "event_meta": event_meta, "event_entries": event_entries}


static func make_field(cb, pos: Vector2, o: Dictionary, ctx: Dictionary) -> void:
	var p: Dictionary = o.params
	var base_r := float(p.get("route_radius", p.get("r", 0.5)))
	if cb.get("support") != null and cb.support.active:
		p = cb.support.patch_params(o, p, ctx)          # supporter field extension (×duration / ×radius)
	var factors := field_factors(cb, ctx, str(o.get("rune", "")), str(p.kind))
	if p.has("route_flow"):
		CombatRoutes.make_route_field(cb, pos, o, p, ctx, base_r, factors)
		return
	var rm: float = factors.x
	var fdur := float(p.dur) * factors.y
	var picked: bool = p.get("delivery", "") == "event_position"
	var tick_slot: String = str(p.get("tick_slot", "field"))
	var tick_carrier: String = str(o.get("slot_meta", {}).get(tick_slot, {}).get("carrier", tick_slot))
	var subs: Array = [] if tick_carrier in ["field_enter", "field_exit"] else o.slots.get(tick_slot, [])
	var nat := []
	for n in p.get("native", []):
		var params: Dictionary = n.duplicate()
		params.erase("family")
		nat.append({"family": n.family, "uid": o.uid + ".native." + n.family, "rune": o.get("rune", ""), "grade": o.get("grade", 1), "depth": o.get("depth", 0), "params": params, "slots": {}})
	var gspec = cb.game.get("spec") if cb.game != null else null
	var default_tick: float = float(gspec.reference.get("field_tick_s", 1.0)) if gspec is Dictionary and gspec.has("reference") else 1.0
	var interval := float(p.get("tick_interval", default_tick))
	add_field(cb, {"pos": pos, "r": float(p.r) * rm, "vis_base_r": base_r, "left": fdur, "dur": fdur, "native": nat,
		"expand": maxf(float(p.get("expanded", 0.0)) * rm, float(p.r) * rm if float(p.r) * rm > base_r else 0.0), "subs": subs,
		"gen": int(ctx.gen), "kind": p.kind, "tower": ctx.tower, "next_tick": cb.game.now + interval, "tick_interval": interval,
		"element": cb.visual_element(o, ctx), "picked": picked, "source": o.uid, "power": float(ctx.power) if picked else 1.0,
		"field_charge_cap": maxi(0, int(p.get("field_charge_cap", 0))), "field_charge": 0, "field_discharged": false,
		"merge_owner_cell": bool(p.get("merge_owner_cell", false)),
		"non_decompressive": ctx.get("non_decompressive", false), "artifact_child": ctx.get("artifact_child", false), "artifact_status_mult": ctx.get("artifact_status_mult", 1.0)}.merged(field_event_data(o)), ctx.budget)


static func field_factors(cb, ctx: Dictionary, rune: String, kind: String) -> Vector2:
	var radius := SpecTowers.field_radius(cb.game, int(ctx.tower)) if SpecCombat.spec_of(cb) != null else 1.0
	var duration := 1.0
	if radius != 1.0: cb.count("tower.field_base")
	var bm = cb.game.get("mods")
	if bm != null and (bm.any("field_radius") or bm.any("field_duration")):
		var tags := {"rune": rune, "kind": kind}
		radius *= bm.value("field_radius", 1.0, tags)
		duration *= bm.value("field_duration", 1.0, tags)
		cb.count("mods.field")
	return Vector2(radius, duration)


static func add_field(cb, f: Dictionary, event_budget = null) -> void:
	if bool(f.get("strip", false)) and (bool(f.get("r03_child", false)) or not (f.get("points") is Array) or (f.points as Array).is_empty()):
		f.erase("strip")
		f.erase("points")
		f.erase("strip_key")
	if not f.get("ash_ground_prepared", false):
		var ash_mult := V3Terrain.field_duration_mult(cb.game, f.pos)
		f.left = float(f.left) * ash_mult
		f.dur = float(f.dur) * ash_mult
		f["ash_ground_prepared"] = true
	cb.effects.prepare_field(f)
	if f.get("strip", false):
		f["prepared_dur"] = float(f.dur) / V3Terrain.field_duration_mult(cb.game, f.pos)
	if not f.has("base_r"):
		f["base_r"] = float(f.get("r", 0.5))
	if f.has("route_flow"):
		f["created_at"] = cb.game.now
		f["expires_at"] = cb.game.now + float(f.left)
	var is_strip := bool(f.get("strip", false))
	if is_strip:
		var pts: Array = f.points
		if not pts.is_empty():
			pts[-1]["exp"] = cb.game.now + float(f.left)
		_sync_strip_bounds(f)
	else:
		f.pos = cellv(f.pos)
		for x in cb.fields:
			if bool(x.get("strip", false)):
				continue
			var same_owner_cell: bool = x.tower == f.tower and x.kind == f.kind and x.pos == f.pos and bool(x.get("artifact_child", false)) == bool(f.get("artifact_child", false)) and x.get("route_id", "") == f.get("route_id", "")
			var merge_owner_cell: bool = bool(x.get("merge_owner_cell", false)) or bool(f.get("merge_owner_cell", false))
			if same_owner_cell and (merge_owner_cell or (not x.get("picked", false) and not f.get("picked", false)) or x.get("source", "") == f.get("source", "")):
				if f.has("route_flow"):
					x.expires_at = maxf(float(x.expires_at), float(f.expires_at))
					x.left = maxf(0.0, float(x.expires_at) - cb.game.now)
				else:
					x.left = maxf(x.left, f.left)
				x.dur = maxf(x.dur, f.dur)
				x.merge_owner_cell = merge_owner_cell
				if int(x.get("field_charge_cap", 0)) <= 0:
					x.field_charge_cap = int(f.get("field_charge_cap", 0))
				_merge_field_entries(x, f)
				cb.count("field.created_logical")
				cb.count("field.merged")
				return
	cb.count("field.created_logical")
	cb._fid += 1
	f.fid = cb._fid                       # stable identity: field dictionaries change every tick
	cb.fields.append(f)
	if f.get("picked", false):
		cb.count("field.created." + str(f.kind))
	cb.game.vfx.field_start(f)
	cb.membership.add(f, event_budget)
	if not f.has("route_flow") and not is_strip:
		cb.effects.extend_field(f, event_budget)


static func _merge_field_entries(existing: Dictionary, incoming: Dictionary) -> void:
	for carrier in incoming.get("event_entries", {}):
		var known: Dictionary = {}
		for entry in existing.get("event_entries", {}).get(carrier, []):
			known[str(entry.get("source_uid", "")) + "|" + str(entry.get("slot", ""))] = true
		for entry in incoming.event_entries[carrier]:
			var source_uid := str(entry.get("source_uid", "")) + "|" + str(entry.get("slot", ""))
			if known.has(source_uid):
				continue
			if not existing.has("event_entries"):
				existing["event_entries"] = {}
			if not existing.event_entries.has(carrier):
				existing.event_entries[carrier] = []
			existing.event_entries[carrier].append(entry)
			if not existing.has("event_ops"):
				existing["event_ops"] = {}
			if not existing.event_ops.has(carrier):
				existing.event_ops[carrier] = []
			existing.event_ops[carrier].append_array(entry.get("ops", []))
			if not existing.has("event_meta"):
				existing["event_meta"] = {}
			existing.event_meta[carrier] = entry.get("meta", {})
			known[source_uid] = true


## Only accepted owner contacts feed fields; ticks and field callbacks cannot feed themselves.
static func feed_fields(cb, target, pos: Vector2, ctx: Dictionary) -> void:
	cb.membership.feed(int(ctx.tower), target, pos, ctx.budget, str(ctx.get("valid_hit_uid", "")))


static func remove_field_enemy(cb, e, reason: String = "despawned") -> void:
	cb.membership.remove_enemy(e, reason)


static func in_field_kind(cb, e, kind: String) -> bool:
	for f in cb.fields:
		if str(f.kind) == kind and inside_field(f, e):
			return true
	return false


static func native_amount(f: Dictionary) -> float:
	for o in f.get("native", []):
		if str(o.get("family", "")) == "Damage": return float(o.params.amount)
	return 0.0


static func ash_field(cb, pos: Vector2, r: float, dur: float, dps: float, tower: int, expand: float, why: String) -> void:
	var factors := field_factors(cb, {"tower": tower}, "fire", "ash")
	var base_r := r
	# Fire Trail's ash inherits the already scaled strip width.
	if why != "burn.ash_trail":
		r *= factors.x
		expand *= factors.x
	dur *= factors.y
	var nat: Array = [{"family": "Damage", "uid": "spec.ash", "params": {"amount": dps, "element": "fire"}, "slots": {}}] if dps > 0.0 else []
	add_field(cb, {"pos": pos, "r": r, "left": dur, "dur": dur, "native": nat, "subs": [], "gen": 0, "kind": "ash",
		"element": "fire", "tower": tower, "expand": expand, "vis_base_r": base_r, "next_tick": cb.game.now + 0.3})
	cb.count(why)


static func grow_field(cb, f: Dictionary, dt: float) -> void:
	if dt <= 0.0 or not V3Artifacts.has(cb.game, "V3_GROWING_FIELD"):
		return
	var base_r := float(f.base_r)
	var cap_r := base_r * V3Artifacts.param("V3_GROWING_FIELD", "cap", 1.6)
	var next_r := minf(cap_r, float(f.r) + base_r * V3Artifacts.param("V3_GROWING_FIELD", "per_s", 0.15) * dt)
	if next_r <= float(f.r):
		return
	f.r = next_r
	if f.has("route_flow"):
		f.route_radius = next_r
	else:
		var prev_expand := float(f.get("expand", 0.0))
		f.expand = maxf(prev_expand, next_r)
		if prev_expand <= 0.0: cb.membership.invalidate()
	if bool(f.get("strip", false)):
		_sync_strip_bounds(f)
	cb.count("v3.growing_field")


static func update_fields(cb, dt: float) -> void:
	if cb.fields.is_empty():
		return
	cb.membership.step()
	var touched := {}
	for f in cb.fields.duplicate():
		if f.has("route_flow"):
			var lived := minf(cb.game.now, float(f.expires_at)) - maxf(cb.game.now - dt, float(f.created_at))
			grow_field(cb, f, lived)
			CombatRoutes.step_field(cb, f, dt)
			continue
		var is_strip := bool(f.get("strip", false))
		var expired := false
		if is_strip:
			var pts: Array = f.get("points", [])
			var pruned := false
			while not pts.is_empty() and float(pts[0].exp) <= cb.game.now + 1e-6:
				pts.pop_front()
				pruned = true
			if pts.is_empty():
				f.left = 0.0
				expired = true
			else:
				var max_exp := 0.0
				for pt in pts:
					max_exp = maxf(max_exp, float(pt.exp))
				f.left = maxf(0.0, max_exp - cb.game.now)
				if pruned:
					_sync_strip_bounds(f)
		else:
			f.left -= dt
			expired = f.left <= 0.0
		if expired:
			cb.fields.remove_at(cb.fields.find(f))
			cb.membership.remove(f, "field_expired")
			cb.game.vfx.field_end(f)
			cb.effects.field_expired(f)
			if str(f.kind) == "fire_trail" and SpecCombat.fx(cb, "burn.ash_trail"):
				ash_field(cb, f.pos, float(f.r), SpecCombat.fxp(cb, "burn.ash_trail", "dur_s", 1.5), native_amount(f) * SpecCombat.fxp(cb, "burn.ash_trail", "dps_frac", 0.3), int(f.tower), float(f.get("expand", 0.0)), "burn.ash_trail")
			continue
		grow_field(cb, f, dt)
		if cb.game.now + 0.0001 >= f.next_tick:
			f.next_tick = maxf(f.next_tick, cb.game.now - dt) + float(f.get("tick_interval", 1.0))
			# display only (5 Dec): the field's own v3 ability look (fire puddle, lava pool…) pulses on every tick
			if cb.game.vfx != null and cb.game.vfx.has_method("field_tick_fx"): cb.game.vfx.field_tick_fx(f)
			var picked: bool = bool(f.get("picked", false))
			var batch: Dictionary = {"left": int(cb.BUD.applications_per_root_event)}
			var subs: Array = f.subs
			var f_pos: Vector2 = f.pos
			var expand: float = float(f.get("expand", 0.0))
			var r_sq: float = float(f.r) * float(f.r)
			if cb.intent_measure: cb.count("intent.field_tick_batches")
			for e in cb.game.enemies:
				if not e.alive or e.leaked:
					continue
				var tp: Vector2 = e.tile_pos()
				if is_strip:
					if not point_in_strip(f, tp):
						continue
				elif cellv(tp) != f_pos and not (expand > 0.0 and tp.distance_squared_to(f_pos) <= r_sq):
					continue
				var k := "%d|%s|%d" % [e.eid, f.kind, f.tower]
				if picked:
					k += "|" + str(f.get("source", ""))
				if is_strip and cb.game.now + 0.0001 < float(cb.strip_tick_icd.get(k, -1e9)):
					continue
				if not touched.has(k):
					touched[k] = true
					if is_strip:
						cb.strip_tick_icd[k] = cb.game.now + float(f.get("tick_interval", 1.0))
						if cb.strip_tick_icd.size() > 512:
							for sk in cb.strip_tick_icd.keys():
								if float(cb.strip_tick_icd[sk]) <= cb.game.now:
									cb.strip_tick_icd.erase(sk)
					cb.count("field.hit")
					if SpecCombat.fx(cb, "burn.heat_mark"): SpecCombat.heat_mark(cb, e)
					if cb.intent_measure: cb.intent_field_depth += 1
					if f.get("artifact_child", false):
						var child: Dictionary = cb.ctx_new(f.tower, int(f.gen), batch, float(f.get("power", 1.0)))
						child["field_id"] = f.fid
						child["non_decompressive"] = f.get("non_decompressive", false)
						child["element"] = str(f.get("element", child.element))
						child.artifact_child = true
						child.artifact_status_mult = f.get("artifact_status_mult", 1.0)
						var fuid0: String = cb.next_hit_uid("field_tick", e.eid)
						child["hit_uid"] = fuid0
						child["valid_hit_uid"] = fuid0
						cb.run_event(f.native + subs, e, e.tile_pos(), child)
					elif picked:
						cb.count("field.picked_tick." + str(f.kind))
						var pctx: Dictionary = cb.ctx_new(f.tower, int(f.gen) + 1, batch, float(f.power))
						pctx["field_id"] = f.fid
						pctx["non_decompressive"] = f.get("non_decompressive", false)
						pctx["element"] = str(f.get("element", pctx.element))
						var fuid1: String = cb.next_hit_uid("field_tick", e.eid)
						pctx["hit_uid"] = fuid1
						pctx["valid_hit_uid"] = fuid1
						cb.run_event(f.native + subs, e, e.tile_pos(), pctx)
					else:
						var nctx: Dictionary = cb.ctx_new(f.tower, f.gen)
						nctx["field_id"] = f.fid
						nctx["non_decompressive"] = f.get("non_decompressive", false)
						nctx["element"] = str(f.get("element", nctx.element))
						var fuid2: String = cb.next_hit_uid("field_tick", e.eid)
						nctx["hit_uid"] = fuid2
						nctx["valid_hit_uid"] = fuid2
						cb.run_event(f.native + subs, e, e.tile_pos(), nctx)
					if cb.intent_measure: cb.intent_field_depth -= 1
