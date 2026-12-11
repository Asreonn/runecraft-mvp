extends RefCounted
## EN/TR locale contract: identical key schema, identical named placeholders, and every rune ability resolves at every open grade.
const T := preload("res://ui/i18n.gd")


func _flat(d: Dictionary, prefix := "") -> Dictionary:
	var out := {}
	for key in d:
		var path := prefix + "." + str(key) if prefix != "" else str(key)
		var value: Variant = d[key]
		if value is Dictionary:
			out.merge(_flat(value, path), true)
		else:
			out[path] = value
	return out


func _fields(text: String) -> Array[String]:
	var out: Array[String] = []
	var re := RegEx.new()
	re.compile("\\{([^{}]+)\\}")
	for m in re.search_all(text):
		out.append(m.get_string(1))
	out.sort()
	return out


func run(g, t) -> void:
	t.context = "locale"
	var old: String = g.rl.locale_id
	var tables := {}
	for lang in ["en", "tr"]:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/locale/%s.json" % lang))
		t.check(parsed is Dictionary, "%s locale JSON parses" % lang)
		if not parsed is Dictionary:
			continue
		tables[lang] = _flat(parsed)
		t.check(g.rl.set_locale("res://scripts/locale/%s.json" % lang) == OK, "%s rune locale schema validates" % lang)
		T.load_lang(lang)
		for rid in g.spec.runes:
			for ability in g.spec.runes[rid].abilities:
				for grade in range(int(ability.grade), 6):
					var full: String = g.rl.ability_desc(rid, ability.id, grade)
					var short: String = g.rl.ability_short(rid, ability.id, grade)
					t.check(not full.contains("?") and not full.contains("{") and not short.contains("?") and not short.contains("{"),
						"%s %s/%s G%d resolves" % [lang, rid, ability.id, grade])
	if tables.has("en") and tables.has("tr"):
		t.check(tables.en.keys() == tables.tr.keys(), "EN/TR have exactly the same locale keys")
		for key in tables.en:
			if tables.tr.has(key):
				t.check(_fields(str(tables.en[key])) == _fields(str(tables.tr[key])), "%s placeholders match" % key)
	g.rl.set_locale("res://scripts/locale/%s.json" % old)
	T.load_lang(old)
	t.finish()
