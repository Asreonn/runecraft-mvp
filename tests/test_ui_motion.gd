extends RefCounted
## Headless lifecycle, accessibility, interruption and real shop/escrow invariants. GPU timing is a host gate.
const Motion := preload("res://ui/ui_motion.gd")
const RU := preload("res://ui/rune_ui.gd")
const Fx := preload("res://ui/ui_fx.gd")
const Slot := preload("res://ui/slot.gd")
const Primitives := preload("res://ui/ui_primitives.gd")

func run(g, t) -> void:
	t.context = "ui_motion"
	var saved: bool = RU.reduced_motion
	g.apply_setting("reduced_motion", false)
	g.hud.select_tab("shop")
	var panel_tw: Tween = g.hud.right_panel.get_meta("motion_tw")
	t.check(panel_tw != null and panel_tw.is_running(), "real right panel starts its entrance")
	panel_tw.custom_step(Motion.OPEN + 0.01)
	t.check(g.hud.right_panel.scale == Vector2.ONE and g.hud.right_panel.modulate.a == 1.0, "real right panel settles")
	g.hud.set_panel_collapsed(true)
	t.check(g.hud.panel_collapsed and not g.hud.right_panel.visible, "real right panel closes without waiting")
	var exit_tw: Tween = g.hud.right_panel.get_meta("motion_exit").tween
	exit_tw.pause() # Isolate deferred layout from wall-clock frame length on a loaded headless host.
	g.hud._fit_panel()
	g.hud._fit_panel.call_deferred()
	await t.process_frame
	t.check(g.hud.right_panel.has_meta("motion_exit"), "deferred panel fitting preserves close fade")
	g.hud.select_tab("craft", false)
	t.check(g.hud.right_panel.has_node("PanelArt") and g.hud.right_panel.scale == Vector2.ONE, "rapid tab reopen restores authored panel hierarchy")
	g.hud.select_tab("shop")
	var page: Control = g.hud.pages.shop
	var page_tw: Tween = page.get_meta("motion_tw")
	g.hud.select_tab("shop", false)
	t.check(not page_tw.is_valid() and page.modulate.a == 1.0 and page.scale == Motion.rest_scale(page), "nonanimated tab restore cancels active page entrance")
	var merchant: Control = g.hud.merchant_panel
	var merchant_tw: Tween = Motion.open(merchant._contents)
	merchant.show_merchant(merchant.merchant_id, 0)
	t.check(not merchant_tw.is_valid() and merchant._contents.modulate.a == 1.0, "idempotent merchant restore cancels content entrance")
	var inspected: Dictionary = t.node("fire", 3)
	g.inventory[0] = inspected
	var inspector: Control = g.hud.inspector
	inspector.show_rune(inspected)
	var inspector_tw: Tween = inspector.panel.get_meta("motion_tw")
	inspector.hide_inspector()
	t.check(not inspector_tw.is_valid() and inspector.panel.modulate.a == 1.0 and inspector.panel.scale == Vector2.ONE, "real inspector close settles its inner frame")
	t.check(inspector.node == null and inspector._icon_node == inspected and inspector.tree.root_item != null, "closed inspector retains only its visual rune and tree through fade")
	var inspector_exit: Tween = inspector.get_meta("motion_exit").tween
	inspector_exit.custom_step(Motion.CLOSE + 0.01)
	await t.process_frame
	t.check(inspector._icon_node == null and inspector.tree.root_item == null, "inspector clears retained presentation after fade")
	var receipt_pois: Array = g.map.pois.filter(func(p): return g.structures.data().kinds.has(str(p.kind)))
	var receipt_poi: String = str(receipt_pois[0].id)
	g.structures._receipt(receipt_poi, ["motion receipt one"])
	var decision: Control = g.hud.structure_decision
	var decision_tw: Tween = decision.panel.get_meta("motion_tw")
	decision_tw.custom_step(Motion.OPEN + 0.01)
	g.structures._receipt(receipt_poi, ["motion receipt two"])
	t.check(decision.panel.get_meta("motion_tw") == decision_tw and decision.panel.modulate.a == 1.0, "open structure content update does not restart transparent entrance")
	g.structures._close()
	var host: Control = Control.new()
	host.size = Vector2(600, 400)
	g.hud.root.add_child(host)
	var panel: Control = Control.new()
	panel.size = Vector2(160, 100)
	panel.position = Vector2(70, 30)
	panel.scale = Vector2.ONE * 0.84
	host.add_child(panel)
	var child: Button = Button.new()
	child.size = Vector2(40, 30)
	panel.add_child(child)
	var tw: Tween = Motion.open(panel)
	t.check(tw != null and tw.is_running(), "opening tween starts")
	t.check(panel.scale.is_equal_approx(Vector2.ONE * 0.84 * Motion.START_SCALE) and is_zero_approx(panel.modulate.a), "entrance starts at authored scale times START_SCALE (1.0: 1:1 UI) and zero opacity")
	tw.custom_step(Motion.OPEN + 0.01)
	t.check(not tw.is_running() and panel.scale.is_equal_approx(Vector2.ONE * 0.84) and is_equal_approx(panel.modulate.a, 1.0), "opening finishes at authored transform")
	var interrupted: Tween = Motion.open(panel)
	var replacement: Tween = Motion.open(panel)
	t.check(not interrupted.is_valid() and replacement.is_running(), "reopening kills the older entrance tween")
	replacement.custom_step(Motion.OPEN + 0.01)
	Motion.close(panel)
	t.check(not panel.visible and host.has_node("MotionExit"), "close hides logical surface immediately and starts a visual exit")
	t.check(child.mouse_filter == Control.MOUSE_FILTER_IGNORE, "exit echo cannot intercept input")
	Motion.open(panel, false)
	t.check(panel.visible and child.get_parent() == panel and child.mouse_filter == Control.MOUSE_FILTER_STOP, "rapid reopen restores children and input synchronously")
	Motion.close(panel)
	await t.wait_until(func(): return child.get_parent() == panel and not host.has_node("MotionExit"), 1000)
	t.check(child.get_parent() == panel and not host.has_node("MotionExit"), "finished close restores hierarchy and frees its echo")
	# A freed owner must not leave the detached exit branch alive.
	var doomed: Control = Control.new()
	host.add_child(doomed)
	doomed.add_child(Control.new())
	Motion.close(doomed)
	doomed.queue_free()
	await t.process_frame
	await t.process_frame
	t.check(not host.has_node("MotionExit"), "owner teardown frees active exit echo")
	# The entrance belongs to an inner frame; closure belongs to the outer input catcher.
	var inner: Control = Control.new()
	panel.add_child(inner)
	var inner_tw: Tween = Motion.open(inner)
	Motion.close(panel)
	t.check(not inner_tw.is_valid() and inner.scale == Vector2.ONE and inner.modulate.a == 1.0, "outer close settles interrupted inner frame before exit")
	Motion.open(panel, false)
	inner_tw = Motion.open(inner)
	Motion.close(panel, false)
	t.check(not inner_tw.is_valid() and inner.modulate.a == 1.0 and not panel.has_meta("motion_exit"), "nonanimated close also settles inner entrance")
	Motion.open(panel, false)
	tw = Motion.open(panel)
	RU.reduced_motion = true
	Motion.close(panel)
	t.check(not tw.is_valid() and panel.scale.is_equal_approx(Vector2.ONE * 0.84) and panel.modulate.a == 1.0, "reduced motion close settles interrupted entrance")
	t.check(Motion.open(panel) == null and panel.scale.is_equal_approx(Vector2.ONE * 0.84) and panel.modulate.a == 1.0, "reduced motion opens immediately")
	t.check(is_zero_approx(Motion.duration(Motion.OPEN)), "reduced motion duration is zero")
	Motion.close(panel)
	t.check(not panel.visible and child.get_parent() == panel, "reduced motion close creates no echo")
	var before: int = host.get_child_count()
	Fx.land(host, Vector2.ZERO, Color.CYAN)
	Fx.bolt(host, Vector2.ZERO, Vector2.ONE, Color.CYAN)
	t.check(host.get_child_count() == before, "reduced motion skips transient light and travel nodes")
	RU.reduced_motion = false
	var scaled: Button = Button.new()
	scaled.scale = Vector2(0.8, 0.7)
	host.add_child(scaled)
	Primitives.attach_button_fx(scaled)
	scaled.mouse_entered.emit()
	var button_tw: Tween = scaled.get_meta("btn_fx_tween")
	button_tw.custom_step(Motion.HOVER + 0.01)
	t.check(scaled.scale.is_equal_approx(Vector2(0.8, 0.7) * (1.02 if Motion.SCALE_MOTION else 1.0)), "hover preserves authored button scale (1:1 UI: no hover scale)")
	RU.reduced_motion = true
	scaled.mouse_exited.emit()
	t.check(scaled.scale.is_equal_approx(Vector2(0.8, 0.7)), "reduced motion restores authored button scale")
	var fixed_scale: Button = Button.new()
	fixed_scale.scale = Vector2(0.6, 0.9)
	host.add_child(fixed_scale)
	Primitives.attach_button_fx(fixed_scale, false)
	fixed_scale.button_down.emit()
	t.check(fixed_scale.scale == Vector2(0.6, 0.9), "scale opt-out preserves button transform with reduced motion")
	RU.reduced_motion = false
	var chip: PanelContainer = PanelContainer.new()
	chip.position = Vector2(20, 20)
	chip.size = Vector2(120, 60)
	var chip_style: StyleBoxFlat = StyleBoxFlat.new()
	chip_style.content_margin_left = 16.0
	chip_style.content_margin_top = 10.0
	chip.add_theme_stylebox_override("panel", chip_style)
	host.add_child(chip)
	Fx.land(chip, chip.size * 0.5, Color.CYAN)
	var light: Control = chip.get_node("LandingLight")
	var light_origin: Vector2 = chip.get_global_transform().origin
	await t.process_frame
	t.check(light.global_position.is_equal_approx(light_origin), "reward light overlay ignores container margins after layout")
	before = host.get_child_count()
	for i in 100: Fx.land(host, Vector2(50, 50), Color.CYAN)
	t.check(t.get_nodes_in_group("ui_transient_fx").size() <= Fx.MAX_EFFECTS, "burst storm has a hard live effect cap")
	# 2026-11-27: the landing light's soft bloom (no rays) breathes out over LIGHT × 2.2
	await t.wait_until(func(): return t.get_nodes_in_group("ui_transient_fx").is_empty(), 2000)
	t.check(t.get_nodes_in_group("ui_transient_fx").is_empty() and host.get_child_count() == before, "all capped light nodes are reclaimed")
	var slot: Control = Slot.new(g, "inv")
	slot.size = Vector2(48, 48)
	host.add_child(slot)
	var drops: Array[int] = [0]
	slot.can_drop = func(d): return d.get("ok", false)
	slot.on_drop = func(_d): drops[0] += 1
	var origin: Vector2 = slot.position
	slot._drop_data(Vector2.ZERO, {"src": "inv", "ok": false})
	t.check(drops[0] == 0 and slot.invalid_flash == 1.0, "invalid drop shows red edge without calling transaction")
	await t.wait_until(func(): return slot.position.is_equal_approx(origin) and is_zero_approx(slot.invalid_flash), 1000)
	t.check(slot.position.is_equal_approx(origin) and is_zero_approx(slot.invalid_flash), "invalid shake and red edge settle exactly")
	slot._drop_data(Vector2.ZERO, {"src": "inv", "ok": true})
	t.check(drops[0] == 1 and (slot.scale.x > 1.0 or slot.modulate.r > 1.0), "valid drop commits once and starts landing pop (1:1 UI: a light flash)")
	# Real storefront callbacks: motion modes charge exactly the native price, fill exactly one cell immediately.
	for reduced in [false, true]:
		g.apply_setting("reduced_motion", reduced)
		g.hud.open_merchant("castle")
		var cost: int = g.rune_cost("fire")
		var mana: float = g.mana
		var stones: int = g.stones
		var free: int = g.store.free_slots()
		var destination: int = g.first_free_inv()
		g.hud.shop_slots.fire.pressed.emit()
		t.check(g.mana == mana - cost and g.stones == stones and g.store.free_slots() == free - 1, "shop transaction is immediate with reduced_motion=%s" % reduced)
		t.check(g.inventory[destination].rune == "fire" and g.inventory[destination].grade == 1, "same purchased item with reduced_motion=%s" % reduced)
		var bought: String = var_to_str(g.inventory[destination])
		g.hud.animate_purchase(g.inventory[destination], g.hud.shop_slots.fire)
		t.check(g.mana == mana - cost and g.store.free_slots() == free - 1 and var_to_str(g.inventory[destination]) == bought, "replaying purchase VFX cannot buy or mutate an item")
		g.hud.open_menu()
		t.check(g.hud.menu_open and g.paused, "menu pause commits before motion ends")
		g.hud.close_menu()
		t.check(not g.hud.menu_open and not g.hud.menu_modal.visible, "menu closes synchronously")
	# The visual reveal gates hidden faces; only an explicit click can settle the already-paid escrow.
	var ms = g.merchants
	var cell: Vector2i = g.map.castle
	ms.traveling["motion_pack"] = {"id": "motion_pack", "cell": [cell.x, cell.y], "discovered_wave": 0, "expires_wave": 999, "offers": [{"id": "motion_offer", "type": "pack", "pack": {"kind": "tower_any", "size": "small", "quality": "common"}, "price": 8, "currency": "stones", "sold": false}]}
	g.apply_setting("reduced_motion", false)
	t.check(ms.buy_offer("motion_pack", "motion_offer"), "real paid pack enters escrow")
	var stage = g.hud.pack_stage
	stage.sync()
	var escrow: Dictionary = ms.pending.duplicate(true)
	stage._select(0)
	t.check(stage.revealed == 0 and stage.selected.is_empty() and ms.pending == escrow, "face-down cards preserve paid escrow and reject early clicks")
	stage.finish_ritual()     # loot ritual v4: every remaining step through its real callbacks (DECISIONS 29 Nov)
	t.check(stage.revealed == stage.cards.size() and not stage.confirm.disabled, "real flip callbacks enable visible cards")
	var expected: Dictionary = ms.pending.options[0].duplicate(true)
	expected.paid = 8
	var armory_free: int = g.armory.count(null)
	var paid_stones: int = g.stones
	stage._select(0)                # user 9 Dec 2026: a click only chooses; the gold Keep button takes it
	t.check(not ms.pending.is_empty() and stage.selected == [0], "a revealed card click only selects it")
	stage._resolve_selected()
	t.check(ms.pending.is_empty() and g.armory.count(null) == armory_free - 1 and g.stones == paid_stones, "Keep delivers the chosen card once without another fee")
	t.check(g.armory.any(func(it): return it is Dictionary and it == expected), "pack delivers the exact seeded item with its paid stake")
	var next_offer: Dictionary = ms.traveling.motion_pack.offers[0].duplicate(true)
	next_offer.id = "motion_offer_reduced"
	next_offer.sold = false
	ms.traveling.motion_pack.offers.append(next_offer)
	g.apply_setting("reduced_motion", true)
	t.check(ms.buy_offer("motion_pack", next_offer.id), "reduced motion pack uses the same payment path")
	stage.sync()
	t.check(stage.revealed == stage.cards.size() and not stage.confirm.disabled, "reduced motion shows every card face up immediately")
	t.check(stage._animations.is_empty() and stage.cards.all(func(c): return c.get_node("Front").visible and c.scale == Vector2.ONE), "reduced motion reveals pack cards without tweens")
	armory_free = g.armory.count(null)
	paid_stones = g.stones
	stage._select(0)
	stage._resolve_selected()
	t.check(ms.pending.is_empty() and g.armory.count(null) == armory_free - 1 and g.stones == paid_stones, "reduced motion pack delivers once on Keep")
	g.apply_setting("reduced_motion", false)
	g.notify("motion toast")
	g.hud._update_live(0.0)
	g.message_t = 0.01
	g.hud._update_live(0.0)
	t.check(g.hud.toast.modulate.a < 0.1, "toast has a short final fade")
	g.notify("motion toast")
	g.hud._update_live(0.0)
	var toast_tw: Tween = g.hud.toast.get_meta("motion_tw")
	t.check(toast_tw.is_running() and g.hud.toast.modulate.a == 1.0, "repeating the same toast restarts an opaque scale entrance")
	toast_tw.custom_step(Motion.OPEN + 0.01)
	t.check(g.hud.toast.modulate.a == 1.0, "repeated toast returns to full opacity")
	await t.wait_until(func():
		return t.get_nodes_in_group("ui_transient_fx").is_empty() \
			and t.get_nodes_in_group("ui_motion_exit").is_empty(), 2000)
	t.check(t.get_nodes_in_group("ui_transient_fx").is_empty(), "purchase and pack lights leave no live effect nodes")
	t.check(not stage.visible and t.get_nodes_in_group("ui_motion_exit").is_empty(), "pack close leaves no exit echo")
	t.check(stage._card_row.get_child_count() == 0, "closed pack reclaims cards and persistent legendary rays")
	host.queue_free()
	g.apply_setting("reduced_motion", saved)
	t.finish()
