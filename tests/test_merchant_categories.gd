extends RefCounted
## AN8/AN11: actual unscrolled controls, finite stock guarantees and additive migration.
const Pools := preload("res://scripts/merchant_pools.gd")
const Packs := preload("res://scripts/packs.gd")
const Fixtures := preload("res://tests/test_merchant_pools.gd")
const T := preload("res://ui/i18n.gd")
const ORDER := ["rune", "body", "tower_pack", "rune_pack"]

func run(g, t) -> void:
	t.context = "merchant_categories"
	var original_seed: int = g.seed_value
	for archetype in Pools.enabled_ids():
		var cfg := Pools.definition(archetype)
		var guaranteed := true
		var quota_ok := true
		for seed_id in 512:
			g.seed_value = seed_id
			var stock := Pools.roll(g, "guarantee", archetype, seed_id % 4)
			for kind in cfg.single_guarantee:
				guaranteed = guaranteed and stock.filter(func(o): return o.type == kind).size() >= int(cfg.single_guarantee[kind])
			guaranteed = guaranteed and stock.any(func(o): return o.type in ["body", "rune"])
			var target := _stones(g.merchants._stock("guarantee", 0, true))
			Pools.budget_packs(stock, target)
			quota_ok = quota_ok and _stones(stock) == target
		t.check(guaranteed, archetype + " guarantees authored singles across 512 seeds and four stock cycles")
		t.check(quota_ok, archetype + " exact stone quota across 512 seeds")
	g.seed_value = original_seed
	t.check(Pools.definition("castle").catalogue == ["rune", "body"] and g.hud.shop_slots.size() >= 2 and g.hud.tower_shop_slots.size() >= 2, "castle guarantees both single catalogues from data")
	t.check(Pools.section_for({"type": "pack", "pack": {"kind": "tower_any"}}) == "tower_pack", "any means any tower class")
	t.check(Pools.section_for({"type": "pack", "pack": {"kind": "passive_wild"}}) == "rune_pack" and Packs.data().kinds.passive_wild.type == "passive", "wild means any passive, without changing pack contents")
	await _layout(g, t)
	await _migration(g, t)
	t.finish()

func _layout(g, t) -> void:
	var hud = g.hud
	var panel = hud.merchant_panel
	var parent: Node = hud.get_parent()
	var probe := SubViewport.new()
	probe.disable_3d = true
	probe.render_target_update_mode = SubViewport.UPDATE_DISABLED
	probe.size = Vector2i(1920, 1080)
	t.root.add_child(probe)
	hud.reparent(probe)
	var archetypes := ["castle"] + Pools.enabled_ids()
	var measured := []
	for lang in ["en", "tr"]:
		T.load_lang(lang)
		for scale_value in [1.0, 0.85]:
			hud.apply_ui_scale(scale_value)
			for archetype in archetypes:
				var cfg := Pools.definition(archetype)
				var id: String = "castle" if archetype == "castle" else "layout_" + archetype
				var m: Dictionary = g.merchants.castle if id == "castle" else Fixtures.new().fixture(g, id, archetype)
				var original: Array = m.offers.duplicate(true)
				var count: int = original.filter(func(o): return o.type == "pack").size()
				var splits: Array = [count] if cfg.pack_kinds == "tower" else [0] if cfg.pack_kinds == "passive" else range(count + 1)
				for tower_count in splits:
					m.offers = original.duplicate(true)
					var at := 0
					for offer in m.offers:
						if offer.type == "pack":
							offer.pack.kind = "tower_any" if at < tower_count else "passive_wild"
							at += 1
					hud.open_merchant(id)
					await _settle(t)
					var label := "%s %s %.2f split%d/%d" % [archetype, lang, scale_value, tower_count, count]
					var expected := []
					for kind in ORDER:
						var has_product: bool = (id == "castle" and kind in cfg.catalogue) or m.offers.any(func(o): return _category(o) == kind)
						if has_product: expected.append(kind)
					t.check(Array(panel.visible_sections()) == expected, label + " only nonempty headings in reading order", str(panel.visible_sections()))
					var cards: Array = panel.buttons.values()
					if id == "castle": cards += hud.shop_slots.values() + hud.tower_shop_slots.values()
					var frame: Rect2 = hud.right_panel.get_global_rect()
					var content: Rect2 = hud.pages.shop.get_global_rect()
					var enclosed := true
					var outside := ""
					for card in cards:
						var ok: bool = card.is_visible_in_tree() and content.grow(0.5).encloses(card.get_global_rect())
						if not ok and outside == "": outside = "%s %s" % [card.name, card.get_global_rect()]
						enclosed = enclosed and ok
					t.check(enclosed and frame.encloses(content) and hud.root.get_global_rect().encloses(frame), label + " every card fits panel interior and screen", "%s content %s min %s first outside %s" % [frame, content, panel._contents.get_combined_minimum_size(), outside])
					var separated := true
					for i in cards.size():
						for j in range(i + 1, cards.size()):
							separated = separated and not cards[i].get_global_rect().intersects(cards[j].get_global_rect())
					for kind in expected:
						var heading: Control = panel.product_sections[kind].get_node("Heading")
						for card in cards:
							separated = separated and not heading.get_global_rect().intersects(card.get_global_rect())
					t.check(separated, label + " cards and headings never overlap")
					measured.append({"fixture": label, "sections": expected, "height": panel._contents.get_combined_minimum_size().y, "section_gap": panel._contents.get_theme_constant("separation"), "card_gap": panel.singles.get_theme_constant("v_separation"), "rune_gap": panel._rune_catalogue.get_node("MerchantRunes7").get_theme_constant("v_separation")})
				m.offers = original
			# Nothing sold or empty should create a phantom category or spacer.
			var empty := Fixtures.new().fixture(g, "empty_categories", "pack_trader")
			empty.offers = []
			hud.open_merchant("empty_categories")
			await _settle(t)
			t.check(panel.visible_sections().is_empty() and not panel.offers.visible and panel._contents.get_combined_minimum_size().y == panel._contents.get_child(0).get_combined_minimum_size().y, "%s %.2f empty stock hides all headings and gaps" % [lang, scale_value])
			t.check(panel.find_children("*", "ScrollContainer", true, false).is_empty(), "merchant stays unscrolled")
			t.check(panel._contents.get_theme_constant("separation") == (24 if scale_value == 0.85 else 12) and panel.singles.get_theme_constant("v_separation") == (18 if scale_value == 0.85 else 12), "scale change updates section and card breathing room")
			t.check(panel._rune_catalogue.get_node("MerchantRunes7").get_theme_constant("v_separation") == (14 if scale_value == 0.85 else 8), "scale change updates rune grid spacing")
	var file := FileAccess.open("res://tests/artifacts/merchant-layout.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(measured, "  "))
	file.close()
	hud.reparent(parent)
	probe.queue_free()
	hud.apply_ui_scale(1.0)
	T.load_lang("en")
	for id in g.merchants.traveling.keys():
		if str(id).begins_with("layout_") or id == "empty_categories": g.merchants.traveling.erase(id)
	hud.open_merchant("castle")
	await _settle(t)

func _migration(g, t) -> void:
	# These shapes actually shipped before AN11: six packs, or four packs + two passives.
	for archetype in ["pack_trader", "charm_seller"]:
		var id: String = "old_" + archetype
		var m := Fixtures.new().fixture(g, id, archetype)
		var old_cfg := Pools.definition(archetype).duplicate(true)
		old_cfg.erase("single_guarantee")
		old_cfg.product_mix = {"pack": 6} if archetype == "pack_trader" else {"pack": 4, "passive": 2}
		var rng := RandomNumberGenerator.new()
		rng.seed = 581
		m.offers = []
		for kind in Pools.kinds(old_cfg, rng):
			m.offers.append(Pools.roll_offer(g, id, old_cfg, kind, rng, m.offers.size(), 0))
		var pack: Dictionary = m.offers.filter(func(o): return o.type == "pack")[0]
		pack.sold = true
		g.merchants.pending = {"pack": pack.pack.duplicate(true), "options": Packs.generate(g.seed_value, 9, pack.pack), "kept": int(Packs.data().sizes[pack.pack.size].kept), "merchant": id, "offer": pack.id}
		var before: Dictionary = g.serialize()
		var original: Array = m.offers.duplicate(true)
		t.check(g.restore(JSON.parse_string(JSON.stringify(before))), archetype + " old stock restores")
		var after: Dictionary = g.serialize()
		var stock: Array = g.merchants.traveling[id].offers
		t.check(stock.size() == original.size() + 1 and stock.slice(0, original.size()) == original and stock.back().type == "rune", archetype + " migration adds one single and preserves every old offer")
		t.check(_stones(stock) == _stones(original) and after.mana == before.mana and after.stones == before.stones and after.merchants.pending == before.merchants.pending and after.merchants.serial == before.merchants.serial, archetype + " migration preserves stone quote, wallet and paid escrow")
		t.check(g.saves.check(after) == "" and g.restore(JSON.parse_string(JSON.stringify(after))) and g.serialize() == after, archetype + " migration validates and is idempotent on repeated load")
		g.hud.open_merchant(id)
		for scale_value in [1.0, 0.85]:
			g.hud.apply_ui_scale(scale_value)
			await _settle(t)
			var panel = g.hud.merchant_panel
			t.check(panel.buttons.values().all(func(card): return g.hud.pages.shop.get_global_rect().grow(0.5).encloses(card.get_global_rect())), archetype + " migrated seven-product worst stock fits at scale " + str(scale_value))
		g.hud.apply_ui_scale(1.0)
		t.check(g.merchants.confirm_pack([]), archetype + " migrated paid pack remains resolvable")

func _settle(t) -> void:
	for i in 5: await t.process_frame

func _category(offer: Dictionary) -> String:
	if offer.type == "pack":
		return "tower_pack" if Packs.data().kinds[offer.pack.kind].type == "tower" else "rune_pack"
	return "body" if offer.type == "body" else "rune"

func _stones(stock: Array) -> int:
	var total := 0
	for offer in stock:
		if offer.currency == "stones": total += int(offer.price)
	return total
