extends RefCounted
## The Altar changes power once, leaves costs/activation intact, and keeps rune identity through stores/saves.

func _damage_check(a: Dictionary, b: Dictionary, cfg: Dictionary, t, label: String) -> void:
	for key in a:
		if key in cfg.damage_params and (a[key] is int or a[key] is float):
			t.check(is_equal_approx(float(b[key]), float(a[key]) * float(cfg.multiplier)), label + "/" + key)
		elif key == "native":
			for i in a[key].size():
				_damage_check(a[key][i], b[key][i], cfg, t, label + "/native")


func run(g, t) -> void:
	t.context = "altar-blessing"
	var rl = g.rl
	var cfg: Dictionary = rl.blessing
	var recipe := "fire3{burn:[electric3{chain:[ice3]}]}"
	var n: Dictionary = rl.parse(recipe)
	var original: Dictionary = rl.compile_recipe(n.duplicate(true))
	t.check(rl.bless(n), "first blessing succeeds")
	t.check(not rl.bless(n), "second blessing cannot stack")
	t.check(rl.canonical(rl.parse(rl.canonical(n))) == rl.canonical(n), "canonical blessing marker round trip")
	t.check(rl.cost(n) == rl.cost(recipe), "Altar leaves all ingredient and graft costs unchanged")
	var blessed: Dictionary = rl.compile_recipe(n)
	var aa: Array = rl.walk(original.ops)
	var bb: Array = rl.walk(blessed.ops)
	for i in aa.size():
		_damage_check(aa[i].params, bb[i].params, cfg, t, aa[i].uid)
		for key in aa[i].params:
			if key not in cfg.damage_params and key not in cfg.main_effect_params and key != "native":
				t.check(aa[i].params[key] == bb[i].params[key], "activation unchanged " + aa[i].uid + "/" + key)
	var nested: Dictionary = rl.compile_recipe("fire3!{burn:[electric3!{chain:[ice3!]}]}")
	t.check(rl.to_json(blessed).ops == rl.to_json(nested).ops, "blessed ancestors and descendants multiply once")
	for rid in g.spec.runes:
		for grade in range(1, 6):
			var text: String = "%s%d" % [rid, grade]
			t.check(rl.cost(text) == rl.cost(text + "!"), "cost unchanged " + text)
	# A blessed identity must survive a grade combine, table transfer, socket and actual serializer.
	g.inventory.fill(null)
	g.inventory[0] = rl.parse("fire1!")
	g.inventory[1] = rl.parse("fire1")
	g.mana = 100000.0
	t.check(g.store.combine(0, 1) and g.inventory[0].get("blessed", false), "combine preserves one blessing")
	t.check(g.store.set_base(0) and g.craft.base.get("blessed", false), "craft base preserves blessing")
	t.check(g.store.clear_table(), "craft return succeeds")
	var idx: int = -1
	for i in g.inventory.size():
		if g.inventory[i] != null:
			idx = i
	var tower = t.build(g)
	t.check(tower != null and g.store.socket(tower, idx), "blessed rune sockets")
	if tower != null:
		t.check(tower.rune.get("blessed", false), "socket keeps marker")
		var before: Dictionary = rl.to_json(rl.compile_recipe(tower.rune))
		tower.refresh_program()
		t.check(before == rl.to_json(rl.compile_recipe(tower.rune)), "recompilation does not multiply again")
		var raw: Dictionary = g.serialize()
		var loaded = await t.fresh_game()
		t.check(loaded.restore(raw), "blessed save restores")
		var restored := false
		for item in loaded.store.all_items():
			if item.get("blessed", false):
				restored = true
		t.check(restored, "save load keeps blessing identity")
	t.finish()
