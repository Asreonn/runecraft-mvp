extends RefCounted
## Verifies that all sacred artifact descriptions exist in English and Turkish,
## all placeholders match parameters or percentage conversions, and all descriptions
## resolve cleanly without residual placeholder braces.

const T := preload("res://ui/i18n.gd")
const Artifacts := preload("res://scripts/artifacts.gd")


func run(_g, t) -> void:
	t.context = "artifact_texts"
	var old_lang: String = T.lang
	var catalog: Dictionary = Artifacts.data().get("artifacts", {})
	t.check(not catalog.is_empty(), "artifact catalog loaded")

	var sorted_ids: Array = catalog.keys()
	sorted_ids.sort()

	for lang in ["en", "tr"]:
		T.load_lang(lang)
		T.lang = lang

		for id in sorted_ids:
			var desc_key := "artifact_%s_desc" % id
			t.check(T.has(desc_key), "%s %s desc key exists" % [lang, id])

			var raw_desc: String = str(T._ui.get(desc_key, ""))
			if raw_desc.is_empty():
				var file_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/locale/%s.json" % lang))
				if file_data is Dictionary and file_data.get("ui") is Dictionary:
					raw_desc = str(file_data.ui.get(desc_key, ""))

			var params: Dictionary = catalog[id].get("params", {})
			var valid_keys := []
			for pk in params.keys():
				valid_keys.append(str(pk))
				valid_keys.append(str(pk) + "_pct")

			var cursor := 0
			var placeholders: Array[String] = []
			while true:
				var open_pos := raw_desc.find("{", cursor)
				if open_pos == -1:
					break
				var close_pos := raw_desc.find("}", open_pos)
				if close_pos == -1:
					break
				var placeholder := raw_desc.substr(open_pos + 1, close_pos - open_pos - 1)
				placeholders.append(placeholder)
				cursor = close_pos + 1

			for ph in placeholders:
				t.check(ph in valid_keys, "%s %s placeholder {%s} valid" % [lang, id, ph])

			var resolved := Artifacts.text(id, "desc")
			t.check(not resolved.contains("{"), "%s %s resolved text contains no {" % [lang, id])
			t.check(not resolved.is_empty() and resolved != id, "%s %s resolved text valid" % [lang, id])

	T.load_lang(old_lang if not old_lang.is_empty() else "en")
	T.lang = old_lang if not old_lang.is_empty() else "en"
	t.finish()
