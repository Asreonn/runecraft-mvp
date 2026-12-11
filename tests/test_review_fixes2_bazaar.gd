extends RefCounted

const Bazaar := preload("res://scripts/bazaar_v3.gd")
const Merchants := preload("res://scripts/merchants.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Packs := preload("res://scripts/packs.gd")
const V3A := preload("res://scripts/v3_artifacts.gd")
const Artifacts := preload("res://scripts/artifacts.gd")
const Unlocks := preload("res://scripts/unlocks.gd")


func run(g, t) -> void:
	preload("res://tests/test_bazaar_v3.gd").new()._enable_v3(g, 17591)
	var bz = g.merchants._bazaar_v3()
	bz.on_map_start(1)
	t.fill_armory(g, false)
	t.fill(g, false)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 512
	# Named classic packs have an authored pool, mapped to the live v2 identity.
	for kind: String in ["tower_sharpshooter", "tower_volley"]:
		var expected: String = "hunter" if kind == "tower_sharpshooter" else "prism"
		var options: Array = Packs.generate(g, 92, 1, {"kind": kind, "size": "large", "quality": "legendary"})
		t.check(options.size() == 4 and options.all(func(o): return o.tower == expected), "TE-08/NT-03: named pack stays in authored pool " + kind, str(options))
	# Empty unlock-filtered pools may never fall back to locked supporters.
	var original_unlocks = g.unlocks
	g.unlocks = Unlocks.starting()
	g.unlocks.bodies = ["sentinel"]
	g.unlocks.rarity_access = ["common"]
	t.check(bz._open_supporters().is_empty(), "NEW-01/TG-01: no locked supporter fallback")
	var limited: Array = bz._roll_body_pack_options({"role": "any"}, Bazaar.cfg().prices.packs.small, 12, rng)
	t.check(limited.size() == 12 and limited.all(func(o): return o.tower == "sentinel"), "NEW-01: fresh-account chest excludes locked supporters", str(limited))
	g.unlocks = original_unlocks
	# Free event chests keep their free state through payment and save/load.
	bz._add_chest("body", "small", "review", true)
	var blob: Dictionary = JSON.parse_string(JSON.stringify(bz.to_blob()))
	bz.from_blob(blob)
	var stones: int = int(g.stones)
	var opened: Dictionary = bz.buy_showcase(bz._showcase.size() - 1)
	t.check(bool(opened.get("ok", false)) and int(opened.price) == 0 and int(g.stones) == stones, "TE-02: event chest stays free after JSON roundtrip", str(opened))
	g.merchants.confirm_pack([])
	# Visitors exchange once, including across wave transitions and save/load.
	bz._arrive("money_changer")
	var visitor: Dictionary = bz._visitors.back()
	var product_id: String = str(visitor.products[0].id)
	t.check(bz.buy_once(str(visitor.id), product_id), "TLC-03: visitor exchange succeeds once")
	blob = JSON.parse_string(JSON.stringify(bz.to_blob()))
	bz.from_blob(blob)
	bz.on_wave_cleared()
	stones = int(g.stones)
	t.check(not bz.buy_once(str(visitor.id), product_id) and int(g.stones) == stones, "TLC-03: visitor exchange cannot repeat next wave after load")
	# Delayed category answers retain sold state and the resident's current stock generation.
	bz._arrive("rune_merchant")
	visitor = bz._visitors.back()
	bz._visitors.erase(visitor)
	bz._residents.append(visitor)
	var stock_roll: int = int(visitor.roll)
	visitor.products[0].sold = true
	product_id = str(visitor.products[0].id)
	t.check(bz.choose_category("summons"), "TLC-06: delayed category can be answered")
	t.check(int(visitor.roll) == stock_roll and visitor.products[0].sold and str(visitor.products[0].id) == product_id, "TLC-06: category answer preserves sold state and roll")
	t.check(visitor.pool.all(func(id): return id not in bz._castle_runes) and bz._added_runes == visitor.pool, "TLC-06: resident pool and added-rune snapshot follow category")
	# Shop modifiers affect both castle and traveling rune quotes once.
	var rid: String = str(bz._castle_runes[0])
	var normal: int = g.economy.rune_cost(rid)
	g.campaign.run.v3.ledger.append({"type": "review_discount", "params": {"axis": "shop_price", "mult": 0.5}, "maps_left": 1})
	var discounted: int = g.economy.rune_cost(rid)
	t.check(discounted == g.artifacts.merchant_price(float(normal) * 0.5, true), "TE-03/ND-7: castle rune quote applies shop_price", "%d -> %d" % [normal, discounted])
	t.check(bz._price("rune", {"rune": rid}, false) == g.economy.rune_cost(rid, false, bz._merchant_price_mult()), "TE-03: bazaar rune quote uses same modifier once")
	g.campaign.run.v3.ledger.clear()
	var old_mods = g.mods
	var account = preload("res://scripts/meta/account.gd").memory()
	var faith = preload("res://scripts/meta/faith_tree.gd")
	g.mods = preload("res://scripts/meta/build_mods.gd").empty()
	g.economy.rune_buys[rid] = 20.0
	var rank0: int = g.economy.rune_cost(rid)
	faith.state(account).ranks = {"MERCH_K5": 1}
	g.mods.add_entries(faith.mod_entries(account))
	var rank1: int = g.economy.rune_cost(rid)
	t.check(g.mods.any("shop_price") and rank1 < rank0, "TE-03: rank-1 merchant discount lowers rune price", "%d -> %d" % [rank0, rank1])
	g.mods = old_mods
	g.economy.rune_buys.clear()
	var rune_product: Dictionary = visitor.products[1]
	var rune_quote: int = bz._product_price(visitor, rune_product)
	var mana_before: float = float(g.mana)
	t.check(bz.buy_once(str(visitor.id), str(rune_product.id)) and is_equal_approx(mana_before - float(g.mana), float(rune_quote)), "TE-03: rune charge matches quoted amount")
	t.check(g.inventory.any(func(o): return o is Dictionary and o.has("rune") and o.get("paid_mana") == rune_quote), "rune mana purchase retains mana provenance")
	# Maxed cards carry no invented upgrade or curse; successful upgrades do.
	var maxed: Dictionary = {"rune": "fire", "grade": 5, "grafts": {}}
	bz._apply_curse_to_option(maxed, "rune", rng)
	t.check(not bz._curse_upgrade_available(maxed) and not maxed.has("curse") and not maxed.has("cursed_upgrade"), "ND-10: maxed rune remains uncursed")
	var upgrade: Dictionary = {"rune": "fire", "grade": 4, "grafts": {}}
	bz._apply_curse_to_option(upgrade, "rune", rng)
	t.check(int(upgrade.grade) == 5 and upgrade.has("curse"), "ND-10: curse accompanies real rune upgrade")
	upgrade = {"tower": "sentinel", "grade": 1}
	var before_upgrade: Dictionary = upgrade.duplicate(true)
	bz._apply_curse_to_option(upgrade, "body", rng)
	t.check(upgrade.has("curse") and (upgrade.tower != before_upgrade.tower or upgrade.grade > before_upgrade.grade), "ND-10: body curse accompanies an upgrade")
	maxed = {"tower": "executioner", "grade": 5}
	bz._apply_curse_to_option(maxed, "body", rng)
	t.check(not maxed.has("curse"), "ND-10: maxed legendary body remains uncursed")
	maxed = {"artifact": "L01", "rarity": "legendary"}
	bz._apply_curse_to_option(maxed, "artifact", rng)
	t.check(not maxed.has("curse"), "ND-10: maxed artifact remains uncursed")
	upgrade = {"artifact": "R02", "rarity": "common"}
	bz._apply_curse_to_option(upgrade, "artifact", rng)
	t.check(upgrade.artifact != "R02" and str(upgrade.rarity) == "rare" and upgrade.has("curse"), "ND-10: artifact curse buys a real rarity upgrade")
	# Artifact and gamble escrow validates and actually delivers, with the stake retained on bodies.
	for kind: String in ["artifact", "gamble"]:
		var item: Dictionary = {"kind": kind, "size": "small"}
		opened = bz._open_v3_pack(item, "review", "review", 11)
		var saved: Dictionary = JSON.parse_string(JSON.stringify(g.merchants.serialize()))
		t.check(not opened.is_empty() and Merchants.check_blob(saved, g.inventory) == "", "TE-01: " + kind + " escrow validates after JSON", Merchants.check_blob(saved, g.inventory))
		g.merchants.pending = saved.pending
		t.check(g.merchants.confirm_pack([0]), "TE-01: " + kind + " restored escrow confirms")
	g.merchants.pending = {"options": [{"tower": "hunter", "grade": 1}], "kept": 1, "paid": 11}
	t.check(g.merchants.confirm_pack([0]) and g.armory.filter(func(o): return o is Dictionary and o.get("paid") == 11).size() >= 1, "TE-04: delivered body retains paid stake")
	# At the carry cap no champion card may promise an artifact add() would reject.
	g.unlocks = Unlocks.everything()
	g.unlocks.all_open = false
	g.unlocks.v3 = true
	g.unlocks.legendary_capacity = 0
	var offers: Array = V3A.roll(g, "fortress", 20)
	t.check(offers.all(func(id): return g.artifacts.legendary_room(str(id))), "TE-06: champion excludes legendary cards at carry cap", str(offers))
	g.unlocks = original_unlocks
	# Every gambler artifact card retains its real catalogue rarity, including kept legacy IDs.
	var found_kept_legendary: bool = false
	for i: int in 80:
		for option: Dictionary in bz._roll_gamble_options(4, rng):
			if option.has("artifact") and str(option.artifact).begins_with("L"):
				found_kept_legendary = found_kept_legendary or option.rarity == "legendary"
	t.check(found_kept_legendary, "TE-07: gambler kept legendary displays legendary rarity")
	# An undersized unique pool never sells fewer cards than the quoted count.
	var config_snapshot: Dictionary = V3A.cfg()
	var ids_snapshot: Array = g.artifacts._ids.duplicate()
	V3A._cfg = config_snapshot.duplicate(true)
	V3A._cfg.keep = {"R02": config_snapshot.keep.R02}
	V3A._cfg.new = {}
	g.artifacts._ids = []
	bz._add_chest("artifact", "small", "review_short_pool")
	stones = int(g.stones)
	var serial_before: int = int(bz._pack_serial)
	opened = bz.buy_showcase(bz._showcase.size() - 1)
	t.check(not bool(opened.get("ok", false)) and int(g.stones) == stones and not bool(bz._showcase.back().sold), "ND-5: undersized artifact pool rejects quote without charge or sold flag")
	opened = bz._open_v3_pack({"kind": "artifact", "size": "small"}, "review", "review_short_pool", 11)
	t.check(opened.is_empty() and g.merchants.pending.is_empty() and int(bz._pack_serial) == serial_before, "ND-5: failed roll preserves escrow and RNG serial")
	V3A._cfg = config_snapshot
	g.artifacts._ids = ids_snapshot
	# A free destination with no eligible items cannot sell a gamble chest.
	# The generic fill_armory fixture uses classic unlocked cells; v3 opens the entire body bag.
	for i: int in g.armory_limit("tower"):
		g.armory[i] = {"tower": "hunter", "grade": 1}
	g.store.invalidate_armory()
	t.fill(g, true)
	var owned: Array = g.artifacts._ids.duplicate()
	g.artifacts._ids = V3A.pool().duplicate()
	t.check(not bz.pack_open({"kind": "gamble", "size": "small"}) and not bz._can_open_pack({"kind": "gamble", "size": "small"}), "TE-05/ND-5: full destinations reject gamble before payment")
	g.artifacts._ids = owned
	g.unlocks = Unlocks.starting()
	g.unlocks.bodies = []
	g.unlocks.rune_families = []
	g.unlocks.artifacts = false
	t.fill_armory(g, false)
	t.fill(g, false)
	# Remaining artifacts can make this valid; exhaust only those while retaining physical room.
	g.artifacts._ids = V3A.pool().duplicate()
	opened = bz._open_v3_pack({"kind": "gamble", "size": "small"}, "review", "review", 11)
	t.check(opened.is_empty() and g.merchants.pending.is_empty(), "TE-05/ND-5: empty eligible pool does not create paid escrow")
	g.artifacts._ids = owned
	g.unlocks = original_unlocks
	# Bazaar seals close existing merchants too, without consuming currency.
	g.campaign.run.v3["seal_mods"] = ["bazaar_closed"]
	stones = int(g.stones)
	t.check(not g.merchants.active("castle") and bz.visiting_merchants().is_empty(), "ND-2/TF-02: closed bazaar hides castle and visitor entry points")
	t.check(not bool(bz.buy_showcase(0).get("ok", false)) and not bz.buy_once(str(visitor.id), product_id) and int(g.stones) == stones, "ND-2: closed bazaar rejects existing offers without charging")
	g.campaign.run.v3.erase("seal_mods")
	g.campaign.run.modifiers.erase("run_v3")
	t.finish()
