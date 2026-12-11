extends RefCounted
## Player-facing i18n behavior: UI fallback, localized decimals, keyword glossary and artifact parameter binding.
const T := preload("res://ui/i18n.gd")
const RU := preload("res://ui/rune_ui.gd")
const K := preload("res://ui/keyword_text.gd")
const Artifacts := preload("res://scripts/artifacts.gd")


func run(_g, t) -> void:
	t.context = "i18n"
	var old: String = T.lang
	for lang in ["en", "tr"]:
		T.load_lang(lang)
		t.check(T.tower_name_count() >= 60 and not T.tower_name(0).is_empty(), "%s has at least 60 tower names" % lang)
		t.check(T.t("settings") != "settings" and T.t("craft") != "craft", "%s UI keys resolve" % lang)
		t.check(T.t("definitely_missing_key") == "definitely_missing_key", "%s missing key stays visible and safe" % lang)
		var decimal := RU.fmt_dec(1.25, 2)
		t.check(decimal == ("1,25" if lang == "tr" else "1.25"), "%s decimal separator" % lang)
		for id in K.glossary():
			var entry: Dictionary = K.glossary()[id][lang]
			t.check(not str(entry.get("name", "")).is_empty() and not str(entry.get("definition", "")).is_empty(), "%s keyword %s has name + definition" % [lang, id])
		for aid in Artifacts.data().get("artifacts", {}):
			var text: String = Artifacts.text(str(aid), "desc")
			t.check(not text.is_empty() and not text.contains("{"), "%s artifact %s resolves parameters" % [lang, aid])
		t.check(not T.t("structure_seraph").contains("%"), "%s Seraph text hides gambling odds" % lang)
	T.load_lang(old if old != "" else "en")
	t.finish()
