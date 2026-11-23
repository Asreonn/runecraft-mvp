extends RefCounted
## VN3-2b: the armory holds v2 bodies only; the legacy class producer (buy_base_tower) and every passive
## admission check went with the passive system. Coverage: separate placeholder capacity, body purchase
## through game.buy_body, escrow reservations, free placement and the rune/body bag invariants.
const Towers := preload("res://scripts/towers.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Packs := preload("res://scripts/packs.gd")

func run(g, t) -> void:
	t.context = "armory"
	t.check(g.INV_SIZE == 24 and g.ARMORY_SIZE == int(Packs.data().armory.size) and Packs.data().armory.placeholder, "separate data-driven placeholder capacity")
	t.fill(g, false)
	t.fill_armory(g, false)
	var body := {"tower": "hunter", "grade": 2}
	var before: Dictionary = g.serialize()
	t.check(not g.inv_put(body) and g.serialize() == before, "rune admission rejects bodies atomically")
	t.check(not g.armory_put(t.node()) and g.serialize() == before, "armory admission rejects runes atomically")
	# The castle shelf sells the OPEN bodies at G1 through game.buy_body at the native body quote.
	var bought := {}
	for id in Bodies.data().bodies:
		var open: bool = g.unlocks == null or g.unlocks.body_open(id, Bodies.rarity(id))
		var reason: String = g.buy_body_reason(id, 1)
		var cost: int = g.body_price(id, 1)
		var wallet: int = g.stones
		var buys: int = g.economy.tower_buys
		var idx: int = g.armory.find(null)
		t.check(g.buy_body(id, 1) == open, "%s G1 purchase is offered exactly when open" % id)
		if open:
			t.check(g.armory[idx] == {"tower": id, "grade": 1, "paid": cost}, "%s exact G1 body purchase at the body quote" % id)
			t.check(g.stones == wallet - cost and g.economy.tower_buys == buys + 1, "%s cost curve and tower purchase counter" % id)
			bought[id] = true
			g.armory[idx] = null          # capacity is covered below; here every body must be purchasable
			g.store.invalidate_armory()
		else:
			t.check(reason == "merchant_invalid" and g.stones == wallet, "%s locked body refuses atomically" % id)
	t.check(bought.size() == (Bodies.data().bodies.keys() as Array).filter(func(id): return g.unlocks == null or g.unlocks.body_open(str(id), Bodies.rarity(str(id)))).size(), "every open body was purchasable")
	# The growing cost is the same authored economy function used before this change.
	t.check(g.tower_cost() == g.economy.tower_cost(g.economy.tower_buys), "purchase curve equals old build count")
	before = g.serialize()
	t.check(not g.buy_body("missing", 1) and g.serialize() == before, "unknown body atomic")
	g.stones = 0
	before = g.serialize()
	t.check(g.buy_body_reason("hunter", 1) == "merchant_stones" and not g.buy_body("hunter", 1) and g.serialize() == before, "short stones atomic")
	g.stones = 99999
	t.fill_armory(g, true)
	before = g.serialize()
	t.check(g.buy_body_reason("hunter", 1) == "merchant_full" and not g.buy_body("hunter", 1) and g.serialize() == before, "full armory body purchase atomic")
	var contract := {"id": "body_contract", "type": "body", "item": body, "price": 4, "currency": "stones", "sold": false}
	g.merchants.castle.offers = [contract]
	before = g.serialize()
	t.check(g.merchants.offer_reason("castle", "body_contract") == "merchant_full" and not g.merchants.buy_offer("castle", "body_contract") and g.serialize() == before, "full armory contract is atomic with rune space")
	t.check(g.buy_rune("fire"), "full armory leaves rune purchases available")
	# Compatibility build bypasses item storage and pays the old build curve for a G1 body.
	g.chosen_class = "trapper"
	var tid: int = g.next_tid
	var buys: int = g.economy.tower_buys
	var wallet: int = g.stones
	var cost: int = g.tower_cost()
	var armory: Array = g.armory.duplicate(true)
	var tower = t.build(g)
	if tower != null:
		t.check(tower.body_id == "trapper" and tower.body_grade == 1, "try_build maps the chosen class to its body")
		t.check(g.stones == wallet - cost and g.economy.tower_buys == buys + 1 and g.armory == armory, "try_build exact old cost without armory reservation")
		# Paid pack escrow reserves only armory capacity, including overflow returns. A tower pack needs tower room:
		# free one body cell.
		t.fill_armory(g, true)
		g.armory[0] = null
		g.store.invalidate_armory()
		var offer := {"id": "escrow", "type": "pack", "pack": {"kind": "tower_any", "size": "small", "quality": "common"}, "price": 1, "currency": "stones", "sold": false}
		g.merchants.castle.offers = [offer]
		t.check(g.merchants.buy_offer("castle", "escrow") and g.armory_free_slots() == 0, "paid pack reserves last armory slot")
		before = g.serialize()
		t.check(not g.buy_body("hunter", 1) and g.serialize() == before, "escrow blocks body purchase atomically")
		t.check(g.merchants.confirm_pack([0]) and Towers.body_ok(g.armory[0]), "escrow delivers exact armory item")
	# Full rune storage does not block armory acquisitions.
	t.fill(g, true)
	t.fill_armory(g, false)
	t.check(g.buy_body("hunter", 1) and Towers.body_ok(g.armory[0]), "full rune inventory still permits body purchase")
	var cell: Vector2i = g.wb.buildable.keys().filter(func(c): return g.cell_visible(c))[0]
	g.selected_body = 0
	g.stones = 0
	var screen: Vector2 = g.cam.unproject_position(g.cell_world(cell))
	g.world_click(MOUSE_BUTTON_LEFT, screen)
	t.check(g.tower_at_cell(cell) != null and g.armory[0] == null and g.selected_body == -1, "click selected body places free even without stones")
	t.check(g.inventory.all(func(n): return n == null or (n.has("rune") and not n.has("tower"))), "rune inventory remains rune-only")
	t.check(g.armory.all(func(n): return n == null or Towers.body_ok(n)), "armory remains body-only")
	t.finish()
