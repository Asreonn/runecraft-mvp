extends RefCounted
## Reviewed text contracts exercise the real compiler, save JSON and the real UI model.
const T := preload("res://ui/i18n.gd")
const RV := preload("res://ui/rune_view.gd")

func plain(text: String) -> String:
	return RegEx.create_from_string("\\[[^]]*\\]").sub(text, "", true)

func _collect(n: Dictionary, rl, carriers: Dictionary) -> void:
	for id in n.grafts:
		if n.has("pick") and id != n.pick:
			continue
		carriers[rl.spec.runes[n.rune].ability_by_id[id].carrier] = true
		for kid in n.grafts[id]:
			_collect(kid, rl, carriers)

func _find(n: Dictionary, recipe: String, rl) -> Dictionary:
	if rl.canonical(n.node) == recipe:
		return n
	for kid in n.kids:
		var found := _find(kid, recipe, rl) if kid.kind == "rune" else {}
		if not found.is_empty():
			return found
		if kid.kind == "ability":
			for donor in kid.kids:
				found = _find(donor, recipe, rl)
				if not found.is_empty():
					return found
	return {}

func run(g, t) -> void:
	t.context = "craft-explain/golden"
	var old_lang: String = g.rl.locale_id
	var recipes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/craft_explain/recipes.json"))
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/craft_explain/golden.json"))
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/craft_explain/player-tower.json"))
	var families: Dictionary = {}
	var carriers: Dictionary = {}
	var runes: Dictionary = {}
	var before: Dictionary = g.rl.to_json(g.rl.compile_recipe(saved))
	for lang in ["en", "tr"]:
		g.rl.set_locale("res://scripts/locale/%s.json" % lang)
		T.load_lang(lang)
		for recipe in recipes + ["player_tower"]:
			var node: Dictionary = saved if recipe == "player_tower" else g.rl.parse(recipe)
			var compiled: Dictionary = g.rl.compile_recipe(node)
			t.check(not compiled.has("error"), "%s recipe compiles: %s" % [lang, recipe])
			if compiled.has("error"):
				continue
			var actual: String = g.rl.rune_summary(compiled)
			t.check(actual == expected[lang][recipe], "%s reviewed golden: %s" % [lang, recipe], actual)
			t.check(actual.split("\n").size() <= 4 and not actual.contains("?") and not actual.contains("G4.0"), "%s summary stays compact and resolved" % recipe)
			t.check(not actual.contains("off-carrier") and not actual.contains("taşıyıcı dışı"), "%s no carrier jargon" % recipe)
			var description: String = g.rl.describe(compiled)
			t.check(RegEx.create_from_string("G[1-5]\\.0").search(description) == null, "%s full description has integer grades" % recipe)
			for op in g.rl.walk(compiled.ops):
				families[op.family] = true
				runes[op.rune] = true
			_collect(node, g.rl, carriers)
		# The actual JSON save uses float grades, unlike parser-only fixtures.
		var model: Dictionary = RV.build(g, saved)
		var caption := plain(RV.describe(g, model))
		var hover := plain(g.hud.tip_for(saved))
		t.check(caption.contains(g.rl.rune_summary(saved)) and hover.contains(g.rl.rune_summary(saved)), "%s inspector and inventory/tower tooltip share the compiled story" % lang)
		t.check(not caption.contains("G4.0") and not hover.contains("G4.0"), "%s JSON grades stay integers on UI surfaces" % lang)
		var branch: String = g.rl.ability_story(saved, "overload")
		var frag := _find(model, "meteor3:meteor_fragments{meteor_fragments:[electric2:chain{chain:[ice2:chill]}]}", g.rl)
		t.check(not frag.is_empty(), "%s saved fragment node is inspectable" % lang)
		if not frag.is_empty():
			var donor_text := plain(RV.describe(g, frag))
			t.check(donor_text.contains("18%" if lang == "en" else "%18") and not donor_text.contains("50%" if lang == "en" else "%50"), "%s graft detail has only the actual fragment share" % lang)
			var ab: Dictionary = frag.kids[0]
			var ability_text := plain(RV.describe(g, ab))
			t.check(not ability_text.contains("50%" if lang == "en" else "%50"), "%s nested ability detail never reintroduces native fragment share" % lang)
		t.check(branch.contains("15.4%" if lang == "en" else "%15,4") and branch.contains("1.8" if lang == "en" else "1,8") and branch.contains("No Freeze" if lang == "en" else "Donma yok"), "%s saved branch explicitly slows, does not freeze" % lang)
		t.check(branch.contains("not called" if lang == "en" else "çağrılmaz") and branch.contains("2 s" if lang == "en" else "2 sn"), "%s chosen fragments exclude meteor and expose cooldown" % lang)
		g.craft.base = saved
		g.craft.pending = {}
		g.hud.table.rebuild()
		var tip := plain(g.hud.table._slot_tip(g.rl.spec.runes.electric.ability_by_id.overload, false))
		t.check(tip.contains(branch), "%s craft hover narrates the actual branch" % lang)
		t.check(g.hud.table.status.tooltip_text.contains(g.rl.rune_summary(saved)), "%s craft status offers the same result" % lang)
		# Threshold numbers come from transformed ops, not an authored ability template.
		var transformed: Dictionary = g.rl.compile_recipe(saved)
		for op in transformed.ops:
			if op.family == "ApplyStatus" and op.params.status == "charge":
				op.params.max = 7
		t.check(g.rl.ability_story(transformed, "overload").contains("7"), "%s story follows a changed compiled threshold" % lang)
		# Future field enter/exit carriers already have generic language (no new shipped ability).
		var field_ability: Dictionary = g.rl.spec.runes.fire.ability_by_id.fire_trail
		var original: String = field_ability.carrier
		for carrier in ["field_enter", "field_exit"]:
			field_ability.carrier = carrier
			var custom: Dictionary = g.rl.compile_recipe("ice3{freeze:[fire3:fire_trail{fire_trail:[water3:push]}]}")
			var text: String = g.rl.rune_summary(custom)
			t.check(text.contains(g.rl.slot_trigger("fire", "fire_trail")) and not text.contains("?"), "%s %s future authored field event is explained" % [lang, carrier])
			carriers[carrier] = true
		field_ability.carrier = original
	for rid in g.rl.spec.runes:
		t.check(runes.has(rid), "goldens cover rune " + rid)
	for carrier in g.rl.spec.carriers:
		t.check(carriers.has(carrier), "goldens and authored fixture cover carrier " + carrier)
	for rid in g.rl.spec.runes:
		for op in g.rl.spec.runes[rid].ops.values():
			t.check(families.has(op.family), "goldens cover shipped family " + op.family)
	t.check(g.rl.to_json(g.rl.compile_recipe(saved)) == before, "presentation does not mutate compiled mechanics or saved rune")
	g.craft.base = null
	g.hud.table.rebuild()
	g.rl.set_locale("res://scripts/locale/%s.json" % old_lang)
	T.load_lang(old_lang)
	t.finish()
