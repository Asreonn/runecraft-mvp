extends RefCounted
const Towers := preload("res://scripts/towers.gd")
const SlotMigrations := preload("res://scripts/rune_slot_migrations.gd")
const Codec := preload("res://scripts/save_codec.gd")
const T := preload("res://ui/i18n.gd")
const WorldRules := preload("res://scripts/world/world_rules.gd")
const RoadNet := preload("res://scripts/world/road_net.gd")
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

const VERSION := Codec.VERSION
const REQUIRED := Codec.REQUIRED

var game


func _init(g) -> void:
	game = g


func serialize() -> Dictionary:
	var tw := []
	for t in game.towers:
		# "passives" stays as an always-empty legacy carrier key: pre-v12 socketed passives are refunded by
		# migrate_bodies_v12 and live towers hold none (VN3-2b; the loader also restores the field for old blobs).
		tw.append({"cell": [t.cell.x, t.cell.y], "rune": t.rune.duplicate(true) if t.rune != null else null,
			"paid": int(t.get_meta("paid", 0)), "serial": t.tid, "name_index": t.name_index, "class": t.tower_class,
			"rarity": t.rarity, "rolls": t.rolls.duplicate(true), "passives": [],
			"attacks": t.attacks, "body": t.body_id, "grade": t.body_grade})
		if t.early_master_rune_grade > 0: tw.back()["early_master_rune_grade"] = t.early_master_rune_grade
		if t.early_master_body_grade > 0: tw.back()["early_master_body_grade"] = t.early_master_body_grade
		if t.artifact_echo_count > 0: tw.back()["artifact_echo_count"] = t.artifact_echo_count
		if t.target_policy != "first": tw.back()["policy"] = t.target_policy      # F7 (absent = first, the old rule)
		if t.role() == "supporter": tw.back()["support_mode"] = t.support_mode   # Supporter (absent = default ally)
		if int(t.crit_serial) > 0: tw.back()["crit_serial"] = int(t.crit_serial)   # ST3: crit roll ids continue after a load
	var mid_wave: bool = game.wave_state in ["spawning", "fighting"]
	return {"version": VERSION, "game": "runecraft-mvp", "seed": game.seed_value,
		"run": _run_blob(), "artifacts": game.artifacts.serialize(), "structure_run": game.structure_run.duplicate(true),
		"wave": game.wave - 1 if mid_wave else game.wave,
		"mana": game.mana, "stones": game.stones, "castle_hp": game.castle_hp,
		"countdown": game.countdown if not mid_wave else 20.0 * game.structures.modifier("countdown"),
		"inventory": game.inventory.duplicate(true), "armory": game.armory.duplicate(true), "towers": tw,
		"unlocked": {"inv": game.inv_unlocked, "tower": int(game.armory_unlocked.tower), "passive": int(game.armory_unlocked.passive)}, "craft": game.craft.duplicate(true),
		"economy": game.economy.serialize(), "next_tid": game.next_tid, "chosen_class": game.chosen_class,
		"passive_pack_serial": game.passive_pack_serial, "base_tower_serial": game.base_tower_serial, "unplaced_items": game.unplaced_runes.duplicate(true),
		"merchants": game.merchants.serialize(),
		"unlocks": game.unlocks.serialize() if game.unlocks != null else {},
		"damage": game.damage_ledger.serialize(),
		"camps": game.camps.serialize(game.wave - 1 if mid_wave else game.wave),
		"world": game.world_rt.serialize() if game.world_rt != null else {"kind": "classic"}}


## SaveSystem supplies the domain catalog context and the candidate map for validation.
func _codec_context() -> Dictionary:
	return {
		"spec": game.spec, "rune_catalog": game.rl.spec.runes, "towers": Towers.data(),
		"inventory_size": game.INV_SIZE, "tower_names": T.tower_name_count(),
		"bodies": preload("res://scripts/bodies.gd").data().bodies,
		"check_policy": preload("res://scripts/targeting.gd").valid,
		"check_support_mode": preload("res://scripts/support/support_data.gd").valid_mode,
		"check_body": Towers.body_ok, "check_passive": Towers.passive_ok,
		"check_unlocks": preload("res://scripts/unlocks.gd").check_blob,
		"check_artifacts": preload("res://scripts/artifacts.gd").check_blob,
		"check_structures": preload("res://scripts/structures.gd").check_blob,
		"check_campaign": preload("res://scripts/world/campaign.gd").check_blob,
		"check_world": preload("res://scripts/world/world_runtime.gd").check_blob,
		"check_merchants": preload("res://scripts/merchants.gd").check_blob,
	}


func check(d) -> String:
	var why := Codec.check(d, _codec_context())
	if why != "" or not _requires_map_check(d):
		return why
	return _check_map(d, _target_map(d))


func _requires_map_check(d: Dictionary) -> bool:
	return int(d.version) >= 9 and d.world.kind == "large"


func _check_map(d: Dictionary, generated: Dictionary) -> String:
	if not _requires_map_check(d):
		return ""
	return Codec.check_map(d, generated, preload("res://scripts/structures.gd").data().kinds)


func is_same_map(d: Dictionary) -> bool:
	var world: Dictionary = d.get("world", {})
	var index := int(d.run.map_index) if int(d.version) >= 8 else 1
	return int(d.seed) == game.seed_value and index == int(game.campaign.run.map_index) \
		and str(world.get("kind", "classic")) == game.world_kind \
		and (game.world_rt == null or int(world.get("size", 0)) == game.world_rt.size)


static func restore_run(d: Dictionary, previous_mana: float, previous_stones: int) -> Dictionary:
	var run := Codec.restore_run(d, previous_mana, previous_stones)
	var modifiers: Dictionary = run.get("modifiers", {})
	if modifiers.has("roads_rev"):
		# Match the integer form used by the live campaign even when check() sees raw JSON.
		if modifiers.roads_rev is float: modifiers["roads_rev"] = int(modifiers.roads_rev)
		return run
	if not modifiers.get("roads_v1", false):
		return run
	var world = d.get("world")
	var merchants = d.get("merchants")
	if not world is Dictionary or world.get("kind") != "large" or not world.get("content") is Dictionary:
		return run
	if not merchants is Dictionary or not merchants.get("castle") is Dictionary:
		return run
	var castle = merchants.castle.get("cell")
	if not castle is Array or castle.size() != 2 or not castle.all(func(n): return n is int or n is float):
		return run
	# The castle merchant is always outside the compound. An anchor inside the old square
	# identifies the smaller layout, which shipped briefly before Stage E changed the POIs.
	var center := float(world.get("size", 0)) / 2.0
	var distance := maxf(absf(float(castle[0]) - center), absf(float(castle[1]) - center))
	if distance > float(WorldRules.config().roads_legacy.compound_radius):
		return run
	var old_kinds: Dictionary = RoadNet.content_config(0).kinds
	var old_count := 0
	for kind: Dictionary in old_kinds.values():
		old_count += int(kind.placement.per_map)
	var structure_count := 0
	for entry in world.get("content", {}).values():
		if entry is Dictionary and entry.has("seraph_result"): structure_count += 1
	modifiers["roads_rev"] = WorldRules.ROADS_STAGE_E if structure_count > old_count else WorldRules.ROADS_SMALL_COMPOUND
	run["modifiers"] = modifiers
	return run


func _modifiers(d: Dictionary) -> Dictionary:
	return restore_run(d, 0.0, 0).get("modifiers", {})


func _can_reuse_map(d: Dictionary) -> bool:
	return is_same_map(d) and _modifiers(d) == game.campaign.run.modifiers


func _target_map(d: Dictionary) -> Dictionary:
	if _can_reuse_map(d):
		return game.map
	var seed_value := int(d.seed)
	var w: Dictionary = d.get("world", {})
	if w.get("kind", "classic") == "classic":
		return preload("res://scripts/map_gen.gd").generate(seed_value, 22, 14)
	var size := int(w.size)
	var apron := int(WorldRules.config().apron)
	return preload("res://scripts/world/world_gen.gd").generate(seed_value, size, size, apron, true, _modifiers(d), int(d.get("run", {}).get("map_index", 1)))


func _decode(d) -> Dictionary:
	var why := Codec.check(d, _codec_context())
	if why != "":
		return {"error": why}
	var generated := _target_map(d)
	if generated.has("road_net") and d.get("camps", {}).has("states"):
		var states: Array = d.camps.states
		var camps: Array = generated.road_net.camps
		if states.size() != camps.size(): return {"error": "director camp map mismatch"}
		for id in camps.size():
			if int(states[id].attacks_left) > int(camps[id].attacks_total): return {"error": "director attack count mismatch"}
	why = _check_map(d, generated)
	if why != "":
		return {"error": why}
	var data: Dictionary = Codec.ints(d)
	SlotMigrations.saved(data, game.spec.get("ability_migrations", {}))
	if generated.has("road_net") and not data.run.get("modifiers", {}).has("roads_rev"):
		data.run["modifiers"] = _modifiers(d)
	return {"data": data, "map": generated, "rebuild": not _can_reuse_map(d)}


static func ints(v):
	return Codec.ints(v)


## A record of the run as it ended (castle fell): the full game state plus a per-tower build summary and the damage
## ledger, written once to `path` for later inspection. It is never offered as a loadable save (user 2026-11-19:
## "the game could not be saved after the castle fell — keep it so the builds can be inspected").
const RUN_RECORD_PATH := "user://runecraft_last_run.json"
const AUTOSAVE_DIR := "user://autosave"
const Slots := preload("res://scripts/meta/slots.gd")


## Only rolling snapshots belong in the load list / retention count, never migration backups or temporary files.
## Timestamp ties use numeric map/wave order (map10 follows map9 even within the same filesystem second).
static func autosave_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var dir := Slots.at(AUTOSAVE_DIR)
	if not DirAccess.dir_exists_absolute(dir):
		return entries
	var pattern: RegEx = RegEx.create_from_string("^map([1-9][0-9]*)_wave([0-9]+)\\.json$")
	for filename in DirAccess.get_files_at(dir):
		var matched: RegExMatch = pattern.search(filename)
		if matched == null:
			continue
		var path: String = dir.path_join(filename)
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
	if game.has_method("is_tutorial") and game.is_tutorial(): return false
	if not force and (game.dev_map or game.get("sandbox") == true or "--script" in OS.get_cmdline_args()):
		return false
	var keep := int(game.settings.get("autosave_keep", 5))
	if keep <= 0:
		return false
	var dir := Slots.at(AUTOSAVE_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var path := "%s/map%d_wave%03d.json" % [dir, int(game.campaign.run.map_index), game.wave]
	if not save(path, true):
		return false
	for entry in autosave_entries().slice(keep):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(entry.path))
	return true

func write_run_record(path := "") -> bool:
	if path == "":
		path = Slots.at(RUN_RECORD_PATH)
	if game.has_method("is_tutorial") and game.is_tutorial(): return false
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
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(blob, "\t"))
	f.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK


func save(path: String, quiet := false) -> bool:
	if game.has_method("is_tutorial") and game.is_tutorial(): return false
	if game.wave_state in ["spawning", "fighting", "resolve", "travel"]:
		game.notify_key("save_between_waves", T.t("save_between_waves"))
		return false
	if game.wave_state == "lost":
		game.notify_key("msg_nothing_to_save", T.t("msg_nothing_to_save"))
		return false
	if not publish(path, serialize()):
		game.notify_key("msg_save_failed", T.t("msg_save_failed"))
		return false
	if game.account != null: game.account.flush_faith()
	if not quiet:
		game.notify_key("msg_saved", T.t("msg_saved", {"n": game.wave}))
	return true


## Refactor S1 (30 Nov): a candidate replaces `path` only after it passes the loader's own check and its bytes read
## back intact. Order: encode → parse + check() → write `<path>.tmp` → read back → rename. On any failure the previous
## file (and the autosave rotation, which runs only after a success) is untouched; a candidate the loader would reject
## is kept as `<path>.rejected.json` for diagnosis.
## Fault injection covers "encode", "write", "rename" and restore "after_preflight".
var test_fault := ""

func publish(path: String, blob: Dictionary) -> bool:
	var text := JSON.stringify(blob)
	var bytes := text.to_utf8_buffer()
	if test_fault == "encode":
		bytes = bytes.slice(0, bytes.size() / 2)
	var why := check(Codec.parse_json(bytes))
	if why != "":
		push_warning("save rejected before writing %s: %s" % [path, why])
		var rej := FileAccess.open(path + ".rejected.json", FileAccess.WRITE)
		if rej != null:
			rej.store_buffer(bytes)
			rej.close()
		return false
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes)
	var err := f.get_error()
	f.close()
	var intact := err == OK and test_fault != "write" and FileAccess.get_file_as_bytes(tmp) == bytes
	if not intact or test_fault == "rename" or DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	return true


## Reads and validates a save Dictionary, retaining the public legacy-backup behavior.
func read(path: String):
	var candidate := read_candidate(path)
	return candidate.data if not candidate.is_empty() and backup_candidate(path, candidate) else null


## The in-place path defers the backup until after preflight succeeds.
func read_candidate(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		game.notify_key("msg_no_save", T.t("msg_no_save"))
		return {}
	var raw := FileAccess.get_file_as_bytes(path)
	var candidate := _decode(Codec.parse_json(raw))
	if candidate.has("error"):
		_load_failed(candidate.error)
		return {}
	candidate["raw"] = raw
	return candidate


func backup_candidate(path: String, candidate: Dictionary) -> bool:
	var version := int(candidate.data.version)
	if version >= VERSION or _backup_legacy(path, candidate.raw, version):
		return true
	_load_failed("legacy backup")
	return false


func _load_failed(why: String) -> void:
	game.notify_key("msg_load_failed", T.t("msg_load_failed", {"why": why}))


static func _backup_legacy(path: String, raw: PackedByteArray, version: int) -> bool:
	var backup := path + ".pre_v%d.json" % (13 if version < 13 else VERSION)
	if FileAccess.file_exists(backup):
		var existing = Codec.parse_json(FileAccess.get_file_as_bytes(backup))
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


## Apply a save to this game, with all admission and map planning before the commit boundary.
func restore(d: Dictionary) -> bool:
	var candidate := _decode(d)
	return not candidate.has("error") and restore_candidate(candidate)


func restore_candidate(candidate: Dictionary, path := "") -> bool:
	var state := _prepare(candidate)
	if state.is_empty() or test_fault == "after_preflight":
		if path != "":
			_load_failed("restore preparation")
		return false
	if path != "" and not backup_candidate(path, candidate):
		return false
	_commit(state)
	return true


func _prepare(candidate: Dictionary) -> Dictionary:
	var d: Dictionary = candidate.data
	var available := _placement_cells(d, candidate.map, candidate.rebuild)
	var planned: Array = []
	var serials := {}
	var placed_count := 0
	var compiler
	for t in d.towers:
		var want := Vector2i(t.cell[0], t.cell[1])
		var cell = want if available.has(want) else _nearest_buildable(want, available)
		var program := {}
		if cell != null:
			var serial := int(t.serial) if int(d.version) >= 4 and Codec.has_tower_state(t) else placed_count
			if serials.has(serial):
				return {}
			serials[serial] = true
			placed_count += 1
			available.erase(cell)
			if t.get("rune") != null:
				if compiler == null:
					compiler = game.rl.get_script().new("res://data/rune_mechanics_v1.json")
					compiler.spec = game.rl.spec
					compiler.blessing = game.rl.blessing
					compiler.set_locale("res://scripts/locale/%s.json" % game.rl.locale_id)
				program = compiler.compile_recipe(t.rune)
				if not program.has("ops"):
					return {}
		planned.append({"cell": cell, "tower": t, "program": program})
	var economy := preload("res://scripts/economy.gd").new(game)
	economy.restore(d.get("economy", {}))
	var damage := preload("res://scripts/damage_ledger.gd").new()
	# Legacy blobs had no ledger. Keep the display's previous-map summary, as restore(null) does.
	damage.past = game.damage_ledger.past.duplicate()
	damage.wave_index = game.damage_ledger.wave_index
	damage.restore(d.get("damage"))
	return {"candidate": candidate, "placements": planned, "economy": economy, "damage": damage,
		"decoded": Codec.restore_data(d, game.mana, game.stones),
		"unlocks": preload("res://scripts/unlocks.gd").restore(d.get("unlocks")),
		"wallet": {"mana": float(d.mana), "stones": int(d.stones), "castle_hp": int(d.castle_hp)}}


## Clone the buildable grid before accounting for candidate exploration and tower/camp precedence.
## For a rebuild, derive the reservations from the prepared map with the normal grid and camp rules.
func _placement_cells(d: Dictionary, map: Dictionary, rebuild: bool) -> Dictionary:
	var world: Dictionary = d.get("world", {})
	var large: bool = world.get("kind", "classic") == "large"
	var vis
	if large:
		var cfg := WorldRules.config()
		var apron := int(cfg.apron)
		if not rebuild:
			apron = game.world_rt.apron
		var size := int(world.size)
		vis = preload("res://scripts/world/visibility.gd").new()
		vis.setup(Rect2i(-apron, -apron, size + 2 * apron, size + 2 * apron))
		# Old apron widths carry the destination's existing cells outside the saved rectangle.
		if rebuild:
			vis.reveal_disk(Vector2(map.castle), WorldRules.start_reveal_radius(cfg, map.has("road_net"), _modifiers(d)))
		else:
			vis.deserialize(game.world_rt.vis.serialize())
		preload("res://scripts/world/world_runtime.gd").restore_visibility(world, vis)

	var available: Dictionary
	var camps: Array
	if map.has("road_net"):
		# The generated footprints remain reserved after a camp is defeated.
		available = {}
		for cell: Vector2i in map.buildable:
			if vis == null or vis.is_explored(cell):
				available[cell] = true
		camps = []
	elif rebuild:
		var preview = game.get_script().new()
		preview.map = map
		preview.spec = game.spec
		preview.seed_value = int(d.seed)
		preview.campaign = preload("res://scripts/world/campaign.gd").new(preview)
		preview.campaign.run.modifiers = _modifiers(d)
		if large:
			preview.world_rt = preload("res://scripts/world/world_runtime.gd").new(preview, int(world.size))
		preview.wb = preload("res://scripts/world_builder.gd").new()
		preview.wb.prepare_grid(map, vis)
		camps = []
		for entry in preload("res://scripts/enemy_camps.gd").placement_entries(preview):
			var point: Vector3 = preview.path_point(float(entry.s))
			var cell := Vector2i(roundi(point.x * 0.5), roundi(-point.z * 0.5))
			var reserved := preload("res://scripts/camp_dressing.gd").build(preview, null, float(entry.s), cell, camps.size())
			camps.append({"cells": reserved})
		available = preview.wb.buildable.duplicate()
		preview.free()
	elif large:
		camps = game.camps.camps
		available = {}
		for cell in game.wb.buildable_all:
			if vis.is_explored(cell):
				available[cell] = true
	else:
		camps = game.camps.camps
		available = game.wb.buildable.duplicate()
		for tower in game.towers:
			if game.wb.base_buildable(tower.cell):
				available[tower.cell] = true

	if large:
		var dressing := preload("res://scripts/structure_dressing.gd")
		for poi in map.get("pois", []):
			if dressing.LAYOUTS.has(poi.kind):
				for cell in poi.get("cells", [poi.cell]):
					available.erase(cell)
	for tower in d.towers:
		var want := Vector2i(tower.cell[0], tower.cell[1])
		if (vis == null or vis.is_explored(want)) and camps.any(func(c): return want in c.cells):
			available[want] = true
	return available


## There are no admission decisions after this point. Attach the prepared state synchronously.
func _commit(state: Dictionary) -> void:
	if game.intros != null:          # same-map load: drop queued intros, re-observe what the save has explored
		game.intros.cancel_all()
		game.intros.observed_pois.clear()
	var candidate: Dictionary = state.candidate
	var d: Dictionary = candidate.data
	if game.hud != null:
		game.hud.reward_fly.skip_all()
		game.hud.structure_decision.relic.hide_view()
	game.unlocks = state.unlocks
	game.spec_fx = preload("res://scripts/meta/spec_effects.gd").from_build(game.unlocks.spec_build)   # F7: the run's frozen build
	game.damage_ledger = state.damage
	if game.structures != null: game.structures.dispose()
	var decoded: Dictionary = state.decoded
	game.structure_run = decoded.structure_run
	if not candidate.rebuild:
		game._clear_run()
	game.seed_value = int(d.seed)
	game.campaign.restore(decoded.run)
	if candidate.rebuild:
		game.world_kind = str(d.get("world", {}).get("kind", "classic"))
		game.world_size = int(d.get("world", {}).get("size", 0))
		game.rebuild_map(candidate.map)
	game.combat.ledger = state.damage
	game.sync_build()                    # ST3 modifiers + crit switch of the loaded run
	if game.artifacts != null: game.artifacts.sync_effects()
	game.merchants.pending = {}
	game.next_tid = 0
	game.wave = int(d.wave)
	game.mana = state.wallet.mana
	game.stones = state.wallet.stones
	game.castle_hp = state.wallet.castle_hp
	game.armory = decoded.armory
	while game.armory.size() < game.ARMORY_SIZE:
		game.armory.append(null)
	for i in game.INV_SIZE:
		var item = d.inventory[i] if i < d.inventory.size() else null
		if Towers.is_body(item) or Towers.is_passive(item):
			_restore_armory_item(item)
			game.inventory[i] = null
		else:
			game.inventory[i] = item
	_restore_unlocked(d.get("unlocked", {}), decoded.artifacts.get("ids", []))
	game.craft = decoded.craft
	game.economy = state.economy
	game.chosen_class = decoded.chosen_class
	game.passive_pack_serial = decoded.passive_pack_serial
	game.base_tower_serial = decoded.base_tower_serial
	game.unplaced_runes = []
	for item in d.get("unplaced_items", []):
		if Towers.is_body(item) or Towers.is_passive(item):
			_restore_armory_item(item)
		else:
			game.unplaced_runes.append(item)
	if game.world_rt != null and d.get("world") is Dictionary and str(d.world.get("kind", "")) == "large":
		game.world_rt.restore(d.world)          # exploration first: towers stand on explored cells
	if decoded.legacy_structure_content and game.world_rt != null:
		for key in game.world_rt.content.keys():
			if str(key) == "_structures" or (game.world_rt.content[key] is Dictionary and game.world_rt.content[key].has("seraph_result")): game.world_rt.content.erase(key)
	game.structures.dispose()
	game.structures = preload("res://scripts/structures.gd").new(game)
	game.structures.setup()
	game.castle_max = maxi(1, roundi(float(game.spec.economy.start.castle_hp) * game.structures.modifier("castle")) + (int(preload("res://scripts/artifacts.gd").data().artifacts.S04.params.castle_hp_add) if "S04" in decoded.artifacts.get("ids", []) else 0))
	game.castle_hp = mini(game.castle_hp, game.castle_max)
	game.camps.preserve_tower_cells(d.towers)
	for placement in state.placements:
		var t: Dictionary = placement.tower
		var cell = placement.cell
		var rune = t.get("rune")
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
			if rune != null and not game.inv_put(rune):
				if game.craft.output == null:
					game.craft.output = rune
				elif game.craft.base == null:
					game.craft.base = rune
				else:
					game.unplaced_runes.append(rune)
					push_warning("save: a tower rune could not be placed; kept in unplaced_runes")
			continue
		var paid := int(t.get("paid", game.economy.tower_cost(game.towers.size())))
		var tw = game.place_tower(cell, paid)
		if int(d.version) >= 4 and Codec.has_tower_state(t):
			tw.tid = int(t.serial)
			tw.configure(str(t["class"]), str(t.rarity), t.rolls)
			# pre-v12 socketed passives ride on the tower only so migrate_bodies_v12 can refund them (VN3-2b);
			# the legacy blood_oath progress of the removed passive is not restored.
			tw.passives = t.passives.duplicate(true)
		tw.name_index = int(t.get("name_index", tw.name_index))
		if str(t.get("body", "")) != "" and preload("res://scripts/bodies.gd").has(str(t.body)):
			tw.configure_body(str(t.body), int(t.get("grade", 1)))
		if rune != null:
			tw.set_rune(rune, placement.program)
		tw.early_master_rune_grade = clampi(int(t.get("early_master_rune_grade", 0)), 0, 1)
		tw.early_master_body_grade = clampi(int(t.get("early_master_body_grade", 0)), 0, 1)
		tw.artifact_echo_count = maxi(0, int(t.get("artifact_echo_count", 0)))
		tw.attacks = maxi(0, int(t.get("attacks", 0)))   # Echo rhythm continues; older saves start at 0 (never earlier)
		tw.crit_serial = maxi(0, int(t.get("crit_serial", 0)))   # ST3: the crit roll sequence never restarts on load
		var pol := str(t.get("policy", "first"))
		tw.target_policy = pol if preload("res://scripts/targeting.gd").valid(pol) else "first"
		var smode := str(t.get("support_mode", "ally"))
		if tw.role() == "supporter" and preload("res://scripts/support/support_data.gd").valid_mode(smode):
			tw.support_mode = smode
	game.next_tid = maxi(game.next_tid, int(d.get("next_tid", game.next_tid)))
	if preload("res://scripts/run_v3.gd").active(game): game.unlocks.grant("rarity_access", "legendary")
	game.artifacts.restore(decoded.artifacts)
	game.sync_build()                    # run v3 artifact mods come from the restored belt (10 Dec 2026: were lost on load)
	preload("res://scripts/v3_artifacts.gd").on_map_start(game)
	if decoded.artifacts.is_empty():
		game.artifacts.map_state.first_placed = game.next_tid > 0
	if game.economy.tower_buys < 0:                  # saves before tower_buys existed: one purchase per tower
		game.economy.tower_buys = game.towers.size()
	Codec.reserve_legacy_escrow(d, game.armory)
	game.merchants.restore(decoded.merchants, decoded.legacy_merchant_stock)
	game.selected_body = -1
	game.wave_state = "build"
	game.countdown = decoded.countdown      # restored too: reloading must not refill the early-call bonus
	game.selected_tower = null
	game.selected_camp = -1
	game.selected_enemy = null
	game.camps.restore(d.get("camps", {}), game.wave)
	game.structures.restore()
	if game.camps.roads_v1:
		game.world_rt.update_rift()
		if game.camps.schedule.is_empty(): game.complete_map.call_deferred()
	game.store.invalidate()
	game.store.invalidate_armory()
	if not decoded.vnext_migration.is_empty():
		game.vnext_migration = decoded.vnext_migration
	game.v4_migration = decoded.v4_migration
	# VN3-2b: the body migration runs on EVERY load, not only pre-v12 blobs: a save written by the VN3-2a
	# interim build (already v12) could still hold live passives and legacy class items — they are refunded /
	# converted exactly like older saves. For a fully post-2b save the migration is a no-op and stays silent.
	game.bodies_migration = migrate_bodies_v12(game)
	game.notify_key("msg_loaded", T.t("msg_loaded", {"n": game.wave + 1}))
	if not decoded.vnext_migration.is_empty():
		game.notify_key("vnext_migrated", T.t("vnext_migrated", game.vnext_migration))
	if int(game.bodies_migration.towers) + int(game.bodies_migration.items) + int(game.bodies_migration.passives) > 0:
		game.notify_key("bodies_migrated", T.t("bodies_migrated", game.bodies_migration))
	game.changed.emit()
	if game.intros != null:
		game.intros.observe_silently()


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
	var base_cost: int = g.economy.tower_cost(0, false)
	var prices: Dictionary = preload("res://scripts/packs.gd").data().prices
	for t in g.towers:
		for p in t.passives:
			if p != null:
				rep.passives += 1
				rep.stones += Codec.passive_refund(p, base_cost, prices)
		t.passives = []
		if t.body_id == "":
			var body := Codec.legacy_body(t.tower_class, t.rarity, Towers.data(), cmap)
			t.configure_body(body.tower, body.grade)
			rep.towers += 1
	for i in g.armory.size():
		var item = g.armory[i]
		if Towers.is_passive(item):
			rep.passives += 1
			rep.stones += Codec.passive_refund(item, base_cost, prices)
			g.armory[i] = null
		elif Towers.is_body(item) and not Towers.is_v2_body(item):
			var body := Codec.legacy_body(str(item.tower), str(item.get("rarity", "common")), Towers.data(), cmap)
			body["paid"] = maxi(0, int(item.get("paid", 0)))
			g.armory[i] = body
			rep.items += 1
	g.stones += int(rep.stones)
	return rep


static func migration_report(d: Dictionary) -> Dictionary:
	return Codec.migration_report(d)


static func _nearest_buildable(c: Vector2i, available: Dictionary):
	var best = null
	var bd := INF
	for k in available:
		var d: float = (Vector2(k) - Vector2(c)).length()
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



## Run v3: the castle-event state rides in the run blob (campaign.run.v3.events) so a save replays it exactly.
func _run_blob() -> Dictionary:
	if game.get("events") != null:
		game.v3_state()["events"] = game.events.to_blob()
	return game.campaign.serialize()
