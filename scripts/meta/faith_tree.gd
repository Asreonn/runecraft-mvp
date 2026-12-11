extends RefCounted
## Run v3 faith tree engine (İP 8; docs/design/run_v3/TREE.md, data/meta/faith_tree_v1.json). One tree, two currencies:
## faith (spent per rank) and mechanic rights (one per faith level, K4). Power ranks refund freely between runs;
## mechanics are permanent, and at most one new mechanic is bought between two runs. Owned effects become build-mod
## entries (game.sync_build), owned unlocks become the run's content unlocks (game.gd, run v3 only).
## State: account.data.v3.tree = {"ranks": {id: n}, "new_mechanics": int}.

const T := preload("res://ui/i18n.gd")
const PATH := "res://data/meta/faith_tree_v1.json"
const RunV3 := preload("res://scripts/run_v3.gd")
static var _data: Dictionary = {}
static var _by_id: Dictionary = {}
static var _adj: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_data = parsed if parsed is Dictionary else {"nodes": []}
		_by_id.clear()
		_adj.clear()
		for n: Dictionary in _data.nodes:
			_by_id[str(n.id)] = n
			if not _adj.has(str(n.id)): _adj[str(n.id)] = []
			for e in n.get("edges", []):
				_adj[str(n.id)].append(str(e))
				if not _adj.has(str(e)): _adj[str(e)] = []
				_adj[str(e)].append(str(n.id))
	return _data


static func node(id: String) -> Dictionary:
	data()
	return _by_id.get(id, {})


static func nodes() -> Array:
	return data().nodes


static func state(account) -> Dictionary:
	if account == null: return {"ranks": {}, "new_mechanics": 0}
	var d: Dictionary = account.data
	if not d.get("v3") is Dictionary: d["v3"] = {}
	if not d.v3.get("tree") is Dictionary: d.v3["tree"] = {"ranks": {}, "new_mechanics": 0}
	return d.v3.tree


static func rank(account, id: String) -> int:
	var n := node(id)
	if n.is_empty(): return 0
	if bool(n.get("start_open", false)): return 1
	return int(state(account).ranks.get(id, 0))


static func owned(account, id: String) -> bool:
	return rank(account, id) > 0


## Faith price of the next rank (0 when maxed).
static func next_cost(id: String, current_rank: int) -> int:
	var n := node(id)
	var c = n.get("cost", 0)
	if c is Array: return int(c[current_rank]) if current_rank < c.size() else 0
	return int(c) if current_rank < int(n.get("ranks", 1)) else 0


static func reachable(account, id: String) -> bool:
	data()
	if bool(node(id).get("start_open", false)): return true
	for nb in _adj.get(id, []):
		if owned(account, str(nb)): return true
	return false


## "" when the next rank can be bought, else a reason key.
static func can_buy(account, id: String) -> String:
	var n := node(id)
	if n.is_empty(): return "ft_no_node"
	if run_locked(account): return "ft_run_active"           # user 9 Dec: no tree edits in the middle of a run
	var r := rank(account, id)
	if r >= int(n.get("ranks", 1)): return "ft_maxed"
	if not reachable(account, id): return "ft_unreachable"
	if float(RunV3.faith_store(account).get("faith", 0.0)) < float(next_cost(id, r)): return "ft_need_faith"
	if str(n.kind) == "mechanic":
		if RunV3.mechanic_rights(account) < int(n.get("mechanic_cost", 1)): return "ft_need_right"
		if int(state(account).get("new_mechanics", 0)) >= int(RunV3.cfg().faith.max_new_mechanics_between_runs): return "ft_one_per_run"
	if str(n.kind) == "keystone":
		for other: Dictionary in nodes():
			if str(other.kind) == "keystone" and str(other.get("arm", "")) == str(n.get("arm", "")) and str(other.id) != id and owned(account, str(other.id)):
				return "ft_one_keystone"
	return ""


## A run is in progress (account.active_run, set at run start, cleared when the run is settled / abandoned).
static func run_locked(account) -> bool:
	return account != null and account.get("data") is Dictionary and preload("res://scripts/meta/progression.gd").active_run(account) != ""


static func buy(account, id: String) -> bool:
	if can_buy(account, id) != "": return false
	var n := node(id)
	var r := rank(account, id)
	var f := RunV3.faith_store(account)
	f.faith = float(f.faith) - float(next_cost(id, r))
	state(account).ranks[id] = r + 1
	if str(n.kind) == "mechanic":
		f.rights_used = int(f.rights_used) + int(n.get("mechanic_cost", 1))
		state(account).new_mechanics = int(state(account).get("new_mechanics", 0)) + 1
		state(account)["fresh_mechanic"] = id                 # announced once at the next run start (plan §9)
	if account.has_method("persistent") and account.persistent(): account.save()
	return true


## Free full refund of every power rank (small / notable / keystone); mechanics stay (K4).
static func respec(account) -> float:
	if run_locked(account): return 0.0
	var st := state(account)
	var back := 0.0
	for id in st.ranks.keys():
		var n := node(str(id))
		if n.is_empty() or str(n.kind) == "mechanic": continue
		for r in int(st.ranks[id]): back += float(next_cost(str(id), r))
		st.ranks.erase(id)
	var f := RunV3.faith_store(account)
	f.faith = float(f.faith) + back
	if account.has_method("persistent") and account.persistent(): account.save()
	return back


## A new run opens the next one-mechanic window.
static func on_run_start(account) -> void:
	state(account).new_mechanics = 0


## Owned effects as build_mods entries: numeric kinds scale with the rank, flags carry their params.
static func mod_entries(account) -> Array:
	var out: Array = []
	for n: Dictionary in nodes():
		var r := rank(account, str(n.id))
		if r <= 0: continue
		for e: Dictionary in n.get("effects", []):
			if str(e.stat) == "effect_flag":           # an existing combat switch (scripts/meta/spec_*.gd)
				out.append({"stat": "effect_flag", "value": str(e.get("value", "")), "params": e.get("params", {})})
				continue
			var row := {"stat": str(e.stat), "kind": str(e.get("kind", "inc")), "value": float(e.get("per_rank", 0.0)) * r}
			if e.has("filter"): row["filter"] = e.filter
			if e.has("params"): row["params"] = e.params
			if row.kind == "flag":
				row.kind = "flat"
				row.value = 1.0
			out.append(row)
	return out


## Owned unlocks {type, value} (roots included).
static func unlocks(account) -> Array:
	var out: Array = []
	for n: Dictionary in nodes():
		if n.get("unlock") is Dictionary and owned(account, str(n.id)): out.append(n.unlock)
	return out


## Run v3 content unlocks: Sentinel + Hunter and the four start families, then every owned tree unlock.
static func build_unlocks(account) -> RefCounted:
	var u = load("res://scripts/unlocks.gd").starting()
	u.bodies = ["sentinel", "hunter"]
	u.max_body_grade = 2
	u.merchants = ["smith"]
	for cap in state(account).get("legacy_caps", {}):
		u.apply_unlock(str(cap), state(account).legacy_caps[cap])
	for x in unlocks(account):
		var v = x.value
		match str(x.type):
			"rune_family": u.apply_unlock("rune_family", v)
			"body": u.apply_unlock("body", v)
			"body_group":
				for b in (v if v is Array else [v]): u.apply_unlock("body", b)
			"cap":
				for k in v: u.apply_unlock(str(k), v[k])
			"merchant": u.apply_unlock("merchant", v)
			"map_element", "event_group":
				pass                                   # read through open_list() by the strip generator / events
	# Body mechanics still gate the IDs, including the legendary bodies.
	u.grant("rarity_access", "legendary")
	return u


## Open map elements / event groups / merchants from the tree (type = "map_element" | "event_group" | "merchant").
static func open_list(account, type: String) -> Array:
	var out: Array = []
	for x in unlocks(account):
		if str(x.type) != type: continue
		for v in (x.value if x.value is Array else [x.value]):
			if str(v) not in out: out.append(str(v))
	return out


## One-time migration of an old account (master plan §9; K4): the old player level becomes the faith level (its
## faith threshold is credited as spendable faith, which also refunds the old Grace / Specialization points), and every
## rune family, body and merchant the old Grace tree had opened stays open as its faith mechanic node.
static func migrate(account) -> bool:
	if account == null: return false
	var st := state(account)
	var first := not bool(st.get("migrated", false))
	if not first and st.has("legacy_caps"): return false
	st["migrated"] = true
	var P = load("res://scripts/meta/progression.gd")
	var old_level := maxi(0, int(P.level(account)) - 1)
	if first and old_level > 0:
		var a := float(RunV3.cfg().faith.level_threshold.a)
		var b := float(RunV3.cfg().faith.level_threshold.b)
		RunV3.earn_faith(account, a * old_level + b * old_level * (old_level - 1))
	var opened := {}
	var caps := {}
	var professions := {"rune_trader": "rune_merchant", "tower_architect": "tower_merchant", "relic_dealer": "packer"}
	var old_tree = load("res://scripts/meta/tree_engine.gd")
	var default_bodies := {}
	for n: Dictionary in old_tree.nodes("grace"):
		if not bool(n.get("start_open", false)): continue
		for e: Dictionary in n.get("effects", []):
			if e.get("stat") == "unlock" and e.get("category") == "body": default_bodies[str(e.value)] = true
	for u in old_tree.grace_payload(account).unlocks:
		var category := str(u.category)
		var value = u.value
		if category in ["max_rune_grade", "max_body_grade", "max_graft_depth"]:
			caps[category] = maxi(int(caps.get(category, 0)), int(value))
		if category == "body" and default_bodies.has(str(value)): continue
		if category == "merchant": value = professions.get(str(value), value)
		opened["%s:%s" % [category, str(value)]] = true
	st["legacy_caps"] = caps
	var granted := 0
	for n: Dictionary in nodes():
		if str(n.kind) != "mechanic" or not n.get("unlock") is Dictionary: continue
		var u: Dictionary = n.unlock
		var vals: Array = u.value if u.value is Array else [u.value]
		var cat := "body" if str(u.type) == "body_group" else str(u.type)
		var matched := false
		if cat == "cap":
			matched = u.value.keys().all(func(k): return int(caps.get(k, 0)) >= int(u.value[k]))
		else:
			matched = vals.all(func(v): return opened.has("%s:%s" % [cat, str(v)]))
		if matched and not owned(account, str(n.id)):
			st.ranks[str(n.id)] = 1
			granted += 1
	RunV3.faith_store(account).rights_used = int(RunV3.faith_store(account).rights_used) + granted
	if account.has_method("persistent") and account.persistent(): account.save()
	return true


## Descriptions use the same per-rank values and flag parameters as mod_entries().
static func description_values(n: Dictionary) -> Dictionary:
	var vals := {}
	var effects: Array = n.get("effects", [])
	for i in effects.size():
		var effect: Dictionary = effects[i]
		var prefix := "e%d_" % i
		var v := float(effect.get("per_rank", 0.0))
		var sign_text := "+" if v >= 0.0 else "−"
		vals[prefix + "value"] = _description_number(v)
		vals[prefix + "factor"] = _description_number(1.0 + v)
		vals[prefix + "flat"] = sign_text + _description_number(absf(v))
		vals[prefix + "pct"] = sign_text + (("%" + _description_number(absf(v) * 100.0)) if T.lang == "tr" else (_description_number(absf(v) * 100.0) + "%"))
		var points := _description_number(absf(v) * 100.0)
		vals[prefix + "pp"] = T.t("ft_percentage_points", {"n": (sign_text + points) if effect.stat == "crit_chance" else points})
		var params: Dictionary = effect.get("params", {})
		if effect.stat == "effect_flag":
			params = preload("res://scripts/meta/spec_effects.gd").params_of_effect(str(effect.get("value", ""))).merged(params, true)
		for key in params:
			var param = params[key]
			if param is float or param is int:
				vals[prefix + str(key)] = _description_number(float(param))
				vals[prefix + str(key) + "_pct"] = _description_number(float(param) * 100.0)
	if n.get("unlock") is Dictionary and n.unlock.get("type") == "map_element" and "ash_ground" in n.unlock.get("value", []):
		var spec: Dictionary = load("res://scripts/world/strip_gen.gd").config().elements.types.ash_ground
		vals["ash_duration"] = _description_number(float(spec.field_duration_mult))
	return vals


static func _description_number(v: float) -> String:
	var value := ("%.3f" % v).rstrip("0").rstrip(".")
	return value.replace(".", ",") if T.lang == "tr" else value
