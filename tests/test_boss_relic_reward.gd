extends RefCounted
## Camp-warlord relic reward (user 2026-11-27: "artefaktları kazanmak zor, test edemedim; camp final bossu kesince güzel
## bir UI animasyonuyla ekran gelsin, 3 tane içinden seç ya da seçmeme tuşu"): every camp boss offers 3 relics or Skip,
## locked rarities fall to the nearest unlocked tier (the final boss used to offer nothing to a common-only account),
## and the screen is its own animated "boss_relic" archetype with the effect written on each card.

const Artifacts := preload("res://scripts/artifacts.gd")
const T := preload("res://ui/i18n.gd")


func _reset(g) -> void:
	for aid in g.artifacts.ids():
		g.artifacts.remove(aid)
	if g.structures.is_open():
		g.structures._close()
	g.structures.meta().bosses.clear()


func run(g, t) -> void:
	t.context = "boss_relic_reward"
	var saved_motion: bool = g.settings.get("reduced_motion", false)
	g.apply_setting("reduced_motion", false)
	var c = g.structures
	_reset(g)
	# 1. every camp's final boss (waves 5, 10 … 30) opens a 3-relic offer
	var camps_ok := 0
	for camp in range(1, 7):
		var wave: int = camp * 5
		if not g.campaign.boss_wave(wave):
			continue
		var opened: bool = c.after_camp(wave)
		var d: Dictionary = c.meta().decision if c.is_open() else {}
		if opened and d.get("mode", "") == "artifact" and (d.ids as Array).size() == 3:
			camps_ok += 1
			var v: Dictionary = c.decision_view()
			t.check(v.archetype == "boss_relic" and int(v.boss_reward.camp) == camp, "camp %d: boss relic screen" % camp, str(v.get("boss_reward")))
			t.check(v.options.all(func(o): return str(o.get("desc", "")) != ""), "camp %d: every card carries its effect" % camp)
			t.check(v.cancel and v.cancel_text == T.t("artifact_leave"), "camp %d: Skip button" % camp)
		c.cancel()
	t.check(camps_ok == 6, "all six camp bosses offer three relics (%d)" % camps_ok)

	# 2. locked rarities fall back instead of emptying the offer (common-only account)
	var u = g.unlocks
	var saved := {"all_open": u.all_open, "rarity": (u.artifact_rarity as Array).duplicate()}
	u.all_open = false
	u.artifacts = true
	u.artifact_slots = maxi(2, u.artifact_slots)
	u.artifact_rarity = ["common"]
	var w: Dictionary = g.artifacts._open_weights(g.artifacts.rarity_weights("boss_final"))
	t.check(float(w.common) > 99.0 and float(w.get("rare", 0)) == 0.0, "final-boss weights fall to the unlocked tier", str(w))
	var ids: Array = g.artifacts.roll("boss_final", -1, 5)
	t.check(ids.size() == 3, "final boss still offers three relics to a common-only account", str(ids))
	t.check(ids.all(func(id): return str(Artifacts.data().artifacts[id].rarity) == "common"), "only unlocked rarities are offered")
	u.artifact_rarity = saved.rarity
	u.all_open = saved.all_open

	# 3. the Rune Language screen (ui/relic_reward.gd): face-down cards flip, Skip keeps slots, Take adds the relic
	_reset(g)
	t.check(c.after_camp(10), "camp 2 boss opens the screen")
	var modal = g.hud.structure_decision
	modal.refresh()
	var rr = modal.relic
	t.check(modal.visible and rr.visible and not modal.panel.visible, "boss relics use the Rune Language screen, not the old panel")
	t.check(rr.cards.size() == 3 and rr.phase == "pick", "three relic cards")
	var card = rr.cards[0]
	t.check(card.custom_minimum_size == rr.CARD and card.back.visible != card.front.visible, "big card with a face-down back and a front")
	t.check(card.front.find_children("RelicCrest", "", true, false).size() == 1 and card.front.find_children("RelicHalo", "", true, false).size() == 1
		and card.front.find_children("CardFrame", "", true, false).size() == 1,
		"Duet relic screen v2: rarity card, crest on the rim and the halo behind the socket")
	t.check(g.hud.panel_collapsed and rr.get_node("RelicPanel").find_child("RelicBelt", true, false) != null,
		"Duet v2: the side panel closes; the relic belt row sits on the screen")
	t.check(card.front.find_children("GradeBeads", "", true, false).is_empty(), "no bead row under the artifact (user 13 Dec 2026; Duet v2 shows rank by the crest)")
	t.check(card.front.find_children("RelicSocket", "", true, false).size() == 1, "relic sits in the hexagonal relic socket")
	t.check(card.find_children("*Rays*", "", true, false).is_empty() and card.find_children("RarityAura", "", true, false).size() == 1, "soft aura, no rays")
	var rt: RichTextLabel = card.front.find_child("RelicText", true, false)
	var aid0: String = str(c.meta().decision.ids[0])
	t.check(rt != null and rt.get_parsed_text().contains(Artifacts.card_text(aid0).left(12)) and T.has("artifact_%s_short" % aid0), "card shows the short text as rich text")
	var labels: Array = card.front.find_children("*", "Label", true, false).map(func(l): return str(l.text))
	t.check(not labels.has(T.t("rarity_" + card.rarity).to_upper()) and not labels.has(T.t("rarity_" + card.rarity)), "no rarity word on the card (colour + beads)")
	var blocker: Control = rr.get_node("Blocker")
	t.check(blocker.mouse_filter == Control.MOUSE_FILTER_STOP and blocker.get_global_rect() == rr.get_global_rect(),
		"the reward click shield covers the full modal")
	t.check(rr.take_btn.disabled and rr.skip_btn.visible and rr.skip_btn.tooltip_text != "", "Take needs a pick; Skip X is offered")
	var choice := InputEventKey.new()
	choice.keycode = KEY_2
	choice.pressed = true
	t.root.push_input(choice)
	var flip: Tween = rr.cards[1]._flip_tw
	t.check(rr.take_btn.disabled and not rr.cards[1].revealed and not rr.skip_btn.disabled, "2 begins a flip while Leave stays enabled")
	var confirm := InputEventKey.new()
	confirm.keycode = KEY_ENTER
	confirm.pressed = true
	t.root.push_input(confirm)
	t.check(c.is_open() and g.artifacts.ids().is_empty(), "keyboard confirmation waits for the complete flip")
	if not t.check(flip != null, "viewport routes digit 2 to the reward modal"):
		_reset(g)
		t.finish()
		return
	flip.custom_step(1.1)          # loot feel v1: up to 0.65 s charge before the 0.34 s turn
	t.check(not rr.cards[0].revealed and not rr.cards[2].revealed, "unselected offers stay face down")
	t.check(not rr.take_btn.disabled and rr.selected == 1 and rr.cards[1].revealed and rr.cards[1]._picked, "picking a card reveals it and enables Take")
	var saved_offer: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	var offer: Array = c.meta().decision.ids.duplicate()
	var path: String = t.write_fixture("partly-revealed-boss.json", JSON.stringify(saved_offer))
	t.check(g.load_game(path), "partially revealed boss offer saves and reloads")
	c = g.structures
	t.check(c.meta().decision.ids == offer and rr.cards[1].revealed and not rr.cards[0].revealed and not rr.cards[2].revealed,
		"reload keeps the revealed card and leaves the others face down")
	t.check(rr.take_btn.disabled and not rr.skip_btn.disabled, "reload requires a selection and allows Leave")
	saved_offer.world.content._structures.decision.erase("revealed_ids")
	path = t.write_fixture("legacy-boss.json", JSON.stringify(saved_offer))
	t.check(g.load_game(path), "legacy boss offer loads")
	c = g.structures
	t.check(rr.cards.all(func(candidate): return candidate.back.visible and not candidate.revealed), "an old save opens every offer face down")
	var before: Array = g.artifacts.ids()
	rr._skip()
	t.check(not c.is_open() and g.artifacts.ids() == before and not rr.visible, "Skip closes and keeps the slots")
	t.check(c.after_camp(15), "camp 3 boss opens the screen")
	modal.refresh()
	var pick: String = str(c.meta().decision.ids[2])
	rr._select(2)
	rr.cards[2]._flip_tw.custom_step(1.1)
	rr._take()
	t.check(g.artifacts.has(pick) and not c.is_open(), "Take adds the chosen relic and closes")
	# full belt: the replace step stays on the same screen
	var lim: int = g.artifacts.slot_limit()
	for aid in Artifacts.known_ids():
		if g.artifacts.ids().size() >= lim: break
		g.artifacts.add(str(aid))
	c.meta().bosses.erase("20")
	if g.artifacts.is_full() and c.after_camp(20):
		modal.refresh()
		rr._select(0)
		rr.cards[0]._flip_tw.custom_step(1.1)
		rr._take()
		modal.refresh()
		t.check(rr.visible and rr.phase == "replace" and rr.cards.size() == g.artifacts.ids().size(), "full belt: replace step shows owned relics on the same screen")
		for owned in rr.cards:
			var title: Label = owned.front.get_node("RelicName")
			t.check(title.size.y >= preload("res://ui/rune_ui.gd").text_height(title, title.size.x), "wrapped replacement name fits: " + title.text)
		rr._skip()
		t.check(rr.visible and rr.phase == "pick", "Back returns to the offer")
		t.check(rr.cards[0].revealed and not rr.cards[1].revealed, "Back retains only the opened offer")
		rr._skip()
	if c.is_open():
		c.cancel()
	# belt discard: click a relic → trash; the first press only arms it, the second discards
	var HA := preload("res://ui/hud_armory.gd")
	HA.refresh(g.hud)
	var belt0: Array = g.hud.get_meta("artifact_slots")
	var gone: String = str(belt0[0].get_meta("artifact_id", ""))
	HA.relic_menu(g.hud, belt0[0])
	var bar: Control = g.hud.get_meta("relic_menu")
	var trash: Button = bar.find_child("RelicDiscard", true, false)
	t.check(bar.visible and trash != null, "clicking a belt relic offers the trash button")
	trash.pressed.emit()
	t.check(g.artifacts.has(gone), "one press never discards")
	trash.pressed.emit()
	t.check(not g.artifacts.has(gone) and not bar.visible, "second press discards the relic")
	# HUD relic belt: each owned relic's slot carries its rarity frame
	preload("res://ui/hud_armory.gd").refresh(g.hud)
	var belt: Array = g.hud.get_meta("artifact_slots")
	var owned: Array = g.artifacts.ids()
	t.check(not owned.is_empty() and str(belt[0].rarity) == str(Artifacts.data().artifacts[owned[0]].rarity), "HUD belt slot shows the relic's rarity", str(belt[0].rarity))
	_reset(g)
	# A committed award stays concealed until its delivery callback refreshes the view.
	var fly = g.hud.reward_fly
	var before_fly: Dictionary = fly.snapshot_slots()
	var item: Dictionary = t.node("fire")
	var dst: int = g.first_free_inv()
	t.check(g.store.put(item), "real award commits immediately")
	var changes: Array[Dictionary] = fly._changed_slots(before_fly)
	var reward: Dictionary = fly._assign_delivery({"kind": "rune", "item": item}, changes)
	g.hud.refresh()
	t.check(is_same(g.inventory[dst], item) and g.hud.inv_slots[dst].node == null, "view hides the in-flight rune")
	fly._finish_delivery(reward)
	t.check(is_same(g.hud.inv_slots[dst].node, item), "real destination slot updates at landing")
	# Cancel the actual flight node while its badge is still in the layer.
	before_fly = fly.snapshot_slots()
	item = t.node("ice")
	dst = g.first_free_inv()
	g.store.put(item)
	reward = fly._assign_delivery({"kind": "rune", "item": item}, fly._changed_slots(before_fly))
	fly._spawn_reward_fly(reward, Vector2(300, 300), Vector2(700, 400), 10.0)
	g.hud.refresh()
	t.check(g.hud.inv_slots[dst].node == null, "delayed badge conceals the second award")
	fly._active.back().queue_free()
	await t.process_frame
	await t.process_frame
	t.check(is_same(g.hud.inv_slots[dst].node, item), "interrupted badge releases its concealed slot")
	fly.skip_all()
	# Two blessings can target the same live dictionary and finish out of order.
	before_fly = fly.snapshot_slots()
	item.grade = 2
	var first: Dictionary = fly._assign_delivery({"kind": "blessed_rune", "item": item}, fly._changed_slots(before_fly))
	before_fly = fly.snapshot_slots()
	item.grade = 3
	var second: Dictionary = fly._assign_delivery({"kind": "blessed_rune", "item": item}, fly._changed_slots(before_fly))
	g.hud.refresh()
	t.check(int(g.hud.inv_slots[dst].node.grade) == 1, "overlapping blessings keep the prior icon while both are airborne")
	fly._finish_delivery(second)
	t.check(int(g.hud.inv_slots[dst].node.grade) == 3, "newer blessing landing first retires the earlier concealed state")
	fly._finish_delivery(first)
	t.check(int(g.hud.inv_slots[dst].node.grade) == 3, "older flight cannot overwrite the newer landing")
	# Legacy bags convert a class item into a V2 body during the actual grant.
	before_fly = fly.snapshot_slots()
	var tower_head_count: String = g.hud.get_meta("tower_head").count_text
	var legacy := {"tower": "sharpshooter", "rarity": "common", "rolls": {"attack": 1.0, "power": 1.0, "range_add": 0.0}}
	var body_reward := {"kind": "body", "item": legacy}
	c._grant([body_reward], "")
	var body_changes: Array[Dictionary] = fly._changed_slots(before_fly)
	t.check(body_changes.size() == 1 and body_changes[0].kind == "body", "legacy award commits a V2 armory item")
	var awarded_index: int = body_changes[0].index
	reward = fly._assign_delivery(body_reward, body_changes)
	g.hud.refresh()
	t.check(g.hud.armory_slots[awarded_index].node == null, "converted legacy body waits for delivery")
	t.check(g.hud.get_meta("tower_head").count_text == tower_head_count, "armory count stays at the displayed contents")
	fly.skip_all()
	t.check(is_same(g.hud.armory_slots[awarded_index].node, g.armory[awarded_index]), "skipping shows the converted body")
	# Replacing a belt relic visibly retains the prior occupant until delivery.
	g.artifacts.add("C01")
	for aid in Artifacts.known_ids():
		if g.artifacts.is_full():
			break
		if aid != "C02":
			g.artifacts.add(aid)
	before_fly = fly.snapshot_slots()
	t.check(g.artifacts.replace(0, "C02"), "gameplay already owns the replacement relic")
	reward = fly._assign_delivery({"kind": "relic", "artifact": "C02"}, fly._changed_slots(before_fly))
	g.hud.refresh()
	var slot: Control = g.hud.get_meta("artifact_slots")[0]
	t.check(slot.get_meta("artifact_id") == "C01", "relic slot keeps the old glyph during delivery")
	fly.skip_all()
	t.check(slot.get_meta("artifact_id") == "C02", "skipping shows the replacement relic immediately")
	g.apply_setting("reduced_motion", saved_motion)
	t.finish()
