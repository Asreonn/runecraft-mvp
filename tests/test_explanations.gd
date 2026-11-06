extends RefCounted
## Real compiler / passive transform regressions for concise EN/TR explanations.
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
	var bloom := {"passive": "expanse", "tier": 5}
	var saved_ice: Dictionary = g.rl.compile_recipe("ice4{ice_hit:[poison2:toxic_stack]}")
	var poison := _op(saved_ice, "ApplyStatus", "poison")
	var poison_stats: Dictionary = g.rl.grade_stats("poison", 2)
	t.check(not poison.is_empty() and poison.depth == 1 and poison.params.max_stacks == poison_stats.max_stacks and poison.params.dur == poison_stats.dur, "chosen Toxic Stack applies poison alone with authored cap/duration")
	var host_scale: float = 1.0 + float(g.rl.spec.coefficients.get("host_grade_scale", 0.0)) * maxi(0, 4 - 2)
	t.check(is_equal_approx(float(poison.params.dps), float(poison_stats.dps) * pow(float(g.rl.spec.coefficients.depth_damage), int(poison.depth)) * host_scale), "chosen poison power uses actual graft depth and host grade (BA18)")
	var tick_only: Dictionary = g.rl.compile_recipe("ice4{ice_hit:[poison2:poison_tick]}")
	var tick_cap: int = int(g.rl.spec.runes.poison.ability_by_id.poison_tick.graft_export.poison.max_stacks)
	t.check(_op(tick_only, "ApplyStatus", "poison").params.max_stacks == tick_cap, "Poison Tick selected export retains its authored base cap")
	var native: Dictionary = g.rl.compile_recipe("poison2")
	t.check(_op(native, "ApplyStatus", "poison").params.max_stacks == poison_stats.max_stacks and native.ops.size() == 1, "native Poison G2 has one effective status with authored cap")
	var electric: Dictionary = g.rl.compile_recipe("electric2{chain:[ice2:chill],electric_hit:[mana2:mana_siphon]}")
	var changed: Dictionary = Towers.apply(electric, [bloom])
	var native_hops: int = int(g.rl.grade_stats("electric", 2).chain)
	var expanded_hops: int = native_hops + int(Towers.value([bloom], "expanse", "fragments"))
	t.check(_op(electric, "ChainTransfer").params.hops == native_hops and _op(changed, "ChainTransfer").params.hops == expanded_hops, "updated Expanse adds authored bounces to saved electric recipe")
	t.check(_op(changed, "ApplyStatus", "cold").is_empty(), "Ice2 chill does not gain locked cold or death shards")
	var nested: Dictionary = g.rl.compile_recipe("fire2{burn:[electric2:chain,stone3:fragments,ice4:ice_shards]}")
	var nested_changed := Towers.apply(nested, [bloom])
	t.check(_op(nested_changed, "ChainTransfer").params.hops == _op(nested, "ChainTransfer").params.hops + 2, "nested chain count transformed")
	t.check(_op(nested_changed, "SpawnFragments").params.n == _op(nested, "SpawnFragments").params.n + 2, "nested impact fragment count transformed")
	t.check(_op(nested_changed, "ApplyStatus", "cold").params.shards == _op(nested, "ApplyStatus", "cold").params.shards + 2, "unlocked frozen-death shards transformed")
	var freeze_only: Dictionary = g.rl.compile_recipe("ice3")
	t.check(_op(Towers.apply(freeze_only, [bloom]), "ApplyStatus", "cold").params.get("shards", 0) == 0, "Expanse does not unlock missing shards on Ice3")
	var native_payload := {"ops": [{"family": "SummonHive", "params": {"native": [{"family": "ApplyStatus", "status": "cold", "shards": 3}]}, "rune": "hive", "abilities": ["beetle_bite"], "uid": "native-test", "depth": 1, "slots": {}}]}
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
		t.check(text.contains(cap_text % g.rl._f(poison_stats.max_stacks)) and (int(poison_stats.max_stacks) == tick_cap or not text.contains(cap_text % g.rl._f(tick_cap))), "%s native summary has one effective poison cap" % lang)
		text = g.rl.rune_summary(saved_ice)
		t.check(text.contains(g.rl.ability_name("poison", "toxic_stack")) and text.contains(g.rl._f(float(poison.params.dps))), "%s compiled toxic graft summary names chosen ability and actual power" % lang)
		text = HT.passive_context(bloom, electric, g.rl)
		t.check(text.contains("%d → %d" % [native_hops, expanded_hops]) and not text.contains(T.t("passive_no_effect")) and not text.contains("unchanged" if lang == "en" else "değişmez"), "%s Expanse previews actual extra electric bounces" % lang)
		t.check(HT.passive_context(bloom, electric, g.rl, [bloom]) == text, "%s equipped context avoids applying passive twice" % lang)
		t.check(HT.passive_context(bloom.duplicate(true), electric, g.rl, [bloom]).contains(T.t("passive_context_same")), "%s distinct equal inventory copy has no extra benefit" % lang)
		text = HT.passive_context({"passive": "expanse", "tier": 3}, electric, g.rl, [bloom])
		t.check(text.contains(T.t("passive_context_same")), "%s lower duplicate reports no extra benefit" % lang)
		text = HT.passive_context(bloom, g.rl.compile_recipe("ice2"), g.rl)
		t.check(text.contains(T.t("passive_context_none_area")), "%s locked shards do not pretend to benefit" % lang)
		text = HT.passive_context(bloom, g.rl.compile_recipe("water5"), g.rl)
		t.check(text.contains("0.9" if lang == "en" else "0,9"), "%s radius delta uses localized numbers" % lang)
		text = HT.passive_context(bloom, native_payload, g.rl)
		t.check(text.contains("3 → 5") and text.contains(T.t("passive_field_shards")), "%s native payload changes are explained" % lang)
		text = HT.passive_context(bloom, nested, g.rl)
		t.check(text.contains(T.t("passive_field_shards")) and text.contains(T.t("passive_field_fragments")), "%s nested effect families stay distinct" % lang)
	g.rl.set_locale("res://scripts/locale/%s.json" % old_lang)
	T.load_lang(old_lang)
	t.finish()
