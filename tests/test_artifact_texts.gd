extends RefCounted
## Verifies that all sacred artifact descriptions exist in English and Turkish,
## all placeholders match parameters or percentage conversions, and all descriptions
## resolve cleanly without residual placeholder braces.

const T := preload("res://ui/i18n.gd")
const SpecEffects := preload("res://scripts/meta/spec_effects.gd")
const Artifacts := preload("res://scripts/artifacts.gd")


func run(_g, t) -> void:
	t.context = "artifact_texts"
	var old_lang: String = T.lang
	var catalog: Dictionary = Artifacts.data().get("artifacts", {})
	t.check(not catalog.is_empty(), "artifact catalog loaded")

	var sorted_ids: Array = catalog.keys()
	sorted_ids.sort()

	var en_placeholders := {}
	var placeholder_pattern := RegEx.create_from_string("\\{([^{}]+)\\}")
	for lang in ["en", "tr"]:
		T.load_lang(lang)
		T.lang = lang

		for id in sorted_ids:
			var name := Artifacts.text(id, "name")
			var card := Artifacts.card_text(id)
			t.check(not name.is_empty() and name != id, "%s %s has a localized name" % [lang, id])
			t.check(card.length() <= 70 and not card.contains("\n"), "%s %s short text fits on a single line" % [lang, id], card)
			var params: Dictionary = catalog[id].get("params", {})
			if catalog[id].has("grants_effect"):
				params = SpecEffects.params_of_effect(str(catalog[id].grants_effect))
			var valid_keys: Array[String] = []
			for pk in params.keys():
				if params[pk] is float or params[pk] is int:
					valid_keys.append(str(pk))
					valid_keys.append(str(pk) + "_pct")
			for suffix in ["desc", "short"]:
				var key := "artifact_%s_%s" % [id, suffix]
				t.check(T.has(key), "%s %s exists" % [lang, key])
				var raw := str(T._ui.get(key, ""))
				var placeholders: Array = placeholder_pattern.search_all(raw).map(func(pattern): return pattern.get_string(1))
				placeholders.sort()
				for ph in placeholders:
					t.check(ph in valid_keys, "%s %s placeholder {%s} is numeric" % [lang, key, ph])
				if lang == "en":
					en_placeholders[key] = placeholders
				else:
					t.check(placeholders == en_placeholders[key], "%s uses the same placeholders in English and Turkish" % key)
				var resolved := Artifacts.text(id, suffix)
				t.check(not resolved.is_empty() and resolved != id and not resolved.contains("{") and not resolved.contains("}"),
					"%s %s resolves" % [lang, key])
		var chalice: Dictionary = catalog.C04.params
		var boss_stones: int = int(chalice.boss_stones)
		chalice.boss_stones = 17
		for suffix in ["desc", "short"]:
			var chalice_key: String = "artifact_C04_" + str(suffix)
			t.check(T.t(chalice_key).contains("17") and Artifacts.text("C04", suffix).contains("17"),
				"%s %s follows the live artifact catalog" % [lang, chalice_key])
		chalice.boss_stones = boss_stones
		t.check(str(T._ui.get("artifact_XUC07_desc", "")).contains("{range_tiles}") and
			Artifacts.text("XUC07", "desc").contains("1.5" if lang == "en" else "1,5"),
			"%s Second Target specifies its redirect radius" % lang)
		t.check(Artifacts.text("C02", "desc").contains(T.t("merchant_artifact_keeper")),
			"%s Trader’s Seal excludes the Artifact Keeper" % lang)
		t.check(Artifacts.text("C03", "desc").contains("when you built the tower" if lang == "en" else "kuleyi kurarken"),
			"%s Founding Hammer requires holding it at construction" % lang)
		t.check(Artifacts.text("R01", "desc").to_lower().contains("while you hold this relic" if lang == "en" else "eser elindeyken"),
			"%s Graft Ledger counts bosses defeated while held" % lang)

	T.load_lang(old_lang if not old_lang.is_empty() else "en")
	T.lang = old_lang if not old_lang.is_empty() else "en"
	t.finish()
