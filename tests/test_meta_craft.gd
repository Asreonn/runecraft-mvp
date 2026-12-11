extends RefCounted
## F7 (2026-11-20): Specialization crafting nodes — Python twin tests/python/test_meta_craft.py (UC03/UC05/UC07/UC09).
##   UC01 the craft page tooltip lists last wave's event count per host ability · UC03 a graft node fires once per
##   delivery (the earliest), ×1.15 · UC05 grafted delayed nodes (meteor fall, ring, replay) +0.25 s, ×1.15 · UC07 the same
##   graft on the same target within 1 s goes to the nearest other enemy · UC09 the same graft on the same target within
##   0.2 s is merged; its power rides on the next trigger (at most ×2).

const V := preload("res://scripts/dev/vnext_validation.gd")
const SpecEffects := preload("res://scripts/meta/spec_effects.gd")

var g
var tower


func _setup(t, recipe: String, fx: Array, n := 6, gap := 0.5) -> Array:
	g = await t.fresh_game()
	tower = t.build(g)
	tower.set_rune(g.rl.parse(recipe))
	V.reset(g)
	var on := {}
	for k in fx: on[k] = {}
	g.spec_fx = SpecEffects.with(on)
	return V.enemies(g, n, 8.0, gap)


## Tooltip text without BBCode: keyword links can wrap part of an ability name ("[url=kw:fire]Ateş[/url] Oku" in TR).
static func _plain(bb: String) -> String:
	var re := RegEx.new()
	re.compile("\\[[^\\]]*\\]")
	return re.sub(bb, "", true)


func _hit(e) -> void:
	g.combat.run_event(tower.hit_ops, e, e.tile_pos(), tower.root_ctx())


func _has(e, status: String) -> bool:
	return e.st.keys().any(func(k): return str(k).begins_with(status + "|"))


func _st(k: String) -> int:
	return int(g.combat.stats.get(k, 0))


func run(_g, t) -> void:
	t.context = "meta_craft/UC03"
	var es: Array = await _setup(t, "electric4{chain:[fire2:burn]}", [])
	_hit(es[0])
	var b0: int = es.filter(func(e): return _has(e, "burn")).size()
	es = await _setup(t, "electric4{chain:[fire2:burn]}", ["graft.first_bond"])
	_hit(es[0])
	var b1: int = es.filter(func(e): return _has(e, "burn")).size()
	t.check(b0 > 1 and b1 == 1 and _st("graft.first_bond") == 1 and _st("graft.first_bond.blocked") == b0 - 1, "UC03: the chain-slot graft fires once per delivery", "%d → %d" % [b0, b1])

	t.context = "meta_craft/UC09"
	es = await _setup(t, "fire3{fire_hit:[poison2:poison_tick]}", ["graft.repeat_filter"])
	_hit(es[0])
	_hit(es[0])
	t.check(_st("graft.repeat_filter.merged") == 1, "UC09: a repeat within 0.2 s is merged")
	g.now += 0.5
	_hit(es[0])
	t.check(_st("graft.repeat_filter.boosted") == 1, "UC09: the next trigger carries the merged power")

	t.context = "meta_craft/UC07"
	es = await _setup(t, "fire3{fire_hit:[poison2:poison_tick]}", ["graft.second_place"])
	_hit(es[0])
	t.check(not _has(es[1], "poison"), "UC07: the first graft lands on the target")
	_hit(es[0])
	t.check(_has(es[1], "poison") and _st("graft.second_place") == 1, "UC07: a repeat within 1 s goes to the nearest other enemy")

	es = await _setup(t, "fire3{fire_hit:[poison2:poison_tick]}", ["graft.second_place"], 2, 1.0)
	g.spec_fx = SpecEffects.with({"graft.second_place": {"range_tiles": 0.25}})
	_hit(es[0])
	_hit(es[0])
	t.check(not _has(es[1], "poison") and _st("graft.second_place") == 0, "UC07 uses the configured redirect radius")

	t.context = "meta_craft/UC05"
	var at := {}
	for on in [false, true]:
		es = await _setup(t, "fire3{fire_hit:[meteor3:meteor_strike]}", ["graft.delayed_warning"] if on else [])
		_hit(es[0])
		var latest := -1.0
		for x in g.combat.scheduled: latest = maxf(latest, float(x.at))
		at[on] = latest - float(g.now)
	t.check(absf(float(at[true]) - float(at[false]) - 0.25) < 1e-6 and _st("graft.delayed_warning") == 1, "UC05: the grafted meteor lands 0.25 s later", str(at))

	t.context = "meta_craft/UC01"
	es = await _setup(t, "fire3", ["craft.event_reader"])
	for i in 3: _hit(es[0])
	t.check(int(g.combat.ability_events.get(tower.tid, {}).get("fire_hit", 0)) == 3, "UC01: host ability events are counted per tower")
	g.combat.ability_events_last = g.combat.ability_events
	g.selected_tower = tower
	var tip: String = _plain(g.hud.tips.tip_for(tower.rune))
	t.check(tip.find("3") >= 0 and tip.find(g.rl.ability_name("fire", "fire_hit")) >= 0, "UC01: the rune tooltip lists last wave's counts", tip)
	# user's 30 Nov session: after a rune swap last wave's ids belonged to the old rune (failed lookups)
	g.combat.ability_events_last = {tower.tid: {"poison_tick": 4, "fire_hit": 2}}
	tip = _plain(g.hud.tips.tip_for(tower.rune))
	t.check(tip.find(g.rl.ability_name("fire", "fire_hit")) >= 0 and tip.find(g.rl.ability_name("poison", "poison_tick")) < 0,
		"UC01: after a rune swap only the current rune's abilities are listed", tip)
	g.spec_fx = SpecEffects.new()
	t.check(g.hud.tips.tip_for(tower.rune).find(T_line(g)) < 0, "without UC01 the line is absent")

	for eff in ["craft.event_reader", "graft.first_bond", "graft.delayed_warning", "graft.second_place", "graft.repeat_filter"]:
		t.check(eff in preload("res://scripts/meta/account.gd").rules().spec.ready_effects, "%s is marked ready" % eff)
	t.finish()


func T_line(_game) -> String:
	return preload("res://ui/i18n.gd").t("tip_ability_events", {"list": ""}).strip_edges()
