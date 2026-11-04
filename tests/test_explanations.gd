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
	t.check(not poison.is_empty() and poison.depth == 1 and poison.params.max_stacks == 5 and poison.params.dur == 4, "chosen Toxic Stack applies poison alone, 5 stacks / 4s")
	t.check(is_equal_approx(float(poison.params.dps), 2.46 * 0.72), "chosen poison power uses actual graft depth")
	var tick_only: Dictionary = g.rl.compile_recipe("ice4{ice_hit:[poison2:poison_tick]}")
	t.check(_op(tick_only, "ApplyStatus", "poison").params.max_stacks == 2, "Poison Tick selected export retains base cap 2")
	var native: Dictionary = g.rl.compile_recipe("poison2")
	t.check(_op(native, "ApplyStatus", "poison").params.max_stacks == 5 and native.ops.size() == 1, "native Poison G2 has one effective status, cap 5")
	var electric: Dictionary = g.rl.compile_recipe("electric2{chain:[ice2:chill],electric_hit:[mana2:mana_siphon]}")
	var changed: Dictionary = Towers.apply(electric, [bloom])
	t.check(_op(electric, "ChainTransfer").params.hops == 1 and _op(changed, "ChainTransfer").params.hops == 3, "updated Expanse adds two bounces to saved electric recipe")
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
		t.check(text.contains("5 stacks" if lang == "en" else "5 yığın") and not text.contains("2 stacks" if lang == "en" else "2 yığın"), "%s native summary has one effective poison cap" % lang)
		text = g.rl.rune_summary(saved_ice)
		t.check(text.contains(g.rl.ability_name("poison", "toxic_stack")) and text.contains("1.8" if lang == "en" else "1,8"), "%s compiled toxic graft summary names chosen ability and actual power" % lang)
		text = HT.passive_context(bloom, electric, g.rl)
		t.check(text.contains("1 → 3") and not text.contains(T.t("passive_no_effect")) and not text.contains("unchanged" if lang == "en" else "değişmez"), "%s Expanse previews actual extra electric bounces" % lang)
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
