extends RefCounted
## The rendered runners use these exact fixtures. Geometry/input is also checked without a GPU.
const Scenarios := preload("res://tests/fixtures/visual_scenarios.gd")
const World := preload("res://tests/fixtures/visual_world.gd")
const T := preload("res://ui/i18n.gd")

func run(g, t) -> void:
	var language: String = T.lang
	for lang: String in ["en", "tr"]:
		g = await t.fresh_game()
		T.load_lang(lang)
		t.context = "visual_coverage/" + lang
		await Scenarios.inspectors(g, t)
		await Scenarios.decisions(g, t)
	g = await t.fresh_game()
	t.context = "visual_coverage/world"
	await World.captures(g, t, Callable())
	T.load_lang(language)
	t.finish()
