extends RefCounted
const T = preload("res://ui/i18n.gd")
func run(g, t) -> void:
	t.context = "descriptions-current"
	var old: String = g.rl.locale_id
	for lang in ["en", "tr"]:
		g.rl.set_locale("res://scripts/locale/%s.json" % lang)
		T.load_lang(lang)
		for rid in g.spec.runes:
			for ab in g.spec.runes[rid].abilities:
				for grade in range(int(ab.grade), 6):
					var text: String = g.rl.ability_desc(rid, ab.id, grade)
					t.check(not text.contains("?") and not text.contains("{"), "%s %s/%s G%d resolves" % [lang, rid, ab.id, grade])
		for grade in range(3, 6):
			var stats: Dictionary = g.rl.grade_stats("ice", grade)
			var text: String = g.rl.ability_desc("ice", "freeze", grade)
			t.check(text.contains(g.rl._f(stats.cold_threshold)) and text.contains(g.rl._f(stats.freeze)) and text.contains(g.rl._f(g.spec.statuses.cold.reapply_immunity_s)), "%s ice G%d uses running thresholds, duration and immunity" % [lang, grade])
		var donor := {"rune": "fire", "grade": 3, "grafts": {}}
		var c: Dictionary = g.rl.compile_recipe("ice3{freeze:[fire3:fire_trail]}")
		# vNext: the chooser previews the exact resulting recipe (host binding + trigger pressure), picked mechanic only.
		var preview: String = g.rl.picked_export_preview(donor, "fire_trail", "threshold", g.rl.parse("ice3"), "freeze")
		for op in g.rl.walk(c.ops):
			if int(op.depth) == 1:
				t.check(preview.contains(g.rl.op_text(op)), "%s preview is the actual compiled picked field" % lang)
		t.check(preview.contains("while it walks" if lang == "en" else "yürüdükçe") and preview.contains("frozen" if lang == "en" else "donmuşken"), "%s picked trail follows walking and frozen target" % lang)
		t.check(preview.contains("no limit" if lang == "en" else "sınırı yok"), "%s vNext: no field cooldown or cap" % lang)
		var before: Dictionary = g.rl.to_json(c)
		g.rl.describe(c); g.rl.rune_summary(c)
		t.check(before == g.rl.to_json(c), "%s text leaves mechanics unchanged" % lang)
	g.rl.set_locale("res://scripts/locale/%s.json" % old)
	T.load_lang(old)
	t.finish()
