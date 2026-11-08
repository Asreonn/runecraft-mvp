extends RefCounted
const Towers := preload("res://scripts/towers.gd")
const T := preload("res://ui/i18n.gd")
## Save / load. A save holds everything the player owns and the economy state; the map is regenerated from its
## seed. Saving is only allowed between waves (build phase), so a load always resumes at a clean "next wave"
## point — no wave can be skipped or replayed for extra resources. `serialize()` itself works at any time: during
## a wave it records the last completed wave (the interrupted wave would be played again).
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

const VERSION := 10
const REQUIRED := ["seed", "wave", "mana", "stones", "castle_hp", "inventory", "towers"]

var game


func _init(g) -> void:
	game = g


func serialize() -> Dictionary:
	var tw := []
	for t in game.towers:
		tw.append({"cell": [t.cell.x, t.cell.y], "rune": t.rune.duplicate(true) if t.rune != null else null,
			"paid": int(t.get_meta("paid", 0)), "serial": t.tid, "class": t.tower_class,
			"rarity": t.rarity, "rolls": t.rolls.duplicate(true), "passives": t.passives.duplicate(true), "blood_oath": t.blood_oath,
			"attacks": t.attacks})
		if t.artifact_echo_count > 0: tw.back()["artifact_echo_count"] = t.artifact_echo_count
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
		"camps": game.camps.serialize(game.wave - 1 if mid_wave else game.wave),
		"world": game.world_rt.serialize() if game.world_rt != null else {"kind": "classic"}}


## Returns "" when `d` is a loadable save, otherwise the reason.
func check(d) -> String:
	if not d is Dictionary:
		return "not a save file"
	var v := int(d.get("version", 0))
	if v < 1 or v > VERSION:
		return "unsupported save version %s" % str(d.get("version", "?"))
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
	for k in REQUIRED:
		if not d.has(k):
			return "missing '%s'" % k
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
		if not d.get("unplaced_items", []) is Array:
			return "damaged unplaced items"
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
	if d.has("craft") and not d.craft is Dictionary:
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
	for node in _all_nodes(d):
		if not _node_ok(node, v >= 5):
			return "unknown rune data"
	return ""


static func _integer(v, minimum: int) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v) == floorf(float(v)) and float(v) >= minimum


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
	if not ps is Array or ps.size() != int(bounds.slots):
		return "bad passive slots"
	for item in ps:
		if item != null and not Towers.passive_ok(item):
			return "unknown passive data"
	var blood = t.get("blood_oath")
	var max_blood := float(Towers.data().passives.blood_oath.cap[-1])
	if not (blood is int or blood is float) or not is_finite(float(blood)) or float(blood) < 0.0 or float(blood) > max_blood + 0.00001:
		return "bad blood oath progress"
	return ""


func _all_nodes(d: Dictionary) -> Array:
	var out := []
	for x in d.inventory:
		if x != null and not Towers.is_passive(x) and not Towers.is_body(x):
			out.append(x)
	for x in d.get("unplaced_items", []):
		if x != null and not Towers.is_passive(x) and not Towers.is_body(x):
			out.append(x)
	for t in d.towers:
		if t is Dictionary and t.get("rune") != null:
			out.append(t.rune)
	var c = d.get("craft", {})
	if c is Dictionary:
		for k in ["base", "output"]:
			if c.get(k) != null:
				out.append(c[k])
		var p = c.get("pending", {})
		if p is Dictionary:
			for ab in p:
				out.append_array(p[ab] if p[ab] is Array else [])
	return out


func _node_ok(n, allow_pick := true) -> bool:
	if not n is Dictionary or n.has("passive") or not game.spec.runes.has(str(n.get("rune", ""))):
		return false
	if n.has("blessed") and not n.blessed is bool: return false
	var g := int(n.get("grade", 0))
	if g < 1 or g > 5 or not n.get("grafts", {}) is Dictionary:
		return false
	if n.has("pick") and (not allow_pick or not n.pick is String or not game.store.pick_valid(n, n.pick)):
		return false
	var abil := {}
	for a in game.spec.runes[n.rune].abilities:
		abil[a.id] = true
	for ab in n.get("grafts", {}):
		if not abil.has(ab) or not n.grafts[ab] is Array:
			return false
		for k in n.grafts[ab]:
			if not _node_ok(k, allow_pick):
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


func save(path: String) -> bool:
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
	game.notify(T.t("msg_saved", {"n": game.wave}))
	return true


## Reads and validates `path`. Returns the save Dictionary (grades as ints) or null; never changes the game.
func read(path: String):
	if not FileAccess.file_exists(path):
		game.notify(T.t("msg_no_save"))
		return null
	var js := JSON.new()                      # quiet parse: a corrupt file is a normal, reported case
	var d = js.data if js.parse(FileAccess.get_file_as_string(path)) == OK else null
	var why := check(d)
	if why != "":
		game.notify(T.t("msg_load_failed", {"why": why}))
		return null
	return ints(d)


## Apply a checked save to a freshly built game (same seed). Towers whose cell is no longer buildable (older map
## generator) move to the nearest buildable cell; a rune that cannot be placed anywhere goes to the inventory.
func restore(d: Dictionary) -> bool:
	if check(d) != "":
		return false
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
	game.craft = {"base": c.get("base"), "pending": c.get("pending", {}) if c.get("pending") is Dictionary else {}, "output": c.get("output")}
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
			var cls := str(t.get("class", "sharpshooter"))
			var rarity := str(t.get("rarity", "common"))
			var rolls: Dictionary = t.get("rolls", {}).duplicate(true)
			if rolls.is_empty():
				rolls = {"attack": 1.0, "power": 1.0, "range_add": 0.0}
			_restore_armory_item({"tower": cls, "rarity": rarity, "rolls": rolls, "paid": maxi(0, int(t.get("paid", 0)))})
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
			tw.passives = t.passives.duplicate(true)
			tw.blood_oath = float(t.blood_oath)
		if t.rune != null:
			tw.set_rune(t.rune)
		tw.artifact_echo_count = maxi(0, int(t.get("artifact_echo_count", 0)))
		tw.attacks = maxi(0, int(t.get("attacks", 0)))   # Echo rhythm continues; older saves start at 0 (never earlier)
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
	game.changed.emit()
	return true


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

