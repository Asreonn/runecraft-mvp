extends RefCounted
## Stateless Crafting Engine V4 mode, capability-adapter and sibling-transform registry.
## Twin of rules/python/rune_modes.py. Zero member variables, zero preload cycles, zero rune-pair branches.

const MODE_NATIVE_ROOT := "native_root"
const MODE_MECHANIC_FUSION := "mechanic_fusion"
const MODE_NATIVE_ATTACK := "native_attack"
const MODE_ROOT_REPLACEMENT := "root_replacement"
const MODE_LEGACY_BUNDLE := "legacy_bundle"
const MAX_ROOT_REPLACE_DEPTH := 16


static func _ability(spec: Dictionary, rune_id: String, ability_id: String) -> Variant:
	if ability_id.is_empty() or not spec.runes.has(rune_id):
		return null
	var r: Dictionary = spec.runes[rune_id]
	if r.has("ability_by_id"):
		return r.ability_by_id.get(ability_id)
	for a in r.get("abilities", []):
		if str(a.get("id", "")) == ability_id:
			return a
	return null


static func is_g1_pick(spec: Dictionary, rune_id: String, pick: String) -> bool:
	var a = _ability(spec, rune_id, pick)
	return a != null and int(a.grade) == 1


static func resolve_craft_mode(spec: Dictionary, node: Dictionary, depth: int) -> String:
	if depth == 0:
		if node.has("root_replacement") and node.root_replacement is Dictionary and not node.root_replacement.is_empty():
			return MODE_ROOT_REPLACEMENT
		return MODE_NATIVE_ROOT
	if not node.has("pick") or str(node.pick).is_empty():
		return MODE_LEGACY_BUNDLE
	if is_g1_pick(spec, str(node.get("rune", "")), str(node.pick)):
		return MODE_NATIVE_ATTACK
	return MODE_MECHANIC_FUSION


## Highest grade used by a prepared rune A: its own grade (all open natural abilities up to A.grade),
## any populated graft slot's unlock grade, and any nested root_replacement's max_used_grade.
static func max_used_grade(spec: Dictionary, node: Dictionary, _seen: Array = []) -> int:
	if not node is Dictionary or not node.has("rune"):
		return 1
	for prev in _seen:
		if is_same(prev, node):
			return 5
	var next_seen := _seen + [node]
	var mg := clampi(int(node.get("grade", 1)), 1, 5)
	var rid := str(node.get("rune", ""))
	if spec.runes.has(rid):
		for ab in node.get("grafts", {}):
			var kids: Array = node.grafts[ab]
			if not kids.is_empty():
				var ab_def = _ability(spec, rid, str(ab))
				if ab_def != null:
					mg = maxi(mg, int(ab_def.grade))
	if node.has("root_replacement") and node.root_replacement is Dictionary:
		mg = maxi(mg, max_used_grade(spec, node.root_replacement, next_seen))
	return mg


## Unwraps chained Mode C carriers (B=(A) -> A) without ever merging A+B.
static func effective_root(node: Dictionary) -> Dictionary:
	var cur := node
	var steps := 0
	while cur is Dictionary and cur.has("root_replacement") and cur.root_replacement is Dictionary and not cur.root_replacement.is_empty() and steps < MAX_ROOT_REPLACE_DEPTH:
		cur = cur.root_replacement
		steps += 1
	return cur


## Collects graft arrays across every layer in a Mode C root_replacement chain (innermost -> outermost).
## When `outer_only_ability` is non-empty (Mode B G1 pick on a carrier), the outermost carrier contributes
## ONLY its `outer_only_ability` slot while all prepared inner layers contribute all their open slots.
static func collect_replacement_grafts(node: Dictionary, outer_only_ability := "") -> Dictionary:
	var chain: Array = []
	var cur := node
	var seen: Array = []
	while cur is Dictionary and chain.size() <= MAX_ROOT_REPLACE_DEPTH:
		var cyclic := false
		for prev in seen:
			if is_same(prev, cur):
				cyclic = true
				break
		if cyclic:
			break
		seen.append(cur)
		chain.append(cur)
		if cur.has("root_replacement") and cur.root_replacement is Dictionary and not cur.root_replacement.is_empty():
			cur = cur.root_replacement
		else:
			break
	chain.reverse()
	var merged: Dictionary = {}
	for i in chain.size():
		var layer: Dictionary = chain[i]
		var is_outer: bool = (i == chain.size() - 1) and chain.size() > 1
		var gmap: Variant = layer.get("grafts", {})
		if not gmap is Dictionary:
			continue
		for ab in gmap:
			if is_outer and not outer_only_ability.is_empty() and str(ab) != outer_only_ability:
				continue
			var kids: Variant = gmap[ab]
			if kids is Array and not kids.is_empty():
				if not merged.has(ab):
					merged[ab] = []
				merged[ab].append_array(kids)
	return merged


static func any_blessed_in_chain(node: Dictionary) -> bool:
	var cur := node
	var steps := 0
	while cur is Dictionary and steps <= MAX_ROOT_REPLACE_DEPTH:
		if cur.get("blessed", false):
			return true
		if cur.has("root_replacement") and cur.root_replacement is Dictionary and not cur.root_replacement.is_empty():
			cur = cur.root_replacement
			steps += 1
		else:
			break
	return false


## Validates Mode C (ROOT_REPLACEMENT): prepared A transferred into same-family carrier B.
## Returns {} if valid, or {"code": ..., "need": ..., "have": ..., "reason": ...}.
static func validate_root_replacement(spec: Dictionary, carrier_b: Dictionary, prepared_a: Dictionary) -> Dictionary:
	if not carrier_b is Dictionary or not prepared_a is Dictionary:
		return {"code": "root_invalid", "reason": "invalid_node"}
	var br := str(carrier_b.get("rune", ""))
	var ar := str(prepared_a.get("rune", ""))
	if not spec.runes.has(br) or not spec.runes.has(ar):
		return {"code": "unknown_rune", "reason": ar if not spec.runes.has(ar) else br}
	if ar != br:
		return {"code": "root_family_mismatch", "reason": "family_mismatch"}
	# Check object cycle and depth cap along root_replacement chain
	var cur := prepared_a
	var depth := 0
	var seen: Array = [carrier_b]
	while cur is Dictionary:
		for s in seen:
			if is_same(s, cur):
				return {"code": "root_cycle", "reason": "cycle"}
		seen.append(cur)
		depth += 1
		if depth > MAX_ROOT_REPLACE_DEPTH:
			return {"code": "root_cycle", "reason": "depth"}
		if cur.has("root_replacement") and cur.root_replacement is Dictionary:
			cur = cur.root_replacement
		else:
			break
	var need := max_used_grade(spec, prepared_a)
	var have := int(carrier_b.get("grade", 0))
	if have < need:
		return {"code": "root_grade_too_low", "need": need, "have": have, "reason": "grade"}
	return {}


## Typed capability summary of the receiving host slot (zero rune-ID checks).
static func host_capabilities(spec: Dictionary, host: Dictionary) -> Dictionary:
	var carrier := str(host.get("carrier", "event"))
	var st = host.get("status")
	var sm = host.get("summon")
	var dot_list: Array = spec.get("vnext", {}).get("statuses_dot", ["burn", "poison", "bleed", "imprint"])
	var has_dot: bool = st != null and str(st.params.get("status", "")) in dot_list
	var has_mark: bool = st != null and str(st.params.get("status", "")) == "mana_mark"
	return {
		"carrier": carrier,
		"has_target": true,
		"has_world_position": true,
		"has_direction": true,
		"has_status": st != null,
		"has_dot_status": has_dot,
		"has_mark_status": has_mark,
		"has_summon": sm != null,
		"summon_family": str(sm.family) if sm != null else "",
		"has_ally_anchor": true,
		"ally_anchor_kind": "summon" if sm != null else "tower_or_castle",
		"has_damage": carrier in ["projectile_hit", "impact_hit", "entity_attack", "dot_tick", "impact_area", "decompression_splash", "field", "retarget", "movement", "threshold", "event"],
		"has_link_graph": true,
		"is_repeatable": carrier != "death",
	}


## Resolves generic capability adapters for a Mode A donor ability on a host context.
## Returns {"ok": bool, "adapter": String, "anchor_fallback": String, "reason": String}.
static func resolve_adapter(spec: Dictionary, ability: Dictionary, host: Dictionary) -> Dictionary:
	var caps := host_capabilities(spec, host)
	var v4: Dictionary = ability.get("v4", {})
	var reqs: Array = v4.get("requires", [])
	for req in reqs:
		match str(req):
			"strict_ally_unit":
				if not bool(caps.has_summon):
					return {"ok": false, "adapter": "", "anchor_fallback": "", "reason": "requires_ally_unit"}
			"world_position":
				if not bool(caps.has_world_position):
					return {"ok": false, "adapter": "", "anchor_fallback": "", "reason": "requires_world_position"}
			"target":
				if not bool(caps.has_target):
					return {"ok": false, "adapter": "", "anchor_fallback": "", "reason": "requires_target"}
			"repeatable":
				if not bool(caps.is_repeatable):
					return {"ok": false, "adapter": "", "anchor_fallback": "", "reason": "requires_repeatable_event"}
	var g: Dictionary = ability.get("graft", {})
	var adapter := "direct"
	var fallback := ""
	if g.has("counter_fallback") and not bool(caps.has_dot_status):
		adapter = "threshold_counter"
		fallback = "valid_event_counter"
	elif g.has("cadence_fallback") and not bool(caps.has_dot_status) and not (g.has("summon_patch") and str(caps.summon_family) == str(g.summon_patch.get("family", ""))):
		adapter = "cadence_ramp"
		fallback = "host_cadence_ramp"
	elif "ally_anchor" in reqs:
		adapter = "ally_summon" if bool(caps.has_summon) else "ally_tower_castle"
		fallback = "" if bool(caps.has_summon) else "tower_or_castle"
	elif str(g.get("mode", "")) == "transform" and not bool(caps.has_status):
		adapter = str(g.get("adapter", "imprint"))
		fallback = adapter
	return {"ok": true, "adapter": adapter, "anchor_fallback": fallback, "reason": ""}


## Order-independent merge of transform patches onto a host status op (T-16).
## Stores pre-transform base stats once on the op's transient metadata so applying sibling transforms
## in any order yields identical final parameters and dps/per_tile scaling.
static func apply_transform_normalized(spec: Dictionary, status_op: Dictionary, patch: Dictionary, depth: int) -> float:
	var p: Dictionary = status_op.params
	var rules: Dictionary = spec.vnext.transform_keys
	if not status_op.has("_tf_base"):
		status_op["_tf_base"] = {
			"max_stacks": maxf(1.0, float(p.get("max_stacks", 1))),
			"accel": float(p.get("accel", 1.0)) if float(p.get("accel", 1.0)) > 0.0 else 1.0,
			"dps": float(p.get("dps", 0.0)),
			"has_dps": p.has("dps"),
			"per_tile": float(p.get("per_tile", 0.0)),
			"has_per_tile": p.has("per_tile"),
			"min_depth": depth,
		}
	var base: Dictionary = status_op["_tf_base"]
	base.min_depth = mini(int(base.min_depth), depth)
	for k in patch:
		var v = patch[k]
		if v is bool:
			p[k] = bool(p.get(k, false)) or v
			continue
		if k == "extra_max_stacks":
			var cur := int(p.get("extra_max_stacks", 0))
			p["extra_max_stacks"] = maxi(cur, int(v))
			continue
		var rule := str(rules.get(k, "max"))
		if not p.has(k) or (not p[k] is bool and float(p.get(k, 0)) == 0.0):
			p[k] = v
		elif rule == "min":
			p[k] = minf(float(p[k]), float(v))
		elif rule == "add":
			p[k] = float(p[k]) + float(v)
		else:
			p[k] = maxf(float(p[k]), float(v))
	var old_max := float(base.max_stacks)
	var old_acc := float(base.accel)
	var new_max := old_max + float(p.get("extra_max_stacks", 0))
	var new_acc := float(p.get("accel", 1.0)) if float(p.get("accel", 1.0)) > 0.0 else 1.0
	var before := old_max / pow(old_acc, old_max - 1.0)
	var after := new_max / pow(new_acc, new_max - 1.0)
	var f := maxf(1.0, after / before)
	if f > 1.0:
		var pv: Dictionary = spec.vnext.pressure
		var mt := pow(f, -float(pv.alpha)) * pow(float(pv.depth_base), maxi(0, int(base.min_depth) - 1))
		if bool(base.has_dps):
			p["dps"] = float(base.dps) * mt
		if bool(base.has_per_tile):
			p["per_tile"] = float(base.per_tile) * mt
		p["transform_r"] = f
	return f
