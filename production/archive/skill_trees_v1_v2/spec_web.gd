extends RefCounted
## Specialization web (Uzmanlık Ağı) engine (F6, 2026-11-20). Data: data/meta/specialization_v1.json (202 nodes,
## undirected `neighbors_any`, hybrid `requires_active_all`, Grace `required_discovery_all`, exclusive groups, five
## oath origins around hub U00), statuses/effects in data/meta/meta_registry_v1.json, rules in meta_rules_v1.json.
##
## A profile (account.gd) = {oath_id, active_node_ids (allocation order), planned_node_ids (ghost route),
## last_valid_active, validation_state}. GDD §5.2 checks:
##   used points = Σ cost of active nodes (the selected origin is free) ≤ account capacity ≤ 48;
##   every active node connects to the selected origin through active nodes (edges are physical: no bypass);
##   every discovery gate is owned (central Grace policy: an unfinished gate is waived in development, logged);
##   both ends of a hybrid (+) link are active; at most one node per exclusive group;
##   F6 addition: a node can be ACTIVE only when its effect is implemented (rules spec.ready_*); otherwise it can
##   only be planned. Nothing here ever adds a node by itself; an invalid profile becomes `needs_review` and runs use
##   its last valid build until the player repairs it (free). Respec is free and only outside a run.

const Account := preload("res://scripts/meta/account.gd")
const Grace := preload("res://scripts/meta/grace_tree.gd")
const DATA_PATH := "res://data/meta/specialization_v2.json"      # v2 (23 Kas): 23-node four-branch tree, tools/meta/spec_v2.py

static var _data: Dictionary = {}
static var _by_id: Dictionary = {}
static var _adj: Dictionary = {}
static var _status: Dictionary = {}
static var _group_of: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		for n in _data.nodes:
			_by_id[str(n.id)] = n
			_adj[str(n.id)] = {}
		for n in _data.nodes:
			for m in n.neighbors_any + n.requires_active_all:
				_adj[str(n.id)][str(m)] = true
				_adj[str(m)][str(n.id)] = true
		var reg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/meta/meta_registry_v1.json"))
		for r in reg.nodes:
			if str(r.tree) == "specialization": _status[str(r.node_id)] = r
		for g in _data.exclusive_groups:
			for id in _data.exclusive_groups[g]: _group_of[str(id)] = str(g)
	return _data


static func node(id: String) -> Dictionary:
	data()
	return _by_id.get(id, {})


static func status(id: String) -> String:
	data()
	return str(_status.get(id, {}).get("implementation_status", "planned"))


static func effect_id(id: String) -> String:
	data()
	return str(_status.get(id, {}).get("effect_id", ""))


static func params(id: String) -> Dictionary:
	data()
	return _status.get(id, {}).get("params", {})


## Registry params of the first node that carries `effect_id` (F7 test/developer helper).
static func params_of_effect(effect_id: String) -> Dictionary:
	data()
	for id in _status:
		if str(_status[id].get("effect_id", "")) == effect_id:
			return (_status[id].get("params", {}) as Dictionary).duplicate(true)
	return {}


static func rules() -> Dictionary:
	return Account.rules().spec


static func cap() -> int:
	return int(Account.rules().spec_capacity.max)


static func origin_of(oath: String) -> String:
	return str(data().origins.get(oath, ""))


static func oaths() -> Array:
	return data().origins.keys()


## Its effect exists in the game (so it may be active). Planned nodes never.
static func effect_ready(id: String) -> bool:
	if status(id) == "planned" or node(id).is_empty():
		return false
	var eff := effect_id(id)
	if eff in rules().ready_effects:
		return true
	for p in rules().ready_prefixes:
		if eff.begins_with(str(p)): return true
	return false


## Plannable = scheduled or ready (a ghost route never points at content that is not even scheduled).
static func plannable(id: String) -> bool:
	return not node(id).is_empty() and status(id) != "planned"


static func cost(id: String, oath: String) -> int:
	return 0 if id == origin_of(oath) else int(node(id).get("cost", 0))


## Discovery gates: Grace nodes, under the central policy (owned, or an unfinished gate waived in development).
static func gates_ok(account, id: String, waivers: Array = []) -> bool:
	var own := Grace.owned(account)
	for g in node(id).get("required_discovery_all", []):
		if own.has(str(g)):
			continue
		if not Grace.playable(str(g)) and Grace.waives_unready():
			waivers.append({"kind": "unready_gate", "id": str(g), "why": "gate %s is %s (not implemented yet); development channel waives it" % [g, Grace.status(str(g))]})
			continue
		return false
	return true


static func oath_open(account, oath: String) -> bool:
	var o := origin_of(oath)
	return o != "" and gates_ok(account, o)


static func used_points(profile: Dictionary) -> int:
	var oath := str(profile.get("oath_id", ""))
	var n := 0
	for id in profile.get("active_node_ids", []):
		n += cost(str(id), oath)
	return n


## Active nodes reachable from the origin through active nodes only.
static func _reachable(active: Array, origin: String) -> Dictionary:
	data()
	var on := {}
	for id in active: on[str(id)] = true
	var seen := {}
	if not on.has(origin):
		return seen
	var q: Array = [origin]
	seen[origin] = true
	while not q.is_empty():
		var k: String = q.pop_front()
		for m in _adj.get(k, {}):
			if on.has(m) and not seen.has(m):
				seen[m] = true
				q.append(m)
	return seen


## GDD §5.2 (+ F6 readiness). {valid, errors: [{id, why}], used, capacity}
static func validate(account, profile: Dictionary) -> Dictionary:
	data()
	var oath := str(profile.get("oath_id", ""))
	var origin := origin_of(oath)
	var active: Array = profile.get("active_node_ids", [])
	var errors: Array = []
	var used := used_points(profile)
	var capacity: int = account.spec_capacity()
	if origin == "":
		errors.append({"id": "", "why": "unknown_oath"})
	elif not oath_open(account, oath):
		errors.append({"id": origin, "why": "oath_locked"})
	if used > capacity:
		errors.append({"id": "", "why": "capacity"})
	var reach := _reachable(active, origin)
	var groups := {}
	for id in active:
		var k := str(id)
		if node(k).is_empty():
			errors.append({"id": k, "why": "unknown"}); continue
		if str(node(k).type) == "origin" and k != origin:
			errors.append({"id": k, "why": "other_origin"})
		if not effect_ready(k):
			errors.append({"id": k, "why": "not_ready"})
		if not reach.has(k):
			errors.append({"id": k, "why": "disconnected"})
		if not gates_ok(account, k):
			errors.append({"id": k, "why": "gate"})
		for h in node(k).requires_active_all:
			if not str(h) in active: errors.append({"id": k, "why": "hybrid"})
		if _group_of.has(k):
			if groups.has(_group_of[k]): errors.append({"id": k, "why": "exclusive"})
			groups[_group_of[k]] = true
	return {"valid": errors.is_empty(), "errors": errors, "used": used, "capacity": capacity}


## Re-validates and stores the state; a valid build becomes the profile's last valid build.
static func refresh(account, profile: Dictionary) -> Dictionary:
	var v := validate(account, profile)
	profile["validation_state"] = "valid" if v.valid else "needs_review"
	if v.valid:
		profile["last_valid_active"] = (profile.active_node_ids as Array).duplicate()
	return v


## The build a run uses: the profile if valid, else its last valid build if that still validates, else the bare origin.
static func run_build(account, profile: Dictionary) -> Array:
	if validate(account, profile).valid:
		return (profile.active_node_ids as Array).duplicate()
	var last := profile.duplicate(true)
	last.active_node_ids = profile.get("last_valid_active", [])
	if not (last.active_node_ids as Array).is_empty() and validate(account, last).valid:
		return (last.active_node_ids as Array).duplicate()
	var o := origin_of(str(profile.get("oath_id", "")))
	return [o] if o != "" and oath_open(account, str(profile.oath_id)) else []


# ------------------------------------------------------------------ editing (outside runs; respec is free)

## {ok, reason, swap}: reason "" | active | unknown | origin | not_ready | gate | hybrid | disconnected | points | exclusive
static func can_allocate(account, profile: Dictionary, id: String) -> Dictionary:
	data()
	var out := {"ok": false, "reason": "", "swap": ""}
	var active: Array = profile.get("active_node_ids", [])
	var oath := str(profile.get("oath_id", ""))
	if node(id).is_empty(): out.reason = "unknown"; return out
	if id in active: out.reason = "active"; return out
	if str(node(id).type) == "origin": out.reason = "origin"; return out
	if not effect_ready(id): out.reason = "not_ready"; return out
	if not gates_ok(account, id): out.reason = "gate"; return out
	for h in node(id).requires_active_all:
		if not str(h) in active: out.reason = "hybrid"; return out
	var touches := false
	for m in _adj[id]:
		if m in active: touches = true
	if not touches: out.reason = "disconnected"; return out
	var free: int = account.spec_capacity() - used_points(profile)
	if _group_of.has(id):
		for other in data().exclusive_groups[_group_of[id]]:
			if str(other) != id and str(other) in active:
				if not bool(rules().exclusive_swap) or not dependents(profile, str(other)).is_empty():
					out.reason = "exclusive"; return out
				out.swap = str(other)
				free += cost(str(other), oath)
	if cost(id, oath) > free: out.reason = "points"; return out
	out.ok = true
	return out


static func _profile(account, profile_id: String) -> Dictionary:
	return account.profile(profile_id)


static func allocate(account, profile_id: String, id: String) -> Dictionary:
	var p := _profile(account, profile_id)
	var ev := can_allocate(account, p, id)
	if not ev.ok:
		return ev
	if ev.swap != "":
		p.active_node_ids.erase(ev.swap)       # GDD 2.2: the old doctrine leaves first
	p.active_node_ids.append(id)
	p.planned_node_ids.erase(id)
	refresh(account, p)
	account.save()
	return ev


## Active nodes that would lose their link to the origin if `id` were removed.
static func dependents(profile: Dictionary, id: String) -> Array:
	var origin := origin_of(str(profile.get("oath_id", "")))
	var rest: Array = (profile.get("active_node_ids", []) as Array).filter(func(x): return str(x) != id)
	var reach := _reachable(rest, origin)
	var out: Array = rest.filter(func(x): return not reach.has(str(x)))
	for k in rest:   # hybrids that need the removed node
		if id in node(str(k)).get("requires_active_all", []) and not k in out: out.append(k)
	return out


## Refuses when other nodes depend on `id`, unless `with_subtree` (then they go too). Never removes the origin.
static func deallocate(account, profile_id: String, id: String, with_subtree := false) -> Dictionary:
	var p := _profile(account, profile_id)
	var out := {"ok": false, "removed": []}
	if not id in p.active_node_ids or id == origin_of(str(p.oath_id)):
		return out
	var deps := dependents(p, id)
	if not deps.is_empty() and not with_subtree:
		out["dependents"] = deps
		return out
	for k in [id] + deps:
		p.active_node_ids.erase(k)
		out.removed.append(k)
	out.ok = true
	refresh(account, p)
	account.save()
	return out


## Free respec: back to the bare origin (the plan stays).
static func reset(account, profile_id: String) -> void:
	var p := _profile(account, profile_id)
	var o := origin_of(str(p.oath_id))
	p.active_node_ids = [o] if o != "" else []
	refresh(account, p)
	account.save()


## Changing the oath never deletes nodes: the profile may become needs_review until repaired or re-oathed.
static func set_oath(account, profile_id: String, oath: String) -> bool:
	var p := _profile(account, profile_id)
	if origin_of(oath) == "" or not oath_open(account, oath):
		return false
	var old := origin_of(str(p.oath_id))
	p.active_node_ids.erase(old)
	p.oath_id = oath
	p.active_node_ids.insert(0, origin_of(oath))
	refresh(account, p)
	account.save()
	return true


## Free repair: keeps the largest valid part in allocation order, adds nothing.
static func repair(account, profile_id: String) -> Array:
	var p := _profile(account, profile_id)
	var oath := str(p.oath_id)
	var origin := origin_of(oath)
	var kept: Array = [origin] if origin != "" and oath_open(account, oath) else []
	var dropped: Array = []
	var groups := {}
	for id in p.active_node_ids:
		var k := str(id)
		if k == origin: continue
		var trial: Dictionary = p.duplicate(true)
		trial.active_node_ids = kept + [k]
		var ok: bool = effect_ready(k) and gates_ok(account, k) and str(node(k).get("type", "")) != "origin" \
			and _reachable(trial.active_node_ids, origin).has(k) and used_points(trial) <= account.spec_capacity() \
			and node(k).requires_active_all.all(func(h): return str(h) in kept) and not groups.has(_group_of.get(k, "-"))
		if ok:
			kept.append(k)
			if _group_of.has(k): groups[_group_of[k]] = true
		else:
			dropped.append(k)
	p.active_node_ids = kept
	refresh(account, p)
	account.save()
	return dropped


# ------------------------------------------------------------------ planned route (ghost nodes)

static func plan_add(account, profile_id: String, id: String) -> bool:
	var p := _profile(account, profile_id)
	if not plannable(id) or id in p.planned_node_ids or id in p.active_node_ids:
		return false
	p.planned_node_ids.append(id)
	account.save()
	return true


static func plan_remove(account, profile_id: String, id: String) -> bool:
	var p := _profile(account, profile_id)
	if not id in p.planned_node_ids:
		return false
	p.planned_node_ids.erase(id)
	account.save()
	return true


## One click: allocate planned nodes in order while points allow (skips what is not allocatable yet). Returns ids.
static func invest_plan(account, profile_id: String) -> Array:
	var p := _profile(account, profile_id)
	var done: Array = []
	var progress := true
	while progress:
		progress = false
		for id in (p.planned_node_ids as Array).duplicate():
			if can_allocate(account, p, str(id)).ok:
				allocate(account, profile_id, str(id))
				done.append(str(id))
				progress = true
	return done


## Allocatable now (for the temporary menu list), in data order.
static func frontier(account, profile: Dictionary) -> Array:
	var out: Array = []
	for n in data().nodes:
		if can_allocate(account, profile, str(n.id)).ok: out.append(str(n.id))
	return out
