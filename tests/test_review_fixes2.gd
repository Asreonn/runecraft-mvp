extends RefCounted

const Account := preload("res://scripts/meta/account.gd")
const Artifacts := preload("res://scripts/artifacts.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Codec := preload("res://scripts/save_codec.gd")
const Enemy := preload("res://scripts/enemy.gd")
const EnemyInfo := preload("res://scripts/enemy_info.gd")
const Events := preload("res://scripts/events.gd")
const Progression := preload("res://scripts/meta/progression.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const SupportCoverage := preload("res://scripts/support/support_coverage.gd")
const V3Artifacts := preload("res://scripts/v3_artifacts.gd")


func run(game, t) -> void:
	_classic_army(game, t)
	_profile_lock(t)
	t.fresh_run_v3 = true
	var live = await t.fresh_game(true)
	t.fresh_run_v3 = false
	if live != null:
		_start_letters(live, t)
		_support(live, t)
		_salvage(live, t)
		_rewards_and_waves(live, t)
	t.finish()


func _classic_army(game, t) -> void:
	var old: Dictionary = game.spec.waves.duplicate(true)
	game.spec.waves["enemy_system_v2"] = false
	game.spec.waves["use_camp_templates"] = false
	game.spec.waves["army"] = {"sequence": ["normal", "mage", "support", "shielded"], "formation": "sequence"}
	var wave := 4
	var troops: Array = game.wave_plan(wave)
	t.check(troops.has("mage") and troops.has("support") and troops.has("shielded") and game.wave_plan_count(wave) == troops.size(),
		"N-04: classic count follows the actual schedule with unmultiplied special troops")
	game.spec.waves = old


func _profile_lock(t) -> void:
	var path: String = t.fixture_dir.path_join("trail-run-lock.json")
	var account = Account.open(path)
	Progression.begin_run(account, "trail-first-frame")
	account = Account.open(path)
	Progression.reconcile_active_run(account, func(id): return id == "trail-first-frame")
	t.check(Progression.active_run(account) == "trail-first-frame", "TF-05: restarting with an initial checkpoint keeps the run lock")
	Progression.reconcile_active_run(account, func(_id): return false)
	t.check(Progression.active_run(Account.open(path)) == "", "TF-05: restarting without a checkpoint clears the orphaned lock")


func _start_letters(game, t) -> void:
	t.check(not game.merchants._bazaar_v3().rune_categories().is_empty(), "TLC-01: fresh all-open fixture qualifies for a category")
	t.check("castle_rune_category" in game.events.pending(), "TLC-01/TG-N1: normal _ready queues the category letter")
	game.structures._close()
	game.events.offer("pr_pilgrim")
	var mana: float = game.mana
	t.check(not game.events.choose("pr_pilgrim", 0) and game.mana == mana and "pr_pilgrim" in game.events.pending(),
		"TLC-07: a resident letter whose owner is absent stays pending without payment")
	var catalogue: Dictionary = Events.data().events
	catalogue["trail_failed_delivery"] = {"cards": [{"cost": {"mana": 10}, "effects": [],
		"gamble": [{"w": 1, "effects": [{"type": "pack", "kind": "body", "size": "missing"}]}]}]}
	game.events.offer("trail_failed_delivery")
	t.check(not game.events.choose("trail_failed_delivery", 0) and game.mana == mana and "trail_failed_delivery" in game.events.pending(),
		"structure T06: an undeliverable gamble branch leaves the letter and payment intact")
	catalogue.erase("trail_failed_delivery")
	var v3: Dictionary = game.v3_state()
	v3["tier"] = 999
	v3["seal_add"] = 1
	v3["start_tier"] = 1
	t.check(game.events._current_tier() == game.v3_tier(), "ND-9: letter requirements read the canonical tier and ignore obsolete fields")
	v3.erase("tier")
	var court = game.court
	var cells: Array = game.wb.buildable.keys().filter(func(c): return court._ok(c))
	if not t.check(not cells.is_empty(), "TLC-05: dry court-side fixture exists"):
		return
	var cell: Vector2i = cells.front()
	var river: Array = game.map.river
	var dry: bool = court._ok(cell)
	game.map.river = [cell]
	t.check(dry and not court._ok(cell), "TLC-05: equal-level river cell cannot hold a court piece")
	game.map.river = river


func _support(game, t) -> void:
	var candidates: Array = game.wb.buildable.keys().filter(func(c): return game.cell_visible(c))
	if not t.check(not candidates.is_empty(), "NEW-04: a valid court-side build cell exists"):
		return
	var cell: Vector2i = candidates.front()
	var original = game.place_tower(cell, 13)
	original.configure_body(str(Bodies.supporter_ids().front()), 1)
	original.set_support_mode("enemy")
	var body: Dictionary = game.recover_tower(original.tid)
	var index: int = game.armory.find(body)
	t.check(index >= 0 and body.get("support_mode") == "enemy" and game.use_tower_body(index, cell),
		"NEW-04/TG-01: recovered supporter can be placed from the armory")
	var rebuilt = game.tower_at_cell(cell)
	t.check(rebuilt != null and rebuilt.support_mode == "enemy", "NEW-04: recovered supporter keeps enemy mode")
	var attacker = game.place_tower(candidates.back(), 0)
	attacker.set_rune(game.rl.parse("poison1"))
	var burn: Dictionary = game.rl.spec.runes.fire.ability_by_id.burn
	var branch := {"id": "fire2:burn", "rune": "fire", "grade": 2, "ability": "burn", "def": burn}
	var op: Dictionary = game.combat.support._lite_op(rebuilt, branch, attacker, "grant")
	t.check(op.get("family") == "ApplyStatus" and str(op.get("params", {}).get("element")) == "fire",
		"NEW-02/TG-01: a supporter applies the fire donor's status element to a poison attacker", str(op))
	var origin := Vector2(attacker.cell.x, -attacker.cell.y)
	var end := origin + Vector2(5, 3)
	game.combat.fields.append({"tower": attacker.tid, "strip": true, "pos": end,
		"r": 0.3, "points": [{"pos": origin}, {"pos": end}]})
	var provider := {"coverage": {"provider": "attacker_area", "link_r": 200.0}}
	var region := SupportCoverage.region(game, rebuilt, provider, {}, "enemy", [], [], game.now)
	t.check(SupportCoverage.inside(region, SupportCoverage.field_pos(origin.lerp(end, 0.5))) and
		not SupportCoverage.inside(region, SupportCoverage.field_pos(origin + Vector2(0, 1))),
		"NEW-03/TG-01: enemy coverage tests the trail strip between points")
	game.combat.fields.clear()
	attacker.set_rune(null)


func _receipt(game, recipe: String, paid: int) -> Dictionary:
	var item: Dictionary = game.rl.parse(recipe)
	item["paid_mana"] = paid
	return item


func _salvage(game, t) -> void:
	var family: String = game.merchants.v3_castle_runes().front()
	var price: int = game.castle_rune_price(family)
	t.check(game.buy_rune(family) and game.inventory[0].get("paid_mana") == price,
		"N-02: paid mana is recorded by the live checkout")
	var legacy: Dictionary = game.rl.parse("ice1")
	t.check(RunV3.rune_value(legacy, game.economy) == float(game.economy.rune_grade_cost("ice", 1)),
		"N-02: legacy rune without a receipt retains its salvage value")
	game.inventory[1] = _receipt(game, "%s1" % family, 7)
	var fee: int = game.combine_fee(1)
	t.check(game.combine(0, 1) and int(game.inventory[0].paid_mana) == price + 7 + fee,
		"N-02: combining two rune receipts retains both payments and the assembly fee")
	game.craft.base = _receipt(game, "fire3", 17)
	game.craft.pending = {"burn": [_receipt(game, "ice1", 19)]}
	game.craft.output = _receipt(game, "water1", 23)
	game.unplaced_runes = [_receipt(game, "mana1", 29)]
	var blob = Codec.parse_json(JSON.stringify(game.serialize()).to_utf8_buffer())
	t.check(blob.craft.base.paid_mana == 17 and int(blob.unplaced_items[0].paid_mana) == 29 and
		int(blob.inventory[0].paid_mana) == price + 7 + fee, "N-02/N-03: JSON round-trip preserves receipts for every location")
	var check_save: String = game.saves.check(blob)
	t.check(check_save == "" and game.restore(blob), "N-02/N-03: live load restores the receipt-bearing save", check_save)
	var before: float = game.mana
	var expected := RunV3.salvage(price + 7 + fee + 17 + 19 + 23 + 29, 0)
	var bonus: Dictionary = RunV3.cfg().economy.map_bonus
	game._v3_salvage()
	t.check(is_equal_approx(game.mana - before, float(expected.mana) + float(bonus.mana) * RunV3.money_mult(game.v3_tier())),
		"N-01/N-03: salvage uses seal and start tier and counts table items, output and unplaced runes once")


func _rewards_and_waves(game, t) -> void:
	var cfg: Dictionary = RunV3.cfg()
	var old: int = int(cfg.wave.max_new_per_map)
	cfg.wave.max_new_per_map = 0
	t.check(RunV3.intro_kind({}, 1, 0) == "", "enemy T02: map intro limit zero suppresses the introduction")
	cfg.wave.max_new_per_map = old
	var v3: Dictionary = game.v3_state()
	v3["seal_mult"] = 1.4
	t.check(is_equal_approx(game.wave_clear_reward(2), RunV3.wave_clear_mana(2, game.v3_tier()) * 1.4),
		"ND-3/TLC-08: the seal pays its mana multiplier on wave clear")
	var weights: Dictionary = V3Artifacts.cfg().weights.camp
	var shifted := Artifacts.shift_rarity_weights(weights, 0.4)
	t.check(shifted.common < weights.common and shifted.rare > weights.rare, "ND-3: the seal shifts rarity weight upward without opening a zero-weight band")
	game.v3_double = true
	game.events.apply_effect({"type": "wave_preview", "double_wave_bonus_add": 0.1}, "trail")
	t.check(is_equal_approx(game.v3_double_mult(), 1.1 + float(cfg.wave.double_wave_bonus)),
		"enemy T02/T03: double wave uses authored bonus and Scout Report bonus")
	game.wave = 2
	game.camps.begin_directed(1, true)
	var streams: Array = game.camps.streams
	if t.check(streams.size() == 2 and streams[0].wave == 1 and streams[1].wave == 2, "ND-1: simultaneous queues carry individual waves"):
		for stream: Dictionary in streams:
			var wn: int = stream.wave
			game._spawn("fast", game.camps.spawn_s(), 99, int(stream.id), stream.route, wn, false)
			var actor = game.enemies.back()
			var type: Dictionary = Enemy.get_types(game.spec).fast
			var ratio: float = cfg.bestiary.hp_override.fast
			var hp: float = Enemy.scaled_stats(type, game.wave_hp(wn), game.spec, wn, 1, ratio).hp
			var preview: Dictionary = EnemyInfo.info("fast", game, int(stream.id), null, wn)
			t.check(int(actor.get_meta("spawn_wave")) == wn and is_equal_approx(actor.max_hp, hp) and is_equal_approx(preview.stats.hp, hp),
				"ND-1/TF-07: each wave uses its own HP and the authored fast ratio in spawn and preview")
	var actor = game.enemies.back()
	var before: float = game.mana
	var stones: int = game.stones
	var mult: float = game.v3_double_mult() * game.v3_seal_reward_mult()
	game.on_enemy_killed(actor)
	t.check(is_equal_approx(game.mana - before, RunV3.kill_mana(game.v3_tier()) * mult) and
		game.stones - stones == roundi(float(actor.stones) * mult * float(cfg.economy.stones_per_kill_scale)),
		"enemy T01/ND-11: live kill rewards use the V3 table and round stones after the double and seal modifiers")
	game.v3_double = false
	var id: int = game.camps.launched.front()
	game.camps.launched = [id]
	game.camps.camps[id].attacks_left = 1
	game.camps.outcomes[id].champion_dead = true
	var champion := RunV3.champion(str(game.camps.camps[id].archetype))
	before = game.mana
	stones = game.stones
	var champion_mult: float = RunV3.money_mult(game.v3_tier()) * game.v3_seal_reward_mult()
	game.camps.resolve_directed()
	t.check(is_equal_approx(game.mana - before, float(champion.mana) * champion_mult) and
		game.stones - stones == roundi(float(champion.stones) * champion_mult),
		"ND-3/TLC-08/ND-11: live champion resolution applies the seal to mana and stones")
