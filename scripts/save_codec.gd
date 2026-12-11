extends RefCounted
## Stateless save decoding. The caller supplies the mechanics spec, indexed rune and tower
## catalogs, and domain validators. No scene state, file I/O, or mutation of the input.
##
## Save paths (* = array element or dynamic key)
## Path                                             | Integer normalization / legacy default
## version, seed, wave, stones, castle_hp            | Required integers (version 1–14).
## next_tid, passive_pack_serial, base_tower_serial   | Optional counters default to 0 (required by their schema version).
## run.{seed,map_index,first_tower_tid,kills,carry.stones}   | v1–7: same seed, map 1, no modifiers, carry the existing wallet.
## run.modifiers.roads_rev                                | Optional integer (1–3), validated with the campaign. Missing revisions use legacy layout resolution.
## world.{size,apron,explored.{format,rect.*,runs.*}}   | v1/2 without world: classic. Large: restore explored coordinates.
## camps.{completed_wave,next_wave,states,recent}     | Stage C states and recent launches; older roads replay progress.
## towers.*.cell.*                                    | Integer pair. Obsolete cells are relocated or items recovered.
## towers.*.{serial,paid,name_index,grade,attacks,     | Absent: generated identity/price/name, grade 1,
##           crit_serial,artifact_echo_count}         | zero attacks/crit/echo. Policy defaults to first, support mode to ally.
## towers.*.rolls.{attack,power,range_add}             | Snap to 0.01; empty rolls allowed for the default common class.
## unlocked.{inv,tower,passive}, economy.tower_buys    | Catalog capacities; absent purchases infer from placed towers.
## unlocks.{max_rune_grade,max_body_grade,             | Absent unlocks mean all open. Missing fields use domain defaults.
##          max_graft_depth,artifact_slots,merchant_hosts,
##          legendary_capacity,spec_build.tree_version}            |
## item.{grade,tier,paid}, item.rolls.*                | Grades/tiers/prices integral, known rolls snapped to 0.01.
## item.grafts.*.* / item.root_replacement            | Same item rules at every depth; absent pick is a legacy bundle.
## inventory.*, armory.*, unplaced_items.*             | Armory added in v7; older mixed inventory is recovered there.
## craft.{base,output,root_replacement,pending.*.*},   | Absent craft is empty; absent staged replacement is null.
## towers.*.{rune,passives.*}                         | Pre-v12 classes/passives migrate to bodies / stone refunds.
## artifacts.{roll_serial,graft_bosses,reward_progress,| v1–9: no artifacts, first placed inferred from tower serial.
##            map.bonus_tid}                          |
## merchants.serial, .pending.{kept,extra_options}     | v1–5: regenerate stock; v6: move paid reservation to armory.
## merchants.{castle,traveling.*}.{cell.*,wave,        | Missing flags/archetype keep legacy stock migration.
##   discovered_wave,expires_wave,joined_wave,
##   restock_wave,stock_cycle,v2.level}                |
## merchants.{castle,traveling.*}.offers.*.{price,     | Offer/escrow items use item rules.
##   item,v2.seed}, merchants.pending.options.*       |
## merchants.{castle,traveling.*}.royal_offer.{price,  | Optional Stage E Royal Offer and sold receipt.
##   item}                                          |
## world.content.*  (merchant entries)                | Same merchant rules.
## world.content.*.{rights,depth,history.*.depth,      | v1–8: no structure decisions, curses or relic tokens.
##    history.*.stone_cost}                           |
## world.content.*.{pending.*,bag.*,history.*.rewards.*}, | Integer reward amount and item fields.
## world.content._structures.decision.rewards.*        |
## structure_run.artifact_tokens.*.{map_seed,depth}   |
## damage.{wave_index,past.kills,run.*.{hits,kills}}          | Absent: clear per-tower rows, keep the legacy summary.
## mana, countdown, economy.rune_buys.*, probe coords  | Remain continuous. Countdown defaults to 20.0.
## Unknown keys are carried unchanged.
##
## Compatibility: pre-v12 placed bodies/policies may fall back to class/first/ally.
## The Mode C replacement-chain bound is a crafting rule distinct from graft depth.

const Towers := preload("res://scripts/towers.gd")
const SlotMigrations := preload("res://scripts/rune_slot_migrations.gd")
const RuneModes := preload("res://scripts/rune_modes.gd")
const VERSION := 14
const REQUIRED := ["seed", "wave", "mana", "stones", "castle_hp", "inventory", "towers"]


## Returns "" when `d` is a loadable save, otherwise the reason.
static func check(d, ctx: Dictionary) -> String:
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
	if not cls is String or not ctx.towers.classes.has(cls):
		return "unknown chosen class"
	if not _economy_ok(d.get("economy", {}), ctx.spec):
		return "damaged economy"
	if not d.get("unplaced_items", []) is Array:
		return "damaged unplaced items"
	var unlock_error: String = ctx.check_unlocks.call(d.get("unlocks"))
	if unlock_error != "": return unlock_error
	var unlocks = d.get("unlocks")
	if unlocks != null:
		for key in ["odds_bonus", "flags"]:
			if not unlocks.get(key, {}) is Dictionary:
				return "damaged unlock metadata"
		if not unlocks.get("artifact_groups", []) is Array or not _counts_ok(unlocks, ["merchant_hosts", "legendary_capacity"]):
			return "damaged unlock metadata"
		if not _counts_ok(unlocks.get("spec_build", {}), ["tree_version"]):
			return "damaged specialization build"
	if v >= 10:
		var run: Variant = d.get("run")
		var modifiers: Variant = run.get("modifiers", {}) if run is Dictionary else {}
		# run v3 strip maps run the roads director too, so their camp boss keys look like roads_v1 ones
		var roads_v1: bool = modifiers is Dictionary and (modifiers.get("roads_v1", false) == true or modifiers.get("run_v3", false) == true)
		if not ctx.check_artifacts.call(d.get("artifacts"), roads_v1): return "damaged artifacts"
		if not d.get("run") is Dictionary or not d.run.get("carry") is Dictionary or d.run.carry.get("artifacts") != d.artifacts.ids: return "artifact carry mismatch"
		if int(d.artifacts.map.bonus_tid) >= int(d.get("next_tid", 0)): return "bad artifact tower serial"
	if v >= 9:
		var structure_error: String = ctx.check_structures.call(d.get("structure_run"), d.get("world"))
		if structure_error != "": return structure_error
	if v >= 8:
		if not ctx.check_campaign.call(d.get("run")):
			return "damaged campaign"
		if v < 10 and not d.run.carry.artifacts.is_empty(): return "legacy artifact carry"
		if not _counts_ok(d.run, ["first_tower_tid", "kills"]) or not d.run.get("run_id", "") is String:
			return "damaged campaign progress"
		var expected_seed: int = posmod(int(d.run.seed) + (int(d.run.map_index) - 1) * 104729, 2147483647)
		if int(d.get("seed", -1)) != expected_seed: return "campaign seed mismatch"
	if d.has("unlocked") and not _counts_ok(d.unlocked, ["inv", "tower", "passive"]):
		return "damaged inventory capacity"
	if not _damage_ok(d.get("damage")):
		return "damaged damage ledger"
	if not d.inventory is Array or not d.towers is Array:
		return "damaged inventory or towers"
	if v >= 3 and not d.has("world"):
		return "missing 'world'"
	if d.has("world"):
		if not d.world is Dictionary:
			return "damaged world data"
		if d.world.get("kind") == "large":
			if not _counts_ok(d.world, ["size", "apron"]) or d.world.get("size", 0) > 256 \
					or d.world.get("apron", 0) > 64 or not _probe_ok(d.world.get("probe")):
				return "damaged world dimensions or probe"
			if not _exploration_ok(d.world.get("explored"), int(d.world.get("size", 0)) + 2 * int(d.world.get("apron", 0))):
				return "damaged exploration data"
		var why: String = ctx.check_world.call(d.world)
		if why != "":
			return why
	var flags: Dictionary = d.get("run", {}).get("modifiers", {})
	var v3_save: bool = flags.get("run_v3", false) == true
	var roads_save: bool = d.get("world", {}).get("kind", "") == "large" and (v3_save or flags.get("roads_v1", false))
	var director_save := v >= 14 and roads_save
	if director_save and not d.has("camps"): return "missing director camps"
	if d.has("camps"):
		if not d.camps is Dictionary or not _integer(d.camps.get("completed_wave"), 0) or not _integer(d.camps.get("next_wave"), 1):
			return "damaged camps"
		if int(d.camps.completed_wave) != int(d.wave) or int(d.camps.next_wave) != int(d.wave) + 1:
			return "camp wave mismatch"
		if roads_save and (director_save or d.camps.has("states")) and not _director_camps(d.camps, v3_save): return "damaged director camps"
	if d.inventory.size() > ctx.inventory_size:
		return "inventory too large"
	if v >= 7:
		if not d.get("armory") is Array:
			return "damaged armory"
		if not _integer(d.get("base_tower_serial"), 0):
			return "bad base tower serial"
		for item in d.armory:
			if item != null and not (ctx.check_body.call(item) if Towers.is_body(item) else ctx.check_passive.call(item)):
				return "unknown armory data"
		for item in d.inventory:
			if Towers.is_body(item) or Towers.is_passive(item):
				return "non-rune in rune inventory"
	if v >= 4:
		if not ctx.towers.classes.has(str(d.get("chosen_class", ""))):
			return "unknown chosen class"
		for key in ["next_tid", "passive_pack_serial"]:
			if not _integer(d.get(key), 0):
				return "bad serial counter"
	if v >= 6:
		var why: String = ctx.check_merchants.call(d.get("merchants"), d.armory if v >= 7 else d.inventory)
		if why != "":
			return why
		var decision: Dictionary = d.world.content._structures.decision if v >= 9 and d.world.kind == "large" else {}
		if decision.get("mode") == "curse_replace" and (v < 10 or decision.curses.size() > maxi(d.artifacts.ids.size(), d.structure_run.curses.size())):
			return "damaged curse replacement"
		if decision.get("mode") == "artifact" and decision.has("merchant"):
			var m: Dictionary = d.merchants.traveling.get(str(decision.merchant), {})
			if m.get("archetype") != "artifact_keeper" or bool(m.get("departed", false)): return "missing keeper decision merchant"
			for i in decision.ids.size():
				if not m.offers.any(func(o): return o.id == decision.offer_ids[i] and o.get("artifact") == decision.ids[i] and not o.sold): return "bad keeper offer reference"
	if v >= 9 and d.world.kind == "large":
		for state in d.world.content.values():
			if not state is Dictionary or not state.has("seraph_result"): continue
			for reward in state.pending + state.get("bag", []):
				if reward.kind == "rune" and not _node_ok(reward.item, ctx): return "damaged structure rune"
	var serials := {}
	for t in d.towers:
		if t is Dictionary and t.has("artifact_echo_count") and not _integer(t.artifact_echo_count, 0): return "bad artifact echo counter"
		if not t is Dictionary:
			return "damaged tower entry"
		var c = t.get("cell")
		if not c is Array or c.size() != 2 or not c.all(func(x): return _integer(x, -2147483648) and x <= 2147483647):
			return "damaged tower cell"
		if t.get("rune") != null and (not t.rune is Dictionary or not _node_ok(t.rune, ctx, v >= 5)):
			return "damaged tower rune"
		for key in ["paid", "attacks", "crit_serial"]:
			if t.has(key) and not _integer(t[key], 0):
				return "bad tower %s" % key
		if t.has("name_index") and (not _integer(t.name_index, 0) or int(t.name_index) >= ctx.tower_names):
			return "bad tower name index"
		if t.has("grade") and (not _integer(t.grade, 1) or t.grade > 5):
			return "bad tower body grade"
		if v < 4:
			if not t.get("passives", []) is Array or not t.get("rolls", {}) is Dictionary:
				return "damaged legacy tower state"
			for item in t.get("passives", []):
				if item != null and not ctx.check_passive.call(item):
					return "unknown passive data"
		if v >= 12:
			if t.has("body") and (not t.body is String or (t.body != "" and not ctx.bodies.has(t.body))):
				return "unknown tower body"
			if t.has("policy") and (not t.policy is String or not ctx.check_policy.call(t.policy)):
				return "unknown tower policy"
			if t.has("support_mode") and (not t.support_mode is String or not ctx.check_support_mode.call(t.support_mode)):
				return "unknown tower support mode"
		if v >= 4 and has_tower_state(t):
			var why := _tower_ok(t, ctx)
			if why != "":
				return why
			if serials.has(int(t.serial)) or int(t.serial) >= int(d.next_tid):
				return "bad tower serial"
			serials[int(t.serial)] = true
	if d.has("craft") and not _craft_ok(d.craft, v >= 5, ctx):
		return "damaged craft table"
	if v >= 7:
		for item in d.get("unplaced_items", []):
			if Towers.is_body(item) or Towers.is_passive(item):
				return "non-rune in rune recovery"
	for item in d.inventory + d.get("unplaced_items", []):
		if Towers.is_body(item):
			if v < 6 or not ctx.check_body.call(item):
				return "unknown tower body data"
		elif Towers.is_passive(item):
			if v < 4 or not ctx.check_passive.call(item):
				return "unknown passive data"
		elif item != null and not _node_ok(item, ctx, v >= 5):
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


static func _counts_ok(fields, keys: Array) -> bool:
	return fields is Dictionary and keys.all(func(k): return not fields.has(k) or _integer(fields[k], 0))


static func _damage_ok(d) -> bool:
	if d == null:
		return true
	if not _counts_ok(d, ["wave_index"]) or not d.get("run", {}) is Dictionary:
		return false
	var rows: Array = d.get("run", {}).values()
	rows.append(d.get("past", {}))
	for row in rows:
		if not _counts_ok(row, ["kills", "hits"]):
			return false
		for field in ["total", "real"]:
			if not _nonnegative_number(row.get(field, 0.0)):
				return false
	return true


static func _exploration_ok(mask, width: int) -> bool:
	if not _counts_ok(mask, ["format"]) or not mask.get("rect") is Array or not mask.get("runs") is Array:
		return false
	if not mask.rect.all(func(n): return _integer(n, -64) and n <= 384):
		return false
	var remaining := width * width
	for n in mask.runs:
		if not _integer(n, 0) or n > remaining:
			return false
		remaining -= int(n)
	return remaining == 0


static func _probe_ok(probe) -> bool:
	if probe == null:
		return true
	if not probe is Dictionary:
		return false
	for key in ["pos", "target"]:
		if probe.has(key) and (not probe[key] is Array or probe[key].size() != 2 or not probe[key].all(_finite_number)):
			return false
	return _nonnegative_number(probe.get("mana_spent", 0.0)) and _nonnegative_number(probe.get("tiles_flown", 0.0))


static func _economy_ok(data, spec: Dictionary) -> bool:
	if not data is Dictionary or not _integer(data.get("tower_buys", -1), -1):
		return false
	if data.has("supporter_buys") and not _integer(data.supporter_buys, 0):
		return false
	var buys = data.get("rune_buys", {})
	if not buys is Dictionary:
		return false
	for rid in buys:
		if not spec.runes.has(rid) or not _nonnegative_number(buys[rid]):
			return false
	return true


static func has_tower_state(t: Dictionary) -> bool:
	return ["class", "rarity", "rolls", "passives", "blood_oath", "serial"].any(func(k): return t.has(k))


static func _tower_ok(t: Dictionary, ctx: Dictionary) -> String:
	if not ctx.towers.classes.has(str(t.get("class", ""))):
		return "unknown tower class"
	if not ctx.towers.rarities.has(str(t.get("rarity", ""))):
		return "unknown tower rarity"
	if not _integer(t.get("serial"), 0):
		return "bad tower serial"
	var r = t.get("rolls")
	if not r is Dictionary:
		return "bad tower rolls"
	var bounds: Dictionary = ctx.towers.rarities[t.rarity]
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
		if item != null and not ctx.check_passive.call(item):
			return "unknown passive data"
	if t.has("blood_oath"):
		# legacy progress of the removed Blood Oath passive; validated only when an old blob still carries it
		var blood = t.get("blood_oath")
		var max_blood := float(ctx.towers.passives.blood_oath.cap[-1])
		if not (blood is int or blood is float) or not is_finite(float(blood)) or float(blood) < 0.0 or float(blood) > max_blood + 0.00001:
			return "bad blood oath progress"
	return ""


static func _craft_ok(c, allow_pick: bool, ctx: Dictionary) -> bool:
	if not c is Dictionary or not c.get("pending") is Dictionary:
		return false
	var base = c.get("base")
	var prepared = c.get("root_replacement")
	var pending: Dictionary = c.pending
	for node in [base, prepared, c.get("output")]:
		if node != null and not _node_ok(node, ctx, allow_pick):
			return false
	if base == null:
		return prepared == null and pending.is_empty()
	var host: Dictionary = base
	if prepared != null:
		if not RuneModes.validate_root_replacement(ctx.spec, base, prepared).is_empty():
			return false
		host = {"rune": base.rune, "grade": base.grade, "grafts": {}, "root_replacement": prepared}
	var root := RuneModes.effective_root(host)
	var abilities: Dictionary = ctx.rune_catalog[root.rune].ability_by_id
	for key in pending:
		var slot := SlotMigrations.slot(ctx.spec.get("ability_migrations", {}), root.rune, str(key))
		if not abilities.has(slot) or int(abilities[slot].grade) > int(root.grade):
			return false
		if is_same(root, host) and not str(root.get("pick", "")).is_empty() and SlotMigrations.slot(ctx.spec.get("ability_migrations", {}), root.rune, root.pick) != slot:
			return false
		var kids = pending[key]
		if not kids is Array:
			return false
		for child in kids:
			if not _node_ok(child, ctx, allow_pick):
				return false
	return true


## Enter/exit frames let us check identity only against the active path, so shared subtrees are valid.
## Validate children before inspecting the effective root for the parent's slot checks.
static func _node_ok(node, ctx: Dictionary, allow_pick := true) -> bool:
	var stack: Array = [[node, 0, false]]
	var ancestors: Array = []
	while not stack.is_empty():
		var frame: Array = stack.pop_back()
		var n = frame[0]
		var prepared = n.get("root_replacement") if n is Dictionary else null
		if frame[2]:
			ancestors.pop_back()
			if prepared != null and not RuneModes.validate_root_replacement(ctx.spec, n, prepared).is_empty():
				return false
			var root := RuneModes.effective_root(n)
			var slots: Dictionary = ctx.rune_catalog[root.rune].ability_by_id
			for id in n.grafts:
				var ab := SlotMigrations.slot(ctx.spec.get("ability_migrations", {}), root.rune, str(id))
				if not slots.has(ab) or int(slots[ab].grade) > int(root.grade):
					return false
			continue
		if not n is Dictionary or n.has("tower") or n.has("passive") or not n.get("rune") is String \
				or not ctx.spec.runes.has(n.rune) or not ctx.rune_catalog.has(n.rune):
			return false
		for parent in ancestors:
			if is_same(n, parent):
				return false
		if n.has("paid_mana") and not _integer(n.paid_mana, 0):
			return false
		if n.has("blessed") and not n.blessed is bool:
			return false
		var grade = n.get("grade")
		if not _integer(grade, 1) or grade > 5 or not n.get("grafts") is Dictionary:
			return false
		if n.has("pick"):
			if not allow_pick or not n.pick is String:
				return false
			var abilities: Array = ctx.spec.runes[n.rune].abilities
			var pick := SlotMigrations.slot(ctx.spec.get("ability_migrations", {}), n.rune, n.pick)
			if not abilities.any(func(a): return a.id == pick and int(a.grade) <= int(grade)):
				return false
		ancestors.append(n)
		stack.append([n, frame[1], true])
		for kids in n.grafts.values():
			if not kids is Array:
				return false
			for child in kids:
				stack.append([child, 0, false])
		if prepared != null:
			if int(frame[1]) >= RuneModes.MAX_ROOT_REPLACE_DEPTH:
				return false
			stack.append([prepared, int(frame[1]) + 1, false])
	return true


## Validates structure references against the exact generation inputs selected by the caller.
static func check_map(d: Dictionary, generated: Dictionary, structure_kinds: Dictionary) -> String:
	var ids: Array = []
	var merchant_cells := {}
	for p in generated.get("pois", []):
		if structure_kinds.has(str(p.kind)): ids.append(str(p.id))
		elif p.kind == "merchant": merchant_cells[p.id] = p.cell
	for id in d.world.content:
		if d.world.content[id].has("seraph_result") and str(id) not in ids: return "structure absent from saved map"
	for id in ids:
		if not d.world.content.has(str(id)): return "missing structure entry"
		var entry: Variant = d.world.content[str(id)]
		if not entry is Dictionary or not entry.has("seraph_result"): return "damaged structure entry"
	if generated.has("road_net") and not d.run.get("modifiers", {}).has("roads_rev"):
		# Prove the inferred historical layout against saved anchors before accepting it.
		for id in d.merchants.traveling:
			var cell: Array = d.merchants.traveling[id].cell
			if merchant_cells.get(id) != Vector2i(int(cell[0]), int(cell[1])):
				return "merchant absent from saved road layout"
	return ""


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
	counts.runes = nodes.size()
	var stack: Array = nodes.map(func(n): return [n, false])
	while not stack.is_empty():
		var entry: Array = stack.pop_back()
		var n: Dictionary = entry[0]
		if entry[1]:
			counts.grafts += 1
			counts["picked" if n.has("pick") else "legacy"] += 1
		for kids in n.get("grafts", {}).values():
			for child in kids:
				stack.append([child, true])
	return counts


# A literal field wins over "*". A null schema leaves opaque extension data alone.
const ROLLS := {"attack": "roll", "power": "roll", "range_add": "roll"}
const ITEM := {"grade": "int", "tier": "int", "paid": "int", "paid_mana": "int", "rolls": ROLLS,
	"grafts": {"*": {"*": "item"}}, "root_replacement": "item"}
const REWARD := {"amount": "int", "item": "item"}
const MERCHANT := {
	"cell": {"*": "int"}, "wave": "int", "discovered_wave": "int", "expires_wave": "int",
	"joined_wave": "int", "restock_wave": "int", "stock_cycle": "int", "v2": {"level": "int"},
	"offers": {"*": {"price": "int", "item": "item", "v2": {"seed": "int"}}},
	"royal_offer": {"price": "int", "item": "item", "v2": {"seed": "int"}},
}
const STRUCTURE := {
	"rights": "int", "depth": "int", "pending": {"*": REWARD}, "bag": {"*": REWARD},
	"history": {"*": {"depth": "int", "stone_cost": "int", "rewards": {"*": REWARD}}},
}
const SCHEMA := {
	"version": "int", "seed": "int", "wave": "int", "stones": "int", "castle_hp": "int",
	"next_tid": "int", "passive_pack_serial": "int", "base_tower_serial": "int",
	"run": {"seed": "int", "map_index": "int", "first_tower_tid": "int", "kills": "int", "carry": {"stones": "int"},
		"modifiers": {"roads_rev": "int"}},
	"world": {"size": "int", "apron": "int",
		"explored": {"format": "int", "rect": {"*": "int"}, "runs": {"*": "int"}}, "content": {
		"_structures": {"decision": {"rewards": {"*": REWARD}}, "deferred": {"rewards": {"*": REWARD}}}, "*": "content"}},
	"camps": {"completed_wave": "int", "next_wave": "int",
		"states": {"*": {"attacks_left": "int", "retries": "int"}}, "recent": {"*": {"*": "int"}},
		"wave_armies": {"*": {"*": {"budget": {"index": "int"}}}}},
	"towers": {"*": {"cell": {"*": "int"}, "rune": "item", "passives": {"*": "item"},
		"serial": "int", "paid": "int", "name_index": "int", "grade": "int", "attacks": "int",
		"crit_serial": "int", "artifact_echo_count": "int", "rolls": ROLLS}},
	"unlocked": {"inv": "int", "tower": "int", "passive": "int"},
	"unlocks": {"max_rune_grade": "int", "max_body_grade": "int", "max_graft_depth": "int", "artifact_slots": "int",
		"merchant_hosts": "int", "legendary_capacity": "int", "spec_build": {"tree_version": "int"}},
	"economy": {"tower_buys": "int", "supporter_buys": "int"},
	"inventory": {"*": "item"}, "armory": {"*": "item"}, "unplaced_items": {"*": "item"},
	"craft": {"base": "item", "output": "item", "root_replacement": "item", "pending": {"*": {"*": "item"}}},
	"artifacts": {"roll_serial": "int", "graft_bosses": "int", "reward_progress": "int", "map": {"bonus_tid": "int", "mint_used_wave": "int", "mint_last_wave": "int", "trade_favours": "int"}},
	"merchants": {"serial": "int", "castle": MERCHANT, "traveling": {"*": MERCHANT},
		"pending": {"kept": "int", "paid": "int", "extra_options": "int", "options": {"*": "item"}}},
	"structure_run": {"artifact_tokens": {"*": {"map_seed": "int", "depth": "int"}}},
	"damage": {"wave_index": "int", "past": {"kills": "int"}, "run": {"*": {"kills": "int", "hits": "int"}}},
}


static func ints(value):
	if not value is Dictionary:
		return value
	var out := {}
	var stack: Array = [[value, out, SCHEMA]]
	while not stack.is_empty():
		var frame: Array = stack.pop_back()
		var src = frame[0]
		var dst = frame[1]
		var schema: Dictionary = frame[2]
		var keys: Array = src.keys() if src is Dictionary else range(src.size())
		for key in keys:
			var child = src[key]
			var rule = schema.get(key, schema.get("*"))
			if rule is String:
				match rule:
					"item": rule = ITEM
					"content":
						rule = null
						if child is Dictionary and child.has("seraph_result"):
							rule = STRUCTURE
						elif child is Dictionary and child.has("offers") and child.has("id"):
							rule = MERCHANT
			if rule is Dictionary and (child is Dictionary or child is Array):
				# Avoid Dictionary.duplicate(true) and Array.duplicate(true), which have an engine recursion limit.
				dst[key] = {} if child is Dictionary else []
				if child is Array:
					dst[key].resize(child.size())
				stack.append([child, dst[key], rule])
			elif rule is String and rule == "int" and _finite_number(child):
				dst[key] = int(child)
			elif rule is String and rule == "roll" and _finite_number(child):
				dst[key] = snappedf(float(child), 0.01)
			else:
				dst[key] = child
	return out


static func parse_json(bytes: PackedByteArray):
	var js := JSON.new()
	return js.data if js.parse(bytes.get_string_from_utf8()) == OK else null


## Version-specific defaults belong to the restore payload; the decoded file keeps its original shape.
static func restore_run(d: Dictionary, previous_mana: float, previous_stones: int) -> Dictionary:
	var version := int(d.version)
	if version < 8:
		return {"seed": int(d.seed), "map_index": 1, "modifiers": {},
			"carry": {"mana": previous_mana, "stones": previous_stones, "artifacts": []}}
	var run: Dictionary = d.run.duplicate(true)
	if version < 14 and run.get("modifiers", {}).get("roads_v1", false):
		run.modifiers["director_interim_layout"] = true
	return run


## Run v3 strip maps (docs/design/RUN_V3_MASTER_PLAN.md) hold 1-2 camps and a boss camp attacks 6 times.
static func _director_camps(blob: Dictionary, v3 := false) -> bool:
	var states: Variant = blob.get("states")
	var recent: Variant = blob.get("recent")
	var camp_range := range(1, 3) if v3 else range(7, 11)
	var max_attacks := 6 if v3 else 5
	if not states is Array or states.size() not in camp_range or not recent is Array or recent.size() > 2: return false
	for state in states:
		if not state is Dictionary or not _integer(state.get("attacks_left"), 0) or not _integer(state.get("retries"), 0): return false
		if state.attacks_left > max_attacks or state.retries > 1 or not state.get("seen_kinds") is Array: return false
		match state.get("status"):
			"waiting":
				if state.attacks_left < 1 or (state.retries == 1 and state.attacks_left != 1): return false
			"destroyed", "routed":
				if state.attacks_left != 0: return false
			_: return false
		for kind in state.seen_kinds:
			if not preload("res://scripts/enemy.gd").DEFAULT_TYPES.has(kind) or state.seen_kinds.count(kind) != 1: return false
	var completed := int(blob.completed_wave)
	var recent_count := int(recent.size())
	if recent_count > mini(2, completed) or (completed > 0 and recent_count < (1 if v3 else mini(2, completed))): return false
	for wave in recent:
		if not wave is Array or wave.is_empty(): return false
		for id in wave:
			if not _integer(id, 0) or id >= states.size() or wave.count(id) != 1: return false
	var cached: Variant = blob.get("wave_armies", {})
	if not cached is Dictionary: return false
	for wave_key in cached:
		if not str(wave_key).is_valid_int() or int(wave_key) <= int(blob.completed_wave): return false
		var rows: Variant = cached[wave_key]
		if not rows is Dictionary or rows.is_empty(): return false
		for camp_key in rows:
			if not str(camp_key).is_valid_int() or int(camp_key) < 0 or int(camp_key) >= states.size(): return false
			var row: Variant = rows[camp_key]
			if not row is Dictionary or not row.get("troops") is Array or row.troops.is_empty() or not row.get("budget") is Dictionary: return false
			for kind in row.troops:
				if v3 and kind == preload("res://scripts/run_v3.gd").ELITE_ESCORT: continue
				if not preload("res://scripts/enemy.gd").DEFAULT_TYPES.has(kind): return false
			var budget: Dictionary = row.budget
			if not _integer(budget.get("index"), 1) or not budget.get("champion") is Dictionary: return false
			for axis in ["regular", "total"]:
				if not _nonnegative_number(budget.get(axis)): return false
	return true


static func restore_data(d: Dictionary, previous_mana: float, previous_stones: int) -> Dictionary:
	var version := int(d.version)
	var c: Dictionary = d.get("craft", {})
	var graft_migration := migration_report(d) if version < 13 else {}
	return {
		"run": restore_run(d, previous_mana, previous_stones),
		"structure_run": d.structure_run if version >= 9 else {"curses": [], "artifact_tokens": []},
		"legacy_structure_content": version < 9,
		"artifacts": d.artifacts if version >= 10 else {},
		"merchants": d.merchants if version >= 6 else {},
		"legacy_merchant_stock": version < 6,
		"vnext_migration": graft_migration if version < 11 else {},
		"v4_migration": graft_migration,
		"armory": d.armory if version >= 7 else [],
		"craft": {"base": c.get("base"), "pending": c.get("pending", {}), "output": c.get("output"),
			"root_replacement": c.get("root_replacement")},
		"countdown": float(d.get("countdown", 20.0)),
		"chosen_class": str(d.get("chosen_class", "sharpshooter")),
		"passive_pack_serial": int(d.get("passive_pack_serial", 0)),
		"base_tower_serial": int(d.get("base_tower_serial", 0)),
	}


## Derive a body migration without touching the game or changing the input.
static func legacy_body(tower_class: String, rarity: String, towers: Dictionary, body_map: Dictionary) -> Dictionary:
	return {"tower": str(body_map.get(tower_class, "hunter")), "grade": int(towers.rarities.get(rarity, {}).get("grade", 1))}


static func passive_refund(item: Dictionary, base_cost: int, prices: Dictionary) -> int:
	var quality: String = ["common", "uncommon", "rare", "epic", "legendary"][clampi(int(item.get("tier", 1)), 1, 5) - 1]
	var mult := float(prices.get("passive_mult", 1.0)) * float(prices.get("quality_mult", {}).get(quality, 1.0))
	return maxi(1, roundi(float(base_cost) * mult))


## v6 reserved slots lived in the rune bag. Preserve the paid entitlement in the armory.
static func reserve_legacy_escrow(d: Dictionary, armory: Array) -> void:
	if int(d.version) == 6:
		var reserved := int(d.merchants.pending.get("kept", 0))
		while armory.count(null) < reserved:
			armory.append(null)
