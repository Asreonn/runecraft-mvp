extends RefCounted
## Shared node registry + validator of the two v3 skill trees (ST3, 2026-11-23; data/meta/grace_v3.json,
## data/meta/spec_v3.json written by tools/meta/trees_v3.py; rules data/meta/progression_v1.json).
##
## Grace (Lütuf, down): permanent purchases with Grace points (Progression.points_earned − spent). A node is
## buyable when ONE prerequisite is owned (soft any-of gates), its experience requirements are met and its eligibility
## holds. Start-open nodes and migrated v1 purchases (`legacy`) are owned for free. Never refunded.
##
## Specialization (Uzmanlık, up): HRP allocation (budget = min(HRP earned, spec.points_cap)). State = the profile's
## `active_node_ids`; a node is ACTIVE because it is allocated — there is no enabled flag. Every change is validated on
## the WHOLE resulting build (not only the touched neighbour): budget, connection to the root through active nodes
## (prerequisite edges + bridges, two-way), explicit exclusive groups, eligibility (Grace feature / rune / rune pool tag)
## and derived constraints (artifact slots, legendary capacity …) computed from Grace + every active modifier.
## Invalid changes are refused with a reason; nothing is ever removed silently. Changes are atomic (all or nothing) and
## only allowed between runs (`edit_lock`).

const Account := preload("res://scripts/meta/account.gd")
const Progression := preload("res://scripts/meta/progression.gd")
const PATHS := {"grace": "res://data/meta/grace_v3.json", "spec": "res://data/meta/spec_v3.json"}
const MAX_ARTIFACT_SLOTS := 8

static var _data: Dictionary = {}
static var _by: Dictionary = {}       # tree -> id -> node
static var _adj: Dictionary = {}      # tree -> id -> {neighbour: true}
static var _rune_tags: Dictionary = {}


static func data(tree: String) -> Dictionary:
	if not _data.has(tree):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATHS[tree]))
		_data[tree] = d
		_by[tree] = {}
		_adj[tree] = {}
		for n in d.nodes:
			_by[tree][str(n.id)] = n
			_adj[tree][str(n.id)] = {}
		for n in d.nodes:
			for p in n.prerequisites:
				_adj[tree][str(n.id)][str(p)] = true
				_adj[tree][str(p)][str(n.id)] = true
		for e in d.get("bridges", []):
			_adj[tree][str(e[0])][str(e[1])] = true
			_adj[tree][str(e[1])][str(e[0])] = true
	return _data[tree]


static func nodes(tree: String) -> Array:
	return data(tree).nodes


static func node(tree: String, id: String) -> Dictionary:
	data(tree)
	return _by[tree].get(id, {})


static func root(tree: String) -> String:
	return str(data(tree).root)


static func neighbors(tree: String, id: String) -> Array:
	data(tree)
	return _adj[tree].get(id, {}).keys()


static func rules() -> Dictionary:
	return Progression.rules()


# ------------------------------------------------------------------ rune tags (generic; a new rune gets them for free)

## Tags of a rune from its own spec row: rune:<id>, element:<e>, kind:<k>, + "summon" for the summon kinds.
static func rune_tags(rune_id: String) -> Array:
	if _rune_tags.is_empty():
		var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rune_mechanics_v1.json"))
		var summons: Array = rules().get("summon_kinds", ["volcano", "golem", "hive"])
		for r in spec.runes:
			var row: Dictionary = spec.runes[r]
			var t: Array = ["rune:" + str(r), "element:" + str(row.get("element", "")), "kind:" + str(row.get("kind", ""))]
			if str(row.get("kind", "")) in summons:
				t.append("summon")
			_rune_tags[str(r)] = t
	return _rune_tags.get(rune_id, ["rune:" + rune_id])


static func all_runes() -> Array:
	rune_tags("fire")
	return _rune_tags.keys()


# ------------------------------------------------------------------ GRACE

static func _grace_store(account) -> Dictionary:
	if not account.data.get("grace_v3") is Dictionary:
		account.data["grace_v3"] = {"owned": [], "legacy": []}
	var g: Dictionary = account.data.grace_v3
	for k in ["owned", "legacy"]:
		if not g.get(k) is Array: g[k] = []
	return g


## Every owned Grace node: start-open ∪ purchased ∪ migrated (legacy).
static func grace_owned(account) -> Dictionary:
	var out := {}
	for n in nodes("grace"):
		if bool(n.start_open): out[str(n.id)] = "start"
	var g := _grace_store(account)
	for id in g.legacy:
		if not node("grace", str(id)).is_empty(): out[str(id)] = "legacy"
	for id in g.owned:
		if not node("grace", str(id)).is_empty(): out[str(id)] = "bought"
	return out


static func grace_spent(account) -> int:
	var n := 0
	for id in _grace_store(account).owned:
		n += int(node("grace", str(id)).get("cost", 0))
	return n


static func grace_available(account) -> int:
	return Progression.points_earned(account) - grace_spent(account)


## Share of the whole lower tree that is owned (0..1).
static func grace_completion(account) -> float:
	var own := grace_owned(account)
	return float(own.size()) / float(maxi(1, nodes("grace").size()))


static func _req_ok(account, n: Dictionary) -> Array:
	var miss: Array = []
	for r in n.get("requirements", []):
		if account.stat(str(r.stat)) < int(r.min):
			miss.append({"stat": str(r.stat), "min": int(r.min), "have": account.stat(str(r.stat))})
	return miss


## {state: owned | available | locked, reason, args}. reason keys are i18n ui keys (st3_err_*).
static func grace_state(account, id: String) -> Dictionary:
	var n := node("grace", id)
	if n.is_empty():
		return {"state": "locked", "reason": "st3_err_unknown", "args": {}}
	var own := grace_owned(account)
	if own.has(id):
		return {"state": "owned", "reason": "", "args": {"how": own[id]}}
	var par_ok: bool = (n.prerequisites as Array).is_empty() or (n.prerequisites as Array).any(func(p): return own.has(str(p)))
	if not par_ok:
		return {"state": "locked", "reason": "st3_err_parent", "args": {"nodes": n.prerequisites}}
	var miss := _req_ok(account, n)
	if not miss.is_empty():
		return {"state": "locked", "reason": "st3_err_requirement", "args": {"missing": miss}}
	var need := str(n.get("eligibility", {}).get("requires_grace", ""))
	if need != "" and not own.has(need):
		return {"state": "locked", "reason": "st3_err_parent", "args": {"nodes": [need]}}
	if grace_available(account) < int(n.cost):
		return {"state": "locked", "reason": "st3_err_points", "args": {"need": int(n.cost), "have": grace_available(account)}}
	return {"state": "available", "reason": "", "args": {}}


## Permanent purchase (one write). Never refunded; a repeated call is a no-op returning ok=false / already_owned.
static func grace_purchase(account, id: String) -> Dictionary:
	var st := grace_state(account, id)
	if st.state == "owned":
		return {"ok": false, "reason": "st3_err_owned"}
	if st.state != "available":
		return {"ok": false, "reason": st.reason, "args": st.args}
	_grace_store(account).owned.append(id)
	account.save()
	return {"ok": true, "reason": ""}


## Unlock payload of the owned Grace nodes: [{category, value}] + feature ids + effect flags they grant.
static func grace_payload(account) -> Dictionary:
	var unlocks: Array = []
	var features := {}
	var flags := {}
	var ids: Array = grace_owned(account).keys()
	ids.sort()
	for id in ids:
		for e in node("grace", str(id)).effects:
			if str(e.stat) == "unlock":
				unlocks.append({"category": str(e.category), "value": e.value})
				if str(e.category) == "feature": features[str(e.value)] = true
			elif str(e.stat) == "effect_flag":
				flags[str(e.value)] = e.get("params", {})
	return {"nodes": ids, "unlocks": unlocks, "features": features, "flags": flags}


static func grace_runes(account) -> Array:
	var out: Array = []
	for u in grace_payload(account).unlocks:
		if u.category == "rune_family" and not str(u.value) in out: out.append(str(u.value))
	return out


static func grace_features(account) -> Dictionary:
	return grace_payload(account).features


## Relic slots every run has before any Grace slot node (data/meta/progression_v1.json artifacts.base_slots).
static func base_slots() -> int:
	return clampi(int(rules().get("artifacts", {}).get("base_slots", 0)), 0, MAX_ARTIFACT_SLOTS)


static func grace_slots(account) -> int:
	var s := 0
	for u in grace_payload(account).unlocks:
		if u.category == "artifact_slots": s = maxi(s, int(u.value))
	return s


# ------------------------------------------------------------------ SPEC

static func spec_budget(account) -> int:
	return mini(account.earned(), int(rules().spec.points_cap))


static func spec_used(ids: Array) -> int:
	var n := 0
	for id in ids:
		n += int(node("spec", str(id)).get("cost", 0))
	return n


## "" when the tree can be edited now, else the i18n reason (a run is in progress: its build snapshot is fixed).
static func edit_lock(account) -> String:
	return "st3_err_run_active" if Progression.active_run(account) != "" else ""


static func _effects(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		for e in node("spec", str(id)).get("effects", []):
			out.append(e)
	return out


## Final constraint values of a build (Grace + every active Specialization modifier).
static func derived(account, ids: Array) -> Dictionary:
	var slot_delta := 0
	var leg_delta := 0
	var tower_limit := -1
	var excluded: Array = []
	for e in _effects(ids):
		match str(e.stat):
			"artifact_slots": slot_delta += int(e.value)
			"legendary_capacity": leg_delta += int(e.value)
			"tower_limit":
				tower_limit = int(e.value) if tower_limit < 0 else mini(tower_limit, int(e.value))
			"rune_pool_exclude":
				if not str(e.value) in excluded: excluded.append(str(e.value))
	var runes: Array = grace_runes(account)
	var allowed: Array = []
	for r in runes:
		var tags := rune_tags(str(r))
		if not excluded.any(func(t): return t in tags): allowed.append(r)
	# Quality pass 2026-11-27: every run starts with base_slots (6) open relic slots; Grace Relic Slot 7/8 raise the base
	# to their value, Specialization adds or removes on top (still clamped to the real maximum).
	var g_slots := maxi(base_slots(), grace_slots(account))
	return {"artifact_slots": clampi(g_slots + slot_delta, 0, MAX_ARTIFACT_SLOTS), "artifact_slots_grace": g_slots,
		"legendary_capacity": maxi(0, int(rules().artifacts.legendary_capacity) + leg_delta), "tower_limit": tower_limit,
		"excluded_tags": excluded, "allowed_runes": allowed, "used": spec_used(ids), "budget": spec_budget(account),
		"features": grace_features(account)}


static func _pool_has_tag(der: Dictionary, tag: String) -> bool:
	for r in der.allowed_runes:
		if tag in rune_tags(str(r)): return true
	return false


## Every error of a whole build: [{id, reason, args}] (empty = valid).
static func spec_errors(account, ids: Array) -> Array:
	var errs: Array = []
	var rt := root("spec")
	var aset := {}
	for id in ids: aset[str(id)] = true
	for id in aset:
		if node("spec", id).is_empty(): errs.append({"id": id, "reason": "st3_err_unknown", "args": {}})
	if not aset.has(rt):
		errs.append({"id": rt, "reason": "st3_err_root", "args": {}})
	var der := derived(account, ids)
	if int(der.used) > int(der.budget):
		errs.append({"id": "", "reason": "st3_err_budget", "args": {"need": int(der.used), "have": int(der.budget)}})
	# connection to the root through active nodes
	var seen := {rt: true} if aset.has(rt) else {}
	var stack: Array = [rt] if aset.has(rt) else []
	while not stack.is_empty():
		var c: String = stack.pop_back()
		for m in neighbors("spec", c):
			if aset.has(m) and not seen.has(m):
				seen[m] = true
				stack.append(m)
	for id in aset:
		if not seen.has(id) and not node("spec", id).is_empty():
			errs.append({"id": id, "reason": "st3_err_disconnected", "args": {}})
	# explicit exclusive groups
	var groups := {}
	for id in aset:
		var grp := str(node("spec", id).get("excludes", ""))
		if grp != "":
			if groups.has(grp):
				errs.append({"id": id, "reason": "st3_err_exclusive", "args": {"other": groups[grp]}})
			else:
				groups[grp] = id
	# eligibility + derived constraints (whole build)
	for id in aset:
		var el: Dictionary = node("spec", id).get("eligibility", {})
		if el.has("requires_feature") and not der.features.has(str(el.requires_feature)):
			errs.append({"id": id, "reason": "st3_err_feature", "args": {"feature": str(el.requires_feature)}})
		if el.has("requires_rune") and not str(el.requires_rune) in der.allowed_runes:
			errs.append({"id": id, "reason": "st3_err_rune", "args": {"rune": str(el.requires_rune)}})
		if el.has("requires_pool_tag") and not _pool_has_tag(der, str(el.requires_pool_tag)):
			errs.append({"id": id, "reason": "st3_err_pool_tag", "args": {"tag": str(el.requires_pool_tag)}})
		for k in el.get("requires_derived", {}):
			if int(der.get(k, 0)) < int(el.requires_derived[k]):
				errs.append({"id": id, "reason": "st3_err_derived", "args": {"stat": str(k), "need": int(el.requires_derived[k]), "have": int(der.get(k, 0))}})
	return errs


static func _profile(account, profile_id: String) -> Dictionary:
	return account.profile(profile_id) if profile_id != "" else account.selected_profile()


static func spec_ids(profile: Dictionary) -> Array:
	var ids: Array = profile.get("active_node_ids", []) if profile.get("active_node_ids") is Array else []
	return ids.map(func(x): return str(x))


## Would allocating `id` be valid? {ok, reason, args, errors, before, after} (before/after = derived, for the preview).
static func can_allocate(account, profile: Dictionary, id: String) -> Dictionary:
	var ids := spec_ids(profile)
	var out := {"ok": false, "reason": "", "args": {}, "errors": []}
	var lock := edit_lock(account)
	if lock != "":
		out.reason = lock
		return out
	if node("spec", id).is_empty():
		out.reason = "st3_err_unknown"
		return out
	if id in ids:
		out.reason = "st3_err_active"
		return out
	if not neighbors("spec", id).any(func(m): return m in ids):
		out.reason = "st3_err_disconnected"
		return out
	var after: Array = ids + [id]
	var errs := spec_errors(account, after)
	out.before = derived(account, ids)
	out.after = derived(account, after)
	out.errors = errs
	if errs.is_empty():
		out.ok = true
	else:
		var e: Dictionary = errs.filter(func(x): return x.id == id or x.id == "").front() if errs.any(func(x): return x.id == id or x.id == "") else errs[0]
		out.reason = str(e.reason)
		out.args = e.args.duplicate()
		out.args["node"] = str(e.id)
	return out


static func allocate(account, profile_id: String, id: String) -> Dictionary:
	var p := _profile(account, profile_id)
	if p.is_empty():
		return {"ok": false, "reason": "st3_err_unknown"}
	var r := can_allocate(account, p, id)
	if not r.ok:
		return r
	p.active_node_ids = spec_ids(p) + [id]
	p["tree_version"] = 3
	p.last_valid_active = (p.active_node_ids as Array).duplicate()
	p.validation_state = "valid"
	account.save()
	return r


## Nodes that would lose their root connection if `id` were refunded.
static func orphans_without(ids: Array, id: String) -> Array:
	var rt := root("spec")
	var aset := {}
	for x in ids:
		if str(x) != id: aset[str(x)] = true
	var seen := {rt: true} if aset.has(rt) else {}
	var stack: Array = [rt] if aset.has(rt) else []
	while not stack.is_empty():
		var c: String = stack.pop_back()
		for m in neighbors("spec", c):
			if aset.has(m) and not seen.has(m):
				seen[m] = true
				stack.append(m)
	return aset.keys().filter(func(x): return not seen.has(x))


## Refund check: a refund that would strand nodes is refused and the stranded list returned (the UI offers to refund
## them together); a refund that breaks a derived requirement (e.g. the 8-slot node after a slot node) is refused too.
static func can_refund(account, profile: Dictionary, id: String, with_dependents := false) -> Dictionary:
	var ids := spec_ids(profile)
	var out := {"ok": false, "reason": "", "args": {}, "blockers": [], "remove": []}
	var lock := edit_lock(account)
	if lock != "":
		out.reason = lock
		return out
	if id == root("spec") or not id in ids:
		out.reason = "st3_err_not_active" if id != root("spec") else "st3_err_root"
		return out
	var orphans := orphans_without(ids, id)
	if not orphans.is_empty() and not with_dependents:
		out.reason = "st3_err_refund_orphans"
		out.blockers = orphans
		out.args = {"nodes": orphans}
		return out
	var remove: Array = [id] + orphans
	var after: Array = ids.filter(func(x): return not x in remove)
	var errs := spec_errors(account, after)
	out.before = derived(account, ids)
	out.after = derived(account, after)
	if not errs.is_empty():
		out.reason = str(errs[0].reason)
		out.args = errs[0].args.duplicate()
		out.args["node"] = str(errs[0].id)
		out.blockers = errs.map(func(x): return str(x.id))
		return out
	out.ok = true
	out.remove = remove
	return out


static func refund(account, profile_id: String, id: String, with_dependents := false) -> Dictionary:
	var p := _profile(account, profile_id)
	if p.is_empty():
		return {"ok": false, "reason": "st3_err_unknown"}
	var r := can_refund(account, p, id, with_dependents)
	if not r.ok:
		return r
	p.active_node_ids = spec_ids(p).filter(func(x): return not x in r.remove)
	p.last_valid_active = (p.active_node_ids as Array).duplicate()
	account.save()
	return r


## Free full respec (atomic): back to the root only.
static func reset(account, profile_id: String) -> Dictionary:
	var p := _profile(account, profile_id)
	var lock := edit_lock(account)
	if p.is_empty() or lock != "":
		return {"ok": false, "reason": lock if lock != "" else "st3_err_unknown"}
	p.active_node_ids = [root("spec")]
	p.last_valid_active = [root("spec")]
	p["tree_version"] = 3
	account.save()
	return {"ok": true}


## The build a new run plays: the profile's allocation when valid, otherwise its last valid allocation, otherwise
## the root (never anything the player did not choose).
static func run_build(account, profile: Dictionary) -> Array:
	var ids := spec_ids(profile)
	if spec_errors(account, ids).is_empty():
		return ids
	var last: Array = profile.get("last_valid_active", []) if profile.get("last_valid_active") is Array else []
	last = last.map(func(x): return str(x))
	if spec_errors(account, last).is_empty():
		return last
	return [root("spec")]


## State of a node in a profile for the UI: active | available | blocked | locked (+ reason).
static func spec_state(account, profile: Dictionary, id: String) -> Dictionary:
	var ids := spec_ids(profile)
	if id in ids:
		return {"state": "active", "reason": ""}
	var r := can_allocate(account, profile, id)
	if r.ok:
		return {"state": "available", "reason": "", "after": r.after}
	if r.reason == "st3_err_disconnected":
		return {"state": "locked", "reason": r.reason}
	return {"state": "blocked", "reason": r.reason, "args": r.args}
