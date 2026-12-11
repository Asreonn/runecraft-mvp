extends RefCounted

const Info := preload("res://scripts/enemy_info.gd")
const Enemy := preload("res://scripts/enemy.gd")
const T := preload("res://ui/i18n.gd")


func run(g, t) -> void:
	t.context = "enemy-info"
	var old := T.lang
	var active: int = g.wave
	g.wave = 11
	for lang in ["en", "tr"]:
		T.load_lang(lang)
		for kind in Enemy.DEFAULT_TYPES:
			var row := Info.info(kind, g)
			var expected := Enemy.scaled_stats(Enemy.get_types(g.spec)[kind],
				g.wave_hp(g.wave) * g.campaign.multiplier(g.wave, "hp", kind == "boss"),
				g.spec, g.wave, int(g.campaign.run.map_index))
			for key in ["name", "role", "desc", "weak", "strong"]:
				var value: String = row.get(key, "")
				t.check(not value.is_empty() and not value.begins_with("enemy_") and not value.contains("{"),
					"%s %s %s localized and resolved" % [lang, kind, key], value)
			t.check(row.stats.hp == expected.hp and row.stats.shield == expected.shield and row.stats.armor == expected.armor
				and row.stats.control_resist == expected.control_resist
				and row.stats.speed == expected.speed * float(g.spec.reference.wave.speed_tiles_s), "%s %s uses the spawn stat curves" % [lang, kind])
		var support := Info.info("support", g)
		var mage := Info.info("mage", g)
		var shield := Info.info("shielded", g)
		# ENEMIES_V3 §3 (4 Dec): Sister Agnes and Drummer Tobias are area supports (constant aura, positive status)
		t.check(support.traits[0].id == "support_aura" and support.traits[0].params == Enemy.scaled_stats(
			Enemy.get_types(g.spec).support, 1.0, g.spec, g.wave, int(g.campaign.run.map_index)).support,
			"%s: Agnes trait returns the scaled aura data" % lang)
		t.check(float(support.traits[0].params.get("hp_regen", 0.0)) > 0.0 and support.desc.contains("2") and not support.desc.contains("  "),
			"%s: Agnes description names her regeneration aura" % lang, support.desc)
		t.check(mage.traits[0].id == "support_aura" and float(mage.traits[0].params.get("speed_up", 0.0)) > 0.0, "%s: Tobias's aura hastens allies" % lang)
		t.check(shield.traits[0] == {"id": "shield", "params": {"hp": shield.stats.shield}}, "%s: shield HP is available to the panel" % lang)
		var baseline := Info.info("support", null)
		t.check(baseline.stats.hp > 0.0 and float(baseline.traits[0].params.radius) == 2.0
			and baseline.desc.contains("2"), "%s: null uses localized map 1 wave 1 defaults" % lang)
		t.check(Info.info("unknown", null).is_empty(), "%s: unknown kinds return an empty record" % lang)
		# The preparation cells preview the upcoming wave, including any numbers interpolated in the description.
		if g.hud != null:
			for kind in Enemy.DEFAULT_TYPES:
				var card: String = g.hud.status.enemy_tip(kind)
				var row := Info.info(kind, g, -1, null, g.wave + 1)
				t.check(card.contains(row.name) and card.contains(row.desc) and not card.contains(row.weak) and not card.contains(row.strong)
					and card.contains(T.t("inspect_l_hp")) and card.split("\n").size() <= 5 and not card.contains("{"),
					"%s %s hover card: name, stats and one plain sentence (no weak / strong lines)" % [lang, kind], card)
			g.hud.status.fill_next_mix(["normal", "normal", "support", "boss"])
			var cells: Array = g.hud.next_mix.get_children()
			t.check(cells.size() == 3 and cells.all(func(c): return c.mouse_filter == Control.MOUSE_FILTER_STOP and c.has_meta("enemy_kind")),
				"%s next-wave cells take the hover and know their kind" % lang)
	g.wave = active
	T.load_lang(old)
	t.finish()
