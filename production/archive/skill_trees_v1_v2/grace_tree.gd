extends RefCounted
## Grace Tree (Lütuf Ağacı) catalogue + the one central prerequisite policy (F2, 2026-11-20).
## Data: data/meta/grace_tree_v1.json (positions/links from the GDD), data/meta/meta_registry_v1.json (status per node),
## data/meta/meta_rules_v1.json "policy". Effects of owned nodes on run unlocks are F4 (scripts/unlocks.gd).
##
## Policy (never per-node exceptions):
## - Only `available` nodes can be bought; `planned` / `scheduled` nodes are never sold in normal play.
## - `start_open` nodes, the root and free (0 hrp) available nodes whose parents are met are owned automatically.
## - A parent that is not playable yet (planned, or scheduled and not released) is WAIVED while the policy channel is
##   "development": ready content behind unfinished nodes stays reachable. The waiver is evaluated live, returned in
##   `waivers` with its reason and printed; it never stores the parent as owned and never makes a node free. Channel
##   "release" checks every parent strictly. When the missing content lands its node simply becomes playable.
## - Experience requirements (G4/G5) are always checked in normal play.
## - The developer test overlay (`overlay`, Developer Mode / tests) can additionally waive requirements, cost and
##   owned parents to test a ready node, and can only "activate" nodes in that overlay — it has no account write.

const TREE_PATH := "res://data/meta/grace_tree_v1.json"
const REGISTRY_PATH := "res://data/meta/meta_registry_v1.json"
const Account := preload("res://scripts/meta/account.gd")

static var _tree: Dictionary = {}
static var _status: Dictionary = {}
static var _by_id: Dictionary = {}


static func tree() -> Dictionary:
	if _tree.is_empty():
		_tree = JSON.parse_string(FileAccess.get_file_as_string(TREE_PATH))
		for n in _tree.nodes:
			_by_id[str(n.id)] = n
		var reg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REGISTRY_PATH))
		for r in reg.nodes:
			if str(r.tree) == "grace":
				_status[str(r.node_id)] = r
	return _tree


static func node(id: String) -> Dictionary:
	tree()
	return _by_id.get(id, {})


static func status(id: String) -> String:
	tree()
	return str(_status.get(id, {}).get("implementation_status", "planned"))


static func registry_row(id: String) -> Dictionary:
	tree()
	return _status.get(id, {})


static func policy() -> Dictionary:
	return Account.rules().policy


static func playable(id: String) -> bool:
	return status(id) in policy().playable_statuses


static func waives_unready() -> bool:
	return bool(policy().waive_unready_parents.get(str(policy().channel), false))


## Owned = purchased + start_open + root + free available nodes whose parents are met (fixpoint).
static func owned(account) -> Dictionary:
	tree()
	var out: Dictionary = {str(_tree.root): true}
	for id in account.data.grace_owned:
		out[str(id)] = true
	for id in _by_id:
		if status(id) == "start_open":
			out[id] = true
	var changed := true
	while changed:
		changed = false
		for id in _by_id:
			var n: Dictionary = _by_id[id]
			if out.has(id) or int(n.cost) != 0 or status(id) != "available":
				continue
			if _parents_ok(n, out, {}, []) and _requirements_ok(account, n, {}, []):
				out[id] = true
				changed = true
	return out


static func _parent_ok(p: String, own: Dictionary, overlay: Dictionary, waivers: Array) -> bool:
	if own.has(p) or (overlay.get("active", {}) as Dictionary).has(p):
		return true
	if not playable(p) and waives_unready():
		waivers.append({"kind": "unready_parent", "id": p, "why": "parent %s is %s (not implemented yet); development channel waives it" % [p, status(p)]})
		return true
	if "unready_parent" in overlay.get("waive", []) and not playable(p):
		waivers.append({"kind": "unready_parent", "id": p, "why": "dev overlay: parent %s is %s" % [p, status(p)]})
		return true
	if "parent" in overlay.get("waive", []):
		waivers.append({"kind": "parent", "id": p, "why": "dev overlay: parent %s not owned" % p})
		return true
	return false


static func _parents_ok(n: Dictionary, own: Dictionary, overlay: Dictionary, waivers: Array) -> bool:
	for p in n.parents_all:
		if not _parent_ok(str(p), own, overlay, waivers):
			return false
	if (n.parents_any as Array).is_empty():
		return true
	# any-of: prefer a really owned parent so no waiver is logged when one is not needed
	for p in n.parents_any:
		if own.has(str(p)):
			return true
	for p in n.parents_any:
		if _parent_ok(str(p), own, overlay, waivers):
			return true
	return false


static func _requirements_ok(account, n: Dictionary, overlay: Dictionary, waivers: Array) -> bool:
	for r in n.get("requirements", []):
		var have: int = account.stat(str(r.stat))
		if have >= int(r.min):
			continue
		if "requirement" in overlay.get("waive", []):
			waivers.append({"kind": "requirement", "id": str(r.stat), "why": "dev overlay: %s %d/%d" % [r.stat, have, int(r.min)]})
			continue
		return false
	return true


## {ok, reason, cost, waivers}. reason: "" | owned | unknown | not_playable | parents | requirements | hrp.
## `overlay` = developer test overlay ({"dev": true, "waive": [...], "active": {...}}); {} = normal play.
static func evaluate(account, id: String, overlay: Dictionary = {}) -> Dictionary:
	var n := node(id)
	var out := {"ok": false, "reason": "", "cost": int(n.get("cost", 0)), "waivers": []}
	if n.is_empty():
		out.reason = "unknown"
		return out
	var own := owned(account)
	if own.has(id):
		out.reason = "owned"
		return out
	if not status(id) in policy().purchasable_statuses:
		out.reason = "not_playable"      # planned / scheduled: never sold, never faked (the overlay cannot change this)
		return out
	if not _parents_ok(n, own, overlay, out.waivers):
		out.reason = "parents"
		return out
	if not _requirements_ok(account, n, overlay, out.waivers):
		out.reason = "requirements"
		return out
	if account.balance() < out.cost and not "cost" in overlay.get("waive", []):
		out.reason = "hrp"
		return out
	out.ok = true
	for w in out.waivers:
		print("[grace] %s reachable: %s" % [id, w.why])
	return out


## Normal-play purchase: one transaction `grace:<id>` (idempotent), wallet + ownership in the same write.
## Sandbox accounts may buy (they are memory only); the dev overlay is refused here on purpose.
static func purchase(account, id: String) -> Dictionary:
	var ev := evaluate(account, id)
	if not ev.ok:
		return ev
	if not account.spend("grace:" + id, int(ev.cost), "grace", false):
		ev.ok = false
		ev.reason = "hrp"
		return ev
	account.data.grace_owned.append(id)
	if not ev.waivers.is_empty():
		account.data.ledger["grace:" + id]["waived"] = ev.waivers.map(func(w): return str(w.id))
	account.save()
	return ev


## Developer test overlay: makes a ready node active for this session only (logged), never written anywhere.
static func dev_activate(account, overlay: Dictionary, id: String) -> Dictionary:
	if not overlay.has("active"): overlay["active"] = {}
	var ev := evaluate(account, id, overlay)
	if ev.ok:
		overlay.active[id] = ev.waivers.map(func(w): return w.why)
		print("[grace][dev overlay] %s active for this session: %s" % [id, "; ".join(overlay.active[id]) if not ev.waivers.is_empty() else "no waiver needed"])
	return ev


static func counts(account) -> Dictionary:
	tree()
	var own := owned(account)
	var out := {"owned": 0, "available": 0, "planned": 0, "total": _by_id.size()}
	for id in _by_id:
		if own.has(id): out.owned += 1
		if status(id) == "available": out.available += 1
		elif status(id) == "planned": out.planned += 1
	return out
