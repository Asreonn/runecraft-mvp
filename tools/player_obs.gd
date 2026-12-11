extends RefCounted
## Strict fair-information observation facade for automated Gameplay V2 player policies.
##
## Normal player policies (omniscient = false) receive ONLY information a human player can
## legitimately see in the live UI:
##   - wallet, castle HP, completed wave, can_act()
##   - next_wave_fronts (gate road IDs of wave + 1 ONLY — never future waves)
##   - discovered terrain, discovered road/buildable cells, frontier cells adjacent to fog
##   - discovered camps: {id, cell, road, archetype, attacks_left, status, seen_kinds}
##     (2026-12-02 final decision §3.3 — undiscovered camps are strictly omitted)
##   - discovered POIs (kind, cell, public cost quote only — never expected_rewards/hidden RNG)
##   - visible active merchants & unsold offer prices (never unpaid pack outcomes)
##   - own towers, inventory, armory, artifacts, curses, unlocks, post-wave combat telemetry
##
## A separately labeled diagnostic mode (omniscient = true) appends an `omniscient` block for
## theoretical upper-bound benchmarking. It is NEVER aggregated into ordinary player results.

const Bodies := preload("res://scripts/bodies.gd")
const Towers := preload("res://scripts/towers.gd")


static func observe(game, prev_telemetry: Dictionary = {}, omniscient := false, campaign_quotes := false) -> Dictionary:
	var roads_v1: bool = game.map.has("road_net")
	var next_wave: int = int(game.wave) + 1
	var next_fronts: Array[int] = []
	if roads_v1 and game.camps != null:
		for r in game.camps.front_roads(next_wave):
			next_fronts.append(int(r))
	elif not roads_v1:
		next_fronts.append(0)

	var roads_info: Dictionary = _observe_roads(game, roads_v1, campaign_quotes)
	var discovered_camps: Array[Dictionary] = _observe_camps(game, roads_v1)
	var discovered_pois: Array[Dictionary] = _observe_pois(game)
	var active_merchants: Array[Dictionary] = _observe_merchants(game, campaign_quotes)
	var towers_info: Array[Dictionary] = _observe_towers(game, roads_info, prev_telemetry)
	var unlocks_info: Dictionary = _observe_unlocks(game)

	var inv: Array[Dictionary] = []
	for i in game.inventory.size():
		var item = game.inventory[i]
		if item is Dictionary:
			inv.append({
				"slot": i,
				"rune": str(item.get("rune", "")),
				"grade": int(item.get("grade", 1)),
				"node": item.duplicate(true),
				"recipe": game.rl.canonical(item) if game.rl != null else "",
				"graft_count": _count_grafts(item),
			})

	var armory_items: Array[Dictionary] = []
	for i in game.armory.size():
		var item = game.armory[i]
		if item is Dictionary and Towers.is_v2_body(item):
			var bid := str(item.get("tower", ""))
			armory_items.append({
				"slot": i,
				"body_id": bid,
				"grade": int(item.get("grade", 1)),
				"role": Bodies.role(bid),
				"rarity": Bodies.rarity(bid),
				"paid": int(item.get("paid", 0)),
			})

	var probe_info := {}
	if game.world_rt != null and game.world_rt.probe != null:
		probe_info = {
			"pos": game.world_rt.probe.pos,
			"mana_per_tile": float(game.world_rt.probe.mana_per_tile),
			"sight_radius": float(game.world_rt.probe.sight_radius),
		}

	var obs := {
		"is_omniscient": omniscient,
		"roads_v1": roads_v1,
		"map_index": int(game.campaign.run.map_index) if game.campaign != null else 1,
		"wave": int(game.wave),
		"next_wave": next_wave,
		"wave_state": str(game.wave_state),
		"can_act": bool(game.can_act()),
		"wallet": {"mana": float(game.mana), "stones": int(game.stones)},
		"castle": {
			"hp": int(game.castle_hp),
			"max_hp": int(game.castle_max),
			"cell": game.map.castle,
		},
		"next_wave_fronts": next_fronts,
		"roads": roads_info,
		"discovered_camps": discovered_camps,
		"discovered_pois": discovered_pois,
		"active_merchants": active_merchants,
		"castle_shelf": Bodies.castle_shelf(game),
		"towers": towers_info,
		"inventory": inv,
		"free_inventory_slots": int(game.store.free_slots()) if game.store != null else 0,
		"armory": armory_items,
		"free_armory_slots": int(game.armory_free_slots("tower")),
		"artifacts": game.artifacts.ids() if game.artifacts != null else [],
		"artifact_slot_limit": int(game.artifacts.slot_limit()) if game.artifacts != null else 6,
		"artifact_slots_free": maxi(0, (int(game.artifacts.slot_limit()) - int(game.artifacts.belt_size())) if game.artifacts != null else 0),
		"curses": game.structure_run.get("curses", []).duplicate(),
		"unlocks": unlocks_info,
		"economy": {
			"tower_cost": int(game.tower_cost()),
			"attacker_cost": int(game.economy.tower_cost(-1, true, true, "attacker")),
			"supporter_cost": int(game.economy.tower_cost(-1, true, true, "supporter")),
			"split_counters": str(game.economy.price_model().get("counters", "shared")) == "split",
			"tower_buys": int(game.economy.tower_buys),
			"supporter_buys": int(maxi(0, game.economy.supporter_buys)),
			"rune_buys": game.economy.rune_buys.duplicate(true),
			"shop_grade_cap": int(game.shop_grade_cap()),
			"graft_modifier": float(game.structures.modifier("graft")) if game.structures != null else 1.0,
		},
		"last_wave": prev_telemetry.duplicate(true),
		"probe": probe_info,
	}

	if campaign_quotes:
		obs["tower_cap_reached"] = game.tower_cap_reached(false)
	if omniscient:
		obs["omniscient"] = _observe_omniscient(game, roads_v1)

	return obs


static func _observe_roads(game, roads_v1: bool, public_frontier := false) -> Dictionary:
	var out := {}
	var castle: Vector2i = game.map.castle
	if roads_v1:
		for road_def: Dictionary in game.map.road_net.roads:
			var rid: int = int(road_def.id)
			var vis_road: Array[Vector2i] = []
			var seen_road: Dictionary = {}
			var frontier: Array[Vector2i] = []
			var all_legs: Array = [road_def.principal]
			all_legs.append_array(road_def.get("branches", []))
			for leg in all_legs:
				for i in leg.size():
					var c: Vector2i = leg[i]
					if game.cell_visible(c):
						if not seen_road.has(c):
							seen_road[c] = true
							vis_road.append(c)
						# Frontier = visible road cell whose next outward cell is still in fog
						if (public_frontier and _borders_fog(game, c)) or (not public_frontier and i + 1 < leg.size() and not game.cell_visible(leg[i + 1])):
							if c not in frontier:
								frontier.append(c)
			var gate: Vector2i = road_def.gate
			var build_cells := _visible_buildable_near(game, vis_road, rid, castle)
			out[rid] = {
				"id": rid,
				"gate": gate,
				"visible_road_cells": vis_road,
				"frontier_cells": frontier,
				"buildable": build_cells,
			}
	else:
		var vis_road: Array[Vector2i] = []
		var frontier: Array[Vector2i] = []
		var path: Array = game.map.get("path", [])
		for i in path.size():
			var c: Vector2i = path[i]
			if game.cell_visible(c):
				vis_road.append(c)
				if i + 1 < path.size() and not game.cell_visible(path[i + 1]):
					frontier.append(c)
		out[0] = {
			"id": 0,
			"gate": castle,
			"visible_road_cells": vis_road,
			"frontier_cells": frontier,
			"buildable": _visible_buildable_near(game, vis_road, 0, castle),
		}
	return out


static func _borders_fog(game, cell: Vector2i) -> bool:
	var bounds := Rect2i(Vector2i.ZERO, game.map.size)
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var neighbor: Vector2i = cell + offset
		if bounds.has_point(neighbor) and not game.cell_visible(neighbor):
			return true
	return false


static func _visible_buildable_near(game, vis_road: Array[Vector2i], road_id: int, castle: Vector2i) -> Array[Dictionary]:
	var candidates: Dictionary = {}
	var base_r: float = float(game.tower_range(0))
	var r_ceil: int = ceili(base_r)
	for rc: Vector2i in vis_road:
		for dy in range(-r_ceil, r_ceil + 1):
			for dx in range(-r_ceil, r_ceil + 1):
				var c := rc + Vector2i(dx, dy)
				if candidates.has(c):
					continue
				if not game.wb.buildable.has(c) or not game.cell_visible(c):
					continue
				if game.merchants != null and game.merchants.at_cell(c) != "":
					continue
				var lvl: int = int(game.cell_level(c))
				var eff_r: float = float(game.tower_range(lvl))
				var r2: float = eff_r * eff_r + 0.01
				var cov := 0
				for rc2: Vector2i in vis_road:
					if Vector2(c - rc2).length_squared() <= r2:
						cov += 1
				if cov > 0:
					candidates[c] = {
						"cell": c,
						"road": road_id,
						"level": lvl,
						"coverage": cov,
						"dist_castle": Vector2(c - castle).length(),
					}
	var list: Array[Dictionary] = []
	for row in candidates.values():
		list.append(row)
	list.sort_custom(func(a, b):
		if int(a.coverage) != int(b.coverage):
			return int(a.coverage) > int(b.coverage)
		return float(a.dist_castle) < float(b.dist_castle)
	)
	return list


static func _observe_camps(game, roads_v1: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if game.camps == null:
		return out
	for c: Dictionary in game.camps.camps:
		if roads_v1:
			# STRICT FAIR CONTRACT: never expose undiscovered camps
			if not bool(c.get("discovered", false)):
				continue
			var inspected: Dictionary = game.camps.inspect(int(c.id))
			out.append({
				"id": int(c.id),
				"cell": c.cell,
				"road": int(c.road),
				"archetype": str(c.archetype),
				"name": str(inspected.get("name", c.archetype)),
				"attacks_left": int(inspected.get("attacks_left", c.attacks_left)),
				"status": str(inspected.get("status", c.status)),
				"seen_kinds": inspected.get("seen_kinds", []).duplicate(),
			})
		else:
			if game.cell_visible(c.cell):
				out.append({
					"id": int(c.id),
					"cell": c.cell,
					"road": 0,
					"archetype": "camp",
					"name": "Camp %d" % (int(c.id) + 1),
					"attacks_left": int(c.get("waves_left", 0)),
					"status": str(c.get("status", "waiting")),
					"seen_kinds": [],
				})
	return out


static func _observe_pois(game) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if game.structures == null:
		return out
	for poi in game.map.get("pois", []):
		if str(poi.kind) == "merchant":
			continue
		if not game.cell_visible(poi.cell):
			continue
		var pid := str(poi.id)
		var st: Dictionary = game.structures.state(pid)
		if bool(st.get("used", false)) or bool(st.get("vanished", false)):
			continue
		out.append({
			"id": pid,
			"kind": str(poi.kind),
			"cell": poi.cell,
			"costs": game.structures.costs(str(poi.kind), int(st.get("depth", 0))),
		})
	return out


static func _observe_merchants(game, campaign_quotes := false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if game.merchants == null:
		return out
	var merchant_ids: Array = game.merchants.traveling.keys()
	if campaign_quotes:
		merchant_ids.append("castle")
	for mid in merchant_ids:
		var id := str(mid)
		if not game.merchants.active(id):
			continue
		var m: Dictionary = game.merchants.castle if id == "castle" else game.merchants.traveling[id]
		var cell: Vector2i = game.map.castle if id == "castle" else Vector2i(int(m.cell[0]), int(m.cell[1]))
		if id != "castle" and not game.cell_visible(cell) and not game.merchants.joined(id):
			continue
		var offers: Array[Dictionary] = []
		var visible_offers: Array = game.merchants.offers_for(id) if campaign_quotes else m.get("offers", [])
		for o in visible_offers:
			if bool(o.get("sold", false)):
				continue
			var row := {
				"id": str(o.get("id", "")),
				"type": str(o.get("type", "")),
				"price": int(o.get("price", 0)),
				"currency": str(o.get("currency", "stones")),
			}
			if campaign_quotes:
				if id == "castle" and not bool(o.get("royal", false)) and o.type != "mint_exchange":
					continue
				row["royal"] = bool(o.get("royal", false))
				row["price"] = game.merchants.price_for(id, row.id)
				row["blocked"] = game.merchants.offer_reason(id, row.id)
			if o.get("item") is Dictionary:
				row["item"] = o.item.duplicate(true)
			if o.get("pack") is Dictionary:
				# Pack metadata is public. Keep seeds or unopened candidates out of the observation.
				row["pack"] = {}
				for key in ["size", "quality", "theme", "unit"]:
					if o.pack.has(key):
						row.pack[key] = o.pack[key]
			if o.has("artifact"):
				row["artifact"] = str(o.artifact)
			offers.append(row)
		var merchant := {
			"id": id,
			"cell": cell,
			"archetype": str(m.get("archetype", "")),
			"joined": bool(game.merchants.joined(id)),
			"remaining_waves": -1 if id == "castle" else int(game.merchants.remaining_waves(id)),
			"offers": offers,
		}
		if campaign_quotes and id != "castle" and not merchant.joined:
			merchant["recruit"] = {"stones": int(game.merchants.recruit_cost()), "blocked": game.merchants.recruit_reason(id)}
		out.append(merchant)
	return out


static func _observe_towers(game, roads_info: Dictionary, prev_telemetry: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var prev_dmg: Dictionary = prev_telemetry.get("tower_damage", {})
	var prev_mana: Dictionary = prev_telemetry.get("mana_earned_by_tower", {})
	for t in game.towers:
		if not is_instance_valid(t):
			continue
		var road_id := _nearest_road_for_cell(t.cell, roads_info)
		var rune_dict: Variant = t.rune
		var rune_family := str(rune_dict.get("rune", "")) if rune_dict is Dictionary else ""
		var rune_grade := int(rune_dict.get("grade", 0)) if rune_dict is Dictionary else 0
		var graft_fams: Array[String] = []
		if rune_dict is Dictionary:
			_collect_families(rune_dict, graft_fams)
		var dmg_row: Dictionary = prev_dmg.get(int(t.tid), {})
		out.append({
			"tid": int(t.tid),
			"cell": t.cell,
			"road": road_id,
			"covered_roads": _covered_roads_for_tower(t, roads_info),
			"body_id": str(t.body_id),
			"body_grade": int(t.body_grade),
			"role": str(t.role()),
			"range_tiles": float(t.range_tiles()),
			"rune": rune_dict.duplicate(true) if rune_dict is Dictionary else null,
			"rune_recipe": game.rl.canonical(rune_dict) if rune_dict is Dictionary and game.rl != null else "",
			"rune_family": rune_family,
			"rune_grade": rune_grade,
			"graft_count": _count_grafts(rune_dict) if rune_dict is Dictionary else 0,
			"families": graft_fams,
			"support_mode": str(t.get("support_mode")) if t.get("support_mode") != null else "",
			"paid": int(t.get_meta("paid", 0)),
			"last_real": float(dmg_row.get("real", 0.0)),
			"last_overkill": float(dmg_row.get("overkill", 0.0)),
			"last_kills": int(dmg_row.get("kills", 0)),
			"last_mana_earned": float(prev_mana.get(int(t.tid), 0.0)),
		})
	return out


static func _observe_unlocks(game) -> Dictionary:
	var open_runes: Array[String] = []
	for rid in game.rl.spec.runes.keys():
		var r := str(rid)
		if game.unlocks == null or game.unlocks.rune_open(r):
			open_runes.append(r)
	open_runes.sort()
	var open_bodies: Array[String] = []
	var open_attackers: Array[String] = []
	var open_supporters: Array[String] = []
	for raw_bid in Bodies.pool_ids(game):
		var bid := str(raw_bid)
		if game.unlocks == null or game.unlocks.body_open(bid, Bodies.rarity(bid)):
			open_bodies.append(bid)
			if Bodies.role(bid) == "supporter":
				open_supporters.append(bid)
			else:
				open_attackers.append(bid)
	open_bodies.sort()
	open_attackers.sort()
	open_supporters.sort()
	return {
		"runes": open_runes,
		"bodies": open_bodies,
		"attackers": open_attackers,
		"supporters": open_supporters,
		"rune_grade_cap": int(game.shop_grade_cap()),
		"body_grade_cap": int(game.unlocks.body_grade_cap()) if game.unlocks != null else 5,
		"graft_depth_limit": int(game.unlocks.graft_depth_limit()) if game.unlocks != null else 5,
	}


static func _observe_omniscient(game, roads_v1: bool) -> Dictionary:
	var all_camps: Array[Dictionary] = []
	if game.camps != null:
		for c: Dictionary in game.camps.camps:
			all_camps.append({
				"id": int(c.id),
				"road": int(c.get("road", 0)),
				"archetype": str(c.get("archetype", "camp")),
				"composition": str(c.get("composition", "")),
				"attacks_left": int(c.get("attacks_left", c.get("waves_left", 0))),
				"status": str(c.get("status", "")),
				"discovered": bool(c.get("discovered", false)),
			})
	return {
		"schedule": game.camps.schedule.duplicate(true) if roads_v1 and game.camps != null else [],
		"all_camps": all_camps,
	}


static func _covered_roads_for_tower(t, roads_info: Dictionary) -> Array[int]:
	var covered: Array[int] = []
	var r2: float = pow(float(t.range_tiles()), 2.0) + 0.01
	for rid in roads_info.keys():
		var info: Dictionary = roads_info[rid]
		for rc: Vector2i in info.visible_road_cells:
			if Vector2(t.cell - rc).length_squared() <= r2:
				covered.append(int(rid))
				break
	covered.sort()
	return covered


static func _nearest_road_for_cell(c: Vector2i, roads_info: Dictionary) -> int:
	var best_road := 0
	var best_d2 := INF
	for rid in roads_info.keys():
		var info: Dictionary = roads_info[rid]
		for rc: Vector2i in info.visible_road_cells:
			var d2 := Vector2(c - rc).length_squared()
			if d2 < best_d2:
				best_d2 = d2
				best_road = int(rid)
	return best_road


static func _count_grafts(node: Dictionary) -> int:
	var total := 0
	for kids in node.get("grafts", {}).values():
		for kid in kids:
			if kid is Dictionary:
				total += 1 + _count_grafts(kid)
	return total


static func _collect_families(node: Dictionary, out: Array[String]) -> void:
	var fam := str(node.get("rune", ""))
	if fam != "" and fam not in out:
		out.append(fam)
	for kids in node.get("grafts", {}).values():
		for kid in kids:
			if kid is Dictionary:
				_collect_families(kid, out)
