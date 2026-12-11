extends RefCounted
## Tower-body price model (Gameplay V2 progression pass, 2026-12-02; scripts/economy.gd price_model):
## legacy flat keys unchanged without a tower_price block; exp / piecewise / linear multipliers; split attacker /
## supporter counters; combining owned bodies never advances a counter; supporter_buys survives a save round trip.
const Economy := preload("res://scripts/economy.gd")
const Bodies := preload("res://scripts/bodies.gd")


func run(_game, t) -> void:
	var game = await t.fresh_director()
	var eco: Dictionary = game.camps.data.economy
	var saved: Dictionary = eco.duplicate(true)
	# 1. Legacy: no block -> base × min(growth^n, cap) exactly as before.
	eco.erase("tower_price")
	var m: Dictionary = game.economy.price_model()
	t.check(str(m.model) == "exp" and is_equal_approx(float(m.growth), float(eco.tower_cost_growth)), "legacy keys feed the exp model")
	for n in [0, 3, 11, 20]:
		var want := roundi(float(eco.tower_cost_base) * minf(pow(float(eco.tower_cost_growth), n), float(eco.tower_price_max_mult)))
		t.check(game.economy.tower_cost(n, false) == want, "legacy price at n=%d is %d (got %d)" % [n, want, game.economy.tower_cost(n, false)])
	# 2. Model maths.
	t.check(is_equal_approx(Economy.price_mult({"model": "piecewise", "growth": 1.2, "knee": 2, "growth_after": 1.1, "max_mult": 99.0}, 4), 1.2 * 1.2 * 1.1 * 1.1), "piecewise = g^knee × g_after^(n-knee)")
	t.check(is_equal_approx(Economy.price_mult({"model": "linear", "step": 0.15, "max_mult": 99.0}, 4), 1.6), "linear = 1 + step·n")
	t.check(is_equal_approx(Economy.price_mult({"model": "exp", "growth": 2.0, "max_mult": 5.0}, 10), 5.0), "cap applies to every model")
	t.check(is_equal_approx(Economy.price_mult({"model": "exp", "growth": 1.2, "max_mult": 9.0, "counters": "split", "supporter_growth": 1.1, "supporter_base_mult": 1.5}, 2, "supporter"), 1.1 * 1.1 * 1.5), "split supporter growth and base multiplier")
	# 3. Counters: shared vs split.
	game.economy.tower_buys = 0
	game.economy.supporter_buys = 0
	game.economy.note_body_bought("attacker")
	game.economy.note_body_bought("attacker")
	game.economy.note_body_bought("supporter")
	t.check(game.economy.tower_buys == 3 and game.economy.supporter_buys == 1, "every purchase counts once; supporters tracked")
	t.check(game.economy.buys_for("attacker") == 3 and game.economy.buys_for("supporter") == 3, "shared counter: both roles see 3")
	eco["tower_price"] = {"counters": "split"}
	t.check(game.economy.buys_for("attacker") == 2 and game.economy.buys_for("supporter") == 1, "split counter: attacker 2, supporter 1")
	t.check(game.economy.tower_cost(-1, false, true, "supporter") < game.economy.tower_cost(-1, false, true, "attacker"), "split: next supporter cheaper than next attacker here")
	var sup_ids: Array = Bodies.ids().filter(func(id): return Bodies.role(id) == "supporter")
	if not sup_ids.is_empty():
		t.check(game.body_price(str(sup_ids[0]), 1) != game.body_price("hunter", 1) or Bodies.rarity(str(sup_ids[0])) != Bodies.rarity("hunter"), "body_price reads the supporter counter")
	# 4. Combining owned bodies never advances the counter.
	eco.erase("tower_price")
	game.armory[0] = {"tower": "hunter", "grade": 1, "paid": 6}
	game.armory[1] = {"tower": "hunter", "grade": 1, "paid": 7}
	game.store.invalidate_armory()
	var before: int = game.economy.tower_buys
	t.check(game.store.combine_armory(0, 1), "two G1 hunters combine")
	t.check(game.economy.tower_buys == before and int(game.armory[0].grade) == 2, "combine: G2, counter unchanged (%d)" % game.economy.tower_buys)
	# 5. buy_body advances by exactly one, whatever the grade.
	game.stones = 999
	before = game.economy.tower_buys
	game.armory[0] = null
	game.store.invalidate_armory()
	if game.buy_body("hunter", 1):
		t.check(game.economy.tower_buys == before + 1, "buy_body advances the counter by one")
	# 6. Save round trip.
	game.economy.supporter_buys = 2
	var blob: Dictionary = game.economy.serialize()
	var e2 = Economy.new(game)
	e2.restore(blob)
	t.check(e2.supporter_buys == 2 and e2.tower_buys == game.economy.tower_buys, "supporter_buys survives serialize/restore")
	var old = Economy.new(game)
	old.restore({"tower_buys": 4, "rune_buys": {}})
	t.check(old.supporter_buys == 0 and old.buys_for("attacker") == 4, "older saves: all purchases count as attackers")
	game.camps.data.economy = saved
	t.finish()
