extends RefCounted
## Camp lifecycle and spawn reserves. Flagless maps keep the original five-wave ownership.
const WAVES_PER_CAMP := 5
const Director := preload("res://scripts/world/wave_director.gd")
const Threat := preload("res://scripts/camp_threat.gd")
const Rules := preload("res://scripts/world/world_rules.gd")
const GLB := preload("res://scripts/glb.gd")
const Dressing := preload("res://scripts/camp_dressing.gd")
const T := preload("res://ui/i18n.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
var game
var camps: Array = []
var nodes: Array = []
var current_wave := 0
var active := -1
var boss_dead: bool = false
var roads_v1 := false
var data: Dictionary = {}
var schedule: Array = []
var camp_waves: Array[Array] = []
var completed_wave := 0
var recent: Array = []
var launched: Array = []
var wave_armies: Dictionary = {}
var streams: Array[Dictionary] = []
var outcomes: Dictionary = {}
var wave_seen: Array = []
var wave_count := 0
var tutorial: Dictionary = {}

func _init(g) -> void:
	game = g
	roads_v1 = game.map.has("road_net")
	if roads_v1:
		data = Director.config()
		if bool(game.campaign.run.modifiers.get("tutorial", false)):
			var mode := preload("res://scripts/tutorial_world.gd")
			tutorial = mode.config()
			mode.camp_rules(data, tutorial)
		camps = game.map.road_net.camps.duplicate(true)
		for camp: Dictionary in camps:
			camp["s"] = 0.0
			camp["troops"] = []
			camp["waves_left"] = camp.attacks_total
			var node := Node3D.new()
			node.name = "EnemyCamp%d" % (int(camp.id) + 1)
			node.position = game.cell_world(camp.cell)
			game.add_child(node)
			Dressing.build(game, node, 0.0, camp.cell, camp.id, camp)
			nodes.append(node)
		_replan()
		return
	for e in placement_entries(game):
		var idx := camps.size()
		var p: Vector3 = game.path_point(e.s)
		var c := Vector2i(roundi(p.x * 0.5), roundi(-p.z * 0.5))
		camps.append({"id": idx, "s": e.s, "cell": c, "unlock": e.unlock, "troops": [], "status": "waiting", "waves_left": 5, "end_wave": 5})
		var n := Node3D.new()
		n.name = "EnemyCamp%d" % (idx + 1)
		n.position = p
		game.add_child(n)
		camps[idx]["cells"] = _setup_props(n, float(e.s), c)
		nodes.append(n)
	preview(1)

static func placement_entries(game) -> Array:
	var entries := [{"s": game.wb.curve.get_closest_offset(game.cell_world(game.map.spawn)) * 0.5, "unlock": 1}]
	if game.world_rt != null:
		entries.clear()
		var indices := Rules.camp_indices(game.world_rt.cfg, game.map.path.size())
		for i in indices.size():
			var stage: Array = game.world_rt.cfg.entry.stages[i]
			var s := float(indices[i])
			if entries.is_empty() or not is_equal_approx(s, float(entries.back().s)):
				entries.append({"s": s, "unlock": i * WAVES_PER_CAMP + 1 if game.world_rt.cfg.entry.get("placement", "") == "equal_route" else int(stage[0])})
	# s increases toward the castle: sort by route distance, not spatial distance or exploration.
	entries.sort_custom(func(a, b): return float(a.s) > float(b.s))
	return entries

## Camp art (AQ10): gate across the road, tents / fire / crates beside it (scripts/camp_dressing.gd). Returns the cells
## it took from `buildable`; reserve and victory logic have no model dependency.
func _setup_props(n: Node3D, s: float, c: Vector2i) -> Array:
	return Dressing.build(game, n, s, c)

## Saved towers take precedence over camp dressing when an old map is regenerated.
## Release only these decorative reservations; keep tower cell/rune/body/serial intact.
func preserve_tower_cells(towers: Array) -> void:
	if roads_v1: return
	for tower in towers:
		var cell := Vector2i(int(tower.cell[0]), int(tower.cell[1]))
		for row in camps:
			if cell not in row.cells: continue
			Dressing.release(game, [cell])
			row.cells.erase(cell)
			for prop in nodes[int(row.id)].get_children():
				if prop.has_meta("cell") and prop.get_meta("cell") == cell: prop.visible = false

func _replan() -> void:
	if RunV3.active(game):
		var n := camps.size()                         # run v3: fixed map schedule (ids of camps that exist on this map)
		schedule = _v3_plan(int(game.campaign.run.map_index), n).slice(completed_wave).map(func(ids): return ids.filter(func(id): return id < n)).filter(func(ids): return not ids.is_empty())
	else:
		schedule = Director.plan(camps, game.seed_value, int(game.campaign.run.map_index), completed_wave, recent, data) if tutorial.is_empty() else tutorial.schedule.slice(completed_wave)
	# Previously materialized waves are immutable when their launch still exists.
	var cached := wave_armies.duplicate(true)
	wave_armies.clear()
	for key in cached:
		var n := int(key)
		var at := n - completed_wave - 1
		if at < 0 or at >= schedule.size(): continue
		var ids: Array = cached[key].keys()
		ids.sort()
		var expected: Array = schedule[at].duplicate()
		expected.sort()
		if ids == expected: wave_armies[n] = cached[key]
	camp_waves.clear()
	for c: Dictionary in camps:
		camp_waves.append([])
	for i in schedule.size():
		for id: int in schedule[i]:
			camp_waves[id].append(completed_wave + i + 1)


func attack(n: int) -> Dictionary:
	var id := owner(n)
	if id < 0: return {}
	var number := int(camps[id].attacks_total) - int(camps[id].attacks_left) + camp_waves[id].find(n) + 1
	return {"camp": id, "number": number, "final": number == int(camps[id].attacks_total)}


func is_final_attack(n: int) -> bool:
	if not roads_v1: return n > 0 and n % WAVES_PER_CAMP == 0
	for id: int in plan(n):
		if not camp_waves[id].is_empty() and camp_waves[id][-1] == n: return true
	return false


func front_roads(n: int) -> Array:
	var roads := []
	for id: int in plan(n):
		var road: int = camps[id].road
		if road not in roads: roads.append(road)
	roads.sort()
	return roads


func spawn_curve(id := -1) -> Curve3D:
	if roads_v1:
		if id < 0: id = active if active >= 0 else owner(current_wave)
		if id >= 0: return game.wb.camp_curves[camps[id].route]
	return game.wb.curve


func last_wave() -> int:
	return completed_wave + schedule.size() if roads_v1 else camps.size() * WAVES_PER_CAMP


func armies(n: int) -> Dictionary:
	if wave_armies.has(n): return wave_armies[n]
	var ids := plan(n)
	if ids.is_empty(): return {}
	var virtual := camps.duplicate(true)
	for w in range(completed_wave + 1, n):
		for id: int in plan(w): Director.resolve_attack(virtual[id], true)
	if RunV3.active(game):
		wave_armies[n] = _v3_armies(n, ids, virtual)
		return wave_armies[n]
	var templates := Threat.get_camp_templates(game.spec)
	var t0: float = templates[0].threat_per_wave[0]
	var peak: float = templates[4].threat_per_wave[4]
	var values := Threat.get_threat_values(game.spec)
	var budgets := Director.budgets(virtual, ids, n, int(game.campaign.run.map_index), data,
		t0, peak, float(game.campaign.cfg.ramp.per_map.count), float(values.boss))
	var result := {}
	var s_kinds: Array = []
	for id: int in ids:
		var budget: Dictionary = budgets[id]
		var generated := Threat.director_wave(virtual[id], budget, n, game.seed_value, game.spec, data, int(game.campaign.run.map_index), s_kinds)
		for kind in generated.s_kinds:
			if kind not in s_kinds: s_kinds.append(kind)
		result[id] = {"troops": tutorial.opening_troops.duplicate() if not tutorial.is_empty() and n == 1 else generated.troops,
			"budget": budget}
	wave_armies[n] = result
	return result


func begin_directed(n: int, with_next := false) -> Array:
	# with_next (run v3 double wave): waves n and n+1 march together; their camps are disjoint (game.can_double_wave)
	current_wave = n + 1 if with_next else n
	launched = plan(n).duplicate()
	var second: Array = plan(n + 1) if with_next else []
	launched.append_array(second)
	streams.clear()
	outcomes.clear()
	wave_seen.clear()
	var combined := []
	for id: int in launched:
		var wn := n + 1 if id in second else n
		var row: Dictionary = armies(wn)[id]
		var ordered: Array = game.order_wave(row.troops, wn, id)
		var gaps: Array = game.wave_gaps(wn, ordered.size())
		var route := spawn_curve(id)
		var paid := []
		paid.resize(ordered.size())
		paid.fill(false)
		streams.append({"id": id, "wave": wn, "route": route, "troops": ordered, "gaps": gaps, "paid": paid, "timer": 0.0,
			"release": game.mix_release_plan(ordered, gaps, 0.0, hash([game.seed_value, wn, id, 4127]), route)})
		outcomes[id] = {"kills": 0, "leaks": 0, "champion_dead": false,
			"champions_expected": ordered.count("boss"), "champions_killed": 0, "champions_leaked": 0}
		camps[id].status = "attacking"
		camps[id].local_attack = row.budget.index
		combined.append_array(ordered)
	for id: int in launched:
		var primary := _primary_camp(id)
		if primary != id and outcomes.has(primary):
			outcomes[primary].champions_expected = int(outcomes[primary].champions_expected) + int(outcomes[id].champions_expected)
	wave_count = combined.size()
	return combined


## Run v3 armies (docs/design/run_v3/BALANCE.md §3-4): the map's fixed budget x tier count growth, split by camp class;
## kinds gated by the account bestiary (K6), a single introduced kind in the intro wave, seeded openings (K7), and
## active seal modifiers (fast_swarm, shield_escort, double_champion, two_entries).
func _v3_armies(n: int, ids: Array, virtual: Array) -> Dictionary:
	var index := int(game.campaign.run.map_index)
	var k: int = game.v3_tier()
	var best: Dictionary = RunV3.bestiary(game.account)
	var v3: Dictionary = game.v3_state()
	var seal_mods: Array = v3.get("seal_mods", []) if v3.get("seal_mods") is Array else []
	var has_fast_swarm := RunV3.seal_has(seal_mods, "fast_swarm")
	var has_shield_escort := RunV3.seal_has(seal_mods, "shield_escort")
	var has_double_champ := RunV3.seal_has(seal_mods, "double_champion")
	var fast_mult := RunV3.seal_value(seal_mods, "fast_weight_mult", 2.0) if has_fast_swarm else 1.0
	var escort_kind := RunV3.seal_string(seal_mods, "escort_kind", "shielded") if has_shield_escort else ""
	var escort_count := int(RunV3.seal_value(seal_mods, "escort_count", 2.0)) if has_shield_escort else 0
	var champ_target := maxi(1, int(RunV3.seal_value(seal_mods, "champion_count", 2.0))) if has_double_champ else 1
	var intro: String = str(v3.intro.get(str(index), "?"))
	if intro == "?":
		intro = RunV3.intro_kind(best, index, int(v3.introduced))
		v3.intro[str(index)] = intro
		if intro != "": v3.introduced = int(v3.introduced) + 1
	var w: Dictionary = RunV3.cfg().wave
	var intro_now := intro != "" and n == int(w.intro_wave)
	var total := RunV3.budget(index, n) * RunV3.count_mult(k) * (float(w.intro_budget_keep) if intro_now else 1.0)
	var class_sum := 0.0
	for id: int in ids: class_sum += float(virtual[id].threat_class)
	var allowed := RunV3.allowed_kinds(best, index)
	if has_fast_swarm and "fast" not in allowed:
		allowed.append("fast")
	var gate := {}
	for kind: String in RunV3.cfg().bestiary.order:
		gate[kind] = 1 if kind in allowed else 999
	var gated := data.duplicate()
	gated["kind_first_wave"] = gate
	gated["kind_first_biome"] = {}
	var opening := RunV3.seal_opening_weights(seal_mods, best, index, n)
	if opening.is_empty():
		opening = RunV3.opening_weights(best, index, game.seed_value, n, int(game.account.data.get("v3", {}).get("maps_won", 0)) == 0 if game.account != null else true)
	var result := {}
	var s_kinds: Array = []
	for id: int in ids:
		var c: Dictionary = virtual[id]
		var final := int(c.attacks_left) == 1
		var champ_count := _v3_champion_count(id, c, ids, virtual, final, champ_target)
		var champion := RunV3.champion(str(c.archetype))
		var escorts: Array = champion.escort.map(func(kind): return "brute" if kind == "elite" else kind)
		var regular := total * float(c.threat_class) / maxf(0.001, class_sum)
		var attack := {"regular": regular, "champion": {"escorts": escorts} if champ_count > 0 else {},
			"total": regular + (float(champion.hp) if champ_count > 0 else 0.0),
			"index": int(c.attacks_total) - int(c.attacks_left) + 1}
		if not opening.is_empty():
			attack["weights"] = opening
		elif has_fast_swarm and n > 2:
			attack["weights"] = _v3_boost_fast_weights(data.compositions[c.composition].weights, fast_mult)
		var generated := Threat.director_wave(c, attack, n, game.seed_value, game.spec, gated, int(RunV3.map_info(index).biome), s_kinds)
		var troops: Array = generated.troops
		var caps: Dictionary = data.compositions[c.composition].caps
		if champ_count > 0:
			# Threat places mandatory guards immediately before the champion. Keep the elite marker through release.
			var guard_at := troops.find("boss") - escorts.size()
			for i in escorts.size():
				if champion.escort[i] == "elite" and guard_at + i >= 0 and troops[guard_at + i] == escorts[i]:
					troops[guard_at + i] = RunV3.ELITE_ESCORT
			_v3_apply_champion_seals(troops, champ_count, escort_kind, escort_count, caps)
		if intro_now and id == ids[0] and int(caps.get(intro, 1)) > 0:
			troops = troops.filter(func(t): return t != intro)
			var swap := troops.find("normal")
			if swap >= 0: troops[swap] = intro
			else: troops.append(intro)
		for kind in generated.s_kinds:
			if kind not in s_kinds: s_kinds.append(kind)
		result[id] = {"troops": troops, "budget": attack}
	return result


func _v3_plan(map_index: int, camp_count: int) -> Array:
	var plan := RunV3.plan_ids(map_index, camp_count)
	if bool(game.map.get("road_net", {}).get("boss_two_entries", false)) and camp_count > 1:
		var both: Array = []
		for i in camp_count: both.append(i)
		var expanded: Array = []
		for _row in plan: expanded.append(both.duplicate())
		return expanded
	return plan


func _primary_camp(id: int) -> int:
	if id >= 0 and id < camps.size() and camps[id].has("linked_camp"):
		return int(camps[id].linked_camp)
	return id


func _v3_champion_count(id: int, c: Dictionary, ids: Array, virtual: Array, final: bool, champ_target: int) -> int:
	if not final:
		return 0
	if c.has("linked_camp"):
		return 1 if champ_target > 1 else 0
	var linked := 0
	for other_id: int in ids:
		if other_id != id and int(virtual[other_id].get("linked_camp", -1)) == id:
			linked += 1
	if linked > 0 and champ_target > 1:
		return maxi(1, champ_target - linked)
	return champ_target


static func _v3_boost_fast_weights(base_weights: Dictionary, mult: float) -> Dictionary:
	var out: Dictionary = base_weights.duplicate()
	if float(out.get("fast", 0.0)) > 0.0:
		out["fast"] = float(out["fast"]) * mult
	return out


static func _v3_apply_champion_seals(troops: Array, champ_count: int, escort_kind: String, escort_count: int, caps: Dictionary) -> void:
	if champ_count > 1:
		var first := troops.find("boss")
		if first >= 0:
			for _i in range(champ_count - 1):
				troops.insert(first + 1, "boss")
	if escort_count > 0 and escort_kind != "":
		if int(caps.get(escort_kind, 1)) <= 0: escort_kind = "normal"
		for i in range(troops.size() - 1, -1, -1):
			if str(troops[i]) == "boss":
				for _j in range(escort_count):
					troops.insert(i, escort_kind)


func record_spawn(id: int, kind: String) -> void:
	if RunV3.active(game) and game.account != null: RunV3.note_seen(RunV3.bestiary(game.account), kind)
	if id < 0 or id >= camps.size(): return
	if kind not in camps[id].seen_kinds: camps[id].seen_kinds.append(kind)
	if kind not in wave_seen: wave_seen.append(kind)


func champion_info(id: int) -> Dictionary:
	if not roads_v1 or id < 0 or id >= camps.size(): return {}
	var archetype: Dictionary = data.get("archetypes", {}).get(str(camps[id].get("archetype", "")), {})
	return data.get("champions", {}).get(str(archetype.get("champion", "")), {})


## Use the same camp HP for a spawned champion and its pre-wave inspection.
func champion_hp(id: int, wave_base: float, scaled_hp: float) -> float:
	if not roads_v1 or id < 0 or id >= camps.size():
		return scaled_hp
	if RunV3.active(game):
		return wave_base * float(RunV3.champion(str(camps[id].archetype)).hp)
	return scaled_hp * float(champion_info(id).get("factor", 1.0))


func champion_castle_damage(id: int) -> int:
	if not roads_v1 or id < 0 or id >= camps.size():
		return 2
	var arch: Dictionary = data.get("archetypes", {}).get(str(camps[id].get("archetype", "")), {})
	var champ_key := str(arch.get("champion", "normal"))
	var champ: Dictionary = data.get("champions", {}).get(champ_key, {})
	return maxi(2, int(champ.get("castle_damage", 6)))


func record_outcome(id: int, kind: String, leaked: bool, elite := false) -> void:
	if not leaked and RunV3.active(game) and game.account != null and RunV3.claim_faith_kill(game.account, game.campaign.run):
		RunV3.note_kill(RunV3.bestiary(game.account), kind)
		var fa := RunV3.faith_of(kind, game.v3_tier(), float(game.v3_state().get("seal_mult", 1.0)))
		if elite: fa = float(RunV3.cfg().wave.elite.faith) * RunV3.faith_mult(game.v3_tier()) * float(game.v3_state().get("seal_mult", 1.0))
		if game.events != null: fa *= game.events.ledger_mult("faith_gain")
		fa *= game.v3_double_mult()                        # double wave: +25 % Faith
		RunV3.earn_faith(game.account, fa)                 # K4: every kill pays faith, harder content pays more
		var state: Dictionary = game.v3_state()
		state["faith_run"] = float(state.get("faith_run", 0.0)) + fa
		if int(state.get("record_map", 0)) == int(game.campaign.run.map_index):
			state["record_wave_faith"] = float(state.get("record_wave_faith", 0.0)) + fa
	if not outcomes.has(id): return
	var row: Dictionary = outcomes[id]
	row["leaks" if leaked else "kills"] += 1
	if kind == "boss":
		var target_id := _primary_camp(id)
		var target: Dictionary = outcomes.get(target_id, row)
		if leaked:
			target["champions_leaked"] = int(target.get("champions_leaked", 0)) + 1
			target.champion_dead = false
		else:
			target["champions_killed"] = int(target.get("champions_killed", 0)) + 1
			var expected := maxi(1, int(target.get("champions_expected", 1)))
			if int(target.champions_killed) >= expected and int(target.get("champions_leaked", 0)) == 0:
				target.champion_dead = true


## Resolve per-camp state in ID order and return only destruction rewards for the modal queue.
func resolve_directed() -> Array:
	var offers := []
	for id: int in launched:
		var c: Dictionary = camps[id]
		var primary := _primary_camp(id)
		if primary != id:
			Director.resolve_attack(c, bool(outcomes.get(primary, outcomes[id]).champion_dead))
			if c.status == "destroyed" or c.status == "routed":
				_sync_props(id)
			continue
		Director.resolve_attack(c, bool(outcomes[id].champion_dead))
		if c.status == "destroyed":
			_destroy(id)
			if game.meta != null: game.meta.on_camp_boss(id)
			game.artifacts.on_boss_defeated(current_wave, id)
			if RunV3.active(game):                     # run v3 / K18: money + 3-of artifact choice + showcase pack
				var ch := RunV3.champion(str(c.archetype))
				var mm := RunV3.money_mult(game.v3_tier()) * preload("res://scripts/v3_artifacts.gd").spoils_mult(game)
				mm *= game.v3_seal_reward_mult()
				if game.events != null: mm *= game.events.ledger_mult("champion_reward")
				game.add_mana(float(ch.mana) * mm, nodes[id].position)
				game.add_stones(roundi(float(ch.stones) * mm), nodes[id].position)
				if game.merchants != null and game.merchants.has_method("on_champion_killed"): game.merchants.on_champion_killed(str(c.archetype))
				game.notify_key("director_camp_fell", T.t("director_camp_fell"))
				offers.append({"id": id, "champion": data.champions[data.archetypes[c.archetype].champion], "relic": true,
					"v3_ids": preload("res://scripts/v3_artifacts.gd").roll(game, str(c.archetype), preload("res://scripts/v3_artifacts.gd").champion_offer_count(game))})
				continue
			var reward: Dictionary = data.archetypes[c.archetype].reward
			# Never place a reward float or a destruction effect at a hidden camp.
			game.add_stones(int(reward.stones), nodes[id].position if c.discovered else game.wb.castle_pos)
			game.notify_key("director_camp_fell", T.t("director_camp_fell"))
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([game.seed_value, id, "camp_relic"])
			offers.append({"id": id, "champion": data.champions[data.archetypes[c.archetype].champion],
				"relic": rng.randf() < float(reward.relic)})
		elif c.status == "routed":
			_sync_props(id)
	recent.push_front(launched.duplicate())
	if recent.size() > 2: recent.pop_back()
	completed_wave = current_wave
	streams.clear()
	_replan()
	return offers



func finish_wave() -> bool:
	var id: int = owner(current_wave)
	if is_final_attack(current_wave):
		for e in game.enemies:
			if e.alive and not e.leaked: return false
		if not boss_dead: return false
		if not camps[id].troops.is_empty(): return false
		_destroy(id)
		if game.meta != null: game.meta.on_camp_boss(id)     # F3: hrp, once per run/map/camp (account claim)
		game.artifacts.on_boss_defeated(current_wave)
	return true

func champion_killed() -> void:
	if is_final_attack(current_wave): boss_dead = true

func owner(n: int) -> int:
	if roads_v1:
		var ids := plan(n)
		return int(ids[0]) if not ids.is_empty() else -1
	return mini((maxi(1, n) - 1) / WAVES_PER_CAMP, camps.size() - 1)

func plan(n: int) -> Array:
	if not roads_v1: return [owner(n)]
	var i := n - completed_wave - 1
	return schedule[i] if i >= 0 and i < schedule.size() else []

func reserve_start(id: int, n: int) -> int:
	if roads_v1: return int(camp_waves[id][0]) if not camp_waves[id].is_empty() else 0
	return id * WAVES_PER_CAMP + 1

func prepare(n: int, troops: Array, sending: bool) -> void:
	current_wave = maxi(1, n)
	boss_dead = false
	var selected := owner(current_wave)
	active = selected if sending else -1
	if roads_v1:
		update_visibility()
		return
	for c in camps:
		var id := int(c.id)
		var first := reserve_start(id, current_wave)
		c.end_wave = first + WAVES_PER_CAMP - 1
		c.troops = []
		c.waves_left = maxi(0, int(c.end_wave) - maxi(first, current_wave) + 1)
		for wave in range(maxi(first, current_wave), int(c.end_wave) + 1):
			c.troops.append_array(troops if wave == current_wave else game.wave_plan(wave))
		c.status = "destroyed" if id < selected or first < current_wave - WAVES_PER_CAMP + 1 else ("attacking" if sending and id == selected else "waiting")
		if c.status == "destroyed":
			c.waves_left = 0
			c.troops.clear()
		_sync_props(id)
	update_visibility()

func preview(n: int) -> void:
	prepare(n, [] if roads_v1 else game.wave_plan(n), false)
	update_visibility()

func update_visibility() -> void:
	for i in camps.size():
		nodes[i].visible = game.world_rt == null or game.world_rt.cell_visible(camps[i].cell)
		if roads_v1: camps[i].discovered = nodes[i].visible

func at_cell(c: Vector2i) -> int:
	for row in camps:
		if row.cell == c and nodes[int(row.id)].visible:
			return int(row.id)
	return -1

func spawn_s() -> float:
	return float(camps[active].s) if active >= 0 else (game.world_rt.entry_s(game.wave) if game.world_rt != null else 0.0)

func _sync_props(id: int) -> void:
	var n: Node3D = nodes[id]
	var tween = n.get_meta("collapse") if n.has_meta("collapse") else null
	if tween != null and tween.is_valid(): tween.kill()
	if n.has_meta("collapse"): n.remove_meta("collapse")
	var standing: bool = not Director.is_terminal(camps[id])
	n.scale = Vector3.ONE if (standing or roads_v1) else Vector3(1, 0.03, 1)
	if roads_v1 and not standing:
		Dressing.ruin(n)                     # 4 Dec: a fallen road camp stays as its ruin (loaded saves too)
	for prop in n.get_children():
		prop.visible = (standing or roads_v1) and not (prop.has_meta("cell") and game.tower_at_cell(prop.get_meta("cell")) != null)
	if not roads_v1 and not standing and not camps[id].get("cells", []).is_empty():
		Dressing.release(game, camps[id].cells)
		camps[id].cells = []

func _destroy(id: int) -> void:
	camps[id].status = "destroyed"
	# user 6 Dec notes: "kamp yıkıldığında bildirim ve efekt" — always tell the player, even when the camp is in fog
	if game.has_method("notify"):
		var champ := champion_info(id)
		var who := T.t(str(champ.get("name_key", ""))) if str(champ.get("name_key", "")) != "" else ""
		game.notify(T.t("msg_camp_destroyed_named", {"name": who}) if who != "" else T.t("msg_camp_destroyed"), "gain")
	if not roads_v1:
		Dressing.release(game, camps[id].get("cells", []))
		camps[id].cells = []
	var n: Node3D = nodes[id]
	if n.visible:
		# Existing dust particles; hidden camps never disclose their destruction through fog.
		game.vfx.event("camp_cleared", n.position, "poison")                # reward beat: white flash + green pillar (poison palette = green)
		if not game.vfx.event("camp_collapse", n.position, "physical"):       # the camp caves in: dust + timber / stone chips
			game.vfx.particles(n.position + Vector3(0, 0.12, 0), Color(0.65, 0.58, 0.47), Color(0.3, 0.28, 0.25), 12, 0.65, 0.07, 0.55, -0.3, 70.0)
	if roads_v1 and not n.visible:
		_sync_props(id)
		return
	var tw := n.create_tween()
	n.set_meta("collapse", tw)
	if roads_v1:
		# 4 Dec: the camp caves in and stays as a ruin — a quick sag under the dust, then the ruin pieces
		tw.tween_property(n, "scale", Vector3(1, 0.55, 1), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): Dressing.ruin(n))
		tw.tween_property(n, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	tw.tween_property(n, "scale", Vector3(1, 0.03, 1), 0.6)
	if not roads_v1:
		tw.tween_callback(func():
			for prop in n.get_children(): prop.visible = false
		)

func sent() -> void:
	if active < 0: return
	var c: Dictionary = camps[active]
	c.troops.pop_front()
	if roads_v1: return
	# The current wave is at the front of the reserve; future waves remain inside.
	var future := 0
	for n in range(current_wave + 1, int(c.end_wave) + 1): future += game.wave_plan_count(n)
	if c.troops.size() == future:
		c.waves_left -= 1
		var id := active
		active = -1
		c.status = "waiting"

func inspect(id: int) -> Dictionary:
	if id < 0 or id >= camps.size():
		return {}
	var c: Dictionary = camps[id]
	if roads_v1:
		if not c.discovered: return {}
		var status := "standing"
		if c.status == "destroyed": status = "defeated"
		elif c.status == "routed": status = "routed"
		return {"name": T.t("director_archetype_" + str(c.archetype)), "seen_kinds": c.seen_kinds.duplicate(),
			"status": status, "attacks_left": int(c.attacks_left), "champion": champion_info(id)}
	var counts := {"normal": 0, "fast": 0, "brute": 0, "boss": 0}
	for kind in c.troops:
		counts[kind] = int(counts.get(kind, 0)) + 1
	var next := mini(id + 1, camps.size() - 1)
	return {"name": T.t("camp_name", {"n": id + 1}), "wave": current_wave,
		"counts": counts, "total": c.troops.size(), "status": c.status, "waves_left": c.waves_left,
		"next": T.t("campaign_next_map") if id == camps.size() - 1 else T.t("camp_name", {"n": next + 1})}

## Saves remain between waves. This is the deterministic next-wave reserve, including for interrupted snapshots.
func serialize(completed: int) -> Dictionary:
	var blob := {"completed_wave": completed, "next_wave": completed + 1}
	if roads_v1:
		blob["states"] = camps.map(func(c): return {"attacks_left": c.attacks_left,
			"status": "waiting" if c.status == "attacking" else c.status, "retries": c.retries, "seen_kinds": c.seen_kinds.duplicate()})
		blob["recent"] = recent.duplicate(true)
		# A reserved/previewed army survives mechanics updates and a mid-wave restart.
		armies(completed + 1)
		var saved_armies := {}
		for n in wave_armies:
			if int(n) > completed: saved_armies[str(n)] = wave_armies[n].duplicate(true)
		blob["wave_armies"] = saved_armies
	return blob


func restore(blob: Dictionary, completed: int) -> void:
	if roads_v1:
		var defaults: Array = game.map.road_net.camps
		var states: Array = blob.get("states", [])
		streams.clear()
		launched.clear()
		outcomes.clear()
		wave_seen.clear()
		recent = blob.get("recent", []).duplicate(true)
		for id in camps.size():
			var saved: Dictionary = states[id] if not states.is_empty() else defaults[id]
			for key: String in ["attacks_left", "status", "retries", "seen_kinds"]:
				camps[id][key] = saved[key].duplicate() if key == "seen_kinds" else saved[key]
		if states.is_empty() and completed > 0: _restore_interim_progress(completed)
		completed_wave = completed
		for id in camps.size():
			camps[id].local_attack = int(camps[id].attacks_total) - int(camps[id].attacks_left)
			_sync_props(id)
		wave_armies.clear()
		for n in blob.get("wave_armies", {}):
			if int(n) <= completed: continue
			var rows := {}
			for id in blob.wave_armies[n]: rows[int(id)] = blob.wave_armies[n][id].duplicate(true)
			# Rebuild legacy v3 champion previews so queued fortress waves gain their authored guards.
			if RunV3.active(game) and rows.values().any(func(row): return row.budget.champion.has("factor")):
				continue
			wave_armies[int(n)] = rows
		_replan()
	preview(completed + 1)


## Stage B saves recorded only the number of cleared round-robin attacks.
func _restore_interim_progress(completed: int) -> void:
	var queues: Array[Array] = [[], [], [], []]
	var nearest := 0
	var distance := INF
	for camp: Dictionary in camps:
		var d: int = game.map.road_net.routes[camp.route].size()
		queues[camp.road].append([d, camp.id])
		if d < distance:
			distance = d
			nearest = camp.road
	for queue in queues:
		queue.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var road := nearest
	var n := 0
	while n < completed and queues.any(func(queue): return not queue.is_empty()):
		if not queues[road].is_empty():
			var id: int = queues[road][0][1]
			Director.resolve_attack(camps[id], true)
			if Director.is_terminal(camps[id]): queues[road].pop_front()
			recent.push_front([id])
			if recent.size() > 2: recent.pop_back()
			n += 1
		road = (road + 1) % queues.size()
