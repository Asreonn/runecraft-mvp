extends RefCounted
const RU := preload("res://ui/rune_ui.gd")
## QoL round (user 2026-11-19) — the damage HUD contract, on a real game with the real HUD:
## - the bottom-left panel shows THIS wave only (no scope / +/− buttons; a new wave empties it), its rows open the
##   centre all-towers report, and the report lists every tower with wave + run bars and never a scroll bar;
## - "Extra Details" renders the per-rune damage and crowd-control sections exactly when the ledger carries
##   the live fields (`cc` / `cc_by_rune` in the shapes the main project's damage audit landed on, plus the
##   dormant `by_ability` hook; missing fields hide the sections, never crash), and a pure support tower
##   (Marker credit, zero damage) still shows its contribution instead of a blanket "no damage" line;
## - a receipt commits through its single gold Continue (regression: the option guard used to swallow it);
## - a gambler blank opens as the reveal ritual (payment kept, nothing delivered) and a won die becomes the paid
##   escrow delivered by the same ritual — neither drops straight into the inventory.

const Offers := preload("res://scripts/merchant_offers.gd")
const T := preload("res://ui/i18n.gd")


func run(_game, t) -> void:
	var g = await t.fresh_game()
	t.context = "vn3_damage_ui"
	g.stones = 5000
	var castle: Vector2i = g.map.castle
	var cells: Array = g.wb.buildable.keys()
	cells.sort_custom(func(a, b): return (a - castle).length_squared() < (b - castle).length_squared())
	var towers: Array = []
	for c in cells:
		if towers.size() >= 3: break
		if g.try_build(c):
			var tw = g.tower_at_cell(c)
			tw.configure_body("hunter", 2 + towers.size())
			tw.set_rune(g.rl.parse(["fire3", "electric3", "ice3"][towers.size()]))
			towers.append(tw)
	t.check(towers.size() == 3, "three body towers stand", str(towers.size()))
	g.select_tower(null)
	g.hud.refresh()
	await t.process_frame
	await t.process_frame

	# --- the bottom-left panel: this wave only, no scope or expand controls
	var panel = g.hud.damage_panel
	# HUD v3 (29 Nov): the compact panel is closed by default; the bottom-left damage key opens it
	t.check(not panel.visible and g.hud.damage_key.visible, "closed by default, the damage key shows while no tower is selected")
	g.hud.set_damage_open(true)
	await t.process_frame
	await t.process_frame
	t.check(panel.visible and not g.hud.damage_key.visible, "the damage key opens the panel while no tower is selected")
	t.check(panel.title.text == T.t("dmg_panel_title_wave"), "the panel title is this-wave only", panel.title.text)
	for child in panel.get_children():
		for node in _walk(child):
			t.check(not (node is Button and node.text in ["+", "–"]), "no +/– row buttons remain", str(node.text) if node is Button else "")
	t.check(g.damage_ledger.top(3, "run", towers.map(func(x): return x.tid)).is_empty(), "nothing recorded yet")

	# --- one wave of damage, then the panel hugs its rows
	for i in towers.size():
		g.damage_ledger.record(towers[i].tid, 500.0 - 100.0 * i, 400.0 - 80.0 * i, "fire",
			{"src": "rune", "intent_uid": "r.fire3.burn"})
		g.damage_ledger.kill(towers[i].tid)
	panel.refresh(true)
	await t.process_frame
	var rows: Array = panel.rows_box.get_children().filter(func(c): return c is Button)
	t.check(rows.size() == 3, "the panel lists the strongest three towers of THIS wave", str(rows.size()))
	var before_text: String = rows[0].get_child(0).get_child(0).text
	var body_name: String = str(preload("res://scripts/bodies.gd").def(towers[0].body_id).get("tr" if T.lang == "tr" else "en", towers[0].body_id))
	t.check(before_text == panel.tower_label(towers[0]), "a damage row names the tower as body + rune (D9)", before_text)
	rows[0].mouse_entered.emit()
	towers[0]._spot_tw.custom_step(0.19)
	t.check(towers[0].visual_root.scale.is_equal_approx(Vector3.ONE * 1.06) and towers[0].scale == Vector3.ONE,
		"hover holds a 1.06× display-only scale")
	rows[0].mouse_exited.emit()
	towers[0]._spot_tw.custom_step(0.19)
	t.check(towers[0].visual_root.scale == Vector3.ONE, "leaving the row clears the scale")

	# --- a row click opens the centre all-towers report (the small panel never mutates into it)
	rows[0].pressed.emit()
	await t.process_frame
	var report = g.hud.damage_report
	t.check(report.visible, "clicking a row opens the all-towers report")
	t.check(panel.visible and panel.title.text == T.t("dmg_panel_title_wave"), "the small panel stays itself", panel.title.text)
	var report_rows: Array = report.rows_box.get_children().filter(func(c): return c is Button)
	t.check(report_rows.size() == towers.size(), "the report lists every tower, not only the top three", str(report_rows.size()))
	var centre: Vector2 = g.hud.ui_rect().size * 0.5
	t.check(report.card.get_global_rect().get_center().distance_to(centre) <= 1.5,
		"the report card sits centred on the screen", str(report.card.get_global_rect()))
	t.check(not _walk(report.card).any(func(n): return n is ScrollContainer and n.get_v_scroll_bar().visible),
		"the report never shows a scroll bar")
	var past_rows: Array = report.rows_box.get_children().filter(func(c): return not (c is Button) and c.get_child_count() > 0)
	t.check(past_rows.is_empty(), "no earlier-maps line before a map change", str(past_rows.size()))
	report_rows[0].pressed.emit()
	await t.process_frame
	t.check(not report.visible and g.selected_tower == towers[0], "a report row click selects that tower", str(g.selected_tower))

	t.check(g.hud.card_ui.class_label.text == RU.upper_tr(towers[0].display_name()) and
		g.hud.card_ui.rarity_label.text == RU.upper_tr(body_name),
		"selected tower card shows the individual name and body on its sub-line")

	# --- a new wave: until its first hit the panel keeps the last wave's towers (final polish 2026-11-27, user)
	var rows_before: int = panel.rows_box.get_children().filter(func(c): return c is Button).size()
	g.damage_ledger.start_wave(1)
	panel.refresh(true)
	await t.process_frame
	t.check(panel.rows_box.get_children().filter(func(c): return c is Button).size() == rows_before and rows_before > 0, "a fresh wave shows the last wave's rows until the first hit", str(rows_before))
	t.check(panel.title.text == T.t("dmg_panel_title_last"), "the scope says it is the last wave (v3: hidden title + panel tooltip)", str(panel.title.text))
	g.damage_ledger.new_map()
	panel.refresh(true)
	await t.process_frame
	t.check(panel.rows_box.get_children().any(func(c): return not (c is Button)), "a new map with no damage leaves no damage rows")

	# --- Extra Details (user 2026-11-19): one ability table — which rune mechanic, as which element, how much light
	# control (slow, chill) and heavy control (freeze, stun, push) — with readable column heads
	g.hud.tower_details.open(towers[0])
	await t.process_frame
	t.check(g.hud.tower_details.title.text == towers[0].display_name() and g.hud.tower_details.subtitle.text.contains(body_name),
		"tower details keep the body name on the sub-line")
	t.check(not _labels(g.hud.tower_details).has(T.t("details_by_ability")), "no ability table before any damage or control")
	g.damage_ledger.record(towers[0].tid, 300.0, 300.0, "fire", {"src": "rune", "intent_uid": "r.fire3.burn"})
	g.damage_ledger.record(towers[0].tid, 180.0, 180.0, "ice", {"src": "rune", "intent_uid": "r.ice3.frost_nova"})
	g.damage_ledger.cc(towers[0].tid, "slow", 2.5, "r.ice3.frost_nova")
	g.damage_ledger.cc(towers[0].tid, "slow", 4.0, "r.ice3.frost_nova")
	g.damage_ledger.cc(towers[0].tid, "freeze", 1.5, "r.ice3.frost_nova")
	g.damage_ledger.cc(towers[0].tid, "freeze", 1.5, "r.ice3.frost_nova")
	g.damage_ledger.cc(towers[0].tid, "push", 0.0, "r.burn0.water3.push")
	g.hud.tower_details.set_scope("wave")
	await t.process_frame
	var labels: Array = _labels(g.hud.tower_details)
	t.check(labels.has(T.t("details_by_ability")), "the ability table appears", str(labels))
	for key in ["details_col_ability", "details_col_damage", "details_col_element", "details_col_light_cc", "details_col_heavy_cc"]:
		t.check(labels.has(T.t(key)), "the table names its column: " + key)
	var dec := func(x: String) -> String: return x.replace(".", ",") if T.lang == "tr" else x
	var unit := "sn" if T.lang == "tr" else "s"
	t.check(labels.has("2× · %s %s" % [dec.call("6.5"), unit]), "light control: count and total seconds on the nova row", str(labels))
	t.check(labels.has("2× · %s %s" % [dec.call("3"), unit]), "heavy control: freeze counted apart from slow", str(labels))
	t.check(labels.has("1×"), "an instant push reads as a bare count", str(labels))
	t.check(labels.any(func(l): return l.begins_with("↳ ")), "a grafted ability is marked as a graft row", str(labels))
	t.check(labels.has(str(g.rl.element_name("fire")).capitalize()) and labels.has(str(g.rl.element_name("ice")).capitalize()),
		"each row names its element", str(labels))
	t.check(not labels.any(func(l): return l.contains("r.fire3") or l.contains("r.ice3")), "no raw uid reaches the table", str(labels))
	g.hud.tower_details.close()

	# --- a pure support tower (Marker credit, no damage of its own) still shows its contribution
	g.damage_ledger.start_wave(2)
	g.damage_ledger.support(towers[2].tid, 250.0)
	g.hud.tower_details.open(towers[2])
	await t.process_frame
	var s_labels: Array = _labels(g.hud.tower_details)
	t.check(s_labels.has(T.t("details_support")), "a pure support tower shows its support section", str(s_labels))
	t.check(not s_labels.has(T.t("dmg_none")), "no blanket no-damage line while a contribution exists", str(s_labels))
	t.check(not s_labels.has(T.t("details_sources")), "a zero-damage tower shows no empty sources section")
	t.check(not s_labels.has(T.t("details_total")), "the damage tiles stay hidden at zero damage")
	g.hud.tower_details.close()

	# --- a receipt commits through its single gold Continue (the old option row is gone)
	var pois: Array = g.map.pois.filter(func(p): return p.kind in ["caravan", "runestone", "cave"])
	if not pois.is_empty():
		var poi_id := str(pois[0].id)
		g.structures._open({"mode": "receipt", "poi": poi_id, "lines": ["+480 mana"], "story": T.t("story_seraph_loss_0")})
		g.hud.refresh()
		await t.process_frame
		var modal = g.hud.structure_decision
		t.check(modal.options.is_empty() and not modal.confirm_button.disabled, "a receipt carries exactly one action", str(modal.options.size()))
		var story: Label = modal.get_node("DecisionPanel").find_child("DecisionStory", true, false)
		t.check(story != null and story.visible and story.text.length() > 0, "the story block shows apart from the outcome")
		modal.confirm_button.pressed.emit()
		await t.process_frame
		t.check(not g.hud.structure_decision.visible or g.hud.structure_decision.archetype != "receipt",
			"the gold Continue commits the receipt (nothing swallows it)")
		if g.hud.structure_decision.visible:
			g.hud.structure_decision._cancel()
	else:
		t.check(false, "the fixture map carries a receipt-capable POI")

	# --- gambler: a blank bet opens as the reveal ritual; a won die becomes the paid escrow
	var ms = g.merchants
	var gid := "vn3test_gambler"
	var m: Dictionary = ms._v2_merchant(gid, castle)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	m.v2 = Offers.identity(rng, "gambler", 2)
	m.archetype = ms.V2_ARCHETYPE["gambler"]
	m.offers = ms._v2_offers(gid, m.v2, rng, 0)
	ms.traveling[gid] = m
	ms._join(gid)
	var packs: Array = m.offers.filter(func(o): return o.v2.type == "pack" and not o.sold)
	var dies: Array = m.offers.filter(func(o): return o.v2.type == "die" and not o.sold)
	t.check(not packs.is_empty() or not dies.is_empty(), "the gambler sells bets", str([packs.size(), dies.size()]))
	var g_stones: int = g.stones
	var blank: Dictionary = {}
	for o in packs:
		for s in 400:
			o.v2.seed = s
			if Offers.open(g, o.v2, m.v2) is Array and (Offers.open(g, o.v2, m.v2) as Array).is_empty():
				blank = o
				break
		if not blank.is_empty(): break
	if not blank.is_empty():
		var paid := int(blank.price)
		t.check(ms.buy_offer(gid, str(blank.id)), "a blank bet is bought")
		t.check(g.stones == g_stones - paid and ms.pending.is_empty() and not ms.reveal.is_empty(),
			"a blank keeps the payment and reveals instead of delivering", str([g.stones, ms.reveal]))
		g.hud.pack_stage.sync()
		await t.process_frame
		for _i in 60: await t.process_frame      # the dust beat settles
		t.check(g.hud.pack_stage.visible and g.hud.pack_stage.blank_continue.visible,
			"the blank opens as a ritual with one gold Continue")
		g.hud.pack_stage._close_blank()
		await t.process_frame
		t.check(ms.reveal.is_empty() and not g.hud.pack_stage.visible, "the Continue clears the reveal")
	else:
		t.check(false, "a blank-capable bet exists in the fixture stock")
	var die: Dictionary = {}
	for o in dies:
		for s in 400:
			o.v2.seed = s
			var r = Offers.open(g, o.v2, m.v2)
			if r is Array and not (r as Array).is_empty():
				die = o
				break
		if not die.is_empty(): break
	if not die.is_empty():
		var free_before: int = g.armory.count(null) + g.store.free_slots()
		t.check(ms.buy_offer(gid, str(die.id)), "a die bet is bought")
		t.check(not ms.pending.is_empty() and ms.pending.options.size() == 1 and bool(ms.pending.get("die", false)) and int(ms.pending.kept) == 1,
			"a won die becomes the paid escrow for the opening ritual", str(ms.pending))
		t.check(g.armory.count(null) + g.store.free_slots() == free_before, "the die result has not dropped into a bag yet")
		g.hud.pack_stage.sync()
		await t.process_frame
		t.check(g.hud.pack_stage.visible, "the won die opens the ritual")
		t.check(g.hud.pack_stage.title_label.text == T.t("v8_die_title"), "the die ritual is titled Die, not a pack", g.hud.pack_stage.title_label.text)
		t.check(g.hud.pack_stage.counter.text.is_empty(), "the die ritual shows no choose-N-of-M helper line", g.hud.pack_stage.counter.text)
		t.check(not g.hud.pack_stage.keep_button.visible, "the take button stays hidden while the die is still face down")
		for _i in 20: await t.process_frame
		t.check(g.hud.pack_stage.revealed == 0, "the die stays face down until the player turns it (user 9 Dec)")
		g.hud.pack_stage.finish_ritual()     # the player's click / Space, fast-forwarded through the real flip
		t.check(g.hud.pack_stage.keep_button.visible and not g.hud.pack_stage.keep_button.disabled,
			"the die's gold button is live after the flip", g.hud.pack_stage.keep_button.text)
		t.check(g.hud.pack_stage.keep_button.text != T.t("v8_take_name", {"name": ""}),
			"the take button names the die result", g.hud.pack_stage.keep_button.text)
		g.hud.pack_stage.keep_button.pressed.emit()
		await t.process_frame
		t.check(ms.pending.is_empty(), "the die's take button delivers the escrow once")
		t.check(g.armory.count(null) + g.store.free_slots() == free_before - 1,
			"the delivery lands after the ritual")
	else:
		t.check(false, "a die offer exists in the fixture stock")
	var blank_die: Dictionary = {}
	for o in dies:
		if o.sold: continue
		for s in 400:
			o.v2.seed = s
			var r2 = Offers.open(g, o.v2, m.v2)
			if r2 is Array and (r2 as Array).is_empty():
				blank_die = o
				break
		if not blank_die.is_empty(): break
	if not blank_die.is_empty():
		t.check(ms.buy_offer(gid, str(blank_die.id)) and ms.pending.is_empty() and not ms.reveal.is_empty() and bool(ms.reveal.get("die", false)),
			"a blank die keeps the payment and goes to the reveal ritual", str(ms.reveal))
		g.hud.pack_stage.sync()
		var blank_die_wait := 0     # the result line lands after the crack + settle beat
		while g.hud.pack_stage.counter.text != T.t("merchant_v2_blank_die") and blank_die_wait < 900:
			await t.process_frame
			blank_die_wait += 1
		t.check(g.hud.pack_stage.visible and g.hud.pack_stage.blank_continue.visible and not g.hud.pack_stage.blank_continue.disabled and g.hud.pack_stage.counter.text == T.t("merchant_v2_blank_die"),
			"a blank die opens its own ritual face with the die result line", g.hud.pack_stage.counter.text)
		g.hud.pack_stage._close_blank()
		await t.process_frame
		t.check(ms.reveal.is_empty(), "the Continue clears the blank die reveal")
	else:
		t.check(true, "no second unsold die offer left for the blank-die path (fixture keeps one)")
	var tw = towers[0]
	# 6 Dec notes: a donor without its own graft has no satellite (no copy of itself circles it)
	tw.set_rune(t.node("fire", 3, {"fire_hit": [t.node("ice")]}))
	tw._process(0.0)
	var plain: Node3D = null
	for child in tw.orbit.get_children():
		if child.has_meta("orbit_i"):
			plain = child
			break
	t.check(is_instance_valid(plain) and not plain.has_meta("satellite"), "a depth-2 donor has no satellite")
	# a third-depth graft (the ice donor carries its own graft) circles its donor as a smaller rune
	tw.set_rune(t.node("fire", 3, {"fire_hit": [t.node("ice", 2, {"ice_hit": [t.node("electric")]})]}))
	tw._process(0.0)
	var donor: Node3D = null
	for child in tw.orbit.get_children():
		if child.has_meta("orbit_i"):
			donor = child
			break
	if t.check(is_instance_valid(donor) and donor.has_meta("satellite"), "a depth-3 graft circles its donor"):
		var satellite: Node3D = donor.get_meta("satellite")
		var size_ratio := satellite.scale.x / donor.scale.x
		var radius: float = donor.get_meta("satellite_radius")
		var relative := satellite.position - donor.position
		var phase_before := atan2(relative.z, relative.x)
		tw._process(0.15)
		relative = satellite.position - donor.position
		var angle := wrapf(atan2(relative.z, relative.x) - phase_before, -PI, PI)
		t.check(is_equal_approx(size_ratio, 0.45) and is_equal_approx(relative.length(), radius),
			"satellite has 45 percent scale and holds its orbit radius")
		t.check(is_equal_approx(angle, 0.15 * 1.4 * 2.5), "satellite angular speed is 2.5 times its donor's")
		tw.set_rune(null)
		t.check(satellite.get_parent() == null, "unsocketing removes the satellite immediately")
	t.finish()


func _walk(node) -> Array:
	var out: Array = []
	if node is Node:
		out.append(node)
		for c in node.get_children():
			out.append_array(_walk(c))
	return out


func _labels(of) -> Array:
	var out: Array = []
	for n in _walk(of):
		if n is Label:
			out.append(str(n.text))
		elif n.get("title_text") != null and not str(n.get("title_text")).is_empty():
			# Rune Language RU.SectionHeadControl draws its carved section title in _draw()
			out.append(str(n.get("title_text")))
	return out
