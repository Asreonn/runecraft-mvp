extends RefCounted
## Real compiler regressions for concise EN/TR explanations.
## VN3-2b: the passive transform previews (Towers.apply / passive_context) went with the passive system;
const Towers := preload("res://scripts/towers.gd")
const HT := preload("res://ui/hud_towers.gd")
const T := preload("res://ui/i18n.gd")


func _op(compiled: Dictionary, family: String, status: String = "") -> Dictionary:
	for op in Towers.walk(compiled.get("ops", [])):
		if op.family == family and (status.is_empty() or op.params.get("status", "") == status):
			return op
	return {}


func run(g, t) -> void:
	t.context = "explanations/compiled-results"
	var old_lang: String = g.rl.locale_id
	# vNext: Toxic Stacks TRANSFORMS a host status; Ice has no DoT on its hit, so the adapter is a stacking imprint.
	var saved_ice: Dictionary = g.rl.compile_recipe("ice4{ice_hit:[poison2:toxic_stack]}")
	var imprint := _op(saved_ice, "ApplyStatus", "imprint")
	t.check(not imprint.is_empty() and imprint.depth == 1 and int(imprint.params.extra_max_stacks) == 2 and is_equal_approx(float(imprint.params.accel), 0.85) and _op(saved_ice, "ApplyStatus", "poison").is_empty(), "vNext: chosen Toxic Stacks makes a stacking imprint, never a poison")
	var poison_stats: Dictionary = g.rl.grade_stats("poison", 2)
	var on_burn: Dictionary = g.rl.compile_recipe("fire2{burn:[poison2:toxic_stack]}")
	t.check(int(_op(on_burn, "ApplyStatus", "burn").params.extra_max_stacks) == 2, "vNext: on a burn it stacks the burn itself")
	var tick_only: Dictionary = g.rl.compile_recipe("ice4{ice_hit:[poison2:poison_tick]}")
	t.check(_op(tick_only, "ApplyStatus", "poison").params.max_stacks == poison_stats.max_stacks, "Poison Tick graft carries its donor grade's stack cap")
	var native: Dictionary = g.rl.compile_recipe("poison2")
	t.check(_op(native, "ApplyStatus", "poison").params.max_stacks == poison_stats.max_stacks and native.ops.size() == 1, "native Poison G2 has one effective status with authored cap")
	var electric: Dictionary = g.rl.compile_recipe("electric2{chain:[ice2:chill],electric_hit:[mana2:mana_siphon]}")
	t.check(_op(electric, "ChainTransfer").params.hops == int(g.rl.grade_stats("electric", 2).chain), "chain hop count comes from the compiler alone")
	t.check(_op(electric, "ApplyStatus", "cold").is_empty(), "Ice2 chill does not gain locked cold or death shards")
	var nested: Dictionary = g.rl.compile_recipe("fire2{burn:[electric2:chain,stone3:fragments,ice4:ice_shards]}")
	t.check(_op(nested, "ChainTransfer").params.hops == _op(electric, "ChainTransfer").params.hops, "nested chain count is the authored value")
	for lang in ["en", "tr"]:
		g.rl.set_locale("res://scripts/locale/%s.json" % lang)
		T.load_lang(lang)
		for rid in g.rl.spec.runes:
			for ability in g.rl.spec.runes[rid].abilities:
				for grade in range(int(ability.grade), 6):
					var concise: String = g.rl.ability_short(rid, ability.id, grade)
					var full: String = g.rl.ability_desc(rid, ability.id, grade)
					t.check(not concise.contains("?") and not concise.contains("{") and not full.contains("?"), "%s/%s/%s/G%d short and reference resolve" % [lang, rid, ability.id, grade])
		var text: String = g.rl.rune_summary(native)
		var cap_text := "%s stacks" if lang == "en" else "%s yığın"
		t.check(text.contains(cap_text % g.rl._f(poison_stats.max_stacks)), "%s native summary has one effective poison cap" % lang)
		text = g.rl.rune_summary(saved_ice)
		t.check(text.contains(g.rl.ability_name("poison", "toxic_stack")) and text.contains("3"), "%s compiled toxic graft summary names the chosen ability and the stack cap it sets" % lang)
	g.rl.set_locale("res://scripts/locale/%s.json" % old_lang)
	T.load_lang(old_lang)
	t.finish()
