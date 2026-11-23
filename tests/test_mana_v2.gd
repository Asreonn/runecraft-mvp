extends RefCounted
## Economy R1: exact formula fixtures match tests/python/test_mechanics.py.

func _op(game, recipe: Dictionary, family: String, status := ""):
	for op in game.rl.walk(game.rl.compile_recipe(recipe).ops):
		if op.family == family and (status == "" or str(op.params.get("status", "")) == status):
			return op
	return null

func _victims(game) -> Array:
	for old in game.enemies:
		old.alive = false
	game.start_wave()
	game._spawn("normal")
	game._spawn("normal")
	var a = game.enemies[-2]
	var b = game.enemies[-1]
	a.hp = 999999.0
	b.hp = 999999.0
	b.position = a.position + Vector3(.4, 0, 0)
	return [a, b]

func run(game, t) -> void:
	t.context = "mana_v2"
	for n in [1, 2, 3, 8]:
		game = await t.fresh_game()
		if game == null:
			t.finish()
			return
		for i in n:
			var tower = t.build(game)
			if tower != null:
				tower.set_rune(t.node("mana", 5))
		var gained := 0.0
		for i in n:
			gained += game.economy.rune_income(10000.0, "%d|root" % i, 5, i, Vector3.ZERO, "siphon")
		var cap := float(game.spec.runes.mana.grades["5"].income_cap)
		var expected := cap * pow(n, float(game.spec.economy.mana_income.global_cap_exponent))
		t.check(absf(gained - expected) < 1e-7, "shared budget exact %d equipped nodes" % n, "%f expected %f" % [gained, expected])
	game = await t.fresh_game()
	var c = game.combat
	var sip = _op(game, t.node("mana", 5), "ManaSiphon")
	var damage = _op(game, t.node("fire"), "Damage")
	var mark = _op(game, t.node("mana", 5), "ApplyStatus", "mana_mark")   # vNext Mana G5 also carries Harvest Strike
	var victims := _victims(game)
	var a = victims[0]
	var b = victims[1]
	c.apply_status(b, mark, c.ctx_new(2, 0))
	var before: float = game.economy.total_rune_income
	c.deal(a, 10, "fire", c.ctx_new(1, 0))
	t.check(game.economy.total_rune_income == before, "nearby mark never converts unmarked victim damage")
	# Compare duplicate converter payloads at separate seconds so caps start identically.
	game.now = 100.0
	before = game.economy.total_rune_income
	c.apply_payload([damage, sip], a, c.ctx_new(1, 0))
	var single: float = game.economy.total_rune_income - before
	game.now = 101.0
	before = game.economy.total_rune_income
	c.apply_payload([damage, sip, sip], a, c.ctx_new(1, 0))
	t.check(absf(game.economy.total_rune_income - before - single) < 1e-7, "duplicate converters do not reconvert HP")
	game.now = 102.0
	c.apply_status(a, mark, c.ctx_new(2, 0))
	before = game.economy.total_rune_income
	c.apply_payload([damage, sip], a, c.ctx_new(1, 0))
	t.check(absf(game.economy.total_rune_income - before - single) < 1e-7, "mark and siphon select one strongest converter")
	game.now = 103.0
	a.hp = 1.0
	before = game.economy.total_rune_income
	c.deal(a, 10000, "fire", c.ctx_new(1, 0))
	var paid: float = game.economy.total_rune_income - before
	t.check(paid > 0 and paid <= float(mark.params.mark_pct), "lethal mark converts real HP only", str(paid))
	game.now = 104.0
	victims = _victims(game)
	a = victims[0]
	c.apply_status(a, mark, c.ctx_new(2, 0))
	before = game.economy.total_rune_income
	for tower in 8:
		c.deal(a, 1000, "fire", c.ctx_new(tower, 0))
	paid = game.economy.total_rune_income - before
	t.check(paid <= float(game.spec.runes.mana.grades["5"].income_cap) + 1e-7, "eight damaging towers share marked node limit", str(paid))
	t.check(is_equal_approx(float(mark.params.crystal_chance), 0.2), "vNext: G5 crystallize is a 20% stone chance per marked kill")

	game.now = 105.0
	var whole: float = game.economy.rune_income(1, "partition", 1, 0, Vector3.ZERO, "siphon")
	var cap1 := float(game.spec.runes.mana.grades["1"].income_cap)
	t.check(absf(whole - cap1 * (1.0 - exp(-1.0 / cap1))) < 1e-7, "node integral exact partial payment")
	game.now = 106.0
	var parts := 0.0
	for i in 10:
		parts += game.economy.rune_income(.1, "partition", 1, 0, Vector3.ZERO, "siphon")
	t.check(absf(whole - parts) < 1e-7, "node budget independent of damage partition")
	game.now = 107.0
	t.check(absf(game.economy.rune_income(1, "partition", 1, 0, Vector3.ZERO, "siphon") - whole) < 1e-7, "budgets reset next second")
	victims = _victims(game)
	a = victims[0]
	a.hp = .01
	var burn = _op(game, t.node("fire", 2, {"burn": [t.node("mana")]}), "ApplyStatus")
	game.now = 108.0
	c.apply_status(a, burn, c.ctx_new(1, 0))
	before = game.economy.total_rune_income
	c.tick_statuses(a, 1.0)
	t.check(not a.alive and game.economy.total_rune_income > before, "lethal burn tick pays grafted siphon")

	game.now = 109.0
	victims = _victims(game)
	a = victims[0]
	c.apply_status(a, mark, c.ctx_new(2, 0))
	c.apply_status(a, mark, c.ctx_new(1, 0))
	t.check(a.get_all("mana_mark").size() == 2, "equal-recipe marks retain both producing owners")
	var src1: String = c.mana_node_key(1, mark.uid)
	var src2: String = c.mana_node_key(2, mark.uid)
	c.deal(a, 10, "fire", c.ctx_new(0, 0))
	t.check(game.economy.converter_load(src1, 5) > 0 and game.economy.converter_load(src2, 5) == 0, "equal mark tie uses lexical source first")
	c.deal(a, 10, "fire", c.ctx_new(0, 0))
	var load1: float = game.economy.converter_load(src1, 5)
	var load2: float = game.economy.converter_load(src2, 5)
	t.check(load1 > 0 and absf(load1 - load2) < 1e-9, "second equal mark uses other owner's budget")
	var cap5 := float(game.spec.runes.mana.grades["5"].income_cap)
	t.check(absf((load1 + load2) * cap5 - 20 * (1.0 - maxf(0.0, a.armor)) * float(mark.params.mark_pct)) < 1e-7, "equal marks convert each HP removal once")
	var sip2: Dictionary = sip.duplicate(true)
	sip2.uid = "z_other.siphon"
	game.now = 110.0
	victims = _victims(game)
	a = victims[0]
	c.apply_payload([damage, sip2, sip, sip], a, c.ctx_new(0, 0))
	c.apply_payload([damage, sip2, sip, sip], a, c.ctx_new(0, 0))
	t.check(game.economy.converter_load(c.mana_node_key(0, sip.uid), 5) > 0 and game.economy.converter_load(c.mana_node_key(0, sip2.uid), 5) > 0, "equal siphon nodes share consecutive HP removals")
	t.finish()
