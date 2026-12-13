extends RefCounted
## Round 21 (asrin 12 Dec 11:35, "rebuild this from scratch, polished"): the craft table's graft layer, written once
## in one place. Same design language as rounds 17-20 (only grafted mechanics show, as an orbit arc on the rune's own
## ring with the mechanic's icon on it), with the detail problems fixed:
##  - seats draw last (after collars and satellites), so a socket frame never cuts an icon;
##  - all arc layers draw ink -> bed -> body across every segment, with round caps, so arcs never chip each other;
##  - every seat centre is pixel-snapped, and a seat never touches its own rune's frame or the rune grafted on it;
##  - the connector leaves the seat's edge and lands on the grafted rune's frame edge with a slight outward bend;
##  - the altar's inner art steps back under a soft disc once a rune is on the table, so it no longer fights the rings.
## build() returns plain geometry; draw_under()/draw_over() only paint it.

const RU := preload("res://ui/rune_ui.gd")
const V8 := preload("res://ui/style_v8.gd")
const Tokens := preload("res://ui/tokens.gd")

const HUB_GAP := 13.0      # centre rune: seat ring sits this far outside its frame
const HUB_SEAT := 24.0
const ROOT_GAP := 11.0     # root socket rings
const ROOT_SEAT := 22.0
const NEST_GAP := 9.0      # nested satellite rings
const NEST_SEAT := 17.0
const SEAT_CLEAR := 2.5    # minimum air between a seat and any frame
const ARC_INK := 10.0
const ARC_BED := 6.0
const ARC_BODY := 3.4
const LINK_W := 2.0
const LINK_LIT_W := 2.6
const MIN_HALF := 0.14     # rad, ~8 deg
const MAX_HALF := 0.84     # rad, ~48 deg
const SPLIT_AIR := 0.07    # rad left between two neighbouring arcs on one ring


## Geometry for the current table. t is the craft table (reads graph_tree, graph_layout, ab_slots, CIRCLE_C).
static func build(t) -> Dictionary:
	var rings: Dictionary = {}
	var order: Array = []
	var host_half := float(t.graph_layout.get("host_d", 70.0)) * 0.5
	var base_v = t.graph_tree.get("base")
	var host_rune := str(base_v.get("rune", "")) if base_v is Dictionary else ""
	rings["host"] = _ring(t.CIRCLE_C, host_half, HUB_GAP, HUB_SEAT, host_rune, true)
	order.append("host")
	var root_slots: Array = t.graph_layout.get("root_slots", [])
	var spokes: Array = []
	for i in t.ab_slots.size():
		var a: Dictionary = t.ab_slots[i]
		var pc: Vector2 = t._socket_centre(a.slot)
		var dir: Vector2 = (pc - t.CIRCLE_C).normalized()
		var filled: bool = not bool(a.locked) and a.slot.node != null and a.slot.node.has("rune")
		spokes.append({"dir": dir, "end": pc - dir * float(a.collar_r), "filled": filled, "locked": bool(a.locked),
			"pending": filled and int(a.slot.stack_pending) > 0, "node": a.slot.node})
		if not filled:
			continue
		var rs: Dictionary = root_slots[i] if i < root_slots.size() else {}
		var prim = rs.get("primary")
		rings.host.segs.append({"ang": dir.angle(), "aid": str(a.ability.id), "key": "root:" + str(a.ability.id),
			"gap": pc.distance_to(t.CIRCLE_C) - float(a.collar_r), "pending": int(a.slot.stack_pending) > 0,
			"hover": a.slot.hover_t > 0.2, "lit_uid": str(prim.uid) if prim != null else "", "to": pc, "to_r": float(a.collar_r)})
		if prim != null:
			rings[str(prim.uid)] = _ring(pc, float(a.collar_r), ROOT_GAP, ROOT_SEAT, str(a.slot.node.rune), false)
			order.append(str(prim.uid))
	var nodes: Array = t.graph_layout.get("nodes", [])
	for nd in nodes:
		if nd.node != null and not rings.has(str(nd.uid)):
			rings[str(nd.uid)] = _ring(nd.center, float(nd.r), NEST_GAP, NEST_SEAT, str(nd.rune), false)
			order.append(str(nd.uid))
	var linked: Dictionary = {}
	for nd in nodes:
		if bool(nd.is_open_pip) or str(nd.host_ability) == "" or not rings.has(str(nd.parent_uid)):
			continue
		# Stacked siblings share the hub mechanic. Only true descendants
		# get a new seat on this donor (the plain graph edge remains).
		if int(nd.donor.depth) == 1:
			continue
		var pr: Dictionary = rings[str(nd.parent_uid)]
		var off: Vector2 = (nd.center as Vector2) - (pr.c as Vector2)
		pr.segs.append({"ang": off.angle(), "aid": str(nd.host_ability), "key": str(nd.uid),
			"gap": off.length() - float(nd.r), "pending": str(nd.status) == "pending", "lit_uid": str(nd.uid),
			"to": nd.center, "to_r": float(nd.r)})
		linked[str(nd.uid)] = true
	var out: Array = []
	for k in order:
		var ring: Dictionary = rings[k]
		if (ring.segs as Array).is_empty():
			continue
		_fit(ring, t.ab_slots.size())
		out.append(ring)
	return {"rings": out, "spokes": spokes, "linked": linked, "host_half": host_half}


static func _ring(c: Vector2, edge: float, gap: float, seat: float, rune: String, hub: bool) -> Dictionary:
	return {"c": c, "edge": edge, "r": edge + gap, "ps": seat, "rune": rune, "hub": hub, "segs": [], "half": 0.0}


## Radius, arc span and snapped seat centres for one ring.
static func _fit(ring: Dictionary, hub_count: int) -> void:
	var ps := float(ring.ps)
	var seat_r := ps * 0.5 + 1.5   # the seat's ink outline
	var hi := INF
	for sg in ring.segs:
		hi = minf(hi, float(sg.gap) - seat_r - SEAT_CLEAR)      # keep clear of the grafted rune
	var lo := float(ring.edge) + seat_r + SEAT_CLEAR             # keep clear of the rune's own frame
	ring.r = roundf(clampf(float(ring.r), lo, hi) if hi >= lo else (lo + hi) * 0.5)         # too tight for both: split the difference
	var segs: Array = ring.segs
	segs.sort_custom(func(x, y): return float(x.ang) < float(y.ang))
	var cap := (ARC_INK * 0.5) / float(ring.r)   # round caps reach this far past each arc end
	var half: float
	if bool(ring.hub):
		half = PI / float(maxi(1, hub_count)) - SPLIT_AIR - cap
	else:
		half = clampf(ps * 1.5 / float(ring.r), MIN_HALF, MAX_HALF)
	if segs.size() > 1:
		var gap_min := TAU
		for i in segs.size():
			var a0 := float(segs[i].ang)
			var a1 := float(segs[(i + 1) % segs.size()].ang)
			gap_min = minf(gap_min, absf(angle_difference(a0, a1)))
		half = minf(half, gap_min * 0.5 - SPLIT_AIR - cap)
	ring.half = maxf(MIN_HALF, half)
	for sg in segs:
		sg["pc"] = ((ring.c as Vector2) + Vector2.from_angle(float(sg.ang)) * float(ring.r)).round()


static func _lit(t, uid: String) -> bool:
	return uid != "" and t._hover_edge_uid != "" and (t._hover_edge_uid == uid or t._hover_edge_uid.begins_with(uid + "/"))


## Soft disc over the altar's inner art once a rune is on the table, so its own circles and dots stop
## competing with the graft rings (drawn right after the altar texture).
static func draw_altar_veil(t, geo: Dictionary) -> void:
	var r := float(t.slot_r) - 34.0
	if r <= float(geo.host_half) + 4.0:
		return
	var night := Tokens.color("color.night.800")
	t.draw_circle(t.CIRCLE_C, r, Color(night, 0.30))
	t.draw_circle(t.CIRCLE_C, r - 10.0, Color(night, 0.18))


## Spokes, faint rings, connectors and arcs. Called before satellites and collars.
static func draw_under(t, geo: Dictionary) -> void:
	var night := Tokens.color("color.night.800")
	var bed := Tokens.color("color.night.700")
	var rim := Tokens.color("color.stone.50")
	var pulse := 0.65 + 0.35 * sin(float(t.spin) * 9.0)
	var hub_r := float(geo.host_half)
	for ring in geo.rings:
		if bool(ring.hub):
			hub_r = float(ring.r)
	# 1. spokes from the centre rune to every root socket (start on the seat ring when filled)
	for sp in geo.spokes:
		var start: Vector2 = t.CIRCLE_C + (sp.dir as Vector2) * (hub_r if bool(sp.filled) else float(geo.host_half) + 1.0)
		var end: Vector2 = sp.end
		if start.distance_to(end) <= 2.0:
			continue
		var col: Color
		if bool(sp.locked):
			col = Tokens.color("color.night.300")
		elif bool(sp.filled):
			col = t._rune_col(sp.node)
			if bool(sp.pending):
				col = Color(col, pulse)
		else:
			col = Color("#7FE3F0", 0.40)
		t.draw_line(start, end, night, 7.0 if bool(sp.filled) else 5.0, true)
		t.draw_line(start, end, col, 3.0 if bool(sp.filled) else 1.8, true)
	# 2. each grafted rune reads as a circle: a faint full ring
	for ring in geo.rings:
		var col := t._rune_col_by_name(str(ring.rune)) as Color
		var steps := maxi(32, int(float(ring.r) * 1.1))
		t.draw_arc(ring.c, ring.r, 0.0, TAU, steps, Color(night, 0.40), 3.0, true)
		t.draw_arc(ring.c, ring.r, 0.0, TAU, steps, Color(col, 0.26), 1.2, true)
	# 3. connectors: seat edge -> grafted rune's frame, gently bowed away from the parent
	for ring in geo.rings:
		if bool(ring.hub):
			continue   # the spoke is the hub's connector
		var col := t._rune_col_by_name(str(ring.rune)) as Color
		for sg in ring.segs:
			var lit := bool(sg.get("hover", false)) or _lit(t, str(sg.lit_uid))
			var kcol := RU.GOLD if lit else col
			if bool(sg.pending) and not lit:
				kcol = Color(kcol, pulse)
			var pc: Vector2 = sg.pc
			var to: Vector2 = sg.to
			var d := to - pc
			var dl := d.length()
			if dl < float(ring.ps) * 0.5 + float(sg.to_r) + 6.5:
				continue
			var p0 := pc + d / dl * (float(ring.ps) * 0.5 + 2.0)
			var p1 := to - d / dl * (float(sg.to_r) + 1.5)
			var mid := (p0 + p1) * 0.5
			var nrm := Vector2(-d.y, d.x) / dl
			if nrm.dot(mid - (ring.c as Vector2)) < 0.0:
				nrm = -nrm
			var ctrl := mid + nrm * minf(6.0, p0.distance_to(p1) * 0.16)
			var w := LINK_LIT_W if lit else LINK_W
			t._draw_quad_curve(p0, ctrl, p1, night, w + 3.0, kcol, w)
	# 4. arcs: one layer at a time across every ring, each with round caps
	var layers := [[ARC_INK, night, false], [ARC_BED, bed, false], [ARC_BODY, Color.WHITE, true]]
	for L in layers:
		var w := float(L[0])
		for ring in geo.rings:
			var col := t._rune_col_by_name(str(ring.rune)) as Color
			var half := float(ring.half)
			var steps := maxi(10, int(half * float(ring.r) / 3.0))
			for sg in ring.segs:
				var c: Color = L[1]
				if bool(L[2]):
					c = Color(col, pulse) if bool(sg.pending) else col
				var a0 := float(sg.ang) - half
				var a1 := float(sg.ang) + half
				t.draw_arc(ring.c, ring.r, a0, a1, steps, c, w, true)
				for aa in [a0, a1]:
					t.draw_circle((ring.c as Vector2) + Vector2.from_angle(aa) * float(ring.r), w * 0.5, c)
	# 5. a thin light rim on the outer side of each arc
	for ring in geo.rings:
		var half2 := float(ring.half) * 0.78
		for sg in ring.segs:
			t.draw_arc(ring.c, float(ring.r) + 2.6, float(sg.ang) - half2, float(sg.ang) + half2, 14, Color(rim, 0.28), 1.0, true)


## Seats (mechanic icons) with their soft glow. Called last in _draw, after collars and satellites.
static func draw_over(t, geo: Dictionary) -> void:
	for ring in geo.rings:
		var col := t._rune_col_by_name(str(ring.rune)) as Color
		var ps := float(ring.ps)
		for sg in ring.segs:
			var lit := bool(sg.get("hover", false)) or _lit(t, str(sg.lit_uid))
			var sel: bool = lit or (bool(ring.hub) and str(sg.aid) == str(t.selected_ability))
			RU.draw_soft_glow(t, sg.pc, Vector2.ONE * ps, col, 0.22 if lit else 0.14)
			t._draw_pip(sg.pc, ps, V8.tex("icon_ab_" + str(sg.aid)), col, false, sel)
