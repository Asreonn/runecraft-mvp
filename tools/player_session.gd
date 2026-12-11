extends RefCounted
## Player-only adapter. Never grants resources or calls the bot build/auto-pick APIs.
const T = preload("res://ui/i18n.gd")
const Towers = preload("res://scripts/towers.gd")
const MerchantSkin = preload("res://ui/merchant_skin.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Keywords = preload("res://ui/keyword_text.gd")
const Game = preload("res://tools/player_game.gd")
const STEP: float = 1.0 / 60.0
const MAX_SECONDS: float = 600.0
const EVENTS: Array[String] = ["freeze", "freeze_nova", "status.burn", "status.poison", "status.bleed", "status.trailing", "status.wet", "status.slow", "status.stun", "tick.burn", "tick.poison", "tick.bleed", "shard", "push", "prop.ChainTransfer.hit", "prop.SpawnFragments.hit", "prop.AreaImpact.hit"]
var tree: SceneTree
var game
var journal: Array = []
var initial_save: Dictionary = {}
var run_seed: int = 3
var lang: String = "en"
var last_wave: Dictionary = {}
var results: Array = []
var elapsed: float = 0.0
var stop: String = "build"
var error: String = ""
var wave_start_stats: Dictionary = {}
var ticks: int = 0

func _init(owner: SceneTree) -> void:
	tree = owner

func start(seed_value: int, language: String = "en", origin: Dictionary = {}) -> void:
	run_seed = seed_value
	lang = language
	initial_save = origin.duplicate(true)
	seed(run_seed)
	game = Game.new()
	game.player_seed = run_seed
	game.player_lang = lang
	game.process_mode = Node.PROCESS_MODE_DISABLED
	if not origin.is_empty():
		Game.pending_load = origin
	tree.root.add_child(game)
	# No wall-clock frames can advance the game. tick() drives its ordinary game + projectile processors.
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false

func close() -> void:
	if is_instance_valid(game):
		tree.root.remove_child(game)
		game.free()

static func plain(text: String) -> String:
	return RegEx.create_from_string("\\[[^]]*\\]").sub(text, "", true)

func _refused(key: String) -> Dictionary:
	return {"ok": false, "reason": T.t(key)}

func _slot(a: Dictionary, key: String, size: int) -> int:
	var v: Variant = a.get(key)
	return int(v) if (v is int or v is float) and is_finite(float(v)) and float(v) == floorf(float(v)) and int(v) >= 0 and int(v) < size else -1

func _cell(a: Dictionary):
	var c: Variant = a.get("cell")
	if not c is Array or c.size() != 2:
		return null
	for v in c:
		if not (v is int or v is float) or not is_finite(float(v)) or float(v) != floorf(float(v)):
			return null
	return Vector2i(int(c[0]), int(c[1]))

func _tower(a: Dictionary):
	var id: int = _slot(a, "tower", game.next_tid)
	for t in game.towers:
		if t.tid == id:
			return t
	return null

## Validate shape before calling the very same methods as the UI. Silent native false returns receive
## an existing UI rejection string; if the native method notified a reason, that exact message wins.
func apply(a: Variant) -> Dictionary:
	if not a is Dictionary or not a.get("type") is String:
		return _refused("merchant_invalid")
	var type: String = a.type
	var schemas := {
		"buy_rune": ["type", "rune"], "buy_tower": ["type", "body", "grade"],
		"buy_offer": ["type", "merchant", "offer"], "open_pack": ["type"], "pick_pack": ["type", "indices"],
		"join_merchant": ["type", "merchant"], "build": ["type", "armory", "cell"], "sell": ["type", "tower"],
		"socket": ["type", "tower", "inventory"], "unsocket": ["type", "tower"],
		"combine": ["type", "a", "b"], "combine_body": ["type", "a", "b"], "combine_passive": ["type", "a", "b"],
		"craft_base": ["type", "inventory"], "graft": ["type", "ability", "inventory", "pick"],
		"craft": ["type"], "cancel_craft": ["type"], "remove_pending": ["type", "ability", "index"],
		"ungraft": ["type", "ability", "index"], "scout": ["type", "cell"],
		"interact_poi": ["type", "poi"], "choose": ["type", "index"], "cancel": ["type"],
		"start_wave": ["type"], "early_call": ["type"], "speed": ["type", "value"], "wait": ["type", "seconds"]}
	if not schemas.has(type):
		return _refused("merchant_invalid")
	for key in a:
		if key not in schemas[type]:
			return _refused("merchant_invalid")
	for key in schemas[type]:
		if not a.has(key) and not (type == "buy_tower" and key == "grade"):
			return _refused("merchant_invalid")
	for key in ["rune", "body", "merchant", "offer", "ability", "pick", "poi"]:
		if a.has(key) and not a[key] is String:
			return _refused("merchant_invalid")
	if game.structures.is_open() and type not in ["choose", "cancel"]: return _refused("structure_pending")
	if game.wave_state in ["lost", "travel"]:
		return _refused("lost" if game.wave_state == "lost" else "campaign_next_map")
	if not game.merchants.pending.is_empty() and type not in ["pick_pack", "open_pack"] and not (game.structures.is_open() and type in ["choose", "cancel"]):
		return _refused("merchant_pending")
	var t = _tower(a)
	var idx: int = _slot(a, "inventory", game.inventory.size())
	var arm: int = _slot(a, "armory", game.armory.size())
	var cell = _cell(a)
	var ok: bool = false
	var fallback: String = "merchant_invalid"
	var notification_before: int = game.notification_serial
	match type:
		"interact_poi": ok = game.structures.interact(str(a.poi))
		"choose":
			var view: Dictionary = game.structures.decision_view()
			var count: int = 1 if view.get("archetype", "") == "receipt" else view.get("options", []).size()
			var choice: int = _slot(a, "index", count)
			if choice >= 0: ok = game.structures.choose(choice)
		"cancel": ok = game.structures.cancel()
		"buy_rune":
			if not game.spec.runes.has(a.rune): return _refused("merchant_invalid")
			ok = game.buy_rune(a.rune)
		"buy_tower":
			# VN3-2b: the tower purchase delivers a v2 body at the native body quote.
			var grade := _slot(a, "grade", 6) if a.has("grade") else 1
			if grade < 1: return _refused("merchant_invalid")
			if not preload("res://scripts/bodies.gd").has(str(a.get("body", ""))): return _refused("merchant_invalid")
			var why: String = game.buy_body_reason(str(a.body), grade)
			if why != "": return _refused(why)
			ok = game.buy_body(str(a.body), grade)
		"buy_offer":
			var why: String = game.merchants.offer_reason(str(a.merchant), str(a.offer))
			if why != "": return _refused(why)
			ok = game.merchants.buy_offer(str(a.merchant), str(a.offer))
		"open_pack":
			# Buying a pack opens its paid escrow, exactly as the UI. No roll/reroll on reopen.
			ok = not game.merchants.pending.is_empty()
		"pick_pack":
			if not a.indices is Array: return _refused("merchant_invalid")
			var picks: Array = []
			for value in a.indices:
				if not (value is int or value is float) or float(value) != floorf(float(value)): return _refused("merchant_invalid")
				picks.append(int(value))
			ok = game.merchants.confirm_pack(picks)
		"join_merchant": ok = game.merchants.recruit(str(a.merchant))
		"build":
			fallback = "msg_cant_build"
			if arm >= 0 and cell != null: ok = game.use_tower_body(arm, cell)
		"sell":
			if t != null: ok = game.sell_tower(t)
		"socket":
			if t != null and idx >= 0: ok = game.socket(t, idx)
		"unsocket":
			if t != null: ok = game.unsocket(t)
		"combine", "combine_body", "combine_passive":
			# VN3-2b: armory combine is bodies-only; "combine_passive" stays as the legacy alias of
			# "combine_body" so old bot scripts keep working.
			var bag: Array = game.inventory if type == "combine" else game.armory
			var ai: int = _slot(a, "a", bag.size())
			var bi: int = _slot(a, "b", bag.size())
			fallback = "msg_combine_same"
			if ai >= 0 and bi >= 0: ok = game.combine(ai, bi) if type == "combine" else game.store.combine_armory(ai, bi)
		"craft_base":
			if idx >= 0: ok = game.craft_set_base(idx)
		"graft":
			if idx >= 0 and game.inventory[idx] != null and game.craft.base != null:
				if not game.store.pick_valid(game.inventory[idx], str(a.pick)): return _refused("merchant_invalid")
				ok = game.craft_add(str(a.ability), idx, str(a.pick))
		"craft": ok = game.do_craft()
		"cancel_craft": ok = game.craft_clear()
		"remove_pending", "ungraft":
			var index: int = _slot(a, "index", 100000)
			if index >= 0: ok = game.craft_remove_pending(str(a.ability), index) if type == "remove_pending" else game.craft_ungraft(str(a.ability), index)
		"scout":
			if cell != null and game.in_map(cell) and game.world_rt != null:
				game.world_rt.send_probe(cell)
				ok = true
		"start_wave", "early_call":
			ok = game.wave_state == "build"
			if ok: game.start_wave()
		"speed":
			# JSON numbers arrive as floats; Array.has would not match 3.0 against 3.
			fallback = "speed_invalid"
			if (a.value is int or a.value is float) and float(a.value) in _speed_choices():
				game.set_speed(float(a.value))
				ok = true
		"wait":
			ok = (a.seconds is int or a.seconds is float) and is_finite(float(a.seconds)) and float(a.seconds) > 0.0 and float(a.seconds) <= MAX_SECONDS
	if ok:
		return {"ok": true, "reason": ""}
	return {"ok": false, "reason": game.message if game.notification_serial != notification_before else T.t(fallback)}

func _speed_choices() -> Array[float]:
	var choices: Array[float] = [1.0, 2.0, 3.0]
	if game.speed5_open():
		choices.append(5.0)
	return choices

func tick() -> void:
	if game.structures.is_open(): return
	var real_dt: float = STEP / game.speed
	game._process(real_dt)
	# Projectiles deliver their real callbacks here; omitting VFX would remove projectile damage.
	game.vfx._process(real_dt)
	for tween in tree.get_processed_tweens():
		if tween.is_valid():
			tween.pause()
			tween.custom_step(real_dt)
	elapsed += STEP
	ticks += 1

func _wave_result(before: Dictionary, wave_number: int) -> void:
	var stats: Dictionary = game.combat.stats
	var damage := {}
	for tower in game.towers:
		var key := "tower.%d" % tower.tid
		damage[str(tower.tid)] = float(stats.get(key, 0.0)) - float(before.get(key, 0.0))
	var events := {}
	for key in EVENTS:
		events[key] = float(stats.get(key, 0.0)) - float(before.get(key, 0.0))
	last_wave = {"wave": wave_number, "kills": int(stats.get("kill", 0) - before.get("kill", 0)), "leaks": int(stats.get("leak", 0) - before.get("leak", 0)), "damage_per_tower": damage, "events": events}

## Stop as soon as a blocking decision is reached. Build actions cost no imaginary waiting time.
func turn(actions: Array, cap: float = MAX_SECONDS, record: bool = true) -> Dictionary:
	results = []
	elapsed = 0.0
	stop = "build"
	if game.wave_state == "travel":
		game.resume_map_transition.call_deferred()
		var deadline: int = Time.get_ticks_msec() + 30000
		while game.wave_state == "travel" and Time.get_ticks_msec() < deadline:
			await tree.process_frame
		if game.wave_state == "travel":
			error = "Map transition exceeded wall-clock limit"
			return {"decision": "transition_timeout", "simulated_seconds": 0.0, "results": []}
	var before: Dictionary = game.combat.stats.duplicate(true)
	var fighting: bool = game.wave_state in ["spawning", "fighting"]
	if fighting:
		before = wave_start_stats.duplicate(true)
	else:
		wave_start_stats = before.duplicate(true)
	var fought_wave: int = game.wave
	for action in actions:
		var result := apply(action)
		results.append({"action": action, "ok": result.ok, "reason": result.reason})
		if not result.ok:
			stop = "refused"
			break # remaining actions are explicitly marked below
		if action.type == "wait":
			var seconds: float = float(action.seconds)
			var start_time: float = elapsed
			while elapsed - start_time + 1e-9 < seconds and elapsed + STEP <= cap + 1e-9:
				tick()
				if game.wave_state in ["spawning", "fighting"]:
					fighting = true; fought_wave = game.wave
				if game.structures.is_open() or game.wave_state in ["lost", "travel"] or (fighting and game.wave_state == "build"): break
				if ticks % 16 == 0: await tree.process_frame
		if game.wave_state in ["spawning", "fighting"]:
			fighting = true; fought_wave = game.wave
		if game.structures.is_open() or game.wave_state in ["lost", "travel"] or (fighting and game.wave_state == "build"): break
	for i in range(results.size(), actions.size()):
		results.append({"action": actions[i], "ok": false, "reason": T.t("structure_pending") if game.structures.is_open() else (T.t("merchant_pending") if not game.merchants.pending.is_empty() else T.t("player_turn_stopped")), "not_applied": true})
	if stop != "refused":
		while not game.structures.is_open() and game.merchants.pending.is_empty() and (game.wave_state in ["spawning", "fighting"] or (game.wave_state == "build" and game.world_rt != null and game.world_rt.probe.moving())) and elapsed + STEP <= cap + 1e-9:
			tick()
			if game.wave_state in ["spawning", "fighting"]:
				fighting = true; fought_wave = game.wave
			if fighting and game.wave_state == "build": break
			if ticks % 16 == 0: await tree.process_frame
	if fighting and game.wave_state in ["build", "lost", "travel"]:
		_wave_result(before, fought_wave)
	if game.wave_state == "lost": stop = "castle_lost"
	elif game.wave_state == "travel": stop = "map_won"
	elif game.structures.is_open(): stop = "structure_choice"
	elif not game.merchants.pending.is_empty(): stop = "pack_choice"
	elif elapsed + STEP > cap + 1e-9 and (game.wave_state in ["spawning", "fighting"] or (game.world_rt != null and game.world_rt.probe.moving())): stop = "simulation_cap"
	if record:
		journal.append({"actions": actions.duplicate(true), "cap": cap})
	return {"decision": stop, "simulated_seconds": elapsed, "results": results.duplicate(true)}

func item_view(item: Variant) -> Variant:
	if item == null: return null
	var out := {"tooltip": plain(game.hud.tip_for(item))}
	if Towers.is_body(item):
		var v2: bool = Towers.is_v2_body(item)
		var rarity: String = Bodies.rarity(str(item.tower)) if v2 else str(item.rarity)
		var body_desc: String = MerchantSkin.body_tip(item) if v2 else T.t("class_desc_" + str(item.tower))
		out.merge({"kind": "tower_body", "class": item.tower, "rarity": rarity, "socket_slots": 0, "stats": MerchantSkin.body_stats(item), "class_description": body_desc})
		if v2:
			out["body"] = item.tower
			out["grade"] = int(item.grade)
		else:
			out["socket_slots"] = int(Towers.data().rarities[rarity].slots)
	elif Towers.is_passive(item):
		out.merge({"kind": "passive", "passive": item.passive, "tier": int(item.tier)})
	else:
		var abilities: Array = []
		for ability in game.open_abilities(item):
			abilities.append({"id": ability.id, "name": game.rl.ability_name(item.rune, ability.id), "text": game.rl.ability_text(item.rune, ability.id, int(item.grade))})
		out.merge({"kind": "rune", "rune": item.rune, "grade": int(item.grade), "recipe": game.recipe(item), "description": game.rl.describe(item), "abilities": abilities})
	return out

func _merchant_view(id: String) -> Dictionary:
	var offers: Array = []
	for offer in game.merchants.offers_for(id):
		var row := {"id": offer.id, "kind": offer.type, "price": game.merchants.price_for(id, str(offer.id)), "currency": offer.currency, "sold": offer.sold, "refused_reason": ""}
		var why: String = game.merchants.offer_reason(id, str(offer.id))
		row.refused_reason = T.t(why) if why != "" else ""
		if offer.type == "pack":
			row["pack"] = offer.pack.duplicate(true)
			row["quality"] = offer.pack.quality
			row["description"] = MerchantSkin.pack_name(offer.pack)
			var counts: Dictionary = game.merchants.pack_counts(offer.pack)
			row["shown"] = int(counts.shown)
			row["kept"] = int(counts.kept)
		elif offer.type == "artifact":
			var id_key: String = str(offer.artifact)
			row["item"] = {"kind": "artifact", "id": id_key, "name": T.t("artifact_" + id_key + "_name")}
			row["description"] = plain(game.artifacts.tooltip(id_key))
		else:
			row["item"] = item_view(offer.item)
			row["description"] = row.item.tooltip
			row["quality"] = row.item.get("rarity", offer.item.get("grade", offer.item.get("tier", 1)))
		offers.append(row)
	var recruit_why: String = game.merchants.recruit_reason(id) if id != "castle" else "merchant_joined"
	return {"id": id, "name": T.t(game.merchants.identity(id).name_key), "joined": id == "castle" or game.merchants.joined(id), "join_price": game.merchants.recruit_cost(), "join_refused_reason": T.t(recruit_why) if recruit_why != "" else "", "offers": offers}

func observation() -> Dictionary:
	var cells: Array = []
	var pois: Array = []
	var build_cells: Array = []
	var structures: Array = []
	# Construct from an allowlist, never serialize a map and redact it afterward.
	for y in game.map.size.y:
		for x in game.map.size.x:
			var c := Vector2i(x, y)
			if not game.cell_visible(c): continue
			var buildable: bool = game.wb.buildable.has(c)
			cells.append({"cell": [x, y], "path": game.wb.path_set.has(c), "buildable": buildable, "water": c in game.map.get("river", []), "level": game.cell_level(c)})
			if buildable and game.merchants.at_cell(c) == "": build_cells.append([x, y])
	for poi in game.map.get("pois", []):
		if game.cell_visible(poi.cell):
			var row := {"id": poi.id, "kind": poi.kind, "cell": [poi.cell.x, poi.cell.y]}
			if game.structures.data().kinds.has(str(poi.kind)):
				var state: Dictionary = game.structures.state(str(poi.id))
				row.merge({"used": state.used, "seraph": game.structures.is_seraph(poi), "vanished": state.vanished})
				structures.append(row.duplicate(true))
			pois.append(row)
	for camp in game.camps.camps:
		if game.cell_visible(camp.cell):
			pois.append({"id": "camp_%d" % camp.id, "kind": "camp", "cell": [camp.cell.x, camp.cell.y], "inspect": game.camps.inspect(int(camp.id))})
	var merchants: Array = [_merchant_view("castle")]
	for id in game.merchants.traveling:
		if game.merchants.active(id): merchants.append(_merchant_view(id))
	var shop: Array = []
	for rid in game.spec.runes:
		var item := {"rune": rid, "grade": 1, "grafts": {}}
		var reason: String = T.t("msg_inv_full") if game.inv_free_slots() == 0 else (T.t("msg_need_mana", {"n": game.rune_cost(rid)}) if game.mana < game.rune_cost(rid) else "")
		shop.append({"kind": "rune", "rune": rid, "price": game.rune_cost(rid), "currency": "mana", "quality": 1, "description": item_view(item), "refused_reason": reason})
	for body_id in Bodies.data().bodies:
		# VN3-2b: the castle shelf sells the OPEN bodies at G1; locked bodies are not offered.
		if game.unlocks != null and not game.unlocks.body_open(body_id, Bodies.rarity(body_id)):
			continue
		var reason: String = game.buy_body_reason(body_id, 1)
		shop.append({"kind": "tower", "body": body_id, "quality": Bodies.rarity(body_id), "price": game.body_price(body_id, 1), "currency": "stones", "description": plain(MerchantSkin.body_tip({"tower": body_id, "grade": 1})), "refused_reason": T.t(reason) if reason != "" else ""})
	var inventory: Array = []
	var armory: Array = []
	for i in game.inventory.size(): inventory.append({"slot": i, "item": item_view(game.inventory[i])})
	for i in game.armory.size(): armory.append({"slot": i, "item": item_view(game.armory[i])})
	var placed: Array = []
	for tower in game.towers:
		# VN3-2b: a placed tower is a body; the passive socket list went with the passive system.
		placed.append({"id": tower.tid, "cell": [tower.cell.x, tower.cell.y], "body": tower.body_id, "grade": tower.body_grade, "class": tower.tower_class, "rarity": tower.rarity, "rune": item_view(tower.rune), "stats": MerchantSkin.body_stats({"tower": tower.body_id, "grade": tower.body_grade}) if tower.body_id != "" else MerchantSkin.body_stats({"rolls": tower.rolls}), "range": tower.range_tiles(), "dps": game.tower_dps(tower), "sell_refund": game.economy.tower_refund(tower)})
	var pending := {}
	if not game.merchants.pending.is_empty():
		pending = {"description": MerchantSkin.pack_name(game.merchants.pending.pack), "kept": game.merchants.pending.kept, "options": []}
		for i in game.merchants.pending.options.size(): pending.options.append({"index": i, "item": item_view(game.merchants.pending.options[i])})
	var craft := {"base": item_view(game.craft.base), "pending": [], "fee": game.craft_fee(), "output": item_view(game.craft.output)}
	for ability in game.craft.pending:
		for i in game.craft.pending[ability].size():
			craft.pending.append({"ability": ability, "index": i, "item": item_view(game.craft.pending[ability][i])})
	if game.craft.base != null: craft["preview"] = game.rl.rune_summary(game.store.merged())
	var next: int = game.wave + 1 if game.wave_state == "build" else game.wave
	var keywords := {}
	for id in Keywords.glossary():
		keywords[id] = {"name": Keywords.glossary()[id][lang].name, "text": plain(Keywords.definition(id))}
	var directed: bool = game.camps.roads_v1
	var boss: bool = not directed and game.campaign.boss_wave(next)
	var hud := {"mana": game.mana, "mana_rate": game.economy.mana_rate(), "mana_per_stone": game.spec.economy.mana_per_stone, "stones": game.stones, "wave": game.wave, "next_wave": next, "map_index": int(game.campaign.run.map_index), "castle_hp": game.castle_hp, "castle_max": game.castle_max, "speed": game.speed, "countdown": game.countdown, "phase": game.wave_state, "wave_plaque": T.t("lost") if game.wave_state == "lost" else T.t("campaign_plaque", {"map": game.campaign.run.map_index, "wave": next}) + (" · " + T.t("campaign_boss") if boss else "")}
	if directed:
		var visible_fronts := []
		if game.wave_state in ["build", "spawning", "fighting"]:
			for road: int in game.camps.front_roads(next):
				var gate: Vector2i = game.map.road_net.roads[road].gate
				visible_fronts.append({"name": T.t("director_gate_" + ["north", "east", "south", "west"][road]),
					"cell": [gate.x, gate.y]})
		hud["fronts"] = visible_fronts
	else:
		hud["camp"] = game.camps.owner(next) + 1
		hud["boss_next"] = boss
	return {"schema": 1, "structures": structures, "structure_choice": game.structures.decision_view(), "curses": game.structure_run.curses.map(func(id): return game.structures.curse_name(str(id))), "artifact_tokens": game.structure_run.artifact_tokens.map(func(_token): return T.t("structure_reward_artifact_token")), "language": lang, "decision": stop, "simulated_seconds": elapsed, "hud": hud, "map": {"size": [game.map.size.x, game.map.size.y], "cells": cells, "pois": pois}, "shop": shop, "merchants": merchants, "inventory": inventory, "armory": armory, "towers": placed, "craft": craft, "pack_choice": pending, "keywords": keywords, "last_wave": last_wave, "message": game.message, "results": results, "actions": action_list(build_cells)}

func action_list(build_cells: Array) -> Array:
	var bodies: Array = []
	var runes: Array = []
	var tower_ids: Array = []
	for i in game.armory.size():
		if Towers.is_body(game.armory[i]): bodies.append(i)
	for i in game.inventory.size():
		if game.inventory[i] != null: runes.append(i)
	for tower in game.towers: tower_ids.append(tower.tid)
	var pairs: Array = []
	for ai in runes:
		for bi in runes:
			if bi <= ai: continue
			var left: Dictionary = game.inventory[ai]
			var right: Dictionary = game.inventory[bi]
			if not Towers.same_item(left, right) or int(left.grade) >= 5: continue
			var fee: int = game.combine_fee(int(left.grade))
			pairs.append({"a": ai, "b": bi, "fee": fee, "refused_reason": T.t("msg_combine_cost", {"n": fee}) if game.mana < fee else ""})
	var build_options: Array = []
	for arm in bodies:
		var legal: Array = []
		for pos in build_cells:
			if game.can_use_tower_body(arm, Vector2i(pos[0], pos[1])): legal.append(pos)
		for tower in game.towers:
			if game.can_use_tower_body(arm, tower.cell): legal.append([tower.cell.x, tower.cell.y])
		build_options.append({"armory": arm, "cell": legal})
	var visible_pois: Array = []
	for p in game.map.get("pois", []):
		if game.structures.data().kinds.has(str(p.kind)) and game.cell_visible(p.cell) and not game.structures.state(str(p.id)).used: visible_pois.append(str(p.id))
	var rows: Array = []
	var domains := {
		"interact_poi": {"poi": visible_pois}, "choose": {"index": "structure_choice.options zero-based index"}, "cancel": {},
		"buy_rune": {"rune": game.spec.runes.keys()}, "buy_tower": {"body": Bodies.data().bodies.keys(), "grade": [1, 5]},
		"buy_offer": {"merchant+offer": "merchants[].id + offers[].id"}, "join_merchant": {"merchant": game.merchants.traveling.keys()},
		"open_pack": {}, "pick_pack": {"indices": "unique pack_choice.options[].index; length <= pack_choice.kept; [] discards"},
		"build": {"armory": bodies, "cell": build_cells, "replace_at": game.towers.map(func(t): return [t.cell.x, t.cell.y])},
		"sell": {"tower": tower_ids}, "socket": {"tower": tower_ids, "inventory": runes}, "unsocket": {"tower": tower_ids},
		"combine": {"a": runes, "b": runes}, "combine_body": {"a": bodies, "b": bodies}, "combine_passive": {"a": bodies, "b": bodies},
		"craft_base": {"inventory": runes}, "graft": {"ability": "craft.base.abilities[].id", "inventory": runes, "pick": "inventory[slot].item.abilities[].id"},
		"craft": {}, "cancel_craft": {}, "remove_pending": {"ability+index": "craft.pending[].ability + index"}, "ungraft": {"ability": "craft.base.abilities[].id", "index": "zero-based donor in craft.base.recipe"},
		"scout": {"cell": {"x": [0, game.map.size.x - 1], "y": [0, game.map.size.y - 1]}}, "start_wave": {}, "early_call": {}, "speed": {"value": _speed_choices()}, "wait": {"seconds": {"min_exclusive": 0, "max": MAX_SECONDS}}}
	for key in domains:
		var why := ""
		if not game.merchants.pending.is_empty() and key not in ["open_pack", "pick_pack"] and not (game.structures.is_open() and key in ["choose", "cancel"]): why = T.t("merchant_pending")
		elif key in ["open_pack", "pick_pack"] and game.merchants.pending.is_empty(): why = T.t("merchant_invalid")
		if game.structures.is_open() and key not in ["choose", "cancel"]: why = T.t("structure_pending")
		elif key in ["choose", "cancel"] and not game.structures.is_open(): why = T.t("merchant_invalid")
		if game.wave_state == "lost": why = T.t("lost")
		elif game.wave_state == "travel": why = T.t("campaign_next_map")
		var row := {"type": key, "arguments": domains[key], "refused_reason": why}
		if key == "combine": row["options"] = pairs
		if key == "build": row["options"] = build_options
		rows.append(row)
	return rows
