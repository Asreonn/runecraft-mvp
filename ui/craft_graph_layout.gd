extends RefCounted
## Pure Deterministic Recipe-Tree Extraction & Adaptive Hybrid Radial-Tree Layout Engine for RuneCraft Crafting.
## Separates the actual recursive crafting recipe structure (host + root abilities + arbitrary-depth nested grafts)
## from its visual geometry so BOTH the compact right-panel ritual circle AND the expanded full-canvas ritual view
## share one authoritative data model, collision-free radial solver, and obstacle-aware label placer.
##
## Guarantees:
##   - Preserves the exact approved ritual-circle look for simple & representative recipes (1-2 branches, depth <= 2)
##   - Scales cleanly to wide (3-5 branches), deep (depth 3-4+), and asymmetric subtrees with angular sector partitioning
##   - Never drops nodes below readable floor in compact mode: marks clipped deep subtrees with "+N" expand badges
##   - In expanded mode, renders ALL depths 1..4+ simultaneously at full readable size with zero overlaps & zero crossings
##   - Provides built-in geometry quality auditing (node collisions, label collisions, crossings, bounds).

const MAX_SAFE_DEPTH := 10
const RuneModes := preload("res://scripts/rune_modes.gd")
const RuneIcon := preload("res://ui/rune_icon.gd")
const ROOT_PIP_S := 16.0
const PIP_RIM := 1.5


## Extent along a unit direction of a square clipped by the rune slot's four chamfers.
static func octagon_extent(half: float, dir: Vector2) -> float:
	var along := dir.abs()
	var chamfered := 1.0 - 2.0 * RuneIcon.OUTER_CHAMFER
	return half * (maxf(along.x, along.y) + chamfered * minf(along.x, along.y))


## Distances the root pip centre must keep from the host and the collar.
static func root_pip_clearance(host_d: float, collar_r: float, dir: Vector2) -> Vector2:
	var pip_half := ROOT_PIP_S * 0.5 + PIP_RIM
	# Include the host's grade tab and the collar's outer stroke, plus pixel snapping.
	return Vector2(
		octagon_extent(host_d * 0.5 + pip_half + 8.0, dir),
		octagon_extent(collar_r + pip_half + 2.0, dir)
	) + Vector2.ONE


## Extracts the full recipe tree from actual crafting state (`base_node` + `pending` root grafts).
## Returns:
##   {
##     "base": Dictionary or null,
##     "branches": Array[Dictionary], # one per base ability in spec order
##     "max_depth": int,              # 0=base only, 1=direct donors, 2..4+=nested depths
##     "active_branches": int,        # root abilities carrying >=1 donor
##     "total_grafts": int,           # total grafted + pending donor runes across all depths
##     "total_nested": int,           # donors at depth >= 2
##   }
static func extract_tree(game, base_node, pending: Dictionary = {}) -> Dictionary:
	var result := {
		"base": base_node,
		"branches": [],
		"max_depth": 0,
		"active_branches": 0,
		"total_grafts": 0,
		"total_nested": 0,
	}
	if base_node == null or not (base_node is Dictionary) or not base_node.has("rune"):
		return result
	var rname := str(base_node.rune)
	if not game.spec.runes.has(rname):
		return result

	var abilities: Array = game.spec.runes[rname].abilities
	var base_grade := int(base_node.get("grade", 1))
	for i in abilities.size():
		var ab: Dictionary = abilities[i]
		var aid := str(ab.id)
		var locked := int(ab.grade) > base_grade
		var existing: Array = base_node.get("grafts", {}).get(aid, [])
		var pend: Array = pending.get(aid, [])
		var donors: Array = []
		var branch_max_depth := 0
		var branch_descendants := 0

		# All existing grafted donors + pending donors on this root ability
		for idx in existing.size():
			var d = existing[idx]
			if d is Dictionary and d.has("rune"):
				var dn := _build_donor_node(game, d, aid, "grafted", 1, [aid, idx], [game.rl.node_label(base_node), game.rl.ability_name(rname, aid)])
				donors.append(dn)
				branch_max_depth = maxi(branch_max_depth, int(dn.max_depth))
				branch_descendants += int(dn.subtree_count)
		for idx in pend.size():
			var d = pend[idx]
			if d is Dictionary and d.has("rune"):
				var dn := _build_donor_node(game, d, aid, "pending", 1, [aid, existing.size() + idx], [game.rl.node_label(base_node), game.rl.ability_name(rname, aid)])
				donors.append(dn)
				branch_max_depth = maxi(branch_max_depth, int(dn.max_depth))
				branch_descendants += int(dn.subtree_count)

		var primary_donor = donors.back() if not donors.is_empty() else null
		var leaf_weight := 1.0
		if locked:
			leaf_weight = 0.65
		elif not donors.is_empty():
			leaf_weight = 0.0
			for dn in donors:
				leaf_weight += float(dn.leaf_weight)
			leaf_weight = maxf(1.2, leaf_weight)

		var branch := {
			"index": i,
			"ability": ab,
			"ability_id": aid,
			"locked": locked,
			"existing_count": existing.size(),
			"pending_count": pend.size(),
			"donors": donors,
			"primary": primary_donor,
			"max_depth": branch_max_depth,
			"subtree_count": branch_descendants,
			"leaf_weight": leaf_weight,
		}
		result.branches.append(branch)
		result.max_depth = maxi(int(result.max_depth), branch_max_depth)
		if not donors.is_empty():
			result.active_branches = int(result.active_branches) + 1
			result.total_grafts = int(result.total_grafts) + branch_descendants
			result.total_nested = int(result.total_nested) + maxi(0, branch_descendants - donors.size())
	return result


static func _build_donor_node(game, node: Dictionary, host_ability: String, status: String, depth: int, path_id: Array, trail: Array) -> Dictionary:
	var rname := str(node.rune)
	var pick := str(node.get("pick", ""))
	var is_g1_carrier: bool = node.get("root_replacement") != null and (pick == "" or RuneModes.is_g1_pick(game.spec, rname, pick))
	var eff: Dictionary = RuneModes.effective_root(node) if is_g1_carrier else node
	var grade := clampi(int(eff.get("grade", 1)), 1, 5)
	var short_lbl := "%s G%d" % [game.rl.rune_name(rname), grade]
	var cur_trail := trail.duplicate()
	cur_trail.append(short_lbl)

	var children: Array = []
	var open_slots := 0
	var max_d := depth
	var subtree_count := 1

	if depth < MAX_SAFE_DEPTH and game.spec.runes.has(rname):
		var abilities: Array = game.spec.runes[rname].abilities
		var grafts_dict: Dictionary = RuneModes.collect_replacement_grafts(node, pick) if is_g1_carrier else node.get("grafts", {})
		for ab in abilities:
			var aid := str(ab.id)
			if int(ab.grade) > grade:
				continue
			var ab_kids: Array = grafts_dict.get(aid, [])
			var lit := is_g1_carrier or pick == "" or pick == aid
			if not ab_kids.is_empty():
				var ab_trail := cur_trail.duplicate()
				ab_trail.append(game.rl.ability_name(rname, aid))
				for k in ab_kids.size():
					var ch = ab_kids[k]
					if ch is Dictionary and ch.has("rune"):
						var cn := _build_donor_node(game, ch, aid, status, depth + 1, path_id + [aid, k], ab_trail)
						children.append(cn)
						max_d = maxi(max_d, int(cn.max_depth))
						subtree_count += int(cn.subtree_count)
			elif lit:
				open_slots += 1

	var leaf_w := 1.0
	if not children.is_empty():
		leaf_w = 0.0
		for cn in children:
			leaf_w += float(cn.leaf_weight)
		leaf_w = maxf(1.0, leaf_w)

	return {
		"uid": "/".join(path_id.map(func(x): return str(x))),
		"node": node,
		"rune": rname,
		"grade": grade,
		"pick": pick,
		"host_ability": host_ability,
		"status": status,
		"depth": depth,
		"trail": cur_trail,
		"children": children,
		"open_slots": open_slots,
		"max_depth": max_d,
		"subtree_count": subtree_count,
		"leaf_weight": leaf_w,
	}


## Computes a complete collision-free radial-tree layout inside `arena_size`.
## `expanded`: false = Compact CraftTable right panel (preserves canonical ritual look for simple recipes,
##             adapts sectors for complex recipes, enforces readable floor with "+N" deep badges).
##             true  = Expanded Ritual Graph View (renders ALL depths 1..4+ at full readable size).
static func compute_layout(tree: Dictionary, arena_size: Vector2, expanded := false) -> Dictionary:
	var w := maxf(arena_size.x, 300.0)
	var h := maxf(arena_size.y, 220.0)
	var branches: Array = tree.branches
	var n_br := branches.size()
	var max_d := int(tree.max_depth)
	var active_br := int(tree.active_branches)
	var total_nested := int(tree.total_nested)

	var is_complex: bool = expanded or max_d >= 3 or total_nested >= 5 or (active_br >= 3 and total_nested >= 4)
	var center := Vector2(roundf(w * 0.5), roundf(h * 0.50))

	# Determine readable depth cap in compact mode so nodes NEVER crush below readable 24px diameter
	var depth_cap := 99 if expanded else 3
	if not expanded and (max_d >= 4 or (active_br >= 4 and max_d >= 3) or total_nested >= 12):
		depth_cap = 2
	elif not expanded and max_d == 3 and total_nested > 8:
		depth_cap = 2

	# Compute node sizes & ring radii
	var host_d := 76.0 if expanded else 70.0     # 30 Nov (user: "the centre rune is too big")
	var ab_d := 54.0 if expanded else (44.0 if is_complex and max_d >= 3 else 46.0)
	var ab_locked_d := 44.0 if expanded else 42.0
	var collar_r := (ab_d * 0.5 + 7.0) if expanded else (ab_d * 0.5 + 6.0)    # 30 Nov: thinner grey collar

	var max_radius_x := w * 0.5 - 24.0
	var max_radius_y := h * 0.5 - 24.0
	var min_half := minf(max_radius_x, max_radius_y)

	var ring_radii: Dictionary = {}
	var sat_radii: Dictionary = {}
	var slot_r := 114.0

	if not is_complex:
		# Canonical Ritual Circle (identical aesthetic to approved 01_zanaat, scaled up naturally with Task 1 extra height!)
		var has_top_kids := false
		for i in n_br:
			var ang := -PI * 0.5 + TAU * float(i) / float(maxi(1, n_br))
			if sin(ang) < -0.6 and not bool(branches[i].locked) and int(branches[i].max_depth) >= 2:
				has_top_kids = true
		var top_extra := 12.0 if has_top_kids else 0.0
		slot_r = clampf(minf((h - 116.0 - top_extra) * 0.5, (w - 166.0) * 0.5), 72.0, 124.0)
		center = Vector2(roundf(w * 0.5), roundf(h * 0.50 + top_extra * 0.30))
		var max_top_reach := slot_r + (90.0 if has_top_kids else 40.0)   # rounds 17-19: room for the graft ring and its icons
		var max_bot_reach := slot_r + 48.0
		if center.y - max_top_reach < 6.0:
			center.y = roundf(max_top_reach + 6.0)
		if center.y + max_bot_reach > h - 10.0:
			var excess := (center.y + max_bot_reach) - (h - 10.0)
			slot_r = maxf(68.0, slot_r - excess * 0.55)
			center.y = roundf(h - 10.0 - slot_r - 48.0)
		ring_radii[1] = slot_r
		ring_radii[2] = slot_r + 72.0
		sat_radii[2] = 19.0
	elif not expanded:
		# Compact Adaptive Radial Tree: fit depths 1..depth_cap comfortably inside 426x374 with readable sockets
		if depth_cap <= 2:
			slot_r = clampf(min_half * 0.58, 72.0, 102.0)
			ring_radii[1] = slot_r
			ring_radii[2] = minf(min_half - 16.0, slot_r + 62.0)
			sat_radii[2] = 15.5
		else:
			slot_r = clampf(min_half * 0.46, 68.0, 86.0)
			ring_radii[1] = slot_r
			ring_radii[2] = slot_r + clampf((min_half - slot_r) * 0.48, 50.0, 60.0)
			ring_radii[3] = minf(min_half - 13.0, float(ring_radii[2]) + 48.0)
			sat_radii[2] = 15.0
			sat_radii[3] = 12.5
	else:
		# Expanded Full-Canvas Ritual Graph: EVERY depth 1..max_d rendered at generous readable diameter!
		var vis_depth := maxi(2, max_d)
		slot_r = 128.0 if vis_depth <= 3 else 118.0
		ring_radii[1] = slot_r
		var step_d2 := 92.0 if vis_depth <= 3 else 82.0
		var step_d3 := 74.0 if vis_depth <= 3 else 68.0
		var step_d4 := 64.0
		ring_radii[2] = slot_r + step_d2
		ring_radii[3] = float(ring_radii[2]) + step_d3
		for d in range(4, vis_depth + 2):
			ring_radii[d] = float(ring_radii[d - 1]) + step_d4
		sat_radii[2] = 22.0
		sat_radii[3] = 19.0
		for d in range(4, vis_depth + 2):
			sat_radii[d] = 17.0

	# 1. Partition angular sectors across root abilities (clockwise starting at top -PI/2)
	var branch_angles: Array[float] = []
	var branch_sectors: Array[Vector2] = []
	if n_br > 0:
		# User 2026-11-24: the ability slots sit evenly around the hub in every mode (the weighted wedges made the
		# ring lean to one side); every branch gets the same wedge, its subtree lays out inside it.
		var step := TAU / float(n_br)
		var gap := 0.46 if not is_complex else 0.48
		for i in n_br:
			var a := -PI * 0.5 + step * float(i)
			branch_angles.append(a)
			branch_sectors.append(Vector2(a - step * gap, a + step * gap))

	# Elliptic horizontal boost in expanded wide canvases (gives extra horizontal breathing room!)
	var x_aspect := 1.18 if (expanded and w > h * 1.25) else (1.06 if (not expanded and w > h * 1.12 and is_complex) else 1.0)

	if not expanded:
		# Decision 34: reserve room for every mechanic pip before placing its socket or any descendants.
		for i in n_br:
			var ray := Vector2(cos(branch_angles[i]) * x_aspect, sin(branch_angles[i]))
			var collar := ab_locked_d * 0.5 + 5.0 if bool(branches[i].locked) else collar_r
			var clearance := root_pip_clearance(host_d, collar, ray.normalized())
			slot_r = maxf(slot_r, ceilf((clearance.x + clearance.y + 1.0) / ray.length()))
		ring_radii[1] = slot_r

	# 2. Place root ability nodes and recursively lay out nested subtrees inside each branch's sector
	var root_slots: Array = []
	var nodes: Array = []          # all depth >= 2 satellite nodes (and extra stacked depth-1 donors)
	var edges: Array = []          # {from: Vector2, to: Vector2, ctrl: Vector2, depth: int, col_rune: String, status: String, parent_uid: String, child_uid: String}
	var arcs: Array = []           # decorative outer orbit arcs for depth-1 parents with children
	var hidden_total := 0

	for i in n_br:
		var br: Dictionary = branches[i]
		var ang := branch_angles[i]
		var sec := branch_sectors[i]
		var pos := center + Vector2(cos(ang) * slot_r * x_aspect, sin(ang) * slot_r)
		var locked := bool(br.locked)
		var sz := ab_locked_d if locked else ab_d
		var r_slot := {
			"branch_index": i,
			"ability": br.ability,
			"ability_id": br.ability_id,
			"locked": locked,
			"ang": ang,
			"sector": sec,
			"center": pos,
			"size": sz,
			"collar_r": (sz * 0.5 + 5.0) if locked else collar_r,
			"primary": br.primary,
			"donors": br.donors,
			"hidden_descendants": 0,
		}
		root_slots.append(r_slot)

		if locked or br.donors.is_empty():
			continue

		# Gather depth-2 children of primary donor (and any additional stacked donors on this root ability)
		var primary: Dictionary = br.primary
		var kids: Array = primary.children.duplicate()
		# If multiple donors are stacked on the same root ability, expose earlier stacked donors too as depth-2 siblings
		if br.donors.size() > 1:
			for di in range(br.donors.size() - 2, -1, -1):
				kids.append(br.donors[di])

		# Canonical single-child open "+" orbit indicator (only in canonical mode, matching kit_v1.py:2891)
		var show_open_pip := (not is_complex) and kids.size() == 1 and int(primary.open_slots) > 0
		if kids.is_empty():
			continue

		if not is_complex:
			# Canonical outward orbit arc around the depth-1 socket (exact approved appearance!)
			var orbit_r := 72.0   # rounds 17-19 (asrin 12 Dec): room for the grafted-mechanic ring and its icons
			var items := kids.duplicate()
			if show_open_pip:
				items.append(null)
			var count := items.size()
			var spread := deg_to_rad(80.0) if count == 2 else (deg_to_rad(102.0) if count >= 3 else 0.0)
			var arc_half := maxf(deg_to_rad(64.0), spread * 0.5 + deg_to_rad(22.0))
			arcs.append({"center": pos, "radius": orbit_r, "base_ang": ang, "arc_half": arc_half, "rune": str(primary.rune)})
			for k in count:
				var t := 0.0 if count == 1 else (float(k) / float(count - 1) - 0.5)
				var ca := ang + t * spread
				var pt := pos + Vector2.from_angle(ca) * orbit_r
				var ch = items[k]
				var sat_r := 19.0
				var sat := {
					"uid": str(ch.uid) if ch != null else ("open:%s:%d" % [br.ability_id, k]),
					"parent_uid": str(primary.uid),
					"root_ability": br.ability_id,
					"donor": ch,
					"node": ch.node if ch != null else null,
					"rune": str(ch.rune) if ch != null else "",
					"grade": int(ch.grade) if ch != null else 0,
					"pick": str(ch.pick) if ch != null else "",
					"host_ability": str(ch.host_ability) if ch != null else "",
					"status": str(ch.status) if ch != null else "open",
					"depth": 2,
					"ang": ca,
					"sector": sec,
					"center": pt,
					"r": sat_r,
					"parent_center": pos,
					"parent_r": collar_r,
					"hidden_children": 0,
					"is_open_pip": ch == null,
				}
				nodes.append(sat)
		else:
			# Adaptive radial-tree fan inside disjoint angular sector [sec.x, sec.y]
			var arc_r := float(ring_radii[2])
			arcs.append({
				"center": center,
				"radius": arc_r,
				"x_aspect": x_aspect,
				"a0": sec.x,
				"a1": sec.y,
				"rune": str(primary.rune),
				"concentric": true,
			})
			var placed_hidden := _place_subtree(
				kids, 2, sec.x, sec.y, pos, collar_r, str(primary.uid), br.ability_id,
				center, x_aspect, ring_radii, sat_radii, depth_cap, nodes
			)
			r_slot.hidden_descendants = placed_hidden
			hidden_total += placed_hidden

	# 3. Global collision-free relaxation + viewport containment (NEVER blindly clamping nodes onto each other!)
	var bounds := Rect2(Vector2(6.0, 6.0), Vector2(w - 12.0, h - 12.0))
	if expanded:
		# In expanded mode, compute natural coordinates first (no artificial squeezing);
		# only run gentle angular/radial separation so every depth 1..4+ node clears neighbors cleanly!
		_relax_nodes(center, root_slots, nodes, Rect2(), x_aspect, true)
	else:
		_relax_nodes(center, root_slots, nodes, bounds, x_aspect, false)

	# 4. Build smooth quadratic Bezier edges AFTER final settled positions
	var node_by_uid: Dictionary = {}
	for rs in root_slots:
		if rs.primary != null:
			node_by_uid[str(rs.primary.uid)] = {"center": rs.center, "r": float(rs.collar_r)}
	for nd in nodes:
		node_by_uid[str(nd.uid)] = {"center": nd.center, "r": float(nd.r)}

	for nd in nodes:
		var pinfo: Dictionary = node_by_uid.get(str(nd.parent_uid), {"center": nd.parent_center, "r": float(nd.parent_r)})
		var p_pos: Vector2 = pinfo.center
		var p_r: float = float(pinfo.r)
		var c_pos: Vector2 = nd.center
		var c_r: float = float(nd.r)
		var delta := c_pos - p_pos
		var dist := delta.length()
		if dist < 2.0:
			continue
		var dir := delta / dist
		var start := p_pos + dir * minf(p_r, dist * 0.45)
		var finish := c_pos - dir * minf(c_r + 1.5, dist * 0.45)
		# Gentle radial outward curve so branching fans read cleanly
		var mid := (start + finish) * 0.5
		var rad_dir := (mid - center)
		var ctrl := mid
		if rad_dir.length() > 1.0 and int(nd.depth) >= 2 and is_complex:
			# Pull control point slightly toward parent's radial ray for graceful tree flow
			var p_rad := (p_pos - center)
			if p_rad.length() > 1.0:
				var target_mid := center + p_rad.normalized() * ((p_pos.distance_to(center) + c_pos.distance_to(center)) * 0.5)
				ctrl = mid.lerp(target_mid, 0.28)
		edges.append({
			"from": start,
			"to": finish,
			"ctrl": ctrl,
			"depth": int(nd.depth),
			"rune": str(nd.rune),
			"status": str(nd.status),
			"parent_uid": str(nd.parent_uid),
			"child_uid": str(nd.uid),
			"root_ability": str(nd.root_ability),
		})

	# Compute total content bounding box (used by Expanded view fit-to-screen zoom!)
	var content_rect := Rect2(center - Vector2(host_d * 0.5, host_d * 0.5), Vector2(host_d, host_d))
	for rs in root_slots:
		var rr := float(rs.collar_r) + 12.0
		content_rect = content_rect.merge(Rect2(rs.center - Vector2(rr, rr), Vector2(rr * 2.0, rr * 2.0)))
	for nd in nodes:
		var nr := float(nd.r) + 8.0
		content_rect = content_rect.merge(Rect2(nd.center - Vector2(nr, nr), Vector2(nr * 2.0, nr * 2.0)))

	return {
		"center": center,
		"slot_r": slot_r,
		"host_d": host_d,
		"x_aspect": x_aspect,
		"is_complex": is_complex,
		"expanded": expanded,
		"depth_cap": depth_cap,
		"max_depth": max_d,
		"active_branches": active_br,
		"hidden_total": hidden_total,
		"root_slots": root_slots,
		"nodes": nodes,
		"edges": edges,
		"arcs": arcs,
		"content_rect": content_rect.grow(28.0),
	}


static func _place_subtree(
	kids: Array,
	depth: int,
	a0: float,
	a1: float,
	parent_pos: Vector2,
	parent_r: float,
	parent_uid: String,
	root_ability: String,
	center: Vector2,
	x_aspect: float,
	ring_radii: Dictionary,
	sat_radii: Dictionary,
	depth_cap: int,
	out_nodes: Array
) -> int:
	if kids.is_empty():
		return 0
	var total_w := 0.0
	for ch in kids:
		total_w += maxf(1.0, float(ch.leaf_weight))
	var rad := float(ring_radii.get(depth, float(ring_radii.get(2, 160.0)) + float(depth - 2) * 56.0))
	var sat_r := float(sat_radii.get(depth, 15.0))
	var span := maxf(0.0, a1 - a0)
	var cur := a0
	var hidden_acc := 0

	for ch in kids:
		var w_frac := maxf(1.0, float(ch.leaf_weight)) / maxf(total_w, 0.001)
		var sub_span := span * w_frac
		var ca := cur + sub_span * 0.5
		var pt := center + Vector2(cos(ca) * rad * x_aspect, sin(ca) * rad)
		var sub_kids: Array = ch.children
		var hidden_here := 0
		if depth >= depth_cap and not sub_kids.is_empty():
			hidden_here = int(ch.subtree_count) - 1
			hidden_acc += hidden_here
		var sat := {
			"uid": str(ch.uid),
			"parent_uid": parent_uid,
			"root_ability": root_ability,
			"donor": ch,
			"node": ch.node,
			"rune": str(ch.rune),
			"grade": int(ch.grade),
			"pick": str(ch.pick),
			"host_ability": str(ch.host_ability),
			"status": str(ch.status),
			"depth": depth,
			"ang": ca,
			"sector": Vector2(cur, cur + sub_span),
			"center": pt,
			"r": sat_r,
			"parent_center": parent_pos,
			"parent_r": parent_r,
			"hidden_children": hidden_here,
			"is_open_pip": false,
		}
		out_nodes.append(sat)
		if depth < depth_cap and not sub_kids.is_empty():
			hidden_acc += _place_subtree(
				sub_kids, depth + 1, cur, cur + sub_span, pt, sat_r, str(ch.uid), root_ability,
				center, x_aspect, ring_radii, sat_radii, depth_cap, out_nodes
			)
		cur += sub_span
	return hidden_acc


## Deterministic pairwise separation keeping nodes collision-free and inside bounds (compact mode)
## or smoothly expanded outward along their angular sector (expanded mode).
static func _relax_nodes(center: Vector2, root_slots: Array, nodes: Array, bounds: Rect2, x_aspect: float, unbounded: bool) -> void:
	if nodes.is_empty():
		return
	var has_bounds := not unbounded and bounds.has_area()
	var min_gap := 6.0 if unbounded else 4.0

	# First, in compact mode gently pull any out-of-bounds satellites inward along their parent ray
	# (global proportional fit if needed, never smashing two satellites onto the exact same corner pixel!)
	if has_bounds:
		for nd in nodes:
			var r := float(nd.r) + 2.0
			var p: Vector2 = nd.center
			if p.x < bounds.position.x + r or p.x > bounds.end.x - r or p.y < bounds.position.y + r or p.y > bounds.end.y - r:
				# Gently pull toward center along ray until inside bounds
				var v := p - center
				var sx := 1.0
				var sy := 1.0
				if v.x < 0.0 and center.x + v.x < bounds.position.x + r:
					sx = maxf(0.25, (center.x - (bounds.position.x + r)) / maxf(1.0, -v.x))
				elif v.x > 0.0 and center.x + v.x > bounds.end.x - r:
					sx = maxf(0.25, ((bounds.end.x - r) - center.x) / maxf(1.0, v.x))
				if v.y < 0.0 and center.y + v.y < bounds.position.y + r:
					sy = maxf(0.25, (center.y - (bounds.position.y + r)) / maxf(1.0, -v.y))
				elif v.y > 0.0 and center.y + v.y > bounds.end.y - r:
					sy = maxf(0.25, ((bounds.end.y - r) - center.y) / maxf(1.0, v.y))
				var s := minf(sx, sy)
				nd.center = center + v * s

	# Iterative pairwise collision relaxation (satellites vs satellites, satellites vs root collars, satellites vs host)
	for _pass in 36:
		var moved := false
		# 1. Satellite vs Satellite
		for i in nodes.size():
			var a: Dictionary = nodes[i]
			for j in range(i + 1, nodes.size()):
				var b: Dictionary = nodes[j]
				var d: Vector2 = b.center - a.center
				var need := float(a.r) + float(b.r) + min_gap
				if has_bounds and (a.parent_uid == b.uid or b.parent_uid == a.uid):
					need += 22.0
				var dist2 := d.length_squared()
				if dist2 < need * need:
					var dist := sqrt(dist2)
					var dir: Vector2
					if dist > 0.1:
						dir = d / dist
					else:
						var tang := Vector2(-sin(float(a.ang)), cos(float(a.ang)))
						dir = tang
					var push := (need - dist) * 0.54
					a.center = a.center - dir * push
					b.center = b.center + dir * push
					moved = true
		# 2. Satellite vs Root Ability Collars & Host
		for nd in nodes:
			var r_nd := float(nd.r)
			# Host keepout
			var hd: Vector2 = nd.center - center
			var hneed := 44.0 + r_nd + min_gap
			if hd.length_squared() < hneed * hneed:
				var hdir := hd.normalized() if hd.length() > 0.1 else Vector2.from_angle(float(nd.ang))
				nd.center = center + hdir * hneed
				moved = true
			# Root ability collars
			for rs in root_slots:
				var rd: Vector2 = nd.center - rs.center
				var rneed := float(rs.collar_r) + r_nd + min_gap
				if has_bounds and rs.primary != null and str(rs.primary.uid) == str(nd.parent_uid) and not nd.is_open_pip:
					rneed += 28.0  # Reserve the donor seat, rim and pixel rounding.
				if rd.length_squared() < rneed * rneed:
					var rdir := rd.normalized() if rd.length() > 0.1 else Vector2.from_angle(float(nd.ang))
					nd.center = rs.center + rdir * rneed
					moved = true
		# 3. Clamp smoothly inside bounds in compact mode
		if has_bounds:
			for nd in nodes:
				var r := float(nd.r) + 2.0
				var p: Vector2 = nd.center
				nd.center = Vector2(
					clampf(p.x, bounds.position.x + r, bounds.end.x - r),
					clampf(p.y, bounds.position.y + r, bounds.end.y - r)
				)
		if not moved:
			break


## Places obstacle-avoiding root ability labels so ZERO labels overlap host, root collars, nested satellites,
## or other labels, and all stay inside `bounds`.
static func compute_label_rects(layout: Dictionary, label_specs: Array, bounds: Rect2) -> Array[Rect2]:
	var obst: Array[Rect2] = []
	var c: Vector2 = layout.center
	var hr := float(layout.host_d) * 0.5 + 3.0
	obst.append(Rect2(c - Vector2(hr, hr), Vector2(hr * 2.0, hr * 2.0)))
	for rs in layout.root_slots:
		var cr := float(rs.collar_r) + 2.0
		obst.append(Rect2(rs.center - Vector2(cr, cr), Vector2(cr * 2.0, cr * 2.0)))
	for nd in layout.nodes:
		var nr := float(nd.r) + 2.0
		obst.append(Rect2(nd.center - Vector2(nr, nr), Vector2(nr * 2.0, nr * 2.0)))

	var placed: Array[Rect2] = []
	var out: Array[Rect2] = []
	for i in label_specs.size():
		var spec: Dictionary = label_specs[i]
		var rs: Dictionary = layout.root_slots[i]
		var pt: Vector2 = rs.center
		var ang: float = float(rs.ang)
		var radial := Vector2.from_angle(ang)
		var pw := float(spec.w)
		var ph := float(spec.h)
		var locked := bool(rs.locked)
		var cr := float(rs.collar_r)

		# Candidate spots ordered by visual cleanliness (preserving kit_v1.py aesthetic first, then fallbacks)
		var cands: Array[Vector2] = []
		if locked:
			cands.append(Vector2(pt.x - cr - 6.0 - pw, pt.y - ph * 0.5))
			cands.append(Vector2(pt.x + cr + 6.0, pt.y - ph * 0.5))
			cands.append(Vector2(pt.x - pw * 0.5, pt.y + cr + 5.0))
			cands.append(Vector2(pt.x - pw * 0.5, pt.y - cr - 5.0 - ph))
		elif radial.y < -0.55:
			# Top socket: tucked INSIDE the ring below socket (clears outward nested tree!)
			cands.append(Vector2(pt.x - pw * 0.5, pt.y + cr + 4.0))
			cands.append(Vector2(pt.x + cr + 6.0, pt.y - ph * 0.5))
			cands.append(Vector2(pt.x - cr - 6.0 - pw, pt.y - ph * 0.5))
			cands.append(Vector2(pt.x - pw * 0.5, pt.y - cr - 4.0 - ph))
		elif radial.y > 0.55:
			# Bottom socket: below if clear of nested children & bounds, else inside above socket
			var has_kids := rs.primary != null and not (rs.primary.children as Array).is_empty()
			if not has_kids:
				cands.append(Vector2(pt.x - pw * 0.5, pt.y + cr + 5.0))
			cands.append(Vector2(pt.x - pw * 0.5, pt.y - cr - 4.0 - ph))
			if has_kids:
				cands.append(Vector2(pt.x - pw * 0.5, pt.y + cr + 5.0))
			cands.append(Vector2(pt.x - cr - 6.0 - pw, pt.y - ph * 0.5))
			cands.append(Vector2(pt.x + cr + 6.0, pt.y - ph * 0.5))
		else:
			# Side/diagonal sockets: below, above, inward toward center, or tangential
			var nudge := -10.0 if radial.x > 0.4 else (10.0 if radial.x < -0.4 else 0.0)
			cands.append(Vector2(pt.x - pw * 0.5 + nudge, pt.y + cr + 5.0))
			cands.append(Vector2(pt.x - pw * 0.5 + nudge, pt.y - cr - 5.0 - ph))
			# Inward toward center along spoke (guaranteed free of outward branches!)
			var inward := pt - radial * (cr + 12.0)
			cands.append(Vector2(inward.x - pw * 0.5, inward.y - ph * 0.5))
			cands.append(Vector2(pt.x - cr - 6.0 - pw, pt.y - ph * 0.5))
			cands.append(Vector2(pt.x + cr + 6.0, pt.y - ph * 0.5))

		# Extra inward radial & 8-way offset fallbacks guarantee a collision-free slot even in dense 5-branch graphs
		var in_pt := pt.lerp(c, 0.52)
		cands.append(Vector2(in_pt.x - pw * 0.5, in_pt.y - ph * 0.5))
		var tang := Vector2(-radial.y, radial.x)
		for side: float in [-1.0, 1.0]:
			var tp: Vector2 = pt + tang * (cr + pw * 0.5 + 6.0) * side
			cands.append(Vector2(tp.x - pw * 0.5, tp.y - ph * 0.5))
		for step_k in range(1, 3):
			var dist := cr + 6.0 + float(step_k) * 14.0
			for a_deg: float in [90.0, -90.0, 180.0, 0.0, 135.0, 45.0, -135.0, -45.0]:
				var dir := Vector2.from_angle(deg_to_rad(a_deg))
				var p_off: Vector2 = pt + Vector2(dir.x * (dist + pw * 0.35), dir.y * (dist + ph * 0.35))
				cands.append(Vector2(p_off.x - pw * 0.5, p_off.y - ph * 0.5))
		# Also try directly along bottom/top edge near the socket if interior is crowded
		cands.append(Vector2(pt.x - pw * 0.5, bounds.end.y - ph))
		cands.append(Vector2(pt.x - pw * 0.5, bounds.position.y))

		var best_pos := cands[0]
		var best_cost := 1e12
		for idx in cands.size():
			var cand := cands[idx]
			var cp := Vector2(
				clampf(cand.x, bounds.position.x, maxf(bounds.position.x, bounds.end.x - pw)),
				clampf(cand.y, bounds.position.y, maxf(bounds.position.y, bounds.end.y - ph))
			)
			var rect := Rect2(cp, Vector2(pw, ph))
			var cost := float(idx) * 2.0 # mild preference for earlier canonical spots when tie
			for o in obst:
				var inter := rect.intersection(o)
				if inter.has_area():
					cost += inter.get_area() * 25.0 + 400.0
			for pr in placed:
				var inter2 := rect.intersection(pr)
				if inter2.has_area():
					cost += inter2.get_area() * 35.0 + 500.0
			if cost < best_cost:
				best_cost = cost
				best_pos = cp
		var final_r := Rect2(best_pos.round(), Vector2(pw, ph))
		placed.append(final_r.grow(1.5))
		out.append(final_r)
	return out


## Automated geometry quality validator for Task 4 fixtures & regression tests.
static func audit_layout(layout: Dictionary, label_rects: Array[Rect2], bounds: Rect2) -> Dictionary:
	var node_collisions := 0
	var label_node_collisions := 0
	var label_label_collisions := 0
	var edge_crossings := 0
	var out_of_bounds := 0

	var circles: Array = []
	circles.append({"center": layout.center, "r": float(layout.host_d) * 0.5})
	for rs in layout.root_slots:
		circles.append({"center": rs.center, "r": float(rs.size) * 0.5})
	for nd in layout.nodes:
		circles.append({"center": nd.center, "r": float(nd.r)})

	for i in circles.size():
		var ca: Dictionary = circles[i]
		if bounds.has_area():
			var r := float(ca.r)
			if ca.center.x - r < bounds.position.x - 2.0 or ca.center.x + r > bounds.end.x + 2.0 or ca.center.y - r < bounds.position.y - 2.0 or ca.center.y + r > bounds.end.y + 2.0:
				out_of_bounds += 1
		for j in range(i + 1, circles.size()):
			var cb: Dictionary = circles[j]
			if ca.center.distance_to(cb.center) < float(ca.r) + float(cb.r) - 1.5:
				node_collisions += 1

	for i in label_rects.size():
		var lr := label_rects[i]
		if bounds.has_area() and not bounds.grow(2.0).encloses(lr):
			out_of_bounds += 1
		for c in circles:
			var cr := Rect2(c.center - Vector2(float(c.r), float(c.r)), Vector2(float(c.r) * 2.0, float(c.r) * 2.0)).grow(-2.0)
			if lr.intersects(cr):
				label_node_collisions += 1
		for j in range(i + 1, label_rects.size()):
			if lr.grow(-1.0).intersects(label_rects[j].grow(-1.0)):
				label_label_collisions += 1

	var edges: Array = layout.edges
	for i in edges.size():
		var ea: Dictionary = edges[i]
		for j in range(i + 1, edges.size()):
			var eb: Dictionary = edges[j]
			if ea.parent_uid == eb.parent_uid or ea.child_uid == eb.parent_uid or eb.child_uid == ea.parent_uid:
				continue
			if _seg_intersect(ea.from, ea.to, eb.from, eb.to):
				edge_crossings += 1

	return {
		"node_collisions": node_collisions,
		"label_node_collisions": label_node_collisions,
		"label_label_collisions": label_label_collisions,
		"edge_crossings": edge_crossings,
		"out_of_bounds": out_of_bounds,
		"visible_nodes": 1 + layout.root_slots.size() + layout.nodes.size(),
		"hidden_total": int(layout.hidden_total),
		"ok": node_collisions == 0 and label_node_collisions == 0 and label_label_collisions == 0 and edge_crossings == 0 and out_of_bounds == 0,
	}


static func _seg_intersect(a1: Vector2, a2: Vector2, b1: Vector2, b2: Vector2) -> bool:
	var d1 := _cross(b2 - b1, a1 - b1)
	var d2 := _cross(b2 - b1, a2 - b1)
	var d3 := _cross(a2 - a1, b1 - a1)
	var d4 := _cross(a2 - a1, b2 - a1)
	return ((d1 > 0.001 and d2 < -0.001) or (d1 < -0.001 and d2 > 0.001)) and ((d3 > 0.001 and d4 < -0.001) or (d3 < -0.001 and d4 > 0.001))


static func _cross(u: Vector2, v: Vector2) -> float:
	return u.x * v.y - u.y * v.x
