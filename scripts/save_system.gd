extends RefCounted
const Towers := preload("res://scripts/towers.gd")
const RuneModes := preload("res://scripts/rune_modes.gd")
const T := preload("res://ui/i18n.gd")
## Save / load. A save holds everything the player owns and the economy state; the map is regenerated from its
## seed. Saving is only allowed between waves (build phase), so a load always resumes at a clean "next wave"
## point — no wave can be skipped or replayed for extra resources. `serialize()` itself works at any time: during
## a wave it records the last completed wave (the interrupted wave would be played again).
## Format version 11 (Rune Kit vNext, 2026-11-09): same item format; recipes keep every pick and branch. Older saves
## load unchanged in shape; their grafts now run vNext mechanics (host binding, trigger pressure, no caps) and an
## unpicked legacy donor runs each of its open abilities as its own pick. The load reports this (vnext_migration).
## Format version 10 adds artifacts, persistent reward counters and per-map use receipts.
## Format version 9 adds map content revision, structure decisions, curses and relic tokens.
## Format version 8 adds run seed, map index and the empty artifact carry hook.
## Format version 7 separates rune inventory and armory; migrated overflow is preserved.
## Format version 6 adds merchant stock, lifetime, paid pack escrow and tower body inventory.
## Format version 5 preserves selected donor ability (`pick`); absent picks remain legacy.
## Format version 4 adds class/rarity/rolls, passive items, blood progress and the two seeded item serials.
## Version 3 adds "world" (kind, size, explored cells, scout wisp). Versions 1 and 2 have no world
## block: they were made on the classic 22×14 map and load on it (explicit migration). Corrupt / unknown / incomplete files are
## rejected without touching the running game.

const VERSION := 13   # v13 (Crafting Engine V4, 2026-11-22): Mode A/B/C, optional root_replacement on rune nodes and craft table; pre-v13 saves migrate losslessly with one-time backup
const REQUIRED := ["seed", "wave", "mana", "stones", "castle_hp", "inventory", "towers"]

var game


func _init(g) -> void:
	game = g


func serialize() -> Dictionary:
	var tw := []
	for t in game.towers:
		# "passives" stays as an always-empty legacy carrier key: pre-v12 socketed passives are refunded by
		# migrate_bodies_v12 and live towers hold none (VN3-2b; the loader also restores the field for old blobs).
		tw.append({"cell": [t.cell.x, t.cell.y], "rune": t.rune.duplicate(true) if t.rune != null else null,
			"paid": int(t.get_meta("paid", 0)), "serial": t.tid, "class": t.tower_class,
			"rarity": t.rarity, "rolls": t.rolls.duplicate(true), "passives": [],
			"attacks": t.attacks, "body": t.body_id, "grade": t.body_grade})
		if t.artifact_echo_count > 0: tw.back()["artifact_echo_count"] = t.artifact_echo_count
		if t.target_policy != "first": tw.back()["policy"] = t.target_policy      # F7 (absent = first, the old rule)
		if t.role() == "supporter": tw.back()["support_mode"] = t.support_mode   # Supporter (absent = default ally)
		if int(t.crit_serial) > 0: tw.back()["crit_serial"] = int(t.crit_serial)   # ST3: crit roll ids continue after a load
	var mid_wave: bool = game.wave_state in ["spawning", "fighting"]
	return {"version": VERSION, "game": "runecraft-mvp", "seed": game.seed_value,
		"run": game.campaign.serialize(), "artifacts": game.artifacts.serialize(), "structure_run": game.structure_run.duplicate(true),
		"wave": game.wave - 1 if mid_wave else game.wave,
		"mana": game.mana, "stones": game.stones, "castle_hp": game.castle_hp,
		"countdown": game.countdown if not mid_wave else 20.0,
		"inventory": game.inventory.duplicate(true), "armory": game.armory.duplicate(true), "towers": tw,
		"unlocked": {"inv": game.inv_unlocked, "tower": int(game.armory_unlocked.tower), "passive": int(game.armory_unlocked.passive)}, "craft": game.craft.duplicate(true),
		"economy": game.economy.serialize(), "next_tid": game.next_tid, "chosen_class": game.chosen_class,
		"passive_pack_serial": game.passive_pack_serial, "base_tower_serial": game.base_tower_serial, "unplaced_items": game.unplaced_runes.duplicate(true),
		"merchants": game.merchants.serialize(),
		"unlocks": game.unlocks.serialize() if game.unlocks != null else {},
		"damage": game.damage_ledger.serialize(),
		"camps": game.camps.serialize(game.wave - 1 if mid_wave else game.wave),
		"world": game.world_rt.serialize() if game.world_rt != null else {"kind": "classic"}}


## Returns "" when `d` is a loadable save, otherwise the reason.
func check(d) -> String:
	if not d is Dictionary:
		return "not a save file"
	var version = d.get("version", 0)
	if not _integer(version, 1) or version > VERSION:
		return "unsupported save version %s" % str(version)
	var v := int(version)
	for k in REQUIRED:
		if not d.has(k):
			return "missing '%s'" % k
	for k in ["wave", "stones", "castle_hp"]:
		if not _integer(d[k], 0):
			return "bad %s" % k
	if not _integer(d.seed, -2147483648) or not _nonnegative_number(d.mana):
		return "bad seed or mana"
	if not _finite_number(d.get("countdown", 20.0)):
		return "bad countdown"
	for k in ["next_tid", "passive_pack_serial", "base_tower_serial"]:
		if not _integer(d.get(k, 0), 0):
			return "bad %s" % k
	var cls = d.get("chosen_class", "sharpshooter")
	if not cls is String or not Towers.data().classes.has(cls):
		return "unknown chosen class"
	if not _economy_ok(d.get("economy", {})):
		return "damaged economy"
	if not d.get("unplaced_items", []) is Array:
		return "damaged unplaced items"
	var unlock_error: String = preload("res://scripts/unlocks.gd").check_blob(d.get("unlocks"))
	if unlock_error != "": return unlock_error
	if v >= 10:
		if not preload("res://scripts/artifacts.gd").check_blob(d.get("artifacts")): return "damaged artifacts"
		if not d.get("run") is Dictionary or not d.run.get("carry") is Dictionary or d.run.carry.get("artifacts") != d.artifacts.ids: return "artifact carry mismatch"
		if int(d.artifacts.map.bonus_tid) >= int(d.get("next_tid", 0)): return "bad artifact tower serial"
	if v >= 9:
		var structure_error: String = preload("res://scripts/structures.gd").check_blob(d.get("structure_run"), d.get("world"))
		if structure_error != "": return structure_error
	if v >= 8:
		if not preload("res://scripts/world/campaign.gd").check_blob(d.get("run")):
			return "damaged campaign"
		if v < 10 and not d.run.carry.artifacts.is_empty(): return "legacy artifact carry"
		var expected_seed: int = posmod(int(d.run.seed) + (int(d.run.map_index) - 1) * 104729, 2147483647)
		if int(d.get("seed", -1)) != expected_seed: return "campaign seed mismatch"
	if not d.inventory is Array or not d.towers is Array:
		return "damaged inventory or towers"
	if v >= 3 and not d.has("world"):
		return "missing 'world'"
	if d.has("world"):
		var why: String = preload("res://scripts/world/world_runtime.gd").check_blob(d.world)
		if why != "":
			return why
	if d.has("camps"):
		if not d.camps is Dictionary or not _integer(d.camps.get("completed_wave"), 0) or not _integer(d.camps.get("next_wave"), 1):
			return "damaged camps"
		if int(d.camps.completed_wave) != int(d.wave) or int(d.camps.next_wave) != int(d.wave) + 1:
			return "camp wave mismatch"
	if d.inventory.size() > game.INV_SIZE:
		return "inventory too large"
	if v >= 7:
		if not d.get("armory") is Array:
			return "damaged armory"
		if not _integer(d.get("base_tower_serial"), 0):
			return "bad base tower serial"
		for item in d.armory:
			if item != null and not (Towers.body_ok(item) if Towers.is_body(item) else Towers.passive_ok(item)):
				return "unknown armory data"
		for item in d.inventory:
			if Towers.is_body(item) or Towers.is_passive(item):
				return "non-rune in rune inventory"
	if v >= 4:
		if not Towers.data().classes.has(str(d.get("chosen_class", ""))):
			return "unknown chosen class"
		for key in ["next_tid", "passive_pack_serial"]:
			if not _integer(d.get(key), 0):
				return "bad serial counter"
	if v >= 6:
		var why: String = preload("res://scripts/merchants.gd").check_blob(d.get("merchants"), d.armory if v >= 7 else d.inventory)
		if why != "":
			return why
		var decision: Dictionary = d.get("world", {}).get("content", {}).get("_structures", {}).get("decision", {})
		if decision.get("mode") == "artifact" and decision.has("merchant"):
			var m: Dictionary = d.merchants.traveling.get(str(decision.merchant), {})
			if m.get("archetype") != "artifact_keeper" or bool(m.get("departed", false)): return "missing keeper decision merchant"
			for i in decision.ids.size():
				if not m.offers.any(func(o): return o.id == decision.offer_ids[i] and o.get("artifact") == decision.ids[i] and not o.sold): return "bad keeper offer reference"
	if v >= 9:
		for state in d.get("world", {}).get("content", {}).values():
			if not state is Dictionary or not state.has("seraph_result"): continue
			for reward in state.pending:
				if reward.kind == "rune" and not _node_ok(reward.item): return "damaged structure rune"
	if v >= 9 and str(d.get("world", {}).get("kind", "classic")) == "large":
		var generated: Dictionary = game.map if game.seed_value == int(d.seed) and game.world_size == int(d.world.size) and game.campaign.run.modifiers == d.run.get("modifiers", {}) else preload("res://scripts/world/world_gen.gd").generate(int(d.seed), int(d.world.size), int(d.world.size), int(d.world.apron), true, d.run.get("modifiers", {}))
		var ids: Array = []
		for p in generated.get("pois", []):
			if preload("res://scripts/structures.gd").data().kinds.has(str(p.kind)): ids.append(str(p.id))
		for id in d.world.content:
			if d.world.content[id].has("seraph_result") and str(id) not in ids: return "structure absent from saved map"
		for id in ids:
			if not d.world.content.has(str(id)): return "missing structure entry"
			var entry: Variant = d.world.content[str(id)]
			if not entry is Dictionary or not entry.has("seraph_result"): return "damaged structure entry"
	var serials := {}
	for t in d.towers:
		if t is Dictionary and t.has("artifact_echo_count") and not _integer(t.artifact_echo_count, 0): return "bad artifact echo counter"
		if not t is Dictionary:
			return "damaged tower entry"
		var c = t.get("cell")
		if not c is Array or c.size() != 2 or not (c[0] is int or c[0] is float) or not (c[1] is int or c[1] is float):
			return "damaged tower cell"
		if t.get("rune") != null and (not t.rune is Dictionary or not _node_ok(t.rune)):
			return "damaged tower rune"
		if v >= 4 and _has_tower_state(t):
			var why := _tower_ok(t)
			if why != "":
				return why
			if serials.has(int(t.serial)) or int(t.serial) >= int(d.next_tid):
				return "bad tower serial"
			serials[int(t.serial)] = true
	if d.has("craft") and not _craft_ok(d.craft, v >= 5):
		return "damaged craft table"
	if v >= 7:
		for item in d.get("unplaced_items", []):
			if Towers.is_body(item) or Towers.is_passive(item):
				return "non-rune in rune recovery"
	for item in d.inventory + d.get("unplaced_items", []):
		if Towers.is_body(item):
			if v < 6 or not Towers.body_ok(item):
				return "unknown tower body data"
		elif Towers.is_passive(item):
			if v < 4 or not Towers.passive_ok(item):
				return "unknown passive data"
		elif item != null and not _node_ok(item, v >= 5):
			return "unknown rune data"
	return ""


static func _finite_number(v) -> bool:
	return (v is int or v is float) and is_finite(float(v))


static func _nonnegative_number(v) -> bool:
	return _finite_number(v) and v >= 0


static func _integer(v, minimum: int) -> bool:
	if v is int:
		return v >= minimum
	return v is float and is_finite(v) and v == floorf(v) and v >= minimum and v < 9223372036854775808.0


func _economy_ok(data) -> bool:
	if not data is Dictionary or not _integer(data.get("tower_buys", -1), -1):
		return false
	var buys = data.get("rune_buys", {})
	if not buys is Dictionary:
		return false
	for rid in buys:
		if not game.spec.runes.has(rid) or not _nonnegative_number(buys[rid]):
			return false
	return true


static func _has_tower_state(t: Dictionary) -> bool:
	return ["class", "rarity", "rolls", "passives", "blood_oath", "serial"].any(func(k): return t.has(k))


func _tower_ok(t: Dictionary) -> String:
	if not Towers.data().classes.has(str(t.get("class", ""))):
		return "unknown tower class"
	if not Towers.data().rarities.has(str(t.get("rarity", ""))):
		return "unknown tower rarity"
	if not _integer(t.get("serial"), 0):
		return "bad tower serial"
	var r = t.get("rolls")
	if not r is Dictionary:
		return "bad tower rolls"
	var bounds: Dictionary = Towers.data().rarities[t.rarity]
	if r.is_empty():
		if t["class"] != "sharpshooter" or t.rarity != "common":
			return "missing tower rolls"
	else:
		for k in ["attack", "power", "range_add"]:
			var x = r.get(k)
			if not (x is int or x is float) or not is_finite(float(x)):
				return "bad tower roll"
			if float(x) < float(bounds[k][0]) - 0.00001 or float(x) > float(bounds[k][1]) + 0.00001 or absf(float(x) - snappedf(float(x), 0.01)) > 0.00001:
				return "tower roll outside rarity range"
	var ps = t.get("passives")
	if not ps is Array:
		return "bad passive slots"
	# VN3-2b: a v12 body tower carries no passive slots (empty list); pre-v12 towers keep the rarity's slot count.
	if not ps.is_empty() and ps.size() != int(bounds.slots):
		return "bad passive slots"
	for item in ps:
		if item != null and not Towers.passive_ok(item):
			return "unknown passive data"
	if t.has("blood_oath"):
		# legacy progress of the removed Blood Oath passive; validated only when an old blob still carries it
		var blood = t.get("blood_oath")
		var max_blood := float(Towers.data().passives.blood_oath.cap[-1])
		if not (blood is int or blood is float) or not is_finite(float(blood)) or float(blood) < 0.0 or float(blood) > max_blood + 0.00001:
			return "bad blood oath progress"
	return ""


func _craft_ok(c, allow_pick: bool) -> bool:
	if not c is Dictionary or not c.get("pending") is Dictionary:
		return false
	var base = c.get("base")
	var prepared = c.get("root_replacement")
	var pending: Dictionary = c.pending
	for node in [base, prepared, c.get("output")]:
		if node != null and not _node_ok(node, allow_pick):
			return false
	if base == null:
		return prepared == null and pending.is_empty()
	var host: Dictionary = base
	if prepared != null:
		if not RuneModes.validate_root_replacement(game.spec, base, prepared).is_empty():
			return false
		host = {"rune": base.rune, "grade": base.grade, "grafts": {}, "root_replacement": prepared}
	if not game.store.graft_slots_open(host, pending):
		return false
	for kids in pending.values():
		if not kids is Array:
			return false
		for child in kids:
			if not _node_ok(child, allow_pick):
				return false
	return true


func _node_ok(n, allow_pick := true, ancestors: Array = [], replacement_depth := 0) -> bool:
	if not n is Dictionary or n.has("tower") or n.has("passive") or not n.get("rune") is String or not game.spec.runes.has(n.rune):
		return false
	for parent in ancestors:
		if is_same(n, parent):
			return false
	if n.has("blessed") and not n.blessed is bool:
		return false
	var grade = n.get("grade")
	if not _integer(grade, 1) or grade > 5 or not n.get("grafts") is Dictionary:
		return false
	if n.has("pick") and (not allow_pick or not n.pick is String or not game.store.pick_valid(n, n.pick)):
		return false
	var next_ancestors := ancestors + [n]
	var prepared = n.get("root_replacement")
	if prepared != null:
		if replacement_depth >= RuneModes.MAX_ROOT_REPLACE_DEPTH or not _node_ok(prepared, allow_pick, next_ancestors, replacement_depth + 1):
			return false
		if not RuneModes.validate_root_replacement(game.spec, n, prepared).is_empty():
			return false
	var root := RuneModes.effective_root(n)
	var abilities: Dictionary = game.rl.spec.runes[root.rune].ability_by_id
	for ab in n.grafts:
		if not abilities.has(ab) or int(abilities[ab].grade) > int(root.grade) or not n.grafts[ab] is Array:
			return false
		for child in n.grafts[ab]:
			if not _node_ok(child, allow_pick, next_ancestors):
				return false
	return true


## JSON turns every number into a float; rune grades must be ints again.
static func ints(v):
	if v is Dictionary:
		var o := {}
		for k in v:
			o[k] = int(v[k]) if k in ["grade", "tier", "rights", "depth", "map_seed", "price", "paid", "kept", "serial", "wave", "discovered_wave", "expires_wave", "joined_wave", "restock_wave", "stock_cycle", "amount", "stone_cost"] and v[k] != null and not v[k] is bool else ints(v[k])
			if k == "cell" and v[k] is Array:
				o[k] = v[k].map(func(x): return int(x))
			if k == "rolls" and v[k] is Dictionary:
				for stat in v[k]:
					o[k][stat] = snappedf(float(v[k][stat]), 0.01)
		return o
	if v is Array:
		return v.map(func(x): return ints(x))
	return v


## A record of the run as it ended (castle fell): the full game state plus a per-tower build summary and the damage
## ledger, written once to `path` for later inspection. It is never offered as a loadable save (user 2026-11-19:
## "the game could not be saved after the castle fell — keep it so the builds can be inspected").
const RUN_RECORD_PATH := "user://runecraft_last_run.json"
const AUTOSAVE_DIR := "user://autosave"


## Only rolling snapshots belong in the load list / retention count, never migration backups or temporary files.
## Timestamp ties use numeric map/wave order (map10 follows map9 even within the same filesystem second).
static func autosave_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(AUTOSAVE_DIR):
		return entries
	var pattern: RegEx = RegEx.create_from_string("^map([1-9][0-9]*)_wave([0-9]+)\\.json$")
	for filename in DirAccess.get_files_at(AUTOSAVE_DIR):
		var matched: RegExMatch = pattern.search(filename)
		if matched == null:
			continue
		var path: String = AUTOSAVE_DIR.path_join(filename)
		entries.append({"path": path, "map": int(matched.get_string(1)), "wave": int(matched.get_string(2)),
			"modified": FileAccess.get_modified_time(path)})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.modified != b.modified: return a.modified > b.modified
		if a.map != b.map: return a.map > b.map
		if a.wave != b.wave: return a.wave > b.wave
		return a.path > b.path)
	return entries


## Autosave after every cleared wave (user 2026-11-19): `user://autosave/map<M>_wave<NNN>.json`, keeping the newest
## `settings.autosave_keep` files (default 5; 0 turns it off). Never in the developer sandbox or in script runs
## (tests, bots); never touches the manual save. Quiet: no toast.
func autosave(force := false) -> bool:
	if not force and (game.dev_map or game.get("sandbox") == true or "--script" in OS.get_cmdline_args()):
		return false
	var keep := int(game.settings.get("autosave_keep", 5))
	if keep <= 0:
		return false
	DirAccess.make_dir_recursive_absolute(AUTOSAVE_DIR)
	var path := "%s/map%d_wave%03d.json" % [AUTOSAVE_DIR, int(game.campaign.run.map_index), game.wave]
	if not save(path, true):
		return false
	for entry in autosave_entries().slice(keep):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(entry.path))
	return true

func write_run_record(path := RUN_RECORD_PATH) -> bool:
	var builds: Array = []
	for t in game.towers:
		var r: Dictionary = game.damage_ledger.row(t.tid, "run")
		builds.append({"tid": t.tid, "cell": [t.cell.x, t.cell.y], "body": t.body_id, "grade": t.body_grade,
			"recipe": game.rl.canonical(t.rune) if t.rune != null and game.rl.has_method("canonical") else (str(t.rune) if t.rune != null else ""),
			"run_damage": float(r.get("total", 0.0)), "run_kills": int(r.get("kills", 0)), "attacks": t.attacks})
	var blob := serialize()
	blob["record"] = {"kind": "run_record", "lost_wave": game.wave, "map_index": int(game.campaign.run.map_index),
		"time": Time.get_datetime_string_from_system(), "builds": builds, "ledger": game.damage_ledger.serialize(),
		"wave_ledger": game.damage_ledger.wave.duplicate(true)}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(blob, "\t"))
	f.close()
	return true


func save(path: String, quiet := false) -> bool:
	if game.wave_state in ["spawning", "fighting", "travel"]:
		game.notify(T.t("save_between_waves"))
		return false
	if game.wave_state == "lost":
		game.notify(T.t("msg_nothing_to_save"))
		return false
	# atomic: write a temporary file, check it, then replace the old save (a crash never truncates a good save)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		game.notify(T.t("msg_save_failed"))
		return false
	f.store_string(JSON.stringify(serialize()))
	var err := f.get_error()
	f.close()
	if err != OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		game.notify(T.t("msg_save_failed"))
		return false
	if not quiet:
		game.notify(T.t("msg_saved", {"n": game.wave}))
	return true


## Reads and validates `path`. Returns the save Dictionary (grades as ints) or null; never changes the game.
func read(path: String):
	if not FileAccess.file_exists(path):
		game.notify(T.t("msg_no_save"))
		return null
	var raw := FileAccess.get_file_as_bytes(path)
	var d = _parse_json(raw)
	var why := check(d)
	if why != "":
		game.notify(T.t("msg_load_failed", {"why": why}))
		return null
	if int(d.version) < VERSION and not _backup_legacy(path, raw):
		game.notify(T.t("msg_load_failed", {"why": "legacy backup"}))
		return null
	return ints(d)


static func _parse_json(bytes: PackedByteArray):
	var js := JSON.new()
	return js.data if js.parse(bytes.get_string_from_utf8()) == OK else null


static func _backup_legacy(path: String, raw: PackedByteArray) -> bool:
	var backup := path + ".pre_v13.json"
	if FileAccess.file_exists(backup):
		var existing = _parse_json(FileAccess.get_file_as_bytes(backup))
		if existing is Dictionary and not existing.is_empty():
			return true
	var tmp := backup + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(raw)
	f.flush()
	var written := f.get_error() == OK and f.get_length() == raw.size()
	f.close()
	if written and FileAccess.get_file_as_bytes(tmp) == raw and DirAccess.rename_absolute(tmp, backup) == OK:
		return true
	DirAccess.remove_absolute(tmp)
	return false


## Apply a checked save to a freshly built game (same seed). Towers whose cell is no longer buildable (older map
## generator) move to the nearest buildable cell; a rune that cannot be placed anywhere goes to the inventory.
func restore(d: Dictionary) -> bool:
	if check(d) != "":
		return false
	game.unlocks = preload("res://scripts/unlocks.gd").restore(d.get("unlocks"))   # absent (pre-VN3) = all open
	game.spec_fx = preload("res://scripts/meta/spec_effects.gd").from_build(game.unlocks.spec_build)   # F7: the run's frozen build
	game.sync_build()                    # ST3 modifiers + crit switch of the loaded run
	if game.artifacts != null: game.artifacts.sync_effects()       # tree v2: owned artifacts' granted effects
	game.damage_ledger.restore(d.get("damage"))                                    # display only; absent = empty
	if game.structures != null: game.structures.dispose()
	game.structure_run = d.structure_run.duplicate(true) if int(d.version) >= 9 else {"curses": [], "artifact_tokens": []}
	var old_modifiers: Dictionary = game.campaign.run.modifiers.duplicate(true)
	var old_index: int = int(game.campaign.run.map_index)
	var other_seed: bool = game.seed_value != int(d.seed)
	game.seed_value = int(d.seed)
	game.campaign.restore(d.get("run", {}) if int(d.version) >= 8 else {})
	if other_seed or old_index != int(game.campaign.run.map_index) or old_modifiers != game.campaign.run.modifiers:
		game.rebuild_map()
	game.merchants.pending = {}
	game.next_tid = 0
	game.wave = int(d.wave)
	game.mana = float(d.mana)
	game.stones = int(d.stones)
	game.castle_hp = int(d.castle_hp)
	game.armory = d.armory.duplicate(true) if int(d.version) >= 7 else []
	while game.armory.size() < game.ARMORY_SIZE:
		game.armory.append(null)
	for i in game.INV_SIZE:
		var item = d.inventory[i] if i < d.inventory.size() else null
		if Towers.is_body(item) or Towers.is_passive(item):
			_restore_armory_item(item)
			game.inventory[i] = null
		else:
			game.inventory[i] = item
	_restore_unlocked(d.get("unlocked", {}), d.get("artifacts", {}).get("ids", []))
	var c = d.get("craft", {})
	game.craft = {"base": c.get("base"), "pending": c.get("pending", {}) if c.get("pending") is Dictionary else {}, "output": c.get("output"), "root_replacement": c.get("root_replacement")}
	game.economy.restore(d.get("economy", {}))
	game.chosen_class = str(d.get("chosen_class", "sharpshooter"))
	game.passive_pack_serial = int(d.get("passive_pack_serial", 0))
	game.base_tower_serial = int(d.get("base_tower_serial", 0))
	game.unplaced_runes = []
	for item in d.get("unplaced_items", []):
		if Towers.is_body(item) or Towers.is_passive(item):
			_restore_armory_item(item)
		else:
			game.unplaced_runes.append(item)
	if game.world_rt != null and d.get("world") is Dictionary and str(d.world.get("kind", "")) == "large":
		game.world_rt.restore(d.world)          # exploration first: towers stand on explored cells
	if int(d.version) < 9 and game.world_rt != null:
		for key in game.world_rt.content.keys():
			if str(key) == "_structures" or (game.world_rt.content[key] is Dictionary and game.world_rt.content[key].has("seraph_result")): game.world_rt.content.erase(key)
	game.structures.dispose()
	game.structures = preload("res://scripts/structures.gd").new(game)
	game.structures.setup()
	game.castle_max = maxi(1, roundi(float(game.spec.economy.start.castle_hp) * game.structures.modifier("castle")) + (int(preload("res://scripts/artifacts.gd").data().artifacts.S04.params.castle_hp_add) if "S04" in d.get("artifacts", {}).get("ids", []) else 0))
	game.castle_hp = mini(game.castle_hp, game.castle_max)
	game.camps.preserve_tower_cells(d.towers)
	for t in d.towers:
		var want := Vector2i(int(t.cell[0]), int(t.cell[1]))
		var cell = want if game.wb.buildable.has(want) else _nearest_buildable(want)
		if cell == null:
			# no buildable cell left: the rune is never dropped (inventory, then the craft output / base slot,
			# then the unplaced list that all_items() counts and the next free inventory slot takes)
			# Recovery bypasses normal capacity admission: owned items must never disappear.
			for item in t.get("passives", []):
				if item != null:
					_restore_armory_item(item)
			var paid := maxi(0, int(t.get("paid", 0)))
			var body := {"tower": t.get("body"), "grade": t.get("grade"), "paid": paid}
			if Towers.v2_body_ok(body):
				_restore_armory_item(body)
			else:
				var cls := str(t.get("class", "sharpshooter"))
				var rarity := str(t.get("rarity", "common"))
				var rolls: Dictionary = t.get("rolls", {}).duplicate(true)
				if rolls.is_empty():
					rolls = {"attack": 1.0, "power": 1.0, "range_add": 0.0}
				_restore_armory_item({"tower": cls, "rarity": rarity, "rolls": rolls, "paid": paid})
			if t.rune != null and not game.inv_put(t.rune):
				if game.craft.output == null:
					game.craft.output = t.rune
				elif game.craft.base == null:
					game.craft.base = t.rune
				else:
					game.unplaced_runes.append(t.rune)
					push_warning("save: a tower rune could not be placed; kept in unplaced_runes")
			continue
		var paid := int(t.get("paid", game.economy.tower_cost(game.towers.size())))
		var tw = game.place_tower(cell, paid)
		if int(d.version) >= 4 and _has_tower_state(t):
			tw.tid = int(t.serial)
			tw.configure(str(t["class"]), str(t.rarity), t.rolls)
			# pre-v12 socketed passives ride on the tower only so migrate_bodies_v12 can refund them (VN3-2b);
			# the legacy blood_oath progress of the removed passive is not restored.
			tw.passives = t.passives.duplicate(true)
		if t.rune != null:
			tw.set_rune(t.rune)
		if str(t.get("body", "")) != "" and preload("res://scripts/bodies.gd").has(str(t.body)):
			tw.configure_body(str(t.body), int(t.get("grade", 1)))
		tw.artifact_echo_count = maxi(0, int(t.get("artifact_echo_count", 0)))
		tw.attacks = maxi(0, int(t.get("attacks", 0)))   # Echo rhythm continues; older saves start at 0 (never earlier)
		tw.crit_serial = maxi(0, int(t.get("crit_serial", 0)))   # ST3: the crit roll sequence never restarts on load
		var pol := str(t.get("policy", "first"))
		tw.target_policy = pol if preload("res://scripts/targeting.gd").valid(pol) else "first"
		var smode := str(t.get("support_mode", "ally"))
		if tw.role() == "supporter" and preload("res://scripts/support/support_data.gd").valid_mode(smode):
			tw.support_mode = smode
	game.next_tid = maxi(game.next_tid, int(d.get("next_tid", game.next_tid)))
	game.artifacts.restore(d.artifacts if int(d.version) >= 10 else {})
	if int(d.version) < 10:
		game.artifacts.map_state.first_placed = game.next_tid > 0
	if game.economy.tower_buys < 0:                  # saves before tower_buys existed: one purchase per tower
		game.economy.tower_buys = game.towers.size()
	# Old paid packs reserved rune-inventory slots; transfer their reservation losslessly.
	if int(d.version) == 6:
		var reserved := int(d.get("merchants", {}).get("pending", {}).get("kept", 0))
		while game.armory.count(null) < reserved:
			game.armory.append(null)
	game.merchants.restore(d.get("merchants", {}), int(d.version) < 6)
	game.selected_body = -1
	game.wave_state = "build"
	game.countdown = float(d.get("countdown", 20.0))      # restored too: reloading must not refill the early-call bonus
	game.selected_tower = null
	game.selected_camp = -1
	game.selected_enemy = null
	game.camps.restore(d.get("camps", {}), game.wave)
	game.structures.restore()
	game.store.invalidate()
	game.store.invalidate_armory()
	game.notify(T.t("msg_loaded", {"n": game.wave + 1}))
	if int(d.version) < 11:
		game.vnext_migration = migration_report(d)
		game.notify(T.t("vnext_migrated", game.vnext_migration))
	if int(d.version) < 13:
		game.v4_migration = migration_report(d)
	else:
		game.v4_migration = {}
	# VN3-2b: the body migration runs on EVERY load, not only pre-v12 blobs: a save written by the VN3-2a
	# interim build (already v12) could still hold live passives and legacy class items — they are refunded /
	# converted exactly like older saves. For a fully post-2b save the migration is a no-op and stays silent.
	game.bodies_migration = migrate_bodies_v12(game)
	if int(game.bodies_migration.towers) + int(game.bodies_migration.items) + int(game.bodies_migration.passives) > 0:
		game.notify(T.t("bodies_migrated", game.bodies_migration))
	game.changed.emit()
	return true


## What a pre-vNext save carries into the vNext rules: grafted nodes, picked grafts, unpicked legacy donors.
## VN3 K5: pre-v12 → tower bodies V2. Deterministic and lossless:
## - placed towers: class → body (data/tower_bodies_v2.json legacy_class_map), old rarity grade → body grade; the rune
##   and its graft tree stay on the tower;
## - armory class items → body items with the same mapping (paid price kept);
## - passives (socketed on towers or in the armory) are refunded in Mana Stones at their shop price
##   (base tower cost x passive multiplier x tier quality multiplier), never silently dropped.
## Returns {towers, items, passives, stones}.
static func migrate_bodies_v12(g) -> Dictionary:
	var Towers := preload("res://scripts/towers.gd")
	var Bodies := preload("res://scripts/bodies.gd")
	var cmap: Dictionary = Bodies.data().legacy_class_map
	var rep := {"towers": 0, "items": 0, "passives": 0, "stones": 0}
	var refund := func(p) -> int:
		var q: String = ["common", "uncommon", "rare", "epic", "legendary"][clampi(int(p.get("tier", 1)), 1, 5) - 1]
		var prices: Dictionary = preload("res://scripts/packs.gd").data().prices
		var mult := float(prices.get("passive_mult", 1.0)) * float(prices.get("quality_mult", {}).get(q, 1.0))
		return maxi(1, roundi(float(g.economy.tower_cost(0, false)) * mult))
	for t in g.towers:
		for p in t.passives:
			if p != null:
				rep.passives += 1
				rep.stones += refund.call(p)
		t.passives = []
		if t.body_id == "":
			var grade := int(Towers.data().rarities.get(t.rarity, {}).get("grade", 1))
			t.configure_body(str(cmap.get(t.tower_class, "hunter")), grade)
			rep.towers += 1
	for i in g.armory.size():
		var item = g.armory[i]
		if Towers.is_passive(item):
			rep.passives += 1
			rep.stones += refund.call(item)
			g.armory[i] = null
		elif Towers.is_body(item) and not Towers.is_v2_body(item):
			var grade := int(Towers.data().rarities.get(str(item.get("rarity", "common")), {}).get("grade", 1))
			g.armory[i] = {"tower": str(cmap.get(str(item.tower), "hunter")), "grade": grade, "paid": maxi(0, int(item.get("paid", 0)))}
			rep.items += 1
	g.stones += int(rep.stones)
	return rep


static func migration_report(d: Dictionary) -> Dictionary:
	var counts := {"grafts": 0, "picked": 0, "legacy": 0, "runes": 0, "from": int(d.get("version", 0))}
	var nodes: Array = []
	for item in d.get("inventory", []):
		if item is Dictionary and item.has("rune"): nodes.append(item)
	for tw in d.get("towers", []):
		if tw is Dictionary and tw.get("rune") is Dictionary: nodes.append(tw.rune)
	for item in d.get("unplaced_items", []):
		if item is Dictionary and item.has("rune"): nodes.append(item)
	var craft = d.get("craft", {})
	if craft is Dictionary:
		for key in ["base", "output"]:
			if craft.get(key) is Dictionary: nodes.append(craft[key])
	for n in nodes:
		counts.runes += 1
		_count_grafts(n, counts, false)
	return counts


static func _count_grafts(n: Dictionary, counts: Dictionary, is_donor: bool) -> void:
	if is_donor:
		counts.grafts += 1
		if n.has("pick"): counts.picked += 1
		else: counts.legacy += 1
	for kids in n.get("grafts", {}).values():
		for k in kids:
			if k is Dictionary: _count_grafts(k, counts, true)


func _nearest_buildable(c: Vector2i):
	var best = null
	var bd := 1e9
	for k in game.wb.buildable:
		var d: float = Vector2(k - c).length()
		if d < bd:
			bd = d
			best = k
	return best


## Only migration/recovery can exceed capacity. New acquisitions use game.armory_put().
func _restore_armory_item(item: Dictionary) -> void:
	var free: int = game.armory.find(null)
	if free >= 0:
		game.armory[free] = item.duplicate(true)
	else:
		game.armory.append(item.duplicate(true))


## AV11 lockable cells: saved counts (or the data defaults for older saves), never fewer than the items held —
## a save that already owns more items than the unlocked count opens just enough cells to keep every one.
func _restore_unlocked(u, artifact_ids: Array = []) -> void:
	var Packs := preload("res://scripts/packs.gd")
	var u_d: Dictionary = u if u is Dictionary else {}
	var base_inv: int = int(Packs.data().get("inventory", {}).get("unlocked", game.INV_SIZE))
	var base_arm: Dictionary = Packs.data().get("armory", {}).get("unlocked", {"tower": game.ARMORY_PER_KIND, "passive": game.ARMORY_PER_KIND})
	var last := -1
	for i in game.inventory.size():
		if game.inventory[i] != null:
			last = i
	game.inv_unlocked = clampi(maxi(int(u_d.get("inv", base_inv)), last + 1), 0, game.INV_SIZE)
	for kind in ["tower", "passive"]:
		var held := 0
		for x in game.armory:
			if x != null and (x.has("tower") if kind == "tower" else x.has("passive")):
				held += 1
		var bonus: int = 0
		for id in artifact_ids:
			var params: Dictionary = preload("res://scripts/artifacts.gd").data().artifacts[id].params
			if params.get("armory_kind", "") == kind: bonus += int(params.get("unlock_slots", 0))
		game.armory_unlocked[kind] = clampi(maxi(int(u_d.get(kind, base_arm.get(kind, game.ARMORY_PER_KIND))), held - bonus), 0, game.ARMORY_PER_KIND)

