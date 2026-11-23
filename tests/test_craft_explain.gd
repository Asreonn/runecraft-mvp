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

func _effect(item: Dictionary, family: String, status := "") -> Dictionary:
	for op in item.by_path.get(item.path, []):
		if op.family == family and (status == "" or op.params.get("status", "") == status):
			return op
	return {}

func _share(rl, value: float, lang: String) -> String:
	return ("%s%%" if lang == "en" else "%%%s") % rl._pct(value)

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
			var fragment_op := _effect(frag, "SpawnFragments")
			var native_fragment: Dictionary = g.rl.walk(g.rl.compile_recipe("meteor3").ops).filter(func(op): return op.family == "SpawnFragments")[0]
			# vNext: the shown share is the fraction x the node's pressure multiplier (one normalization, compiled)
			var actual_share := _share(g.rl, float(fragment_op.params.frac) * float(fragment_op.params.get("scale", 1.0)), lang)
			var native_share := _share(g.rl, float(native_fragment.params.frac), lang)
			var donor_text := plain(RV.describe(g, frag))
			t.check(donor_text.contains(actual_share) and (actual_share == native_share or not donor_text.contains(native_share)), "%s graft detail has only the actual fragment share" % lang)
			var ab: Dictionary = frag.kids[0]
			var ability_text := plain(RV.describe(g, ab))
			t.check(ability_text.contains(actual_share) and (actual_share == native_share or not ability_text.contains(native_share)), "%s nested ability detail keeps actual fragment share" % lang)
			var chill := _find(frag, "ice2:chill", g.rl)
			var slow := _effect(chill, "ApplyStatus", "slow")
			t.check(branch.contains(g.rl.op_text(slow)) and branch.contains(("No %s" if lang == "en" else "%s yok") % g.rl.ability_name("ice", "freeze")), "%s saved branch explicitly slows by actual amount/duration, does not freeze" % lang)
			# vNext: no carrier cooldown exists any more; the branch states its trigger pressure instead.
			t.check(branch.contains("not included" if lang == "en" else "dahil değil") and branch.contains("6 s" if lang == "en" else "6 sn"), "%s chosen fragments exclude meteor and expose the trigger pressure" % lang)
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
