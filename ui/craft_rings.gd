extends RefCounted
## Craft rings (asrin 12 Dec 10:58, duet polish round 16): every rune on the craft table is a small circle whose
## mechanics are arcs on its own ring. A rune grafted onto a mechanic hangs off that arc, and its own mechanics spread
## on its own ring the same way, at every depth. No text: the mechanic is the icon bead on its arc.
## Pure geometry from Layout.extract_tree output; ui/craft_table.gd draws it and places the root sockets on it.

const SIZE := [64.0, 40.0, 28.0, 22.0, 18.0]   # rune socket side per depth (0 = the rune on the altar)
const RING := [58.0, 35.0, 26.0, 21.0, 17.0]   # ring radius around that rune
const ARC_W := [8.0, 5.0, 4.0, 3.0, 3.0]       # arc thickness
const BEAD := [20.0, 13.0, 10.0, 8.0, 7.0]     # mechanic icon bead on each arc
const DIST := [0.0, 140.0, 88.0, 66.0, 52.0]   # centre distance from the parent rune
const OPEN_DEG := 250.0   # a grafted rune's ring opens towards its parent; its arcs share the rest
const PULL := 0.9         # a child sits on its arc's direction, pulled slightly towards straight out
const GAP_DEG := 7.0      # gap between two arcs of one ring


static func lv(table: Array, depth: int) -> float:
	return float(table[mini(depth, table.size() - 1)])


static func polar(c: Vector2, deg: float, r: float) -> Vector2:
	var a := deg_to_rad(deg)
	return c + Vector2(cos(a), sin(a)) * r


## Returns {scale, center, rings, links, roots, nodes}, every position already in table coordinates:
##   rings: [{c, d, rune, grade, uid, node, arcs: [{a0, a1, mid, aid, locked, lit, kid}]}]   (degrees)
##   links: [{from, to, rune, d, uid, status}]       grafted rune -> the bead of the mechanic it sits on
##   roots: [{index, aid, c, locked}]                one per ability of the rune on the altar (root sockets)
##   nodes: hover/click hitboxes of runes at depth >= 2 (the root runes are socket Controls)
static func compute(spec, tree: Dictionary, box: Rect2) -> Dictionary:
	var out := {"scale": 1.0, "center": box.get_center(), "rings": [], "links": [], "roots": [], "nodes": []}
	var base = tree.get("base")
	if not base is Dictionary:
		return out
	var branches: Array = tree.get("branches", [])
	var rings: Array = []
	var links: Array = []
	var nodes: Array = []
	var roots: Array = []
	var n := branches.size()
	var sec := 360.0 / float(maxi(1, n))
	var start := -90.0 - sec * 0.5   # the first ability sits straight up
	var arcs: Array = []
	for i in n:
		var br: Dictionary = branches[i]
		var a0 := start + sec * float(i) + GAP_DEG * 0.5
		var a1 := start + sec * float(i + 1) - GAP_DEG * 0.5
		var mid := (a0 + a1) * 0.5
		var locked := bool(br.locked)
		var kid = br.get("primary")
		arcs.append({"a0": a0, "a1": a1, "mid": mid, "aid": str(br.ability_id), "locked": locked, "lit": true, "kid": kid != null})
		var rc := polar(Vector2.ZERO, mid, lv(DIST, 1))
		roots.append({"index": i, "aid": str(br.ability_id), "c": rc, "locked": locked})
		if kid != null and not locked:
			_place(spec, kid, 1, rc, mid, polar(Vector2.ZERO, mid, lv(RING, 0)), str(br.ability_id), rings, links, nodes)
	rings.push_front({"c": Vector2.ZERO, "d": 0, "rune": str(base.get("rune", "")), "grade": int(base.get("grade", 1)),
		"uid": "", "node": base, "arcs": arcs})

	# The rune on the altar stays in the middle: scale so the farthest reach fits on each axis.
	var ex := lv(DIST, 1) + lv(SIZE, 1) * 0.5 + 2.0
	var ey := ex
	for r in rings:
		var e := lv(RING, int(r.d)) + lv(BEAD, int(r.d)) * 0.5 + 2.0
		ex = maxf(ex, absf((r.c as Vector2).x) + e)
		ey = maxf(ey, absf((r.c as Vector2).y) + e)
	var s := minf(1.0, minf(box.size.x * 0.5 / ex, box.size.y * 0.5 / ey))
	var c0 := box.get_center().round()
	for r in rings:
		r.c = c0 + (r.c as Vector2) * s
	for l in links:
		l.from = c0 + (l.from as Vector2) * s
		l.to = c0 + (l.to as Vector2) * s
	for r in roots:
		r.c = c0 + (r.c as Vector2) * s
	for nd in nodes:
		nd.center = c0 + (nd.center as Vector2) * s
		nd.r = float(nd.r) * s
	out.scale = s
	out.center = c0
	out.rings = rings
	out.links = links
	out.roots = roots
	out.nodes = nodes
	return out


static func _place(spec, dn: Dictionary, d: int, c: Vector2, out_deg: float, bead_from: Vector2, root_aid: String,
		rings: Array, links: Array, nodes: Array) -> void:
	var rune := str(dn.get("rune", ""))
	var grade := int(dn.get("grade", 1))
	var pick := str(dn.get("pick", ""))
	links.append({"from": bead_from, "to": polar(c, out_deg + 180.0, lv(RING, d)), "rune": rune, "d": d,
		"uid": str(dn.get("uid", "")), "status": str(dn.get("status", ""))})
	var kids: Dictionary = {}
	for ch in dn.get("children", []):
		kids[str(ch.host_ability)] = ch   # one rune per mechanic is drawn: the last one grafted there
	var abilities: Array = spec.runes[rune].abilities if spec.runes.has(rune) else []
	var n := abilities.size()
	var sec := OPEN_DEG / float(maxi(1, n))
	var start := out_deg - OPEN_DEG * 0.5
	var arcs: Array = []
	for i in n:
		var ab: Dictionary = abilities[i]
		var aid := str(ab.id)
		var a0 := start + sec * float(i) + GAP_DEG * 0.5
		var a1 := start + sec * float(i + 1) - GAP_DEG * 0.5
		var mid := (a0 + a1) * 0.5
		var locked := int(ab.grade) > grade
		var kid = kids.get(aid)
		arcs.append({"a0": a0, "a1": a1, "mid": mid, "aid": aid, "locked": locked, "lit": pick == "" or pick == aid, "kid": kid != null})
		if kid != null and not locked:
			var cd := out_deg + (mid - out_deg) * PULL
			_place(spec, kid, d + 1, polar(c, cd, lv(DIST, d + 1)), cd, polar(c, mid, lv(RING, d)), root_aid, rings, links, nodes)
	rings.append({"c": c, "d": d, "rune": rune, "grade": grade, "uid": str(dn.get("uid", "")), "node": dn.get("node"), "arcs": arcs})
	if d >= 2:
		nodes.append({"center": c, "r": lv(SIZE, d) * 0.5, "node": dn.get("node"), "ability": str(dn.get("host_ability", "")),
			"root_ability": root_aid, "uid": str(dn.get("uid", "")), "donor": dn, "pick": pick, "depth": d, "grade": grade,
			"hidden_children": 0, "is_open_pip": false})
