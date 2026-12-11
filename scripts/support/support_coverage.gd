extends RefCounted
## Supporter coverage providers + automatic target policy (2026-11-24, plan §2, §2.2). Pure geometry on tile
## coordinates; the player never picks a tower, enemy, partner, cone direction or triangle node.
## Providers (data `coverage.provider`): circle, annulus, cone (auto-aimed over grid steps with hysteresis),
## attacker_area (fields the nearby attackers really produced), overlap (other supporters' real coverage), graph
## (nearest-attacker bond chain), triangle (self + two nearest other supporters). Order everywhere:
## eligible → provider → scorer → stable sort (distance², id) → capacity, with hold / switch gaps against flicker.

const RoadRoute := preload("res://scripts/world/road_route.gd")
const CombatFields := preload("res://scripts/combat_fields.gd")
const TRI_MIN_AREA := 0.5


static func tower_pos(t) -> Vector2:
	return Vector2(t.cell)


## Enemy position in the towers' cell space (x, -z) / 2 — the same space tower.in_range() measures in. Combat's
## tile_pos() is (x, z) / 2 (enemy↔enemy / field space); fields convert with field_pos().
static func enemy_pos(e) -> Vector2:
	return Vector2(e.global_position.x * 0.5, -e.global_position.z * 0.5)


static func field_pos(p: Vector2) -> Vector2:
	return Vector2(p.x, -p.y)


## The supporter's region this refresh. `others` = [{tower, region}] of the other supporters (for overlap / triangle).
static func region(game, s, body: Dictionary, st: Dictionary, mode: String, cands: Array, others: Array, now: float) -> Dictionary:
	var cv: Dictionary = body.coverage
	var c := tower_pos(s)
	var r := float(cv.get("r", 0.0)) + float(st.get("r_add", 0.0))
	match str(cv.provider):
		"circle":
			return {"kind": "circle", "c": c, "r": r}
		"annulus":
			return {"kind": "annulus", "c": c, "r_in": float(cv.r_in), "r": r}
		"cone":
			return _cone(c, r, cv, st, cands, now)
		"attacker_area":
			var fs: Array = []
			var owners: Dictionary = {}
			for f in game.combat.fields:
				var ow = game.combat.tower_owner(int(f.get("tower", -1)))
				if ow == null or not is_instance_valid(ow) or ow.role() != "attacker":
					continue
				if tower_pos(ow).distance_to(c) <= float(cv.link_r) + 0.01:
					if bool(f.get("strip", false)):
						fs.append({"strip": f})
					else:
						fs.append({"c": field_pos(Vector2(f.pos)), "r": maxf(0.5, float(f.get("r", 0.5)))})
					owners[ow.tid] = true
			return {"kind": "fields", "c": c, "fields": fs, "owners": owners, "r": float(cv.link_r)}
		"overlap":
			var regs: Array = []
			for o in others:
				if str(o.region.get("kind", "")) in ["overlap", "triangle_partial"]:
					continue
				regs.append(o.region)
			return {"kind": "overlap", "c": c, "r": r, "others": regs, "min": int(cv.get("min_overlap", 2))}
		"graph":
			return _graph(game, s, c, cv)
		"triangle":
			var ps: Array = []
			for o in others:
				var d := tower_pos(o.tower).distance_squared_to(c)
				if d <= pow(float(cv.partner_r), 2):
					ps.append([d, int(o.tower.tid), tower_pos(o.tower)])
			ps.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
			if ps.size() >= 2:
				var a2: Vector2 = ps[0][2]
				var b2: Vector2 = ps[1][2]
				if absf((a2 - c).cross(b2 - c)) * 0.5 >= TRI_MIN_AREA:
					return {"kind": "triangle", "c": c, "a": a2, "b": b2, "partners": [ps[0][1], ps[1][1]]}
			return {"kind": "circle", "c": c, "r": float(cv.fallback_r), "missing_link": true, "factor": float(cv.fallback_potency)}
	return {"kind": "circle", "c": c, "r": r}


static func _cone(c: Vector2, r: float, cv: Dictionary, st: Dictionary, cands: Array, now: float) -> Dictionary:
	var steps := int(cv.get("steps", 8))
	var half := deg_to_rad(float(cv.half_deg))
	var best := -1
	var best_n := -1
	var counts: Array = []
	for i in steps:
		var reg := {"kind": "cone", "c": c, "r": r, "dir": Vector2.RIGHT.rotated(TAU * i / steps), "half": half}
		var n := 0
		for p in cands:
			if inside(reg, p):
				n += 1
		counts.append(n)
		if n > best_n:
			best_n = n
			best = i
	var cur := int(st.get("aim", -1))
	if cur < 0 or (best_n > int(counts[cur]) and now - float(st.get("aimed_at", -INF)) >= float(cv.get("reaim_s", 1.0))):
		if cur != best:
			st["aimed_at"] = now
		cur = best
	st["aim"] = cur
	return {"kind": "cone", "c": c, "r": r, "dir": Vector2.RIGHT.rotated(TAU * cur / steps), "half": half, "aim": cur}


static func _graph(game, s, c: Vector2, cv: Dictionary) -> Dictionary:
	var linked: Array = []
	var seen: Dictionary = {}
	var from := c
	for i in int(cv.max_links):
		var best = null
		var bd := INF
		for t in game.towers:
			if not is_instance_valid(t) or t == s or t.role() != "attacker" or seen.has(t.tid):
				continue
			var d := tower_pos(t).distance_squared_to(from)
			if d <= pow(float(cv.link_r), 2) + 0.001 and (d < bd or (d == bd and best != null and t.tid < best.tid)):
				bd = d
				best = t
		if best == null:
			break
		seen[best.tid] = true
		linked.append(best)
		from = tower_pos(best)
	return {"kind": "graph", "c": c, "links": linked, "bond_r": float(cv.bond_r), "decay": float(cv.get("link_decay", 1.0))}


static func inside(reg: Dictionary, p: Vector2) -> bool:
	var c: Vector2 = reg.c
	match str(reg.kind):
		"circle":
			return p.distance_to(c) <= float(reg.r) + 0.01
		"annulus":
			var d := p.distance_to(c)
			return d >= float(reg.r_in) - 0.01 and d <= float(reg.r) + 0.01
		"cone":
			var v := p - c
			if v.length() > float(reg.r) + 0.01 or v.length() < 0.01:
				return v.length() < 0.01
			return absf(v.angle_to(reg.dir)) <= float(reg.half) + 0.001
		"fields":
			for f in reg.fields:
				if f.has("strip"):
					if CombatFields.point_in_strip(f.strip, field_pos(p)):
						return true
				elif p.distance_to(f.c) <= float(f.r) + 0.01:
					return true
			return false
		"overlap":
			if p.distance_to(c) > float(reg.r) + 0.01:
				return false
			var n := 0
			for o in reg.others:
				if inside(o, p):
					n += 1
			return n >= int(reg.min)
		"graph":
			for t in reg.links:
				if is_instance_valid(t) and p.distance_to(tower_pos(t)) <= float(reg.bond_r) + 0.01:
					return true
			return false
		"triangle":
			var a: Vector2 = reg.a
			var b: Vector2 = reg.b
			var d1 := (a - c).cross(p - c)
			var d2 := (b - a).cross(p - a)
			var d3 := (c - b).cross(p - b)
			var neg := d1 < -0.001 or d2 < -0.001 or d3 < -0.001
			var pos := d1 > 0.001 or d2 > 0.001 or d3 > 0.001
			return not (neg and pos)
	return false


## Covered targets with their per-target factor: [[node, factor]], deterministic.
static func select(game, s, body: Dictionary, st: Dictionary, mode: String, reg: Dictionary, now: float, dt: float) -> Array:
	var c := tower_pos(s)
	var pol: Dictionary = body.get("target_policy", {})
	var rows: Array = []
	if mode == "ally":
		if str(reg.kind) == "graph":
			var f := 1.0
			for t in reg.links:
				rows.append([t, f, tower_pos(t).distance_squared_to(c), int(t.tid)])
				f *= float(reg.decay)
		else:
			for t in game.towers:
				if not is_instance_valid(t) or t == s or t.role() != "attacker":
					continue
				var p := tower_pos(t)
				var ok: bool = inside(reg, p) or (str(reg.kind) == "fields" and reg.owners.has(t.tid))
				if ok:
					rows.append([t, 1.0, p.distance_squared_to(c), int(t.tid)])
	else:
		for e in game.combat.alive():
			if not game.cell_visible(e.cell()):
				continue
			var p := enemy_pos(e)
			if inside(reg, p):
				rows.append([e, 1.0, p.distance_squared_to(c), int(e.eid)])
	var score := str(pol.get("score", ""))
	if score == "threat":
		# Tracker: ally = the most active attacker (attacks so far), enemy = the furthest along the path
		rows.sort_custom(func(a, b):
			var sa: float = float(a[0].attacks) if mode == "ally" else RoadRoute.progress(a[0])
			var sb: float = float(b[0].attacks) if mode == "ally" else RoadRoute.progress(b[0])
			return sa > sb if sa != sb else a[3] < b[3])
	else:
		rows.sort_custom(func(a, b): return a[2] < b[2] if a[2] != b[2] else a[3] < b[3])
	var cap := int(pol.get("capacity", 0))
	if cap > 0:
		var ids: Array = rows.map(func(x): return x[3])
		var locked: Array = st.get("locked", [])
		var hold := float(pol.get("hold_s", 0.0))
		var still := not locked.is_empty() and locked.all(func(id): return id in ids)
		var pick: Array = []
		if still and now - float(st.get("locked_at", -INF)) < hold:
			pick = locked
		else:
			for i in mini(cap, ids.size()):
				pick.append(ids[i])
			if pick != locked:
				st["locked_at"] = now
				if not locked.is_empty() and float(pol.get("switch_gap_s", 0.0)) > 0.0:
					st["gap_until"] = now + float(pol.switch_gap_s)       # Tracker: changing target costs a short gap
		st["locked"] = pick
		rows = rows.filter(func(x): return x[3] in pick)
		if now < float(st.get("gap_until", -INF)):
			rows = []
	# clock: dwell (per target), pulse window (all), fallback factor (constellation without partners)
	var clk: Dictionary = body.get("clock", {})
	var g := float(reg.get("factor", 1.0))
	match str(clk.get("kind", "always")):
		"pulse":
			if fmod(now, float(clk.period_s)) >= float(clk.window_s):
				g = 0.0
		"dwell":
			var dw: Dictionary = st.get_or_add("dwell", {})
			var keep: Dictionary = {}
			for x in rows:
				keep[x[3]] = float(dw.get(x[3], 0.0)) + dt
			st["dwell"] = keep
			for x in rows:
				x[1] = float(x[1]) * lerpf(float(clk.start), float(clk.max), clampf(float(keep[x[3]]) / float(clk.ramp_s), 0.0, 1.0))
	var out: Array = []
	for x in rows:
		if float(x[1]) * g > 0.0:
			out.append([x[0], float(x[1]) * g])
	return out
