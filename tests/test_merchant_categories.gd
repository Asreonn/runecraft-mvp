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
			# VN3-2b: body singles use the native body quote; when the fixed singles alone exceed the old visit quota
			# (more than one stone per pack left), the quota is unreachable by construction — packs stay >= 1 stone.
			var fixed: int = _stones(stock.filter(func(o): return o.type != "pack"))
			Pools.budget_packs(stock, target)
			quota_ok = quota_ok and (_stones(stock) == target or fixed + stock.filter(func(o): return o.type == "pack").size() > target)
		t.check(guaranteed, archetype + " guarantees authored singles across 512 seeds and four stock cycles")
		t.check(quota_ok, archetype + " exact stone quota across 512 seeds")
	g.seed_value = original_seed
	t.check(Pools.definition("castle").catalogue == ["rune", "body"] and g.hud.shop_slots.size() >= 2 and g.hud.tower_shop_slots.size() >= 2, "castle guarantees both single catalogues from data")
	t.check(Pools.section_for({"type": "pack", "pack": {"kind": "tower_any"}}) == "tower_pack", "any means any tower class")
	t.check(Packs.removed_kinds().has("passive_wild") and not Packs.data().kinds.has("passive_wild"), "VN3-2b: the passive pack kinds are removed but recorded for saved blobs")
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
		for scale_value in [hud.DESIGN_SCALE]:   # one fixed design size (AO1)
			for archetype in archetypes:
				var cfg := Pools.definition(archetype)
				var id: String = "castle" if archetype == "castle" else "layout_" + archetype
				var m: Dictionary = g.merchants.castle if id == "castle" else Fixtures.new().fixture(g, id, archetype)
				var original: Array = m.offers.duplicate(true)
				var count: int = original.filter(func(o): return o.type == "pack").size()
				# VN3-2b: every live pack kind is tower-only, so the split sweep stays inside tower kinds.
				var splits: Array = [count] if cfg.pack_kinds == "tower" else range(count + 1)
				for tower_count in splits:
					m.offers = original.duplicate(true)
					var at := 0
					for offer in m.offers:
						if offer.type == "pack":
							offer.pack.kind = "tower_any" if at < tower_count else "tower_focus"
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
						var heading: Control = panel.product_sections[kind].get_node("RuneHead")   # the visible heading (Heading is a hidden alias)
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
			t.check(panel.visible_sections().is_empty() and not panel.offers.visible and panel.product_sections.values().all(func(s): return not s.visible), "%s %.2f empty stock hides all headings and gaps" % [lang, scale_value])
			t.check(panel.find_children("*", "ScrollContainer", true, false).is_empty(), "merchant stays unscrolled")
			t.check(panel._contents.get_theme_constant("separation") == 20 and panel.singles.get_theme_constant("v_separation") == panel.V_GAP, "Rune Language merchant uses consistent section and card gaps")    # C2 2026-11-22: roomier (user: "too cramped")
			t.check(panel._rune_catalogue.get_node("MerchantRunes7").get_theme_constant("v_separation") == panel.V_GAP, "Rune Language merchant uses consistent rune grid gap")
	# The Turkish castle page reaches its tallest with the traveling-stall switcher visible.
	hud.open_merchant("castle")
	await _settle(t)
	var castle_cards: Array = panel.buttons.values() + hud.shop_slots.values() + hud.tower_shop_slots.values()
	var castle_frame: Rect2 = hud.right_panel.get_global_rect()
	var castle_content: Rect2 = hud.pages.shop.get_global_rect()
	var castle_enclosed := castle_frame.grow(-12.0).encloses(castle_content)
	for card in castle_cards:
		castle_enclosed = castle_enclosed and card.is_visible_in_tree() and castle_content.grow(0.5).encloses(card.get_global_rect())
	t.check(panel._switch_row.is_visible_in_tree() and castle_enclosed, "castle fits with a visible stall switcher", "%s content %s min %s" % [castle_frame, castle_content, panel._contents.get_combined_minimum_size()])
	t.check(castle_cards.all(func(card): return card.size == Vector2(98, 134)), "castle keeps cards at native tile size")
	probe.size = Vector2i(1920, 1280)
	await _settle(t)
	t.check(panel._contents.get_theme_constant("separation") == 20, "castle restores roomy spacing when the viewport grows")
	var file := FileAccess.open("res://tests/artifacts/merchant-layout.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(measured, "  "))
	file.close()
	hud.reparent(parent)
	probe.queue_free()
	T.load_lang("en")
	for id in g.merchants.traveling.keys():
		if str(id).begins_with("layout_") or id == "empty_categories": g.merchants.traveling.erase(id)
	hud.open_merchant("castle")
	await _settle(t)

func _migration(g, t) -> void:
	# These shapes actually shipped before AN11: six packs, or four packs + two passive singles.
	# VN3-2b: the passive singles and the paid passive escrow are dead stock now — the restore drops the
	# unsold passive offers, settles the paid escrow to Mana Stones and the additive migration still adds
	# the guaranteed rune single.
	for archetype in ["pack_trader", "charm_seller"]:
		var id: String = "old_" + archetype
		var m := Fixtures.new().fixture(g, id, archetype)
		var old_cfg := Pools.definition(archetype).duplicate(true)
		old_cfg.erase("single_guarantee")
		old_cfg.product_mix = {"pack": 6} if archetype == "pack_trader" else {"pack": 4}
		var rng := RandomNumberGenerator.new()
		rng.seed = 581
		m.offers = []
		for kind in Pools.kinds(old_cfg, rng):
			m.offers.append(Pools.roll_offer(g, id, old_cfg, kind, rng, m.offers.size(), 0))
		var pack: Dictionary = m.offers.filter(func(o): return o.type == "pack")[0]
		pack.sold = true
		if archetype == "pack_trader":
			g.merchants.pending = {"pack": pack.pack.duplicate(true), "options": Packs.generate(g, g.seed_value, 9, pack.pack), "kept": int(Packs.data().sizes[pack.pack.size].kept), "merchant": id, "offer": pack.id}
			var before: Dictionary = g.serialize()
			var original: Array = m.offers.duplicate(true)
			t.check(g.restore(JSON.parse_string(JSON.stringify(before))), archetype + " old stock restores")
			var after: Dictionary = g.serialize()
			var stock: Array = g.merchants.traveling[id].offers
			t.check(stock.size() == original.size() + 1 and stock.slice(0, original.size()) == original and stock.back().type == "rune", archetype + " migration adds one single and preserves every old offer")
			t.check(after.mana == before.mana and after.stones == before.stones and after.merchants.pending == before.merchants.pending and after.merchants.serial == before.merchants.serial, archetype + " migration preserves stone quote, wallet and paid escrow", "%s %s %s %s %s %s" % [_stones(stock), _stones(original) + int(stock.back().price), after.stones, before.stones, after.merchants.pending == before.merchants.pending, after.merchants.serial == before.merchants.serial])
			t.check(g.saves.check(after) == "" and g.restore(JSON.parse_string(JSON.stringify(after))) and g.serialize() == after, archetype + " migration validates and is idempotent on repeated load")
			g.hud.open_merchant(id)
			for scale_value in [g.hud.DESIGN_SCALE]:
				await _settle(t)
				var panel = g.hud.merchant_panel
				t.check(panel.buttons.values().all(func(card): return g.hud.pages.shop.get_global_rect().grow(0.5).encloses(card.get_global_rect())), archetype + " migrated seven-product worst stock fits at scale " + str(scale_value))
			t.check(g.merchants.confirm_pack([]), archetype + " migrated paid pack remains resolvable")
		else:
			# The shipped charm_seller also held two unsold passive singles and its paid pack was
			# passive-only; both are gone with the passive system.
			for i in 2:
				m.offers.append({"id": "%s_legacy_passive_%d" % [id, i], "type": "passive", "item": {"passive": "echo", "tier": 1}, "price": 12, "currency": "stones", "sold": false})
			g.merchants.pending = {"pack": {"kind": "passive_tempo", "size": "small", "quality": "common"},
				"options": [{"passive": "echo", "tier": 1}, {"passive": "momentum", "tier": 1}], "kept": 1, "merchant": id, "offer": pack.id}
			var before: Dictionary = g.serialize()
			var original: Array = m.offers.duplicate(true)
			var wallet: int = int(before.stones)
			t.check(g.restore(JSON.parse_string(JSON.stringify(before))), archetype + " old passive stock restores")
			var after: Dictionary = g.serialize()
			var stock: Array = g.merchants.traveling[id].offers
			t.check(stock.size() == original.size() - 1 and not stock.any(func(o): return str(o.get("type", "")) == "passive") and stock.back().type == "rune", archetype + " migration drops the dead passive singles and adds the rune single")
			t.check(g.merchants.pending.is_empty() and int(after.stones) == wallet + preload("res://scripts/packs.gd").removed_value({"passive": "echo", "tier": 1}, g.economy.tower_cost(0, false)), archetype + " paid passive escrow settles to the kept-count best value", str(int(after.stones) - wallet))
			t.check(g.saves.check(after) == "" and g.restore(JSON.parse_string(JSON.stringify(after))) and g.serialize() == after, archetype + " settled migration validates and is idempotent")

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
