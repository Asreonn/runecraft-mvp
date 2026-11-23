extends RefCounted
## Central unlock flags (VN3-1b, 2026-11-18; data/unlocks_v1.json). The future Grace Tree (Lütuf Ağacı) grants
## categories here; every content source filters its pool through this object, so locked runes / bodies / artifacts
## never come out of a merchant, pack, gamble, structure or camp reward. A run keeps its own snapshot (saved with the
## run); saves written before VN3 carry no snapshot and load fully open, so an old run never loses content.
## Developer Mode (`all_open`) opens everything for that session only and is never written back as progress.
## Locks only stop NEW content: owned runes of a locked family and existing deep grafts keep working.

## F4 (2026-11-20): a new run's snapshot is built from the player's account (`from_account`: start + the effect of
## every owned Grace node, registry `effect_id`). New categories: rune / body grade caps (G1–G3 open, G4/G5 from the
## Grace Tree), artifact slots and artifact rarities. Snapshots written before F4 lack them and load OPEN (5 / 5 / 8 /
## every rarity), so no saved run ever loses content. Caps apply where content is CREATED (offers, rolls, rewards,
## combines); items a run already owns above a cap keep working.

const PATH := "res://data/unlocks_v1.json"
const RARITIES := ["common", "uncommon", "rare", "epic", "legendary"]
const ARTIFACT_RARITIES := ["common", "rare", "epic", "legendary"]
const MAX_GRADE := 5
const MAX_ARTIFACT_SLOTS := 8

static var _data: Dictionary = {}

var rune_families: Array = []
var bodies: Array = []
var artifacts := false
var max_graft_depth := 1
var rarity_access: Array = []
var odds_bonus: Dictionary = {}
var flags: Dictionary = {}
var max_rune_grade := MAX_GRADE
var max_body_grade := MAX_GRADE
var artifact_slots := MAX_ARTIFACT_SLOTS
var artifact_rarity: Array = ARTIFACT_RARITIES.duplicate()
var all_open := false             # Developer Mode / legacy saves
## Grace nodes behind this snapshot (for the run record / UI); empty for start / legacy snapshots.
var grace_nodes: Array = []
## F6: the Specialization build this run plays (fixed for the run): {profile_id, oath_id, active_node_ids}.
## Effects read it in F7; {} for start / legacy snapshots. ST3: {tree_version: 3, profile_id, active_node_ids, grace_flags}.
var spec_build: Dictionary = {}
## ST3 (skill trees v3, 2026-11-23): categories of the new Grace tree. `v3` = this snapshot was built from it; older
## snapshots (v3 false) keep their historical behaviour: every merchant type, every relic group, no legendary cap.
var v3 := false
var merchants: Array = []            # merchant types a run may meet (Grace GM_*; the rune trader is open from the start)
var features: Dictionary = {}        # optional play features: targeting, shop_reroll, speed5
var artifact_groups: Array = []      # relic families whose relics can drop (Grace GA_*)
var merchant_hosts := 0              # merchants that can be hosted at the castle at once (Grace GM_host*)
var legendary_capacity := 2          # legendary relics carried at once (progression artifacts + Specialization)
var excluded_tags: Array = []        # rune tags the build bans from every pool (Specialization Elemental Purity)


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


## A new run's starting unlocks.
static func starting() -> RefCounted:
	var u = load("res://scripts/unlocks.gd").new()
	u._apply(data().start)
	return u


## Everything open (Developer Mode, pre-VN3 saves, legacy test fixtures).
static func everything() -> RefCounted:
	var u = load("res://scripts/unlocks.gd").new()
	u._apply(data().start)
	u.all_open = true
	return u


func _apply(d: Dictionary) -> void:
	rune_families = (d.get("rune_families", []) as Array).duplicate()
	bodies = (d.get("bodies", []) as Array).duplicate()
	artifacts = bool(d.get("artifacts", false))
	max_graft_depth = int(d.get("max_graft_depth", 1))
	rarity_access = (d.get("rarity_access", []) as Array).duplicate()
	odds_bonus = (d.get("odds_bonus", {}) as Dictionary).duplicate(true)
	flags = (d.get("flags", {}) as Dictionary).duplicate(true)
	# F4 categories: absent (pre-F4 snapshot) = open, never take content from an old run
	max_rune_grade = clampi(int(d.get("max_rune_grade", MAX_GRADE)), 1, MAX_GRADE)
	max_body_grade = clampi(int(d.get("max_body_grade", MAX_GRADE)), 1, MAX_GRADE)
	artifact_slots = clampi(int(d.get("artifact_slots", MAX_ARTIFACT_SLOTS)), 0, MAX_ARTIFACT_SLOTS)
	artifact_rarity = (d.get("artifact_rarity", ARTIFACT_RARITIES) as Array).duplicate()
	grace_nodes = (d.get("grace_nodes", []) as Array).duplicate()
	spec_build = (d.get("spec_build", {}) as Dictionary).duplicate(true)
	v3 = bool(d.get("v3", false))
	merchants = (d.get("merchants", []) as Array).duplicate()
	features = (d.get("features", {}) as Dictionary).duplicate(true)
	artifact_groups = (d.get("artifact_groups", []) as Array).duplicate()
	merchant_hosts = int(d.get("merchant_hosts", 0))
	legendary_capacity = int(d.get("legendary_capacity", 2))
	excluded_tags = (d.get("excluded_tags", []) as Array).duplicate()


## ST3: a new run's unlocks from the account — start + every owned Grace v3 node's unlock payload, and the selected
## profile's Specialization build (its derived constraints: relic slots, legendary capacity, banned rune tags).
static func from_account(account) -> RefCounted:
	var u = starting()
	var STree = load("res://scripts/meta/tree_engine.gd")
	var pay: Dictionary = STree.grace_payload(account)
	u.v3 = true
	u.merchants = []
	u.features = {}
	u.artifact_groups = []
	u.merchant_hosts = 0
	for x in pay.unlocks:
		u.apply_unlock(str(x.category), x.value)
	u.grace_nodes = pay.nodes
	var p: Dictionary = account.selected_profile()
	var ids: Array = STree.run_build(account, p) if not p.is_empty() else [STree.root("spec")]
	var der: Dictionary = STree.derived(account, ids)
	u.artifact_slots = int(der.artifact_slots)
	u.legendary_capacity = int(der.legendary_capacity)
	u.excluded_tags = (der.excluded_tags as Array).duplicate()
	u.spec_build = {"tree_version": 3, "profile_id": str(p.get("id", "")), "oath_id": "", "active_node_ids": ids,
		"grace_flags": (pay.flags as Dictionary).duplicate(true)}
	return u


## ST3: one Grace v3 unlock entry {category, value} (data/meta/grace_v3.json effects).
func apply_unlock(cat: String, v: Variant) -> bool:
	match cat:
		"rune_family": return grant("rune_families", str(v))
		"body": return grant("bodies", str(v))
		"rarity": return grant("rarity_access", str(v))
		"max_graft_depth", "max_rune_grade", "max_body_grade", "artifact_slots": return grant(cat, int(v))
		"artifacts":
			var a := grant("artifacts", true)
			return grant("artifact_rarity", str(v)) or a
		"artifact_rarity": return grant("artifact_rarity", str(v))
		"artifact_group":
			if str(v) in artifact_groups: return false
			artifact_groups.append(str(v))
			return true
		"merchant":
			if str(v) in merchants: return false
			merchants.append(str(v))
			return true
		"merchant_hosts":
			var old := merchant_hosts
			merchant_hosts = maxi(merchant_hosts, int(v))
			return merchant_hosts != old
		"feature":
			features[str(v)] = true
			return true
		"flag": return grant("flags", {str(v): true})
	push_error("unlocks: unknown v3 category %s" % cat)
	return false


## One registry effect id ("unlock.<category>:<value>[,<value>]"); feature:/none: effects change no content lock.
func apply_effect(effect_id: String) -> bool:
	if not effect_id.begins_with("unlock."):
		return false
	var parts := effect_id.trim_prefix("unlock.").split(":", true, 1)
	if parts.size() != 2:
		push_error("unlocks: bad effect %s" % effect_id)
		return false
	var cat := parts[0]
	var vals := parts[1].split(",")
	var changed := false
	for v in vals:
		match cat:
			"rune_family": changed = grant("rune_families", v) or changed
			"body": changed = grant("bodies", v) or changed
			"rarity": changed = grant("rarity_access", v) or changed
			"max_graft_depth", "max_rune_grade", "max_body_grade", "artifact_slots": changed = grant(cat, int(v)) or changed
			"artifacts":
				changed = grant("artifacts", true) or changed
				changed = grant("artifact_rarity", v) or changed
			"artifact_rarity": changed = grant("artifact_rarity", v) or changed
			"flag": changed = grant("flags", {v: true}) or changed
			_:
				push_error("unlocks: unknown effect category %s" % cat)
	return changed


# ------------------------------------------------------------------ queries

func rune_open(family: String) -> bool:
	if all_open:
		return true
	return family in rune_families and not rune_excluded(family)


## ST3: a rune whose tags the build bans (Elemental Purity) leaves every pool of this run; the Grace unlock is kept.
func rune_excluded(family: String) -> bool:
	if excluded_tags.is_empty():
		return false
	var tags: Array = load("res://scripts/meta/tree_engine.gd").rune_tags(family)
	return excluded_tags.any(func(t): return t in tags)


## ST3: merchant types this run can meet (older snapshots: all of them).
func merchant_open(type: String) -> bool:
	return all_open or not v3 or type in merchants


## ST3: optional play features (targeting orders, market reroll, 5x speed). Older snapshots: targeting as before
## (Grace DT15 flag), no reroll / 5x.
func feature(id: String) -> bool:
	if all_open or features.has(id):
		return true
	return id == "targeting" and bool(flags.get("targeting_policies", false))


## ST3: relic family packages (older snapshots: every family).
func artifact_group_open(group: String) -> bool:
	return all_open or not v3 or group in artifact_groups


func merchant_host_limit(default_limit: int) -> int:
	return default_limit if all_open or not v3 else merchant_hosts


func legendary_limit() -> int:
	return 99 if all_open or not v3 else legendary_capacity


func body_open(body_id: String, body_rarity: String = "") -> bool:
	if all_open:
		return true
	return body_id in bodies and (body_rarity == "" or body_rarity in rarity_access)


func artifacts_open() -> bool:
	return all_open or (artifacts and artifact_slots > 0)


## F4 grade caps (G1–G3 from the start). Content creation clamps to these; owned items above them keep working.
func rune_grade_cap() -> int:
	return MAX_GRADE if all_open else max_rune_grade


func body_grade_cap() -> int:
	return MAX_GRADE if all_open else max_body_grade


func cap_rune(grade: int) -> int:
	return clampi(grade, 1, rune_grade_cap())


func cap_body(grade: int) -> int:
	return clampi(grade, 1, body_grade_cap())


## Clamps a freshly created item ({rune, grade} or v2 body {tower, grade}) in place; returns it.
func cap_item(item: Dictionary) -> Dictionary:
	if item.has("grade"):
		if item.has("rune"): item.grade = cap_rune(int(item.grade))
		elif item.has("tower"): item.grade = cap_body(int(item.grade))
	return item


func artifact_slot_limit() -> int:
	return MAX_ARTIFACT_SLOTS if all_open else artifact_slots


func artifact_rarity_open(rarity: String) -> bool:
	return all_open or rarity in artifact_rarity


## DM08 Eser Sahafı: the relic dealer needs relics AND its own Grace node.
func relic_dealer_open() -> bool:
	return all_open or (artifacts_open() and bool(flags.get("merchant_relic_dealer", false)) and merchant_open("relic_dealer"))


## Deepest graft layer the craft table may create (1 = a donor on the base rune; 2 = a donor on a donor ...).
func graft_depth_limit() -> int:
	return 99 if all_open else max_graft_depth


func flag(id: String, default: Variant = false) -> Variant:
	return flags.get(id, default)


## The open subset of `ids` for a content kind: "rune" | "body" | "artifact". Order is kept (deterministic).
func filter(kind: String, ids: Array, body_rarity_of: Callable = Callable()) -> Array:
	var out: Array = []
	for id in ids:
		match kind:
			"rune":
				if rune_open(str(id)): out.append(id)
			"body":
				var r: String = str(body_rarity_of.call(id)) if body_rarity_of.is_valid() else ""
				if body_open(str(id), r): out.append(id)
			"artifact":
				if artifacts_open(): out.append(id)
			_:
				push_error("unlocks.filter: unknown kind %s" % kind)
	return out


# ------------------------------------------------------------------ grants (future Grace Tree; tests)

func grant(category: String, value: Variant) -> bool:
	match category:
		"rune_families", "bodies", "rarity_access", "artifact_rarity":
			var arr: Array = get(category)
			if value in arr:
				return false
			arr.append(value)
			return true
		"artifacts":
			var was := artifacts
			artifacts = bool(value)
			return was != artifacts
		"max_graft_depth", "max_rune_grade", "max_body_grade", "artifact_slots":
			var old: int = int(get(category))
			var top: int = MAX_ARTIFACT_SLOTS if category == "artifact_slots" else (99 if category == "max_graft_depth" else MAX_GRADE)
			var d := mini(maxi(old, int(value)), top)
			set(category, d)
			return d != old
		"odds_bonus", "flags":
			var dict: Dictionary = get(category)
			var k: Array = value.keys()
			for key in k:
				dict[key] = value[key]
			return not k.is_empty()
	push_error("unlocks.grant: unknown category %s" % category)
	return false


# ------------------------------------------------------------------ save

func serialize() -> Dictionary:
	return {"rune_families": rune_families.duplicate(), "bodies": bodies.duplicate(), "artifacts": artifacts,
		"max_graft_depth": max_graft_depth, "rarity_access": rarity_access.duplicate(),
		"odds_bonus": odds_bonus.duplicate(true), "flags": flags.duplicate(true), "all_open": all_open,
		"max_rune_grade": max_rune_grade, "max_body_grade": max_body_grade, "artifact_slots": artifact_slots,
		"artifact_rarity": artifact_rarity.duplicate(), "grace_nodes": grace_nodes.duplicate(), "spec_build": spec_build.duplicate(true),
		"v3": v3, "merchants": merchants.duplicate(), "features": features.duplicate(true), "artifact_groups": artifact_groups.duplicate(),
		"merchant_hosts": merchant_hosts, "legendary_capacity": legendary_capacity, "excluded_tags": excluded_tags.duplicate()}


## Restore a run snapshot. A missing snapshot (pre-VN3 save) means fully open: never take content from an old run.
static func restore(blob) -> RefCounted:
	if not blob is Dictionary or (blob as Dictionary).is_empty():
		return everything()
	var u = load("res://scripts/unlocks.gd").new()
	u._apply(blob)
	u.all_open = bool(blob.get("all_open", false))
	return u


## "" when `blob` is a valid snapshot (or absent), otherwise the reason.
static func check_blob(blob) -> String:
	if blob == null:
		return ""
	if not blob is Dictionary:
		return "unlocks is not an object"
	for k in ["rune_families", "bodies", "rarity_access"]:
		if blob.has(k) and not blob[k] is Array:
			return "unlocks.%s is not a list" % k
	for r in blob.get("rarity_access", []):
		if not str(r) in RARITIES:
			return "unlocks.rarity_access has unknown rarity %s" % str(r)
	if blob.has("spec_build") and (not blob.spec_build is Dictionary or not blob.spec_build.get("active_node_ids", []) is Array):
		return "unlocks.spec_build is damaged"
	for k in ["merchants", "artifact_groups", "excluded_tags"]:
		if blob.has(k) and not blob[k] is Array:
			return "unlocks.%s is not a list" % k
	if blob.has("features") and not blob.features is Dictionary:
		return "unlocks.features is not an object"
	for k in ["artifact_rarity", "grace_nodes"]:
		if blob.has(k) and not blob[k] is Array:
			return "unlocks.%s is not a list" % k
	for r in blob.get("artifact_rarity", []):
		if not str(r) in ARTIFACT_RARITIES:
			return "unlocks.artifact_rarity has unknown rarity %s" % str(r)
	for k in ["max_rune_grade", "max_body_grade"]:
		if blob.has(k) and (not (blob[k] is float or blob[k] is int) or int(blob[k]) < 1 or int(blob[k]) > MAX_GRADE):
			return "unlocks.%s must be 1..%d" % [k, MAX_GRADE]
	if blob.has("artifact_slots") and (not (blob.artifact_slots is float or blob.artifact_slots is int) or int(blob.artifact_slots) < 0 or int(blob.artifact_slots) > MAX_ARTIFACT_SLOTS):
		return "unlocks.artifact_slots must be 0..%d" % MAX_ARTIFACT_SLOTS
	if blob.has("max_graft_depth") and (not (blob.max_graft_depth is float or blob.max_graft_depth is int) or int(blob.max_graft_depth) < 1):
		return "unlocks.max_graft_depth must be >= 1"
	return ""
