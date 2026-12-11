extends RefCounted

const Enemy := preload("res://scripts/enemy.gd")
const EnemyV3 := preload("res://scripts/enemy_v3_runtime.gd")
const Tower := preload("res://scripts/tower.gd")
const Threat := preload("res://scripts/camp_threat.gd")
const Data := preload("res://scripts/data_override.gd")
const T := preload("res://ui/i18n.gd")

func run(g, t) -> void:
	t.context = "enemies_v3"
	var saved_now: float = g.now
	var saved_lang := T.lang
	var types := Enemy.get_types(g.spec)
	var data_ok := true
	for kind in Enemy.DEFAULT_TYPES:
		if kind == "boss": continue # commanders retain their established runtime stats
		for axis in ["hp", "speed", "armor", "stones"]:
			data_ok = data_ok and is_equal_approx(float(types[kind][axis]), float(Enemy.DEFAULT_TYPES[kind][axis]))
	t.check(data_ok, "live spec resolves to every approved tier-table base stat")
	g.enemy_v3_zones.clear()
	g.enemy_v3_portals.clear()
	# Split children inherit the root's scaled HP and stop at generation two.
	g._spawn("splitter", 1.0)
	var splitter = g.enemies.back()
	var root_hp: float = splitter.max_hp
	splitter.alive = false
	EnemyV3.on_death(g, splitter)
	var mudlings: Array = g.enemies.filter(func(e): return e.kind == "mudling")
	t.check(mudlings.size() == 2, "splitter creates two Mudlings")
	var split_hp_ok: bool = mudlings.size() == 2
	for mudling in mudlings:
		split_hp_ok = split_hp_ok and mudling.v3_state.generation == 1 and is_equal_approx(mudling.max_hp, root_hp * 0.45) and mudling.stones == 0
	t.check(split_hp_ok, "Mudlings use 45% root HP and generation one")
	if not mudlings.is_empty():
		mudlings[0].alive = false
		EnemyV3.on_death(g, mudlings[0])
	var mudlets: Array = g.enemies.filter(func(e): return e.kind == "mudlet")
	var mudlet_ok: bool = mudlets.size() == 2
	for mudlet in mudlets:
		mudlet_ok = mudlet_ok and mudlet.v3_state.generation == 2 and is_equal_approx(mudlet.max_hp, mudlings[0].max_hp * 0.20) and mudlet.stones == 0
	t.check(mudlet_ok, "Mudlings create two generation-two Mudlets at 20% parent HP")
	if not mudlets.is_empty():
		mudlets[0].alive = false
		EnemyV3.on_death(g, mudlets[0])
	t.check(g.enemies.filter(func(e): return e.kind == "mudlet").size() == 2, "generation two does not split again")
	EnemyV3.on_death(g, splitter)
	t.check(g.enemies.filter(func(e): return e.kind == "mudling").size() == 2, "duplicate death notification never duplicates children")
	if mudlings.size() == 2:
		mudlings[1].alive = false
		EnemyV3.on_death(g, mudlings[1])
	t.check(g.enemies.filter(func(e): return e.kind == "mudlet").size() == 4, "two splitting generations produce two plus four children")
	t.check(mudlings.all(func(e): return e.path == splitter.path and is_equal_approx(e.base_speed, splitter.base_speed * 1.15)), "children inherit route and parent-relative movement speed")
	for e in g.enemies: e.alive = false

	# Support auras refresh named statuses, strongest wins, healing is not duplicated.
	g._spawn("support", 1.0)
	var agnes_a = g.enemies.back()
	g._spawn("support", 1.1)
	var agnes_b = g.enemies.back()
	agnes_b.support["hp_regen"] = 0.03
	agnes_b.support["armor_up"] = 0.12
	g._spawn("normal", 1.0)
	var ally = g.enemies.back()
	ally.hp = ally.max_hp * 0.5
	g.now = 0.0
	EnemyV3.step(g, 0.1)
	var blessed_key := "blessed|%d" % agnes_b.eid
	g.combat.tick_statuses(ally, 0.1)
	var blessed_left: float = ally.st.get(blessed_key, {}).get("left", 0.0)
	t.check(is_equal_approx(ally.hp, minf(ally.max_hp, ally.max_hp * 0.5 + ally.max_hp * 0.03 * 0.1)), "Blessed aura heals once using the strongest 3% regeneration")
	t.check(ally.st.has(blessed_key) and ally.effective_armor() >= ally.armor + 0.12 - 0.001, "Blessed status applies strongest armor and badge")
	t.check(is_equal_approx(float(blessed_left), 0.5), "Blessed aura lingers for half a second")
	agnes_a.alive = false; agnes_b.alive = false
	EnemyV3.step(g, 0.1)
	g.combat.tick_statuses(ally, 0.1)
	t.check(ally.has("blessed") and is_equal_approx(ally.st[blessed_key].left, 0.4), "Blessed remains for the configured linger after its source leaves")
	var linger_hp: float = ally.hp
	g.combat.tick_statuses(ally, 0.41)
	t.check(ally.hp > linger_hp and not ally.has("blessed"), "Blessed regeneration also lingers and expires without a source")
	for e in g.enemies: e.alive = false

	g._spawn("mage", 1.0)
	var tobias = g.enemies.back()
	g._spawn("normal", 1.0)
	ally = g.enemies.back()
	EnemyV3.step(g, 0.1)
	t.check(ally.has("marching") and is_equal_approx(ally.speed_factor(g.now), 1.15) and is_equal_approx(ally.effective_control_resist(), 0.10), "Marching status grants speed and control resistance")
	t.check(ally.st.has("marching|%d" % tobias.eid), "Marching status is present for overhead badge")
	for e in g.enemies: e.alive = false

	# Summon pauses, first-hit haste, and death-zone haste are generic data keys.
	g._spawn("necromancer", 1.0)
	var mortimer = g.enemies.back()
	mortimer.v3_state["summon_next_at"] = g.now
	EnemyV3.step(g, 0.1)
	t.check(mortimer.speed_factor(g.now) == 0.0, "summon pauses its caster during the cast")
	g.now += 1.01
	EnemyV3.step(g, 0.1)
	t.check(g.enemies.filter(func(e): return e.kind == "rattle").size() == 2, "summon creates two Rattles after the pause")
	t.check(g.enemies.filter(func(e): return e.kind == "rattle").all(func(e): return e.stones == 0), "Rattles never reward stones")
	g._spawn("armadillo", 1.0)
	var rollo = g.enemies.back()
	var base_speed: float = rollo.speed_factor(g.now)
	EnemyV3.on_first_hit(g, rollo)
	EnemyV3.on_first_hit(g, rollo)
	t.check(rollo.v3_state.first_hit_used and is_equal_approx(rollo.speed_factor(g.now), base_speed * 1.8), "first hit grants one 80% speed burst")
	g.combat.tick_statuses(rollo, 3.1)
	EnemyV3.on_first_hit(g, rollo)
	t.check(not rollo.st.has("haste|first_hit"), "expired first-hit burst cannot be triggered a second time")
	g._spawn("oiler", 1.0)
	var ollie = g.enemies.back()
	ollie.alive = false
	EnemyV3.on_death(g, ollie)
	var follower = g.enemies.filter(func(e): return e.kind == "rattle")[0]
	var before_zone_speed: float = follower.speed_factor(g.now)
	EnemyV3.step(g, 0.1)
	t.check(follower.speed_factor(g.now) > before_zone_speed, "oil death zone hastes followers inside")
	follower.global_position.x += 20.0
	EnemyV3.step(g, 0.1)
	t.check(is_equal_approx(follower.speed_factor(g.now), 1.0), "oil zone does not haste enemies outside")
	for e in g.enemies: e.alive = false

	# Tower slow and stop affect only towers in configured range and preserve cooldown state.
	g._spawn("piper", 1.0)
	var fergus = g.enemies.back()
	var near := Tower.new()
	near.game = g
	near.rune = t.node("stone")
	near.kind = "meteor"
	near.timer = 1.0
	g.add_child(near)
	near.global_position = fergus.global_position
	g.towers.append(near)
	var far := Tower.new()
	far.game = g
	far.rune = t.node("stone")
	far.kind = "meteor"
	far.timer = 1.0
	g.add_child(far)
	far.global_position = fergus.global_position + Vector3(20, 0, 0)
	g.towers.append(far)
	EnemyV3.step(g, 0.1)
	t.check(near.enemy_status_icon_id() == "icon.ui.st_slowed_fire", "Piper uses the approved tower slow icon ID")
	near.step(0.1)
	far.step(0.1)
	t.check(is_equal_approx(near.timer, 0.925) and is_equal_approx(far.timer, 0.9), "Piper slows only nearby tower charge progress")
	g._spawn("clockwright", 1.0)
	var otto = g.enemies.back()
	otto.v3_state["tower_pulse_next_at"] = g.now
	EnemyV3.step(g, 0.1)
	var stopped_timer: float = near.timer
	near.step(0.1)
	far.step(0.1)
	t.check(is_equal_approx(near.timer, stopped_timer) and is_equal_approx(far.timer, 0.8), "clock pulse stops nearby attacks and charge only")
	t.check(near.enemy_status_icon_id() == "icon.ui.st_stopped" and far.enemy_status_icon_id() == "", "tower debuffs use the approved status icon IDs")
	fergus.alive = false
	g.now += 1.3
	EnemyV3.step(g, 0.1)
	near.step(0.1)
	t.check(near.enemy_status_icon_id() == "" and is_equal_approx(near.timer, stopped_timer - 0.1), "tower charge resumes at full speed after stop and aura departure")
	g.towers.erase(near); g.towers.erase(far); near.queue_free(); far.queue_free()
	for e in g.enemies: e.alive = false

	# Portals jump once along the same route and preserve normal lane movement bookkeeping.
	g._spawn("portal", 2.0)
	var wanda = g.enemies.back()
	wanda.alive = false
	EnemyV3.on_death(g, wanda)
	g._spawn("normal", 1.9)
	var walker = g.enemies.back()
	var portal_hp: float = walker.hp
	var start_s: float = walker.s
	var bleed_ops: Array = g.rl.compile_recipe("blood1").ops.filter(func(o): return o.family == "ApplyStatus" and o.params.get("status", "") == "bleed")
	if not bleed_ops.is_empty(): g.combat.apply_status(walker, bleed_ops[0], g.combat.ctx_new(-1))
	# A zero-length ordinary step enters IN without walking or bleeding along skipped road.
	g.lanes.relocate_exact(walker, 2.0)
	portal_hp = walker.hp
	start_s = walker.s
	g.combat.move(walker, 0.2, false)
	EnemyV3.after_move(g, walker, start_s)
	var jumped_s: float = walker.s
	EnemyV3.after_move(g, walker, jumped_s - 0.1)
	t.check(is_equal_approx(jumped_s, 6.0), "portal relocates the crossing enemy four route tiles ahead once")
	t.check(walker.alive and not walker.leaked and is_equal_approx(walker.hp, portal_hp), "portal relocation does not leak or damage its traveler")
	# Exact relocation maintains endpoint field membership, including when lane indexes are active.
	var field_op := {"family": "CreateGroundField", "uid": "v3.portal.field", "depth": 0,
		"params": {"kind": "m09", "r": 0.1, "dur": 2.0, "native": []}, "slots": {}}
	g.combat.make_field(walker.tile_pos(), field_op, g.combat.ctx_new(-1))
	var field: Dictionary = g.combat.fields.back()
	g.enemy_v3_portals[0].used.erase(walker.eid)
	g.lanes.begin_step()
	g.lanes.relocate_exact(walker, 2.0)
	g.combat.membership.moved(walker, true)
	g.combat.move(walker, 0.1, false)
	g.lanes.end_step()
	t.check(field.members.has(walker.eid) and is_equal_approx(walker.s, 6.0), "portal synchronizes destination field membership with active lane indexes")
	g.combat.membership.clear()
	g.combat.fields.clear()
	for e in g.enemies: e.alive = false

	# Seeded director composition obeys S count and S/A power caps in both biomes.
	var camps: Dictionary = Data.load_json("res://data/camps_v2.json")
	var composition_ok := true
	for biome in [1, 2]:
		for seed_value in 100:
			var attack := {"total": 50.0, "regular": 50.0, "champion": {"escorts": []}, "index": 2}
			var row: Dictionary = Threat.director_wave({"id": 2, "composition": "distributed"}, attack,
				12 if biome == 1 else 20, seed_value + 1, g.spec, camps, biome)
			composition_ok = composition_ok and int(row.s_count) <= (1 if biome == 1 else 2)
			composition_ok = composition_ok and float(row.sa_power) <= float(row.threat) * 0.35 + 1e-6
	t.check(composition_ok, "100 seeded waves obey the biome S cap and 35% S/A power cap")

	# Old saves remain schema-compatible, and every roster/commander name exists in both locales.
	var snapshot: Dictionary = g.serialize()
	var round_trip: Variant = JSON.parse_string(JSON.stringify(snapshot))
	t.check(round_trip is Dictionary and g.restore(round_trip), "existing save round-trip still loads")
	var names := ["enemy_normal_name", "enemy_fast_name", "enemy_brute_name", "enemy_shielded_name", "enemy_support_name", "enemy_mage_name",
		"enemy_splitter_name", "enemy_mudling_name", "enemy_mudlet_name", "enemy_necromancer_name", "enemy_rattle_name", "enemy_portal_name",
		"enemy_clockwright_name", "enemy_piper_name", "enemy_armadillo_name", "enemy_oiler_name", "champion_fenwick_name", "champion_morwen_name",
		"champion_grimbald_name", "champion_gruk_name"]
	var locales_ok := true
	for locale in ["en", "tr"]:
		T.load_lang(locale)
		for key in names: locales_ok = locales_ok and T.has(key)
	t.check(locales_ok, "all enemy and champion names exist in EN and TR")
	T.load_lang(saved_lang if not saved_lang.is_empty() else "en")
	g.now = saved_now
	t.finish()
