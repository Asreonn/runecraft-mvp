extends RefCounted
## Stage E retargets C02/C03/C04/S05 and two curses on roads_v1 (Model A): their texts must describe that effect
## (C1 review of Neon's Stage E, finding 14), and the curse numbers come from data, not code literals.

const Art := preload("res://scripts/artifacts.gd")
const T = preload("res://ui/i18n.gd")


func run(_game, t) -> void:
	var classic = await t.fresh_game()
	for id in ["C02", "C03", "C04", "S05"]:
		t.check(Art.text(id, "desc") == T.t("artifact_%s_desc" % id, _vals(id)), "%s classic wording off roads" % id)
	var game = await t.fresh_director()
	for id in ["C02", "C03", "C04", "S05"]:
		t.check(Art.text(id, "desc") == T.t("artifact_%s_desc_roads" % id, _vals(id)), "%s roads wording on roads_v1" % id)
	t.check(Art.text("C02", "desc").contains("20"), "C02 roads text shows the 20% traveling discount")
	var curses: Dictionary = preload("res://scripts/structures.gd").data().curses
	t.check(game.structures.curse_effect("dry_spring").contains("30"), "Dry Spring roads effect −30% wave clear mana")
	t.check(game.structures.curse_effect("short_fuse").contains("10"), "Short Fuse roads effect +10% enemy speed")
	var base: float = game.wave_clear_reward(3)
	game.structure_run.curses.append("dry_spring")
	t.check(is_equal_approx(game.wave_clear_reward(3), base * float(curses.dry_spring.roads_multiplier)), "Dry Spring reads its roads multiplier from data")
	game.structure_run.curses.erase("dry_spring")
	# N18 Roadside Fortune: only discoveries made while held count; removing it clears the stacks
	game.artifacts.note_roadside_discovery("before_n18")
	t.check(game.artifacts.roadside_discovery_count() == 0, "N18 ignores discoveries made before it is held")
	t.check(game.artifacts.add("N18"), "equip N18")
	game.artifacts.note_roadside_discovery("with_n18_a")
	game.artifacts.note_roadside_discovery("with_n18_b")
	t.check(game.artifacts.roadside_discovery_count() == 2, "N18 counts discoveries while held")
	t.check(game.artifacts.remove("N18") and game.artifacts.roadside_discovery_count() == 0, "removing N18 clears its stacks")
	t.finish()


static func _vals(id: String) -> Dictionary:
	var out := {}
	var params: Dictionary = Art.data().artifacts.get(id, {}).get("params", {})
	for k in params:
		var v = params[k]
		if v is int or v is float:
			out[k] = Art._number(float(v))
			out[str(k) + "_pct"] = Art._number(float(v) * 100.0)
	return out
