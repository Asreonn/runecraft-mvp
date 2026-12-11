extends RefCounted
## Task C acceptance: artifacts as rewards (boss + cave/caravan/altar), choice flow
## (take/decline, full-slots replace), and all 22 artifact texts in both languages.

const T = preload("res://ui/i18n.gd")

const IDs: Array = ["C01", "C02", "C03", "C04", "R01", "R02", "R03", "R04", "R05", "R06", "R07", "R08",
	"E01", "E02", "E03", "E04", "E05", "L01", "L02", "L03", "L04", "L05"]

func _reset_artifacts(g) -> void:
	for aid in g.artifacts.ids():
		g.artifacts.remove(aid)
	if g.structures.is_open():
		g.structures._close()

func _save_restore(g, t) -> void:
	var save: Dictionary = g.serialize()
	var checked: Dictionary = JSON.parse_string(JSON.stringify(save))
	t.check(g.saves.check(checked) == "", "artifact save validates JSON round trip")
	g._clear_run()
	t.check(g.restore(checked), "artifact save restores")

func run(g, t) -> void:
	t.context = "artifacts_rewards"
	var c = g.structures
	# Stand-in API surface is exactly CONTRACT §2.
	for method in ["ids", "has", "param", "add", "replace", "remove", "offer"]:
		t.check(g.artifacts.has_method(method), "stand-in API has " + method)
	var emitted: Array = []
	g.artifacts.offer_requested.connect(func(ids, source): emitted.append([ids, source]))
	g.artifacts.offer(["C01"], "test_source")
	t.check(emitted.size() == 1 and emitted[0][0] == ["C01"] and emitted[0][1] == "test_source", "offer emits offer_requested(ids, source)")
	t.check(g.artifacts.add("C01") and g.artifacts.has("C01"), "stand-in add and has")
	t.check(g.artifacts.param("C01", "missing", "fallback") == "fallback", "stand-in param fallback")
	t.check(not g.artifacts.add("XX"), "stand-in rejects unknown id")
	t.check(g.artifacts.remove("C01") and not g.artifacts.has("C01"), "stand-in remove")
	# Data catalog: 22 ids with rarity.
	var cat: Dictionary = g.artifacts.catalog()
	t.check(cat.artifacts.keys().filter(func(k): return not bool(cat.artifacts[k].get("v3_only", false))).size() == 68, "catalog lists 68 artifacts (27 + 36 tree-v2 X* + 5 Gameplay V2)")
	var rarities := {}
	for aid in IDs:
		t.check(cat.artifacts.has(aid) and cat.artifacts[aid].rarity in ["common", "rare", "epic", "legendary"], "catalog " + aid + " has rarity")
		rarities[aid] = cat.artifacts[aid].rarity
	t.check(rarities.C01 == "common" and rarities.R06 == "rare" and rarities.E05 == "epic" and rarities.L05 == "legendary", "catalog rarities follow docs v1 §4 + v2 §19")
	# Texts: every id, both texts, both languages.
	for language in ["tr", "en"]:
		var old: String = str(g.settings.lang)
		T.load_lang(language)
		for aid in IDs:
			for suffix in ["name", "desc"]:
				var key := "artifact_%s_%s" % [aid, suffix]
				var value := T.t(key)
				t.check(value != key and value != "" and not value.contains("{"), key + " text in " + language)
		for key in ["artifact_offer_title", "artifact_offer_line", "artifact_replace_title", "artifact_replace_line", "artifact_slots_full", "artifact_decline"]:
			t.check(T.t(key) != key, key + " in " + language)
		T.load_lang(old)
	# Boss: artifacts off -> nothing changes.
	_reset_artifacts(g)
	# 2026-11-27: every camp boss now has a relic source, so "off" means the account has no relics unlocked
	var u = g.unlocks
	var was_all: bool = u.all_open
	var was_on: bool = u.artifacts
	u.all_open = false
	u.artifacts = false
	t.check(not c.after_camp(5) and not c.is_open(), "artifacts off: boss opens nothing")
	u.all_open = was_all
	u.artifacts = was_on
	c.meta().bosses.erase("5")
	# Boss on: offer 3, decline keeps slots, once per boss even after save/load.
	var boss_wave: int = 15
	t.check(c.after_camp(boss_wave), "artifacts on: boss opens artifact offer")
	var d: Dictionary = c.meta().decision
	t.check(d.mode == "artifact" and d.ids.size() == 3, "boss offer has 3 distinct artifacts")
	t.check(c.decision_view().options.size() == 3, "boss offer shows 3 choices in shared screen")
	var before: Array = g.artifacts.ids()
	t.check(c.cancel(), "artifact offer declines via cancel")
	t.check(g.artifacts.ids() == before, "decline keeps slots unchanged")
	t.check(not c.after_camp(boss_wave), "same boss never offers twice")
	_save_restore(g, t); c = g.structures
	t.check(not c.after_camp(boss_wave) and not c.is_open(), "same boss still offers nothing after save/load")
	# Boss take: picking one adds it.
	c = g.structures
	t.check(c.after_camp(30), "next boss offers again")
	d = c.meta().decision
	var picked: String = str(d.ids[0])
	t.check(c.choose(0) and g.artifacts.has(picked) and g.artifacts.ids().size() == 1, "boss take adds chosen artifact")
	c.meta().bosses.erase("15")
	var later: bool = c.after_camp(15)
	t.check(later, "later boss wave still offers")
	if c.is_open(): c.cancel()
	# Make room for structure fixtures below.
	_reset_artifacts(g)
	# Structure: cave artifact_token becomes a real artifact offer.
	var p: Dictionary = {}
	for poi in g.map.pois:
		if c.data().kinds.has(str(poi.kind)) and str(poi.kind) == "cave":
			p = poi
			break
	t.check(not p.is_empty(), "seed has cave fixture")
	var id: String = str(p.id)
	c.meta().decision = {}
	g.world_rt.content.erase(id)
	g.world_rt.vis.explore(p.cell)
	c.refresh()
	var s: Dictionary = c.state(id)
	s.depth = 0
	s.pending = [{"kind": "artifact_token"}]
	g.mana = 99999.0
	t.check(c.interact(id) and c.choose(0), "cave transaction with token commits")
	t.check(g.structure_run.artifact_tokens.is_empty(), "artifacts on: token never lands in placeholder token list")
	# Crash rule: the token waits in the bag; leaving carries it out and opens the artifact offer.
	t.check(c.meta().decision.mode == "receipt" and (s.bag as Array).size() == 1 and s.get("artifact_queue", []).is_empty(), "cave token waits in the bag, nothing queued yet")
	t.check(c.choose(0) and c.meta().decision.mode == "structure", "receipt continue returns to the cave")
	t.check(c.cancel(), "leaving the cave carries the bag out")
	t.check(c.meta().decision.get("mode", "") == "artifact" and (c.meta().decision.ids as Array).size() >= 1, "after leaving a real artifact decision opens")
	var offered0: String = str(c.meta().decision.ids[0])
	t.check(c.choose(0) and g.artifacts.has(offered0), "cave artifact take adds artifact")
	# Structure: the caravan pool always reaches the artifact token (artifacts are permanent).
	t.check(c.reward_pool("caravan", 0).any(func(e): return e.kind == "artifact_token"), "caravan pool reaches artifact token")
	_reset_artifacts(g)
	# Structure: the blessing itself is the reward, at the cost of one curse.
	for poi in g.map.pois:
		if c.data().kinds.has(str(poi.kind)):
			p = poi
			break
	p.kind = "altar"
	t.check(not p.is_empty(), "seed has altar fixture")
	id = str(p.id)
	c.meta().decision = {}
	g.world_rt.content.erase(id)
	g.world_rt.vis.explore(p.cell)
	c.refresh()
	g.inventory.fill(null)
	g.inventory[0] = t.node("fire", 3)
	g.structure_run.curses = []
	t.check(c.interact(id) and c.choose(0), "altar blessing commits with artifacts on")
	s = c.state(id)
	t.check((s.get("artifact_queue", []) as Array).is_empty(), "altar does not queue an artifact offer after blessing")
	t.check(c.decision_view().rewards.map(func(reward): return reward.kind) == ["blessed_rune", "curse"], "altar receipt contains the blessing and curse")
	t.check(c.choose(0) and not c.is_open(), "altar receipt closes with no artifact decision")
	t.check(g.structure_run.curses.size() == 1 and g.artifacts.ids().is_empty(), "altar pays one curse and grants no relic")
	g.structure_run.curses.clear()
	g.artifacts.on_curses_changed()
	_reset_artifacts(g)
	# Full slots: ask replace, decline keeps everything.
	for aid in IDs.slice(0, 8):
		t.check(g.artifacts.add(aid), "fill slot with " + aid)
	t.check(g.artifacts.is_full() and g.artifacts.ids().size() == 8, "8 slots full")
	t.check(not g.artifacts.add("E01"), "9th add refused without silent replace")
	c.meta().bosses.erase("30")
	t.check(c.after_camp(30), "full slots: boss still offers replace choice")
	d = c.meta().decision
	t.check(d.mode == "artifact" and d.phase == "pick", "full offer starts with artifact pick")
	var full_view: Dictionary = c.decision_view()
	t.check(full_view.title == T.t("boss_reward_title_final") and not full_view.line.is_empty(), "full offer uses the final-boss title and slots-full line")
	t.check(c.choose(0), "picked offered artifact to replace")
	d = c.meta().decision
	t.check(d.phase == "replace", "full slots then ask which slot to replace")
	t.check(c.decision_view().options.size() == 8, "replace step lists 8 owned slots")
	var slot0_before: String = str(g.artifacts.ids()[0])
	var picked2: String = str(d.picked)
	t.check(c.choose(0) and g.artifacts.has(picked2) and not g.artifacts.has(slot0_before) and g.artifacts.ids().size() == 8, "replace swaps chosen slot")
	# Full + decline keeps slots.
	c.meta().bosses.erase("15")
	t.check(c.after_camp(15), "another full offer")
	var keep: Array = g.artifacts.ids()
	t.check(c.cancel(), "full offer decline")
	t.check(g.artifacts.ids() == keep, "full decline keeps all 8 slots")
	# Replace declined back to pick keeps slots.
	c.meta().bosses.erase("30")
	t.check(c.after_camp(30), "replace-back offer opens")
	t.check(c.choose(0), "enter replace phase")
	t.check(c.cancel(), "cancel in replace phase returns to pick")
	t.check(c.meta().decision.phase == "pick", "back at pick after cancel")
	t.check(c.cancel(), "decline from pick closes")
	_reset_artifacts(g)
	# Owned-list save/load and map carry are the core's (tests/test_artifacts.gd).
	t.finish()
