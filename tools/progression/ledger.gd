extends RefCounted
## Observer for the campaign economy. Decision snapshots are separate from player observations.
const PlayerObs := preload("res://tools/player_obs.gd")
const Quotes := preload("res://tools/progression/quotes.gd")

var events: Array[Dictionary] = []
var recipes := {}
var bodies := {}
var families := {}
var build_families := {}
var highest_grades := {}
var rune_milestones := {}
var first_fronts := {}
var first_front_opportunity := {}
var artifact_offers: Array[Dictionary] = []
var merchant_artifact_offers := {}
var champions_defeated: Array[Dictionary] = []
var simulated_seconds := 0.0
var scout_seconds := 0.0


func snapshot(g) -> Dictionary:
	var board := {}
	for t in g.towers:
		board[int(t.tid)] = {
			"body": str(t.body_id), "grade": int(t.body_grade), "role": str(t.role()),
			"recipe": g.runlog.recipe(t.rune), "rune_grade": int(t.rune.grade) if t.rune is Dictionary else 0,
		}
	return {"mana": float(g.mana), "stones": int(g.stones), "board": board,
		"army": g.armory.duplicate(true), "artifacts": g.artifacts.ids().duplicate()}


func action(g, before: Dictionary, act: Dictionary, wave: int, ok: bool) -> void:
	var after := snapshot(g)
	var kind := str(act.action)
	var row := {"map": int(g.campaign.run.map_index), "wave": wave, "action": kind, "reason": act.get("reason", ""),
		"ok": ok, "mana_spend": maxf(0.0, before.mana - after.mana), "mana_income": maxf(0.0, after.mana - before.mana),
		"stone_spend": maxi(0, before.stones - after.stones), "stone_income": maxi(0, after.stones - before.stones),
		"acquisition_source": "", "bodies_acquired": [], "placed": [], "upgraded_bodies": [],
		"root_upgrades": [], "body_combine": "", "graft_spend": 0.0, "combine_spend": 0.0,
		"graft_or_root_fee": 0.0, "artifacts_taken": []}
	if kind in ["graft_tower", "upgrade_rune_root_replace"]:
		var buy: float = float(act.get("purchase_cost", 0.0))
		row["graft_or_root_fee"] = maxf(0.0, row.mana_spend - buy)
		if kind == "graft_tower":
			row["graft_spend"] = row.graft_or_root_fee
	if kind in ["combine_inv", "combine_tower_rune"]:
		row["combine_spend"] = maxf(0.0, row.mana_spend - float(act.get("purchase_cost", 0.0)))
	if kind == "combine_armory" and ok:
		row.body_combine = "ancient_foundation" if act.cross_type else "same_type"
	if kind == "buy_and_place_body" and row.stone_spend > 0:
		row.acquisition_source = "shop"
		row.bodies_acquired = [{"tower": act.body_id, "grade": act.get("grade", 1), "paid": row.stone_spend}]
	elif kind == "buy_merchant" and ok:
		row.acquisition_source = "royal" if act.get("royal", false) else ("pack" if act.get("offer_type") == "pack" else "merchant")
		if act.has("awarded_bodies"):
			row.bodies_acquired = act.awarded_bodies
		else:
			row.bodies_acquired = _added_bodies(before.army, after.army)
	elif kind == "resolve" and act.get("poi_kind") == "forge":
		row.acquisition_source = "forge"
		row.bodies_acquired = _added_bodies(before.army, after.army)
	for id in after.board:
		var tower: Dictionary = after.board[id]
		var old: Dictionary = before.board.get(id, {})
		if old.is_empty():
			row.placed.append({"tid": id, "body": tower.body, "grade": tower.grade, "role": tower.role})
		elif int(old.grade) < int(tower.grade):
			row.upgraded_bodies.append({"tid": id, "body": tower.body, "from": old.grade, "grade": tower.grade})
			if act.get("reason") != "equip_higher_grade_body":
				row.body_combine = "same_type"
		if int(old.get("rune_grade", 0)) > 0 and int(old.rune_grade) < int(tower.rune_grade):
			row.root_upgrades.append({"tid": id, "from": old.recipe, "to": tower.recipe,
				"grade": tower.rune_grade, "mode": kind, "mana_cost": row.mana_spend})
	for id in after.artifacts:
		if id not in before.artifacts:
			row.artifacts_taken.append(id)
	if kind == "buy_merchant" and not row.artifacts_taken.is_empty():
		var key := "%d/%s/%s" % [row.map, act.merchant_id, act.offer_id]
		if merchant_artifact_offers.has(key):
			merchant_artifact_offers[key]["chosen"] = row.artifacts_taken[0]
			merchant_artifact_offers[key]["taken_wave"] = wave
	if row.acquisition_source != "":
		row["body_acquisition_stones"] = row.stone_spend if not row.bodies_acquired.is_empty() or act.get("offer_type") == "pack" else 0
	row["body_upgrade_stones"] = row.stone_spend if not row.upgraded_bodies.is_empty() else 0
	events.append(row)


static func _added_bodies(before: Array, after: Array) -> Array:
	var prior := before.filter(func(x): return x is Dictionary and x.has("tower"))
	var gained: Array = []
	for item in after:
		if item is Dictionary and item.has("tower"):
			var index := prior.find(item)
			if index >= 0:
				prior.remove_at(index)
			else:
				gained.append(item)
	return gained


func wave_board(g, map_index: int, wave: int, active_fronts: Array, phase: String) -> Dictionary:
	var board := {"attackers": 0, "supporters": 0, "body_grades": {}, "rune_grades": {}, "purchasing_power": {}}
	var established: Dictionary = first_fronts.get(map_index, {})
	var opportunities: Dictionary = first_front_opportunity.get(map_index, {})
	for front in active_fronts:
		if not opportunities.has(front):
			opportunities[front] = wave
			if established.has(front):
				established[front]["first_active_wave"] = wave
	for t in g.towers:
		var role := "supporters" if t.role() == "supporter" else "attackers"
		board[role] += 1
		var grade := str(t.body_grade)
		_increment(board.body_grades, grade)
		bodies[str(t.body_id)] = true
		if t.rune is Dictionary:
			var recipe: String = g.rl.canonical(t.rune)
			recipes[recipe] = true
			_increment(board.rune_grades, str(t.rune.grade))
			_record_rune(t.rune, map_index, wave, phase)
			var in_build: Array[String] = []
			PlayerObs._collect_families(t.rune, in_build)
			for family in in_build:
				build_families[family] = true
			if role == "attackers":
				for front in g.map.get("road_net", {}).get("roads", []):
					var rid := int(front.id)
					if not established.has(rid) and _covers_road(g, t, front):
						var opportunity := int(opportunities.get(rid, wave))
						established[rid] = {"built_wave": wave, "from_first_active_waves": maxi(0, wave - opportunity),
							"first_active_wave": opportunities.get(rid)}
	for item in g.inventory:
		if item is Dictionary and item.has("rune"):
			_record_rune(item, map_index, wave, phase)
	first_fronts[map_index] = established
	first_front_opportunity[map_index] = opportunities
	var bodies_open: Array = preload("res://scripts/bodies.gd").castle_shelf(g)
	var prices := {}
	for id in bodies_open:
		prices[id] = int(Quotes.body(g, id, 1))
	var runes := {}
	for id in g.spec.runes:
		if g.unlocks.rune_open(id):
			runes[id] = [int(Quotes.rune(g, id, 1)), int(Quotes.rune(g, id, int(g.shop_grade_cap())))]
	board.purchasing_power = {"mana": float(g.mana), "stones": int(g.stones), "body_quotes_g1": prices,
		"rune_quotes_g1_and_cap": runes, "affordable_body_options": prices.values().filter(func(p): return p <= g.stones).size()}
	return board


func _record_rune(node: Dictionary, map_index: int, wave: int, phase: String) -> void:
	var family: String = node.rune
	families[family] = true
	var grade: int = node.grade
	var milestone := {"grade": grade, "map": map_index, "wave": wave, "phase": phase}
	var seen: Dictionary = rune_milestones.get(family, {})
	if not seen.has(str(grade)):
		seen[str(grade)] = milestone
		rune_milestones[family] = seen
	if grade > int(highest_grades.get(family, {}).get("grade", 0)):
		highest_grades[family] = milestone
	for kids in node.get("grafts", {}).values():
		for donor in kids:
			_record_rune(donor, map_index, wave, phase)
	if node.get("root_replacement") is Dictionary:
		_record_rune(node.root_replacement, map_index, wave, phase)


static func _covers_road(g, t, road: Dictionary) -> bool:
	var radius_sq := pow(float(t.range_tiles()), 2)
	var paths: Array = [road.principal]
	paths.append_array(road.get("branches", []))
	for path in paths:
		for cell in path:
			if g.cell_visible(cell) and Vector2(t.cell - cell).length_squared() <= radius_sq:
				return true
	return false


static func _increment(counts: Dictionary, key: String, amount := 1) -> void:
	counts[key] = int(counts.get(key, 0)) + amount


func observe_merchant_artifacts(obs: Dictionary, wave: int) -> void:
	for merchant in obs.active_merchants:
		for offer in merchant.offers:
			if offer.get("artifact", "") == "":
				continue
			var key := "%d/%s/%s" % [obs.map_index, merchant.id, offer.id]
			if merchant_artifact_offers.has(key):
				continue
			var row := {"map": obs.map_index, "wave": wave, "source": "merchant", "merchant": merchant.id,
				"offered": [offer.artifact], "chosen": "", "price": offer.price, "currency": offer.currency}
			merchant_artifact_offers[key] = row
			artifact_offers.append(row)


func summary(waves: Array[Dictionary]) -> Dictionary:
	var biomes := {}
	for row in waves:
		var k := str(row.map)
		if not biomes.has(k):
			biomes[k] = {"waves": 0, "mana_earned": 0.0, "mana_spent": 0.0, "stones_earned": 0, "stones_spent": 0,
				"graft_spend": 0.0, "combine_spend": 0.0, "body_acquisition_stones": 0, "body_upgrade_stones": 0,
				"bodies_acquired": {}, "towers_placed": 0, "body_combines": {}, "root_upgrades": 0, "merchant_buys": 0,
				"final_board": {}, "first_fronts": first_fronts.get(row.map, {})}
		var b: Dictionary = biomes[k]
		b.waves += 1
		for name in ["mana_earned", "mana_spent", "stones_earned", "stones_spent"]:
			b[name] += row[name]
		b.final_board = row.get("board_end", {})
		b["final_purchasing_power"] = b.final_board.get("purchasing_power", {})
	for ev in events:
		var b: Dictionary = biomes.get(str(ev.map), {})
		if b.is_empty():
			continue
		for key in ["graft_spend", "combine_spend", "body_acquisition_stones", "body_upgrade_stones"]:
			b[key] += ev.get(key, 0)
		if not ev.bodies_acquired.is_empty():
			_increment(b.bodies_acquired, ev.acquisition_source, ev.bodies_acquired.size())
		b.towers_placed += ev.placed.size()
		b.root_upgrades += ev.root_upgrades.size()
		if ev.body_combine != "":
			_increment(b.body_combines, ev.body_combine)
		if ev.ok and ev.action == "buy_merchant":
			b.merchant_buys += 1
	return {"biomes": biomes, "events": events, "recipes": recipes.keys(), "bodies": bodies.keys(),
		"families": build_families.keys(), "acquired_rune_families": families.keys(), "highest_rune_grades": highest_grades,
		"rune_grade_milestones": rune_milestones, "artifact_offers": artifact_offers,
		"champions_defeated": champions_defeated, "combat_seconds": simulated_seconds, "scout_seconds": scout_seconds}
