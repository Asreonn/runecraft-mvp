extends RefCounted
## Persistent player account (F2, 2026-11-20): the Holy Rune Piece (hrp) wallet with an idempotent ledger, reward
## claims + pity counters, Grace Tree purchases, Specialization capacity, build profiles and the account-wide
## experience stats that gate G4/G5. Rules: data/meta/meta_rules_v1.json.
##
## Safety contract:
## - Every money change is a ledger transaction with a unique txn id; repeating an id is a no-op (double clicks,
##   reloads, replayed waves, crash recovery). The ledger is the source of truth: on load the wallet is recomputed from
##   it, so earned − spent = balance always holds.
## - Each change is written at once, atomically: the new file is written to `<path>.tmp`, the previous file is kept as
##   `<path>.bak`, then the tmp is renamed over the file. A crash leaves either the old or the new file; on load the
##   newest valid of {file, tmp, bak} (by `revision`) wins and a damaged file is set aside as `.corrupt-<time>.json`.
## - Run saves never hold account money: dying, quitting or loading an older run save cannot erase or repeat an hrp.
## - A memory account (path "") never touches disk: tool/test processes (`--script`) and the Developer Test Map
##   (a sandbox copy) use one, so development waivers and test grants can never reach the player's real account.

const SlotMigrations := preload("res://scripts/rune_slot_migrations.gd")
const VERSION := 2          # ST3 (2026-11-23): Grace v3 + player level + HRP allocation (migration below)
const DEFAULT_PATH := "user://runecraft_account.json"
const RULES_PATH := "res://data/meta/meta_rules_v1.json"
const STAT_SETS := ["families_used_in_combat", "bodies_used_in_combat"]
const STAT_COUNTS := ["cross_family_crafts", "camp_bosses_defeated", "maps_completed"]

static var _rules: Dictionary = {}
static var _shared = null
## Tests may point the shared account at a project-local file; "" = the default (memory in `--script` processes).
static var shared_path_override := ""

var path := ""             # "" = memory only (never written)
var sandbox := false       # a Developer Test Map / test copy: explicitly not the player's account
var data: Dictionary = {}
var notes: Array[String] = []  # recovery / repair notes of this session (also printed)


static func rules() -> Dictionary:
	if _rules.is_empty():
		_rules = JSON.parse_string(FileAccess.get_file_as_string(RULES_PATH))
	return _rules


## The player's account for menus and runs. Tool and test processes get a memory account unless a test sets
## `shared_path_override`, so bots and suites never write the real file.
static func shared():
	if _shared == null:
		var p := shared_path_override
		if p == "" and not "--script" in OS.get_cmdline_args():
			p = preload("res://scripts/meta/slots.gd").at(DEFAULT_PATH)
		_shared = open(p)
	return _shared


static func reset_shared() -> void:
	_shared = null


## Whole-profile reset (user 4 Dec: "a button that resets the whole game profile"): the account (level, Grace, HRP,
## profiles, claims, stats), the run save, abandoned saves, autosaves and the last-run record. Settings, game logs and
## the developer map's lab stay. Returns the number of files removed. Script/test processes never touch the real files
## (their account is in memory); `root` lets tests point at a project-local folder.
static func wipe_profile(root := "") -> int:
	if root == "":
		root = preload("res://scripts/meta/slots.gd").root()
	if root == "user://" and "--script" in OS.get_cmdline_args() and shared_path_override == "":
		return 0
	var removed := 0
	var dir := DirAccess.open(root)
	if dir == null:
		return 0
	for f in dir.get_files():
		if f.begins_with("runecraft_account") or f.begins_with("runecraft_save") or f == "runecraft_last_run.json":
			if dir.remove(f) == OK:
				removed += 1
	var auto := DirAccess.open(root.path_join("autosave"))
	if auto != null:
		for f in auto.get_files():
			if auto.remove(f) == OK:
				removed += 1
	_shared = null
	return removed


static func fresh_data() -> Dictionary:
	var r := rules()
	return {"version": VERSION, "revision": 0, "account_id": "acc-%d-%08x" % [Time.get_unix_time_from_system(), randi()],
		"wallet": {"hrp": {"earned": 0, "spent": 0, "balance": 0}}, "ledger": {}, "claims": {}, "once": {},
		"poi_rolls": {}, "rewards": {"first_boss_granted": false, "boss_pity_failures": 0, "poi_pity_misses": 0},
		"grace_owned": [], "spec_capacity": int(r.spec_capacity.start), "profiles": [], "selected_profile_id": "",
		"grace_v3": {"owned": [], "legacy": []}, "progress": {"total_kills": 0, "runs": {}, "level_seen": 1}, "active_run": {},
		"st3_migrated": true,
		"stats": {"families_used_in_combat": [], "bodies_used_in_combat": [], "cross_family_crafts": 0,
			"camp_bosses_defeated": 0, "maps_completed": 0}}


static func memory():
	var a = load("res://scripts/meta/account.gd").new()
	a.data = fresh_data()
	a._ensure_profile()
	return a


## Opens (or creates) the account at `p`; "" = memory. Never fails: damaged files are set aside and recovered.
static func open(p: String):
	var a = load("res://scripts/meta/account.gd").new()
	a.path = p
	a._load()
	return a


## A sandbox copy: same contents, memory only. Developer Mode and tests play on this.
func sandbox_copy():
	var a = load("res://scripts/meta/account.gd").new()
	a.data = data.duplicate(true)
	a.sandbox = true
	return a


var faith_dirty := false

func flush_faith() -> void:
	if faith_dirty and persistent(): save()

func persistent() -> bool:
	return path != "" and not sandbox


# ------------------------------------------------------------------ load / save

func _note(msg: String) -> void:
	notes.append(msg)
	print("[account] ", msg)


func _read(p: String) -> Variant:
	if not FileAccess.file_exists(p):
		return null
	var js := JSON.new()
	if js.parse(FileAccess.get_file_as_string(p)) != OK:
		return false
	return js.data if check_blob(js.data) == "" else false


func _load() -> void:
	if path == "":
		data = fresh_data()
		_ensure_profile()
		return
	var best = null
	var damaged: Array = []
	for p in [path, path + ".tmp", path + ".bak"]:
		var d = _read(p)
		if d is bool:
			damaged.append(p)
		elif d is Dictionary and (best == null or int(d.revision) > int(best.revision)):
			best = d
	for p in damaged:
		var aside := "%s.corrupt-%d.json" % [p.get_basename(), Time.get_unix_time_from_system()]
		DirAccess.rename_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(aside))
		_note("damaged account file set aside: %s" % aside.get_file())
	if best == null:
		data = fresh_data()
		if not damaged.is_empty():
			_note("no valid account copy; started a new account")
	else:
		data = _normalize(best)
	var migrated := _migrate_st3()
	if best != null:
		var mechanics: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rune_mechanics_v1.json"))
		migrated = SlotMigrations.saved(data, mechanics.get("ability_migrations", {})) or migrated
	_ensure_profile()
	_repair_wallet()
	if migrated or best == null or not damaged.is_empty() or FileAccess.file_exists(path + ".tmp"):
		save()


## ST3 migration (account v1 → v2, once, recorded in `st3_migration`; nothing is lost):
## - HRP: every v1 purchase (Grace nodes, Specialization capacity) is refunded with a `refund:<txn>` ledger row;
##   HRP is now allocated directly into the Specialization tree (budget = min(earned, cap)).
## - Grace: every v1 Grace node the player had bought keeps its content — the v3 nodes that replace it
##   (`migration_key`) become owned for free (`grace_v3.legacy`), so no rune / body / relic slot is taken away.
## - Builds: v2 node ids are mapped through `migration_key` (Long Aim, No Wasted Shot …) and kept as long as the build
##   stays valid on the new tree (greedy, in allocation order); the rest return their points. A run save keeps its own
##   build snapshot (older runs keep playing their old build).
func _migrate_st3() -> bool:
	if bool(data.get("st3_migrated", false)):
		return false
	var report := {"refunded_hrp": 0, "legacy_grace": [], "profiles": {}}
	for id in data.ledger.keys():
		var t: Dictionary = data.ledger[id]
		if str(t.kind) == "spend" and not data.ledger.has("refund:" + str(id)):
			data.ledger["refund:" + str(id)] = {"kind": "refund", "amount": int(t.amount), "purpose": "st3_migration", "t": Time.get_unix_time_from_system()}
			report.refunded_hrp += int(t.amount)
	var STree = load("res://scripts/meta/tree_engine.gd")
	var old_owned: Dictionary = {}
	for id in data.get("grace_owned", []): old_owned[str(id)] = true
	if not data.get("grace_v3") is Dictionary: data["grace_v3"] = {"owned": [], "legacy": []}
	for n in STree.nodes("grace"):
		if bool(n.start_open): continue
		for m in n.get("migration_key", []):
			if old_owned.has(str(m)) and not str(n.id) in data.grace_v3.legacy:
				data.grace_v3.legacy.append(str(n.id))
				report.legacy_grace.append(str(n.id))
				break
	var map := {}
	for n in STree.nodes("spec"):
		for m in n.get("migration_key", []): map[str(m)] = str(n.id)
	data.wallet.hrp.spent = 0           # recomputed from the ledger by _repair_wallet
	for p in data.get("profiles", []):
		var old: Array = p.get("active_node_ids", []) if p.get("active_node_ids") is Array else []
		var ids: Array = [STree.root("spec")]
		for x in old:
			var nid := str(map.get(str(x), ""))
			if nid == "" or nid in ids: continue
			if STree.spec_errors(self, ids + [nid]).is_empty(): ids.append(nid)
		report.profiles[str(p.get("id", ""))] = {"kept": ids.size() - 1, "old": old.size()}
		p.active_node_ids = ids
		p.last_valid_active = ids.duplicate()
		p.planned_node_ids = []
		p["tree_version"] = 3
	if not data.get("progress") is Dictionary: data["progress"] = {"total_kills": 0, "runs": {}, "level_seen": 1}
	if not data.get("active_run") is Dictionary: data["active_run"] = {}
	data.st3_migrated = true
	data["st3_migration"] = report
	data.version = VERSION
	_note("skill trees v3: %d hrp refunded, %d grace unlocks kept, %d profiles mapped" % [int(report.refunded_hrp), report.legacy_grace.size(), report.profiles.size()])
	return true


## JSON loads numbers as floats; keep counters integers.
static func _normalize(d: Dictionary) -> Dictionary:
	var out: Dictionary = fresh_data()
	for k in d:
		out[k] = d[k]
	out.st3_migrated = bool(d.get("st3_migrated", false))      # a v1 file has no flag: migrate it once
	out.revision = int(out.revision)
	out.spec_capacity = int(out.spec_capacity)
	for k in ["earned", "spent", "balance"]:
		out.wallet.hrp[k] = int(out.wallet.hrp.get(k, 0))
	for k in out.rewards:
		if not out.rewards[k] is bool:
			out.rewards[k] = int(out.rewards[k])
	for k in STAT_COUNTS:
		out.stats[k] = int(out.stats.get(k, 0))
	for k in STAT_SETS:
		if not out.stats.get(k) is Array: out.stats[k] = []
	for id in out.ledger:
		out.ledger[id].amount = int(out.ledger[id].amount)
	return out


## The ledger decides the wallet (a hand-edited or half-written wallet is repaired, never trusted).
func _repair_wallet() -> void:
	var earned := 0
	var spent := 0
	for id in data.ledger:
		var t: Dictionary = data.ledger[id]
		if str(t.kind) == "earn": earned += int(t.amount)
		elif str(t.kind) == "refund": spent -= int(t.amount)      # ST3: v1 purchases returned at migration
		else: spent += int(t.amount)
	var w: Dictionary = data.wallet.hrp
	if int(w.earned) != earned or int(w.spent) != spent or int(w.balance) != earned - spent:
		_note("wallet repaired from the ledger (%d/%d/%d -> %d/%d/%d)" % [int(w.earned), int(w.spent), int(w.balance), earned, spent, earned - spent])
		data.wallet.hrp = {"earned": earned, "spent": spent, "balance": earned - spent}


## Atomic write: tmp → (old → bak) → rename tmp over the file. Memory accounts only bump the revision.
func save() -> bool:
	data.revision = int(data.revision) + 1
	if not persistent():
		return true
	var g := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(g.get_base_dir())
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		_note("cannot write %s.tmp (%d)" % [path, FileAccess.get_open_error()])
		return false
	f.store_string(JSON.stringify(data, " "))
	f.flush()
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(g, g + ".bak")
	if DirAccess.rename_absolute(g + ".tmp", g) != OK:
		_note("cannot replace %s" % path)
		return false
	faith_dirty = false
	return true


## "" when `d` is a structurally valid account, otherwise the reason.
static func check_blob(d: Variant) -> String:
	if not d is Dictionary: return "not an object"
	for k in ["version", "revision", "spec_capacity"]:
		if not (d.get(k) is float or d.get(k) is int): return "missing " + k
	if int(d.version) > VERSION: return "newer account version"
	for k in ["wallet", "ledger", "claims", "rewards", "stats"]:
		if not d.get(k) is Dictionary: return "damaged " + k
	if not d.wallet.get("hrp") is Dictionary: return "damaged wallet"
	if not d.get("grace_owned", []) is Array or not d.get("profiles", []) is Array: return "damaged lists"
	for id in d.ledger:
		var t = d.ledger[id]
		if not t is Dictionary or str(t.get("kind", "")) not in ["earn", "spend", "refund"]: return "damaged ledger entry"
		if not (t.get("amount") is float or t.get("amount") is int) or float(t.amount) < 0 or float(t.amount) != floorf(float(t.amount)): return "damaged ledger amount"
	if int(d.spec_capacity) < 0 or int(d.spec_capacity) > int(rules().spec_capacity.max): return "capacity outside bounds"
	return ""


# ------------------------------------------------------------------ wallet

func balance() -> int:
	return int(data.wallet.hrp.balance)


func earned() -> int:
	return int(data.wallet.hrp.earned)


func spent() -> int:
	return int(data.wallet.hrp.spent)


func has_txn(txn_id: String) -> bool:
	return data.ledger.has(txn_id)


## Credit `amount` once per `txn_id`. False when the id was already used or the amount is not positive.
## `commit` = write at once (callers that change more fields in the same step pass false and call save()).
func earn(txn_id: String, amount: int, source: String, commit := true) -> bool:
	if amount <= 0 or txn_id == "" or has_txn(txn_id):
		return false
	data.ledger[txn_id] = {"kind": "earn", "amount": amount, "source": source, "t": Time.get_unix_time_from_system()}
	var w: Dictionary = data.wallet.hrp
	w.earned = int(w.earned) + amount
	w.balance = int(w.balance) + amount
	return save() if commit else true


func spend(txn_id: String, amount: int, purpose: String, commit := true) -> bool:
	if amount < 0 or txn_id == "" or has_txn(txn_id) or amount > balance():
		return false
	data.ledger[txn_id] = {"kind": "spend", "amount": amount, "purpose": purpose, "t": Time.get_unix_time_from_system()}
	var w: Dictionary = data.wallet.hrp
	w.spent = int(w.spent) + amount
	w.balance = int(w.balance) - amount
	return save() if commit else true


## Newest first, for the profile screen.
func recent_ledger(n := 6) -> Array:
	var ids: Array = data.ledger.keys()
	var out: Array = []
	for i in range(ids.size() - 1, maxi(-1, ids.size() - 1 - n), -1):
		var t: Dictionary = data.ledger[ids[i]].duplicate()
		t.id = ids[i]
		out.append(t)
	return out


# ------------------------------------------------------------------ Specialization capacity

func spec_capacity() -> int:
	return int(data.spec_capacity)


## +1 permanent Specialization point for `cost_hrp`, up to the cap. The n-th purchase has txn id
## `spec_capacity:n`, so a repeated click/request can never charge twice. Capacity and wallet change in one write.
func buy_spec_capacity() -> bool:
	return false       # ST3: HRP is allocated directly into the Specialization tree (refundable); no capacity purchase


# ------------------------------------------------------------------ claims / once markers

func claim(key: String) -> Variant:
	return data.claims.get(key)


## Marks `key` done; false when it already was (idempotent bookkeeping such as one stat per boss).
func once(key: String, value: Variant = true) -> bool:
	if data.once.has(key):
		return false
	data.once[key] = value
	return true


# ------------------------------------------------------------------ stats

static var _start_families: Array = []


static func _start_rune_families() -> Array:
	if _start_families.is_empty():
		var path := "res://data/unlocks_v1.json"
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary and parsed.get("start") is Dictionary:
				_start_families = parsed.start.get("rune_families", [])
	return _start_families


func stat(id: String) -> int:
	if id == "new_families_used_in_combat":
		var start: Array = _start_rune_families()
		return (data.stats.families_used_in_combat as Array).filter(func(f): return not f in start).size()
	var v = data.stats.get(id, 0)
	return (v as Array).size() if v is Array else int(v)


## Adds values to a set stat; true when something was new (caller saves).
func stat_add(id: String, values: Array) -> bool:
	var arr: Array = data.stats[id]
	var changed := false
	for v in values:
		if str(v) != "" and not str(v) in arr:
			arr.append(str(v))
			changed = true
	return changed


func stat_count(id: String, n := 1) -> void:
	data.stats[id] = int(data.stats.get(id, 0)) + n


# ------------------------------------------------------------------ profiles (store only; the web engine is F6)

static var _oath_origins: Dictionary = {}
static var _spec_ids: Dictionary = {}     # node ids of the current Specialization tree (v2)
const SPEC_PATH := "res://data/meta/spec_v3.json"     # ST3 trees v3: tools/meta/trees_v3.py


static func _spec_load() -> void:
	if not _oath_origins.is_empty():
		return
	if FileAccess.file_exists(SPEC_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SPEC_PATH))
		if parsed is Dictionary:
			for o in ["warden", "chain", "toxin", "arcane", "fortune", "default"]:
				_oath_origins[o] = str(parsed.root)          # v1/v2 oaths all map to the single root
			_oath_origins[str(rules().spec.default_oath)] = str(parsed.root)
			for n in parsed.get("nodes", []):
				_spec_ids[str(n.id)] = true


static func _origin_of(_oath: String) -> String:
	_spec_load()
	return "S00"


func _ensure_profile() -> void:
	if (data.profiles as Array).is_empty():
		data.profiles.append(_new_profile(1))
	_spec_load()
	for p in data.profiles:          # F6 fields (F2 profiles had none): default oath with its free origin
		if str(p.get("oath_id", "")) == "":
			p.oath_id = str(rules().spec.default_oath)
		if not p.get("active_node_ids") is Array or (p.active_node_ids as Array).is_empty():
			p.active_node_ids = [_origin_of(str(p.oath_id))]
		if not p.get("planned_node_ids") is Array: p.planned_node_ids = []
		if not p.get("last_valid_active") is Array: p.last_valid_active = (p.active_node_ids as Array).duplicate()
		if not p.has("favorite"): p.favorite = false
		# tree v2 migration: v1 node ids that no longer exist leave the profile (their points return: used = Σ cost of
		# active nodes), the single hub becomes the origin; the account remembers it once for a notice
		if not _spec_ids.is_empty():
			var origin := _origin_of(str(p.oath_id))
			var keep: Array = [origin] if origin != "" else []
			var dropped := false
			for id in p.active_node_ids:
				if _spec_ids.has(str(id)) and not keep.has(str(id)): keep.append(str(id))
				elif not _spec_ids.has(str(id)): dropped = true
			if dropped or p.active_node_ids != keep:
				p.active_node_ids = keep
				p.last_valid_active = keep.duplicate()
				p.planned_node_ids = (p.planned_node_ids as Array).filter(func(x): return _spec_ids.has(str(x)))
				if dropped: data["spec_v2_migrated"] = true
	if profile(str(data.selected_profile_id)).is_empty():
		data.selected_profile_id = str(data.profiles[0].id)


func _new_profile(n: int) -> Dictionary:
	var pr: Dictionary = rules().profiles
	var oath := str(rules().spec.default_oath)
	var origin := _origin_of(oath)
	return {"id": "profile_%d" % n, "name": "%s %d" % [str(pr.default_name_tr if preload("res://ui/i18n.gd").lang == "tr" else pr.default_name_en), n],
		"oath_id": oath, "active_node_ids": [origin], "planned_node_ids": [], "last_valid_active": [origin],
		"validation_state": "valid", "favorite": false}


func profiles() -> Array:
	return data.profiles


func profile(id: String) -> Dictionary:
	for p in data.profiles:
		if str(p.id) == id: return p
	return {}


func selected_profile() -> Dictionary:
	return profile(str(data.selected_profile_id))


func create_profile() -> Dictionary:
	if data.profiles.size() >= int(rules().profiles.max):
		return {}
	var n := 1
	while not profile("profile_%d" % n).is_empty():
		n += 1
	var p := _new_profile(n)
	data.profiles.append(p)
	data.selected_profile_id = p.id
	save()
	return p


## A copy of a profile (same oath, nodes and plan) as a new profile; {} when the 6 slots are full.
func copy_profile(id: String) -> Dictionary:
	var src := profile(id)
	if src.is_empty() or data.profiles.size() >= int(rules().profiles.max):
		return {}
	var p := create_profile()
	for k in ["oath_id", "active_node_ids", "planned_node_ids", "last_valid_active", "validation_state"]:
		p[k] = src[k].duplicate() if src[k] is Array else src[k]
	p.name = (str(src.name) + " +").left(24)
	save()
	return p


func set_favorite(id: String, on: bool) -> bool:
	var p := profile(id)
	if p.is_empty():
		return false
	p.favorite = on
	return save()


func rename_profile(id: String, name: String) -> bool:
	var p := profile(id)
	var clean := name.strip_edges().left(24)
	if p.is_empty() or clean == "":
		return false
	p.name = clean
	return save()


func select_profile(id: String) -> bool:
	if profile(id).is_empty():
		return false
	data.selected_profile_id = id
	return save()


func delete_profile(id: String) -> bool:
	if data.profiles.size() <= 1 or profile(id).is_empty():
		return false
	data.profiles = (data.profiles as Array).filter(func(p): return str(p.id) != id)
	_ensure_profile()
	return save()


# ------------------------------------------------------------------ ids

static var _run_serial := 0

## Unique per run, independent of the global RNG (quality pass 2026-11-27: the test runner seeds the global RNG
## before every game, so `randi()` repeated and two runs started in the same second got the same id — the
## meta_run_end "Play again starts a new run id" flake). Own generator + a process serial.
static func new_run_id() -> String:
	_run_serial += 1
	randi()                                   # the old id drew one global value: keep the global sequence (fixtures)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return "run-%d-%08x" % [Time.get_unix_time_from_system(), hash([rng.randi(), Time.get_ticks_usec(), _run_serial]) & 0xffffffff]
