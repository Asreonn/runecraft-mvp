extends RefCounted
const Artifacts = preload("res://scripts/artifacts.gd")
const Packs = preload("res://scripts/packs.gd")

func defeat(g, n: int) -> void:
	g.wave = n
	g.camps.prepare(n, [], true)
	g.camps.camps[g.camps.owner(n)].troops.clear()
	g.camps.champion_killed()
	g.camps.finish_wave()

func run(g, t) -> void:
	t.context = "artifacts/transactions"
	var a = g.artifacts
	# VN3-2b: the bot passive-pack quote went with the passive pack kinds; C02's discount is asserted on
	# a real merchant pack offer instead.
	var Bodies := preload("res://scripts/bodies.gd")
	g.hud.refresh()
	a.add("C02")
	g.hud.refresh(false)
	t.check(g.hud.refresh_ui.prices.fire == g.rune_cost("fire"), "C02 cached HUD quote updates when artifact added")
	var pack_offer: Dictionary = {"id": "c02_pack", "type": "pack", "pack": {"kind": "tower_any", "size": "small", "quality": "common"}, "currency": "stones", "price": 20, "sold": false}
	g.merchants.castle.offers = [pack_offer]
	t.check(g.merchants.price_for("castle", pack_offer.id) == maxi(1, roundi(20 * 0.95)), "C02 merchant pack quote applies once")
	var offer: Dictionary = {"id": "artifact_rune", "type": "rune", "item": t.node("fire", 2), "currency": "mana", "price": 10, "sold": false}
	g.merchants.castle.offers = [offer]
	var raw: int = preload("res://scripts/merchant_pools.gd").rune_quote(g, offer.item)
	var quote: int = g.merchants.price_for("castle", offer.id)
	t.check(quote == maxi(1, roundi(raw * 0.95)), "C02 merchant rune quote not double discounted")
	var mana: float = g.mana
	var stones: int = g.stones
	t.check(g.merchants.buy_offer("castle", offer.id) and g.mana == mana - quote and g.stones == stones, "C02 rune purchase debits mana only")
	a.add("R08")
	var r08_pack: Dictionary = {"id": "r08_pack", "type": "pack", "pack": {"kind": "tower_any", "size": "small", "quality": "common"}, "currency": "stones", "price": 20, "sold": false}
	g.stones = 0
	g.merchants.castle.offers = [r08_pack]
	t.check(not g.merchants.buy_offer("castle", r08_pack.id) and a.pack_extra_options("castle") == 1, "failed pack purchase does not consume R08")
	g.stones = stones
	t.check(g.merchants.buy_offer("castle", r08_pack.id) and a.pack_extra_options("castle") == 0, "successful pack purchase shares castle first-pack receipt")
	g.merchants.confirm_pack([])
	a.restore()
	# Full paid pack escrow with R08 must remain loadable after saving.
	a.add("R08")
	g.merchants.refresh_castle()
	var pack: Dictionary = {"kind": "tower_any", "size": "small", "quality": "common"}
	offer = {"id": "artifact_paid_pack", "type": "pack", "pack": pack, "currency": "stones", "price": 20, "sold": false}
	g.merchants.castle.offers = [offer]
	t.check(g.merchants.buy_offer("castle", offer.id), "R08 paid pack enters escrow")
	g.hud.pack_stage.sync()
	t.check(g.hud.pack_stage._pack_art.item.shown == g.merchants.pending.options.size() and g.hud.pack_stage.cards.size() == g.merchants.pending.options.size(), "R08 existing pack face and cards show the actual extra alternative")
	var saved: Dictionary = g.serialize()
	var options: Array = g.merchants.pending.options.duplicate(true)
	t.check(g.saves.check(saved) == "", "R08 expanded paid pack accepted by full save validator")
	var path: String = "res://tests/artifacts/fixtures/artifacts-paid-pack.json"
	t.check(g.save_game(path) and g.load_game(path), "R08 expanded paid pack disk round-trip")
	t.check(g.merchants.pending.options == options and a.pack_extra_options("castle") == 0, "R08 options and consumed right survive reload")
	t.check(g.merchants.confirm_pack([0]) and g.merchants.pending.is_empty(), "R08 reload can resolve unchanged kept count")
	a.restore()
	a.add("R01")
	t.craft_fixture(g)
	g.hud.refresh()
	defeat(g, 5)
	g.hud.refresh(false)
	t.check(g.hud.refresh_ui.craft_fee == g.craft_fee(), "R01 boss progress refreshes cached HUD craft fee")
	defeat(g, 10)
	var fee: int = g.craft_fee()
	mana = g.mana
	t.check(g.do_craft() and g.mana == mana - fee and fee > 0, "R01 actual craft debits discounted quote")
	# E04 accrued selections must not disappear when all eight slots are full.
	a.restore()
	for id in ["E04", "C01", "C02", "C03", "C04", "R01", "R05", "R06"]: a.add(id)
	defeat(g, 5)
	var midpoint: Dictionary = g.serialize()
	g._clear_run()
	t.check(g.restore(midpoint) and a.reward_progress == 1, "E04 odd boss progress survives full restore")
	defeat(g, 10)
	var chosen: String = str(a.reward_offers[0][0])
	t.check(not a.claim_extra_reward(chosen) and a.reward_offers.size() == 1 and a.ids().size() == 8, "E04 full bag retains reward until replace or decline")
	var queued: Dictionary = g.serialize()
	var next_roll: Array = a.roll("continuation", 3)
	g._clear_run()
	t.check(g.restore(JSON.parse_string(JSON.stringify(queued))) and a.reward_offers.size() == 1, "E04 queued choice survives JSON reload")
	t.check(a.roll("continuation", 3) == next_roll, "next reward RNG stream survives full game reload")
	t.check(a.claim_extra_reward(chosen, 1) and a.ids()[1] == chosen and a.reward_offers.is_empty(), "E04 explicit slot replacement claims one reward")
	var pristine: Dictionary = g.serialize()
	for version in range(1, 10):
		var old: Dictionary = pristine.duplicate(true)
		old.version = version
		old.run.carry.artifacts = []
		old.erase("artifacts")
		# Older schemas have separate bags; this fixture intentionally owns only runes.
		old.armory.fill(null)
		if version < 7: old.inventory.fill(null)
		g._clear_run()
		t.check(g.restore(old) and a.ids().is_empty() and a.bosses.is_empty() and a.reward_offers.is_empty(), "v%d starts with empty artifact state" % version)
	t.finish()
