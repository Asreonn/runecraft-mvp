extends RefCounted
const Towers := preload("res://scripts/towers.gd")
const Packs := preload("res://scripts/packs.gd")

func run(g, t) -> void:
	t.context = "armory"
	t.check(g.INV_SIZE == 24 and g.ARMORY_SIZE == int(Packs.data().armory.size) and Packs.data().armory.placeholder, "separate data-driven placeholder capacity")
	t.fill(g, false)
	t.fill_armory(g, false)
	var passive := {"passive": "echo", "tier": 2}
	var body := {"tower": "volley", "rarity": "common", "rolls": Towers.roll_stats(g.seed_value, 0, "common")}
	var before: Dictionary = g.serialize()
	t.check(not g.inv_put(passive) and not g.inv_put(body) and g.serialize() == before, "rune admission rejects passives and bodies atomically")
	t.check(not g.armory_put(t.node()) and g.serialize() == before, "armory admission rejects runes atomically")
	for cls in Towers.data().classes:
		var cost: int = g.tower_cost()
		var serial: int = maxi(g.next_tid, g.base_tower_serial)
		var buys: int = g.economy.tower_buys
		var wallet: int = g.stones
		var inv: Array = g.inventory.duplicate(true)
		var idx: int = g.armory.find(null)
		t.check(g.buy_base_tower(cls), cls + " base tower purchase")
		t.check(g.armory[idx].tower == cls and g.armory[idx].rarity == "common" and g.armory[idx].rolls == Towers.roll_stats(g.seed_value, serial, "common"), cls + " exact seeded Common purchase")
		t.check(g.stones == wallet - cost and g.economy.tower_buys == buys + 1 and g.base_tower_serial == serial + 1, cls + " exact cost curve and serial")
		t.check(g.inventory == inv and g.towers.is_empty(), cls + " item purchase does not place or touch runes")
	# The growing cost is the same authored economy function used before this change.
	t.check(g.tower_cost() == g.economy.tower_cost(g.economy.tower_buys), "purchase curve equals old build count")
	before = g.serialize()
	t.check(not g.buy_base_tower("missing") and g.serialize() == before, "unknown class atomic")
	g.stones = 0
	before = g.serialize()
	t.check(g.buy_base_tower_reason("volley") == "merchant_stones" and not g.buy_base_tower("volley") and g.serialize() == before, "short stones atomic")
	g.stones = 99999
	t.fill_armory(g, true)
	before = g.serialize()
	t.check(g.buy_base_tower_reason("volley") == "merchant_full" and not g.buy_base_tower("volley") and g.serialize() == before, "full armory base purchase atomic")
	t.check(not g.buy_passive_pack() and g.serialize() == before, "full armory passive pack atomic")
	var contract := {"id": "body_contract", "type": "body", "item": body, "price": 4, "currency": "stones", "sold": false}
	g.merchants.castle.offers = [contract]
	before = g.serialize()
	t.check(g.merchants.offer_reason("castle", "body_contract") == "merchant_full" and not g.merchants.buy_offer("castle", "body_contract") and g.serialize() == before, "full armory contract is atomic with rune space")
	t.check(g.buy_rune("fire"), "full armory leaves rune purchases available")
	# Compatibility build bypasses item storage, with the exact old id-based roll.
	g.chosen_class = "trapper"
	var tid: int = g.next_tid
	var buys: int = g.economy.tower_buys
	var wallet: int = g.stones
	var cost: int = g.tower_cost()
	var armory: Array = g.armory.duplicate(true)
	var tower = t.build(g)
	if tower != null:
		t.check(tower.rolls == Towers.roll_stats(g.seed_value, tid, "common") and tower.tower_class == "trapper", "try_build preserves legacy rolls and chosen class")
		t.check(g.stones == wallet - cost and g.economy.tower_buys == buys + 1 and g.armory == armory, "try_build exact old cost without armory reservation")
		tower.configure("volley", "rare", Towers.roll_stats(g.seed_value, tower.tid, "rare"))
		tower.passives[0] = passive.duplicate(true)
		before = g.serialize()
		t.check(not g.remove_passive(tower, 0) and g.serialize() == before, "full armory unsocket atomic with empty rune slots")
		g.armory[2] = null
		t.check(g.remove_passive(tower, 0, 2) and g.armory[2] == passive and tower.passives[0] == null, "unsocket returns only to armory")
		t.check(g.equip_passive(tower, 0, 2) and g.armory[2] == null, "equip takes armory index")
		# Paid pack escrow reserves only armory capacity, including overflow returns. A tower pack needs tower room:
		# free one body cell (the fixture's bodies follow the passives).
		g.armory[int(g.armory_unlocked.passive)] = null
		g.store.invalidate_armory()
		var offer := {"id": "escrow", "type": "pack", "pack": {"kind": "tower_any", "size": "small", "quality": "common"}, "price": 1, "currency": "stones", "sold": false}
		g.merchants.castle.offers = [offer]
		t.check(g.merchants.buy_offer("castle", "escrow") and g.armory_free_slots() == 0, "paid pack reserves last armory slot")
		before = g.serialize()
		t.check(not g.remove_passive(tower, 0) and not g.buy_base_tower("volley") and g.serialize() == before, "escrow blocks unsocket and base purchase atomically")
		t.check(g.merchants.confirm_pack([0]) and Towers.body_ok(g.armory[2]), "escrow delivers exact armory item")
	# Full rune storage does not block armory acquisitions.
	t.fill(g, true)
	t.fill_armory(g, false)
	t.check(g.buy_passive_pack() and Towers.passive_ok(g.armory[0]), "full rune inventory still permits passive pack")
	t.check(g.buy_base_tower("siege") and Towers.body_ok(g.armory[1]), "full rune inventory still permits body purchase")
	var cell: Vector2i = g.wb.buildable.keys().filter(func(c): return g.cell_visible(c))[0]
	g.selected_body = 1
	g.stones = 0
	var screen: Vector2 = g.cam.unproject_position(g.cell_world(cell))
	g.world_click(MOUSE_BUTTON_LEFT, screen)
	t.check(g.tower_at_cell(cell) != null and g.armory[1] == null and g.selected_body == -1, "click selected body places free even without stones")
	t.check(g.inventory.all(func(n): return n == null or (n.has("rune") and not n.has("passive") and not n.has("tower"))), "rune inventory remains rune-only")
	t.check(g.armory.all(func(n): return n == null or (not n.has("rune") and (Towers.passive_ok(n) or Towers.body_ok(n)))), "armory remains passive/body-only")
	t.finish()
