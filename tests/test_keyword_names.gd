extends RefCounted
const K := preload("res://ui/keyword_text.gd")
const T := preload("res://ui/i18n.gd")

func run(g, t) -> void:
	t.context = "keywords/alias-titles-and-nested-links"
	var old_lang: String = T.lang
	for lang in ["en", "tr"]:
		T.load_lang(lang)
		for id in K.glossary():
			var entry: Dictionary = K.glossary()[id][lang]
			for alias in entry.aliases:
				var source := str(alias)
				var formatted := K.format(source, lang)
				var meta := "kw:%s" % id if K._fold(source, lang) == K._fold(str(entry.name), lang) else "kw:%s|%s" % [id, source.uri_encode()]
				t.check(formatted.contains("[url=%s]" % meta), "%s/%s alias %s retains its displayed spelling" % [lang, id, source])
				var definition := K.definition("%s|%s" % [id, source])
				var expected_title := K.format("[b]%s[/b]\n" % source, lang)
				t.check(definition.begins_with(expected_title), "%s/%s alias %s is the tooltip title" % [lang, id, source])
				var body := definition.substr(definition.find("\n") + 1)
				t.check(body.contains("[url=kw:"), "%s/%s definition body contains linked terms" % [lang, id])
	T.load_lang("en")
	var nested_definition := K.definition("cold")
	t.check(nested_definition.count("[url=kw:") >= 3, "definition sentence terms open nested keyword tips")
	t.check(K.definition("chain|Sekme").begins_with(K.format("[b]Sekme[/b]\n", "en")), "canonical kw:id and alias-qualified titles stay compatible")
	t.check(K.definition("").is_empty() and K.definition("unknown").is_empty(), "unknown and empty keyword IDs are safe")
	T.load_lang(old_lang if old_lang in ["en", "tr"] else "en")
	t.finish()
