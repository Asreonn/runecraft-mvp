extends RefCounted
## Player level + run settlement (ST3, 2026-11-23; rules data/meta/progression_v1.json "level" / "settlement").
## The level is derived from ONE number, the account's settled real kill total (1 XP per kill): never stored as a
## separate counter, so it can never drift from the kills. Every level is +1 Grace point; the max level is 1 + the
## Grace tree's purchasable cost (data/meta/grace_v3.json), so the lower tree is always completable and grows with it.
##
## Settlement (anti double count): `account.data.progress.runs[run_id] = {kills, final}`. A run credits
## max(0, kills − credited) and only while not final; final reasons (lost / abandoned / replaced) close it for good.
## Python twin: tools/meta/level_sim.py (same curve), tests/python/test_trees_v3.py.

const PATH := "res://data/meta/progression_v1.json"
const GRACE_PATH := "res://data/meta/grace_v3.json"

static var _rules: Dictionary = {}
static var _max_level := 0
static var _table: PackedInt64Array = PackedInt64Array()     # cumulative xp needed to REACH level i+1 (index 0 = level 1)


static func rules() -> Dictionary:
	if _rules.is_empty():
		_rules = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _rules


## Σ cost of every Grace node that is not open from the start.
static func grace_points_total() -> int:
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GRACE_PATH))
	var n := 0
	for node in g.nodes:
		if not bool(node.get("start_open", false)):
			n += int(node.cost)
	return n


static func max_level() -> int:
	if _max_level == 0:
		_max_level = 1 + grace_points_total() / maxi(1, int(rules().level.points_per_level))
		_build_table()
	return _max_level


static func xp_to_next(level: int) -> int:
	var c: Dictionary = rules().level.curve
	return maxi(1, roundi(float(c.a) * pow(float(level), float(c.p))))


static func _build_table() -> void:
	_table = PackedInt64Array([0])
	var acc := 0
	for lv in range(1, _max_level):
		acc += xp_to_next(lv)
		_table.append(acc)


## {level, xp, into (xp inside the current level), need (xp of the current level), next_at, max}
static func level_info(xp: int) -> Dictionary:
	var top := max_level()
	var lv := 1
	var lo := 0
	var hi := top - 1
	while lo <= hi:                         # largest i with _table[i] <= xp
		var mid := (lo + hi) / 2
		if _table[mid] <= xp:
			lv = mid + 1
			lo = mid + 1
		else:
			hi = mid - 1
	var base: int = _table[lv - 1]
	var need: int = xp_to_next(lv) if lv < top else 0
	return {"level": lv, "xp": xp, "into": xp - base, "need": need, "next_at": base + need, "max": top}


# ------------------------------------------------------------------ account side

static func _progress(account) -> Dictionary:
	if not account.data.get("progress") is Dictionary:
		account.data["progress"] = {"total_kills": 0, "runs": {}, "level_seen": 1}
	var p: Dictionary = account.data.progress
	for k in ["total_kills", "level_seen"]:
		p[k] = int(p.get(k, 0 if k == "total_kills" else 1))
	if not p.get("runs") is Dictionary: p.runs = {}
	return p


static func total_kills(account) -> int:
	return int(_progress(account).total_kills)


static func level(account) -> int:
	return int(level_info(total_kills(account)).level)


## Grace points earned so far (levels above 1).
static func points_earned(account) -> int:
	return (level(account) - 1) * int(rules().level.points_per_level)


## Credit a run's kills. reason "" = interim (not used by the game; tests), else one of settlement.final_reasons.
## Returns {credited, levels_gained, level, final}. Writes the account (atomic save) when anything changed.
static func settle(account, run_id: String, kills: int, reason: String) -> Dictionary:
	var out := {"credited": 0, "levels_gained": 0, "level": level(account), "final": false}
	if run_id == "" or kills < 0:
		return out
	var p := _progress(account)
	var rec: Dictionary = p.runs.get(run_id, {"kills": 0, "final": false})
	if bool(rec.get("final", false)):
		out.final = true
		return out
	var before := level(account)
	var delta := maxi(0, kills - int(rec.get("kills", 0)))
	rec.kills = maxi(int(rec.get("kills", 0)), kills)
	if reason in rules().settlement.final_reasons:
		rec.final = true
		rec["reason"] = reason
		rec["t"] = Time.get_unix_time_from_system()
	p.runs[run_id] = rec
	p.total_kills = int(p.total_kills) + delta * int(rules().level.xp_per_kill)
	if account.data.get("active_run", {}).get("run_id", "") == run_id and bool(rec.final):
		account.data.active_run = {}
	if bool(rec.final):
		# user 14 Dec: "I ended the run, yet it still says one mechanic between runs" — a settled run (won, lost or
		# abandoned) opens the next one-mechanic window (faith tree K4).
		var tree = load("res://scripts/meta/faith_tree.gd")
		if account.data.get("v3") is Dictionary and account.data.v3.get("tree") is Dictionary:
			tree.state(account).new_mechanics = 0
	account.save()
	out.credited = delta
	out.level = level(account)
	out.levels_gained = int(out.level) - before
	out.final = bool(rec.final)
	return out


## A run started: the Specialization tree is read-only until it is settled.
static func begin_run(account, run_id: String) -> void:
	if run_id == "" or run_id.begins_with("dev-"):
		return
	var cur: Dictionary = account.data.get("active_run", {}) if account.data.get("active_run") is Dictionary else {}
	if str(cur.get("run_id", "")) == run_id:
		return
	account.data["active_run"] = {"run_id": run_id, "t": Time.get_unix_time_from_system()}
	account.save()


static func active_run(account) -> String:
	var cur = account.data.get("active_run", {})
	return str(cur.get("run_id", "")) if cur is Dictionary else ""


## An interrupted first write can leave a lock with no run to continue.
static func reconcile_active_run(account, has_checkpoint: Callable) -> void:
	var run_id := active_run(account)
	if run_id == "" or has_checkpoint.call(run_id):
		return
	var previous: Dictionary = account.data.active_run
	account.data.active_run = {}
	if not account.save():
		account.data.active_run = previous


## Settle a saved run blob that is being abandoned / replaced (menu New Run over a save, End Run). The blob's
## campaign run holds run_id + kills.
static func settle_saved_blob(account, blob, reason: String) -> Dictionary:
	if not blob is Dictionary:
		return {}
	var run: Dictionary = blob.get("run", {}) if blob.get("run") is Dictionary else {}
	var rid := str(run.get("run_id", ""))
	if rid == "":
		return {}
	var res := settle(account, rid, int(run.get("kills", 0)), reason)
	if active_run(account) == rid:
		account.data.active_run = {}
		account.save()
	return res


## Unseen level-ups since the last notice (the run-end screen and the tree view show them once).
static func take_level_notice(account) -> int:
	var p := _progress(account)
	var lv := level(account)
	var n := lv - int(p.level_seen)
	if n != 0:
		p.level_seen = lv
		account.save()
	return maxi(0, n)
