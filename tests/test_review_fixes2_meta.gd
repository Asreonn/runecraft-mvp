extends RefCounted

const Account := preload("res://scripts/meta/account.gd")
const Slots := preload("res://scripts/meta/slots.gd")
const Faith := preload("res://scripts/meta/faith_tree.gd")
const Codec := preload("res://scripts/save_codec.gd")
const Structures := preload("res://scripts/structures.gd")
const EnemyInfo := preload("res://scripts/enemy_info.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const T := preload("res://ui/i18n.gd")


func run(g, t) -> void:
	_faith(t)
	_slots(t)
	_camps(g, t)
	_deferred(g, t)
	_text(g, t)
	t.finish()


func _faith(t) -> void:
	var old = Account.memory()
	t.check(Faith.migrate(old) and not Faith.owned(old, "TW_MULTI_M1") and not Faith.owned(old, "TW_MULTI_M2"), "skill T05: start-open Grace bodies grant no duplicate mechanics")
	var starting_rights := int(RunV3.faith_store(old).rights_used)
	var returning = Account.memory()
	returning.data.grace_v3.owned = ["GT_piercer"]
	Faith.migrate(returning)
	t.check("piercer" in Faith.build_unlocks(returning).bodies and int(RunV3.faith_store(returning).rights_used) == starting_rights + 1,
		"skill T05: purchased Grace body is preserved using one right")
	t.check(not Faith.migrate(returning) and int(RunV3.faith_store(returning).rights_used) == starting_rights + 1, "skill T05: migration is idempotent")
	var rules: Dictionary = Account.rules()
	t.check(not rules.has("policy"), "skill T06: retired implementation-status policy is absent from live schema")


func _slots(t) -> void:
	var original := Slots._index.duplicate(true)
	var allow := Slots.allow_in_script
	var override := Slots.index_path_override
	var path := "res://tests/artifacts/slot-index-failure"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("file blocks child directory")
	file.close()
	Slots.allow_in_script = true
	Slots._index = {"selected": "slot_1", "slots": [{"id": "slot_1", "name": "One"}, {"id": "slot_2", "name": "Two"}]}
	Slots.index_path_override = path.path_join("index.json")
	var snapshot := Slots._index.duplicate(true)
	var cached = Account.shared()
	t.check(not Slots.select("slot_2") and Slots._index == snapshot and is_same(Account.shared(), cached), "skill T09: failed select rolls back without clearing account cache")
	t.check(Slots.create().is_empty() and Slots._index == snapshot, "skill T09: failed create rolls back slots and selection")
	t.check(not Slots.rename("slot_2", "Changed") and Slots._index == snapshot, "skill T09: failed rename rolls back")
	t.check(not Slots.delete("slot_2") and Slots._index == snapshot, "skill T09: failed index write deletes no profile")
	Slots.index_path_override = "res://tests/artifacts/slot-index-success.json"
	t.check(Slots.select("slot_2"), "skill T09: writable index selection succeeds")
	Slots.reload_index()
	t.check(Slots.selected() == "slot_2", "skill T09: selected slot survives index reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Slots._path()))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Slots._index = original
	Slots.allow_in_script = allow
	Slots.index_path_override = override
	Account._shared = cached
	var source := FileAccess.get_file_as_string("res://scripts/meta/slots.gd")
	t.check(not source.contains('preload("res://scripts/meta/account.gd")'), "architecture N-05: reverse account preload edge is removed")


func _camps(g, t) -> void:
	var states := [{"status": "waiting", "attacks_left": 2, "retries": 0, "seen_kinds": []},
		{"status": "waiting", "attacks_left": 6, "retries": 0, "seen_kinds": []}]
	var camps := {"completed_wave": 2, "next_wave": 3, "states": states, "recent": [[0]],
		"wave_armies": {"3": {"0": {"troops": ["normal"], "budget": {"index": 3, "champion": {}, "regular": 1, "total": 1}}}}}
	t.check(Codec._director_camps(camps, true), "enemy T05: v3 six-attack camp and double-wave history validate")
	var blob: Dictionary = g.serialize()
	blob.wave = 2
	blob.camps = camps
	blob.run.modifiers["run_v3"] = true
	var why: String = Codec.check(Codec.parse_json(JSON.stringify(blob).to_utf8_buffer()), g.saves._codec_context())
	t.check(why == "", "enemy T05: valid v3 camps pass full save-load codec", why)
	blob.camps.states[1].attacks_left = 7
	t.check(Codec.check(blob, g.saves._codec_context()) == "damaged director camps", "enemy T05: full load rejects malformed v3 camp state")
	var paid: Dictionary = g.rl.parse("fire1")
	paid["paid_mana"] = 41.0
	t.check(Codec._node_ok(paid, g.saves._codec_context()) and Codec.ints({"inventory": [paid]}).inventory[0].paid_mana is int,
		"architecture N-02: paid rune receipt validates and normalizes")
	paid.paid_mana = -1
	t.check(not Codec._node_ok(paid, g.saves._codec_context()), "architecture N-02: negative paid receipt is rejected")
	paid.erase("paid_mana")
	t.check(Codec._node_ok(paid, g.saves._codec_context()), "architecture N-02: older rune without receipt remains valid")
	var wave: int = g.wave
	var preview: Dictionary = EnemyInfo.info("normal", g, -1, null, wave + 1)
	g.wave = wave + 1
	var current: Dictionary = EnemyInfo.info("normal", g)
	g.wave = wave
	t.check(preview.stats == current.stats, "enemy T06: next-wave preview uses the displayed wave stats")


func _deferred(g, t) -> void:
	var old_md: Dictionary = g.structures.meta().duplicate(true)
	var old_pack_visible: bool = g.hud.pack_stage.visible
	var id := ""
	for p: Dictionary in g.map.pois:
		if not g.structures.poi(str(p.id)).is_empty():
			id = str(p.id)
			break
	var d := {"mode": "receipt", "poi": id, "lines": ["saved reward"], "rewards": [{"kind": "mana", "amount": 5}]}
	g.hud.pack_stage.visible = true
	g.structures._open(d)
	var saved = Codec.ints(Codec.parse_json(JSON.stringify(g.serialize()).to_utf8_buffer()))
	t.check(saved.world.content._structures.get("deferred", {}) == d, "structure T03: pack-blocked decision survives serialization")
	t.check(g.saves.check(saved) == "", "structure T03: saved deferred receipt passes validation", g.saves.check(saved))
	saved.world.content._structures.deferred.mode = "invalid"
	t.check(g.saves.check(saved) == "unknown structure decision", "structure T03: malformed deferred decision is rejected")
	# Rebuild the structures controller with only serialized world metadata, as restore does.
	g.world_rt.content._structures = Codec.ints(Codec.parse_json(JSON.stringify(g.serialize()).to_utf8_buffer())).world.content._structures
	g.hud.pack_stage.visible = false
	g.structures.flush_deferred()
	t.check(g.structures.meta().decision == d and not g.structures.meta().has("deferred"), "structure T03: deferred receipt resumes once after pack closes")
	g.set_menu_pause(false, "structure")
	g.world_rt.content._structures = old_md
	g.hud.pack_stage.visible = old_pack_visible
	var tag := Control.new()
	g.add_child(tag)
	g.intros.tags["review-meta"] = tag
	g.intros.cancel_all()
	t.check(g.intros.tags.is_empty() and tag.is_queued_for_deletion(), "structure T04: existing cancel_all clears stale map tags")


func _text(g, t) -> void:
	var prior_lang := T.lang
	var roads: bool = g.camps.roads_v1
	for lang in ["en", "tr"]:
		T.load_lang(lang)
		g.rl.set_locale("res://scripts/locale/%s.json" % lang)
		var decimal := "," if lang == "tr" else "."
		t.check(g.rl._f(0.45) == "0" + decimal + "45" and g.rl._f(1.25) == "1" + decimal + "25" and g.rl._f(2.0) == "2", "NT-09: %s preserves authored fractional precision" % lang)
		for aid in ["C02", "C03", "C04", "S05"]:
			t.check(T.has("artifact_%s_short_roads" % aid), "NT-01/TE-09: %s %s roads short exists" % [lang, aid])
		g.camps.roads_v1 = true
		var text: String = preload("res://scripts/artifacts.gd").card_text("C04")
		t.check(text.contains("2") and not text.contains("{") and text != preload("res://scripts/artifacts.gd").text("C04", "name"), "TE-09: %s roads card resolves attack-based payout" % lang)
		t.check(g.structures.curse_effect("dry_spring").contains("30") and g.structures.curse_effect("short_fuse").contains("10"), "NT-02: %s roads curse text uses live multipliers" % lang)
		t.check(not T.t("artifact_V3_STEAM_short").contains("…"), "NT-05: %s Steam short is a complete phrase" % lang)
		t.check(g.rl._t("op_mana_mark").contains("mana gain limit" if lang == "en" else "mana kazanma sınırı"), "NT-06: %s compiled mark text explains the limit" % lang)
		t.check(T.t("enemy_portal_desc", {"duration": "5", "ahead": "2"}).contains("5 sn" if lang == "tr" else "5 s"), "NT-08: %s portal description includes lifetime" % lang)
		t.check(T.t("pack_kind_gamble_any") == T.t("bz4_gamble_name"), "NT-04: %s gamble pack uses the approved name" % lang)
		t.check(T._fmt_param(1.25) == "1" + decimal + "25", "NT-07: %s structure multiplier formats decimal" % lang)
		t.check(not T.has("body_mechanic_short_focus"), "NT-10: %s orphan mechanic subtitle is removed" % lang)
	g.camps.roads_v1 = roads
	T.load_lang(prior_lang)
	g.rl.set_locale("res://scripts/locale/%s.json" % prior_lang)
