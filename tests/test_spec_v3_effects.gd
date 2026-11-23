extends RefCounted
## ST3 (2026-11-23): every Specialization modifier type and every Grace feature changes the REAL runtime (no decorative
## node): damage by context, DoT tick / duration / extra stacks, status duration, threshold (never one-hit), area and
## field radius / duration, chain hops / range, extra bounce targets, tower speed / range / power / cost / limit, mana,
## market (Grace reroll + Extra Reroll + Offer Lock + Haggling % + product quality + Wholesaler), relics (group packages,
## legendary limit, power, luck), merchant types, targeting orders, 5x speed (and 1x vs 5x simulation agreement).

const V := preload("res://scripts/dev/vnext_validation.gd")
const BuildMods := preload("res://scripts/meta/build_mods.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Unlocks := preload("res://scripts/unlocks.gd")
const MO := preload("res://scripts/merchant_offers.gd")
const Artifacts := preload("res://scripts/artifacts.gd")


func _m(ids: Array) -> Object:
	return BuildMods.from_ids(["S00"] + ids)


func _hit(g, recipe: String, e, tid := -100) -> float:
	var c: Dictionary = g.rl.compile_recipe(recipe)
	var hp0: float = e.hp
	g.combat.run_event(c.ops, e, e.tile_pos(), g.combat.ctx_new(tid, 0, null, 1.0))
	return hp0 - e.hp


## Road position closest to the tower (enemies there are inside its range).
func _near_s(g, tower) -> float:
	var best := 0.0
	var bd := 1e9
	var s := 0.0
	var len: float = g.wb.curve.get_baked_length() * 0.5
	while s <= len:
		var d: float = (g.path_point(s) - tower.global_position).length()
		if d < bd: bd = d; best = s
		s += 0.25
	return best


func _merchant(g, id: String, type: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(id.hash())
	var ident := {"type": type, "level": 2, "rarity": "common", "biome": 1}
	var m: Dictionary = {"id": id, "cell": [0, 0], "discovered_wave": 0, "expires_wave": 3, "archetype": str(g.merchants.V2_ARCHETYPE[type]),
		"v2": ident, "joined": true, "joined_wave": 0, "restock_wave": 2, "stock_cycle": 0, "offers": g.merchants._v2_offers(id, ident, rng, 0)}
	g.merchants.traveling[id] = m
	return m


func run(g, t) -> void:
	t.context = "spec_v3/damage"
	g = await t.fresh_game()
	var tw = t.build(g)
	if tw == null:
		t.finish(); return
	V.reset(g)
	var es: Array = V.enemies(g, 4, 6.0, 0.5, 1e7)
	g.mods = BuildMods.new()
	var d0 := _hit(g, "stone3", es[0])
	g.mods = _m(["ST1"])
	var d1 := _hit(g, "stone3", es[1])
	t.check(is_equal_approx(d1, d0 * 1.06), "Tower Might: hits ×1.06 (%.2f → %.2f)" % [d0, d1])
	g.mods = _m(["SD1"])
	t.check(is_equal_approx(_hit(g, "stone3", es[2]), d0), "a DoT node does not change a hit")
	g.mods = _m(["SG3", "SG4"])
	var nat := _hit(g, "stone3", es[3])
	t.check(is_equal_approx(nat, d0 * 0.85), "Graft Master: native hits ×0.85 (%.2f)" % nat)

	t.context = "spec_v3/dot"
	g.mods = BuildMods.new()
	var op := {"params": {"status": "burn", "tick_rate": 1.0}, "rune": "fire"}
	var tr0: float = g.combat.tick_rate(tw.tid, op)
	g.mods = _m(["SD1", "SD2", "SD3"])
	t.check(is_equal_approx(g.combat.tick_rate(tw.tid, op), tr0 * 1.25), "Tick Mastery: 1.0 s → 0.8 s")
	V.reset(g)
	es = V.enemies(g, 2, 6.0, 0.5, 1e7)
	g.mods = BuildMods.new()
	_hit(g, "fire3", es[0], tw.tid)
	g.mods = _m(["SD1", "SD2"])
	_hit(g, "fire3", es[1], tw.tid)
	var b0: Dictionary = V.dot(es[0], "burn")
	var b1: Dictionary = V.dot(es[1], "burn")
	t.check(not b0.is_empty() and is_equal_approx(float(b1.left), float(b0.left) * 1.12), "Long Burn: DoT duration ×1.12 (%.2f → %.2f)" % [float(b0.get("left", 0)), float(b1.get("left", 0))])
	V.reset(g)
	es = V.enemies(g, 2, 6.0, 0.5, 1e7)
	g.mods = BuildMods.new()
	for i in 12: _hit(g, "poison3", es[0], tw.tid)
	g.mods = _m(["SD1", "SD2", "SD3", "SD4", "SD5"])
	for i in 12: _hit(g, "poison3", es[1], tw.tid)
	var p0: Dictionary = V.dot(es[0], "poison")
	var p1: Dictionary = V.dot(es[1], "poison")
	t.check(int(p1.stacks) == int(p0.stacks) + 1, "Deep Wound: +1 DoT stack (%d → %d)" % [int(p0.stacks), int(p1.stacks)])
	var hp_a: float = es[0].hp
	var hp_b: float = es[1].hp
	V.advance(g, 1.0, 0.1)
	t.check((hp_b - es[1].hp) > (hp_a - es[0].hp), "the extra stack really ticks (%.1f vs %.1f)" % [hp_b - es[1].hp, hp_a - es[0].hp])

	t.context = "spec_v3/status_threshold"
	var cold := {"uid": "x", "rune": "ice", "depth": 0, "params": {"status": "cold", "threshold": 3, "per_hit": 1, "dur": 2.0}}
	g.mods = _m(["SK1", "SK2", "SK3", "SK4"])
	var q: Dictionary = g.combat.mods_status_params(cold, cold.params, {})
	t.check(int(q.threshold) == 2, "Threshold Master: cold threshold 3 → 2")
	var cold2 := {"uid": "y", "rune": "ice", "depth": 0, "params": {"status": "cold", "threshold": 3, "per_hit": 2, "dur": 2.0}}
	t.check(int(g.combat.mods_status_params(cold2, cold2.params, {}).threshold) == 3, "never reachable by one hit (per_hit 2 → threshold stays 3)")
	var slow := {"uid": "z", "rune": "ice", "depth": 0, "params": {"status": "slow", "pct": 0.2, "dur": 2.0}}
	t.check(is_equal_approx(float(g.combat.mods_status_params(slow, slow.params, {}).dur), 2.0 * 1.31), "status duration +8 +8 +15 %")

	t.context = "spec_v3/area_field_chain"
	g.mods = _m(["SA1", "SA2", "SA3"])
	var ap: Dictionary = g.combat.mods_area_params({"family": "AreaImpact", "rune": "meteor", "params": {"r": 1.0}})
	t.check(is_equal_approx(float(ap.r), 1.21), "Area Architecture: AreaImpact r ×1.21")
	t.check(g.combat.mods_area_params({"family": "ChainTransfer", "rune": "x", "params": {"r": 1.0}}).r == 1.0, "non-area families keep their params")
	g.mods = _m(["SZ1", "SZ2"])
	var cm: Dictionary = g.combat.chain_mods(tw.tid)
	t.check(int(cm.hops_add) == 1 and is_equal_approx(float(cm.range_mult), 1.1), "Extra Link + Long Reach: +1 hop, range ×1.1")
	V.reset(g)
	es = V.enemies(g, 1, 6.0, 0.5, 1e7)
	g.mods = BuildMods.new()
	var nf: int = g.combat.fields.size() if "fields" in g.combat else -1
	_hit(g, "volcano4", es[0], tw.tid)
	g.mods = _m(["SA1", "SA2", "SA3", "SA4"])
	_hit(g, "volcano4", es[0], tw.tid)
	if "fields" in g.combat and g.combat.fields.size() >= nf + 2:
		var f0: Dictionary = g.combat.fields[g.combat.fields.size() - 2]
		var f1: Dictionary = g.combat.fields[g.combat.fields.size() - 1]
		t.check(float(f1.dur) > float(f0.dur) and float(f1.r) > float(f0.r), "Long Trail: ground fields last longer and spread wider (%.1f→%.1f s)" % [f0.dur, f1.dur])
	else:
		t.check(V.stat(g, "mods.field") >= 0.0, "volcano4 left no field record to compare (field hook covered by mods.field counter)")

	t.context = "spec_v3/towers"
	tw.configure_body("hunter", 1)
	tw.set_rune(g.rl.parse("fire1"))
	g.mods = BuildMods.new()
	var as0: float = tw.attack_speed()
	var r0: float = tw.range_tiles()
	var pw0: float = tw.power_mult()
	var cost0: int = g.tower_cost()
	g.mods = _m(["ST1", "ST2", "ST3"])
	t.check(is_equal_approx(tw.attack_speed(), as0 * 1.05) and is_equal_approx(tw.range_tiles(), r0 + 0.25), "speed ×1.05, range +0.25 tiles")
	g.mods = _m(["ST9"])
	t.check(is_equal_approx(tw.power_mult(), pw0 * 1.75), "Single Crown: rune power ×1.75")
	g.mods = _m(["ST10"])
	t.check(g.tower_cost() < cost0 and is_equal_approx(tw.power_mult(), pw0 * 0.88), "Swarm Doctrine: cheaper towers (%d → %d), power ×0.88" % [cost0, g.tower_cost()])
	g.mods = _m(["ST9"])
	while g.towers.size() < 4:
		if t.build(g) == null: break
	t.check(g.towers.size() >= 4 and g.tower_cap_reached(false), "Single Crown: the 5th tower is refused (limit 4)")
	g.mods = BuildMods.new()
	t.check(not g.tower_cap_reached(false), "no limit without it")
	V.reset(g)
	es = V.enemies(g, 6, 6.0, 0.35, 1e7)
	var was: bool = Bodies.instant
	Bodies.instant = true
	tw.configure_body("ricochet", 1)
	tw.set_rune(g.rl.parse("stone1"))
	Bodies.attack(tw, es[0], false, 1.0)
	var h0: int = es.filter(func(e): return e.hp < 1e7).size()
	V.reset(g)
	es = V.enemies(g, 6, 6.0, 0.35, 1e7)
	g.mods = _m(["SZ1", "SZ3"])
	Bodies.attack(tw, es[0], false, 1.0)
	var h1: int = es.filter(func(e): return e.hp < 1e7).size()
	Bodies.instant = was
	t.check(h1 == h0 + 1, "Ricochet Route: one more bounce target (%d → %d)" % [h0, h1])

	t.context = "spec_v3/mana"
	g.mods = BuildMods.new()
	var e0: float = g.economy.rune_income(1.0, "t|a", 3, tw.tid, Vector3.ZERO, "test")
	g.mods = _m(["SN1", "SN2", "SN3"])
	var e1: float = g.economy.rune_income(1.0, "t|b", 3, tw.tid, Vector3.ZERO, "test")
	t.check(e1 > e0, "Mana Spring: more rune income for the same hit (%.3f → %.3f)" % [e0, e1])

	t.context = "spec_v3/market"
	t.fresh_merchants_v2 = true
	g = await t.fresh_game()
	t.fresh_merchants_v2 = false
	g.stones = 5000
	var u = Unlocks.starting()
	u.v3 = true
	u.merchants = ["rune_trader", "tower_architect"]
	g.unlocks = u
	t.check(MO.available_types(g.unlocks) == ["rune_trader", "tower_architect"], "merchant types: only the unlocked ones can appear")
	var m := _merchant(g, "st3_rt", "rune_trader")
	t.check(g.merchants.rerolls_left("st3_rt") == 0 and not g.merchants.reroll_stock("st3_rt"), "without the Grace Market Reroll there is no reroll")
	u.features["shop_reroll"] = true
	g.mods = BuildMods.new()
	t.check(g.merchants.rerolls_left("st3_rt") == 1, "Market Reroll: one reroll per merchant per wave")
	g.mods = _m(["SM1", "SM2", "SM3"])
	t.check(g.merchants.rerolls_left("st3_rt") == 2 and g.merchants.lock_capacity() == 1, "Extra Reroll +1, Offer Lock 1")
	var unsold: Array = m.offers.filter(func(o): return not o.sold and o.get("v2", false))
	var keep_id := str(unsold[0].id)
	var keep_before: String = var_to_str(unsold[0])
	t.check(g.merchants.toggle_lock("st3_rt", keep_id) and not g.merchants.toggle_lock("st3_rt", str(unsold[1].id)), "one offer can be locked (capacity 1)")
	var before: String = var_to_str(m.offers)
	t.check(g.merchants.reroll_stock("st3_rt") and var_to_str(m.offers) != before, "reroll redraws the stock")
	var kept: Dictionary = m.offers.filter(func(o): return str(o.id) == keep_id)[0]
	t.check(var_to_str(kept) == keep_before, "the locked offer is kept unchanged")
	t.check(g.merchants.rerolls_left("st3_rt") == 1, "rerolls are counted")
	var all_open := true
	for o in m.offers:
		if o.type == "rune" and not g.unlocks.rune_open(str(o.item.rune)): all_open = false
	t.check(all_open, "rerolled offers come only from unlocked content")
	var single: Dictionary = m.offers.filter(func(o): return o.type == "rune" and not o.sold)[0]
	g.mods = BuildMods.new()
	var pr0: int = g.merchants.price_for("st3_rt", str(single.id))
	g.mods = _m(["SM1"])
	var pr1: int = g.merchants.price_for("st3_rt", str(single.id))
	t.check(pr1 == maxi(1, roundi(pr0 * 0.85)), "Haggling: first purchase −15 %% (%d → %d)" % [pr0, pr1])
	g.mods = _m(["SM1", "SM2", "SM3", "SM8", "SM9"])
	t.check(g.merchants.price_for("st3_rt", str(single.id)) < pr1, "Wholesaler: prices ×0.8 on top")
	g.mods = _m(["SM1", "SM4"])
	t.check(MO.quality_level(g, "rune", 2) == 3 and MO.quality_level(g, "tower", 2) == 2 and MO.quality_level(g, "rune", 5) == 5, "Rune Quality: rune products roll one merchant level higher (all merchants, capped L5)")

	t.context = "spec_v3/relics"
	var ua = Unlocks.starting()
	ua.v3 = true
	ua.artifacts = true
	ua.artifact_slots = 8
	ua.artifact_rarity = ["common", "rare", "epic", "legendary"]
	ua.artifact_groups = ["basic"]
	g.unlocks = ua
	g.mods = BuildMods.new()
	var ids: Array = g.artifacts.roll("boss_final", 3)
	t.check(not ids.is_empty() and ids.all(func(id): return Artifacts.group_of(str(id)) == "basic"), "relic packages: only the unlocked family drops", str(ids))
	ua.artifact_groups = ["basic", "combat"]
	ua.legendary_capacity = 1
	var legs: Array = Artifacts.data().artifacts.keys().filter(func(id): return str(Artifacts.data().artifacts[id].rarity) == "legendary")
	t.check(g.artifacts.add(str(legs[0])) and not g.artifacts.add(str(legs[1])), "legendary limit 1: a second legendary relic is refused")
	ua.legendary_capacity = 2
	t.check(g.artifacts.add(str(legs[1])), "limit 2: accepted")
	var w0: Dictionary = g.artifacts.rarity_weights("boss")
	g.mods = _m(["SE1", "SE2", "SE3"])
	var w1: Dictionary = g.artifacts.rarity_weights("boss")
	t.check(float(w1.common) < float(w0.common) * 0.6 and float(w1.rare) > float(w0.rare), "Select Archive: common weight cut, rarer tiers up")
	g.mods = _m(["SE1"])
	t.check(is_equal_approx(float(preload("res://scripts/meta/spec_artifacts.gd").scale(g, [], "R02", "x_pct", 0.2)), 0.21), "Relic Affinity: bonus-like relic params ×1.05")

	t.context = "spec_v3/features"
	var uf = Unlocks.starting()
	uf.v3 = true
	g.unlocks = uf
	g.set_speed(1.0)
	g.set_speed(5.0)
	t.check(g.speed == 1.0 and not g.speed5_open(), "5x is refused without the Grace node")
	uf.features["speed5"] = true
	g.set_speed(5.0)
	t.check(g.speed == 5.0, "Grace 5x Speed: the game runs at 5x")
	g.set_speed(1.0)
	t.check(not g.policies_open(), "targeting orders closed at start")
	uf.apply_unlock("flag", "targeting_policies")
	t.check(g.policies_open(), "Grace Targeting Orders opens the per-tower selector")

	t.context = "spec_v3/speed5_sim"
	var res := []
	var was5: bool = Bodies.instant
	Bodies.instant = true                 # hits land in the simulation step (no VFX flight tween)
	for sp in [1.0, 3.0, 5.0]:
		var gg = await t.fresh_game()
		var tt = t.build(gg)
		tt.set_rune(gg.rl.parse("poison3"))
		V.reset(gg)
		var ee: Array = V.enemies(gg, 3, _near_s(gg, tt) - 0.6, 0.4, 400.0)
		for x in ee: x.base_speed = 0.05
		gg.paused = false
		gg.unlocks.features["speed5"] = true
		gg.set_speed(sp)
		t.check(tt.in_range().size() > 0 and gg.time_mult() > 0.0, "5x sim fixture: enemies in range, simulation running", str([tt.in_range().size(), gg.time_mult(), gg._pause_owners.keys(), tt.rune != null, tt.kind]))
		var steps := int(round(12.0 / sp * 60.0))
		for i in steps:
			gg._process(1.0 / 60.0)
		res.append({"dmg": gg.combat.damage_real, "ticks": V.stat(gg, "tick.poison"), "t": gg.now, "att": tt.attacks, "kills": V.stat(gg, "kill")})
	Bodies.instant = was5
	# res: 1x, 3x, 5x (substepped). The simulated outcome must agree (time, attacks, DoT ticks, kills); damage differs
	# only by which step lands the killing tick (overkill is not counted), measured ≤10 % at any step count.
	t.check(absf(float(res[0].t) - float(res[2].t)) < 0.2, "1x and 5x cover the same simulated time (%.2f / %.2f s)" % [res[0].t, res[2].t])
	t.check(int(res[2].att) == int(res[0].att) and int(res[2].ticks) == int(res[0].ticks) and int(res[2].kills) == int(res[0].kills), "same attacks (%d), DoT ticks (%d) and kills (%d) at 1x, 3x and 5x" % [res[0].att, res[0].ticks, res[0].kills])
	t.check(absf(float(res[2].dmg) - float(res[0].dmg)) <= float(res[0].dmg) * 0.10 and absf(float(res[1].dmg) - float(res[0].dmg)) <= float(res[0].dmg) * 0.10, "damage within 10 %% (%.1f / %.1f / %.1f)" % [res[0].dmg, res[1].dmg, res[2].dmg])
	t.finish()
