extends RefCounted
## Code-generated rune descriptions bind every displayed number to the compiled op parameter.
const Describe := preload("res://scripts/rune_describe.gd")


func _op(family: String, params: Dictionary) -> Dictionary:
	return {"family": family, "params": params, "rune": "fire", "grade": 3, "depth": 0, "abilities": [], "slots": {}, "verb": ""}


func run(g, t) -> void:
	t.context = "describe"
	var old: String = g.rl.locale_id
	for lang in ["en", "tr"]:
		g.rl.set_locale("res://scripts/locale/%s.json" % lang)
		var cases := [
			[_op("ApplyStatus", {"status": "blind", "dur": 2.0, "pct": 0.3, "support_down": 0.15, "control_resist_down": 0.2, "slow_pct": 0.05}), "20"],
			[_op("ApplyStatus", {"status": "wet", "dur": 3.0, "control_resist_down": 0.2}), "20"],
			[_op("ApplyStatus", {"status": "imprint", "dur": 3.0, "element": "fire", "amp": 0.08}), "8"],
			[_op("ApplyStatus", {"status": "burn", "dps": 6.5, "dur": 4.5, "max_stacks": 1, "trail_dps": 2.0, "trail_dur": 4.0}), "4"],
			[_op("ApplyStatus", {"status": "cold", "threshold": 2, "freeze": 1.7}), "0,4" if lang == "tr" else "0.4"],
			[_op("ApplyStatus", {"status": "poison", "dps": 14.0, "dur": 5.5, "max_stacks": 5, "contagion_n": 2}), "2"],
			[_op("ApplyStatus", {"status": "mana_mark", "dur": 4.0, "mark_pct": 0.1, "r": 1.0, "crystal_chance": 0.2}), "20"],
			[_op("Volley", {"n": 2, "frac": 0.65}), "65"],
			[_op("Relay", {"frac": 0.75}), "75"],
			[_op("Intercept", {"r": 0.8, "dur": 2.5, "hold_dur": 0.4}), "0,4" if lang == "tr" else "0.4"],
			[_op("Guard", {"pct": 0.1, "dur": 3.0}), "10"]
		]
		for case in cases:
			var text: String = Describe.op_text(g.rl, case[0])
			t.check(not text.contains("?") and not text.contains("{") and text.contains(str(case[1])), "%s %s binds real parameters" % [lang, case[0].family], text)
		var compiled: Dictionary = g.rl.compile_recipe("fire3{burn:[ice2:chill]}")
		var before: Dictionary = g.rl.to_json(compiled)
		g.rl.describe(compiled)
		g.rl.rune_summary(compiled)
		g.rl.ability_story(compiled, "burn")
		t.check(before == g.rl.to_json(compiled), "%s description APIs do not mutate mechanics" % lang)
		var player_build := "electric5{chain:[fire5:ember_splash{ember_splash:[meteor4:meteor_strike]}],overload:[ice4:freeze],fork_arc:[poison5:poison_tick]}"
		var chain: String = g.rl.ability_story(player_build, "chain")
		var lines := chain.split("\n")
		var inherited: String = g.rl._t("graft_host_element", {"element": g.rl.element_name("electric")})
		t.check(lines.size() == 2 and lines[0].contains(inherited), "%s Ember Splash explains the inherited Electric element" % lang, chain)
		# 30 Nov (user: clear, no wall of text): depth is shown by indentation only, and the host line already
		# states the power it passes on, so the nested line names its trigger, source and effect.
		t.check(lines.size() == 2 and lines[1].begins_with("        ↳ ") and lines[1].contains(g.rl.ability_name("meteor", "meteor_strike"))
			and not lines[1].contains(g.rl._t("graft_level", {"level": 3})) and lines[1].length() < 520,
			"%s the level-three Meteor is indented and stays one compact line" % lang, chain)
		var poison: String = g.rl.ability_story(player_build, "fork_arc")
		t.check(poison.contains(g.rl._t("story_target_Fork")) and poison.contains(g.rl._t("graft_native_element",
			{"element": g.rl.element_name("poison")})), "%s side arc applies the donor’s native Poison attack" % lang, poison)
		var status: String = g.rl.ability_story("fire3{fire_hit:[ice2:chill]}", "fire_hit")
		t.check(status.contains("↳") and not status.contains(g.rl._t("graft_status_family", {"status": g.rl.status_name("slow").capitalize()})),
			"%s a grafted status is described by its own effect, without a family sentence" % lang, status)
		var summon: String = g.rl.ability_story("meteor5{meteor_shower:[volcano1:lava_blob]}", "meteor_shower")
		t.check(summon.contains(g.rl._t("graft_summon")) and summon.contains(g.rl._t("graft_native_element",
			{"element": g.rl.element_name("lava")})), "%s a native mini summon keeps its donor payload" % lang, summon)
		var spread: String = g.rl.ability_story("fire5{burn:[electric5:chain]}", "burn")
		t.check(spread.contains(g.rl._t("op_chain_status", {"hops": "5", "status": g.rl.status_name("burn")})),
			"%s chain on Burn copies the host status" % lang, spread)
		var progression: String = g.rl.describe("fire3")
		for a in g.rl.spec.runes.fire.abilities:
			var prefix := "G%d · %s" % [int(a.grade), g.rl.ability_name("fire", a.id)]
			t.check(progression.split("\n").size() > 5 and progression.contains(prefix),
				"%s each grade has its own unlock line (%s)" % [lang, prefix])
	g.rl.set_locale("res://scripts/locale/%s.json" % old)
	t.finish()
