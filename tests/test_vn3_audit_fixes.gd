extends RefCounted
## Regression suite for VN3 damage-ledger audit (AUDIT.md) and mechanics research (FINDINGS.md) fixes:
## - C1 exact shield break (single ledger record, no double count);
## - C2/C10 frozen-death shards credited to the freezing tower with ice rune attribution;
## - C2/C3/C10/G4 Arterial Link reflection credited to the Link branch on direct hits AND propagator hops;
## - C2/C3/A1/B2 bleed spread `intent_via`, body `dot_body_mult`, and native `.native.link` folding;
## - C3 non-rune prefixes (`spec.`, `class.`, `artifact.`, `interaction:`) and `.native.*` fold cleanly;
## - C4/S4 native Golem Intercept + Quake CC recorded under the tower with rune family + stun counters;
## - C6 body secondary hits (Ricochet/Prism/Piercer) recorded in `row.spread`;
## - A1/C2 propagator child grafts and Mode B InvokeNativeAttack credit their own node/ability;
## - G3 lethal DoT tick still runs post-tick spreaders;
## - E1 support pulse shortens stacking DoT `stack_left` timers;
## - C10 multi-tower attribution isolation (fire DoT/field vs water, zero cross-contamination).
const V := preload("res://scripts/dev/vnext_validation.gd")
const L := preload("res://scripts/damage_ledger.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Support := preload("res://scripts/enemy_support.gd")
const SummonRuntime := preload("res://scripts/summon_runtime.gd")


func run(g, t) -> void:
	g = await t.fresh_game()
	t.context = "vn3_audit_fixes"
	var cb = g.combat
	var twA = t.build(g)
	var twB = t.build(g)
	var tidA: int = twA.tid
	var tidB: int = twB.tid

	# --- C1: exact shield break (overflow == 0) records exactly 1 hit and matches tower counter
	V.reset(g)
	var es: Array = V.enemies(g, 3, 6.0, 0.4, 1e6)
	es[0].shield = 40.0
	cb.ledger.start_wave(1)
	cb.deal(es[0], 40.0, "fire", cb.ctx_new(tidA, 0, null, 1.0))
	var row: Dictionary = cb.ledger.row(tidA, "wave")
	t.check(es[0].shield <= 0.0 and int(row.hits) == 1 and is_equal_approx(float(row.total), 40.0)
		and is_equal_approx(float(row.real), 40.0),
		"C1: exact shield break records exactly one hit with full shield real damage",
		str([row.hits, row.total, row.real]))

	# --- C2/C10: frozen-death shards credit the freezing tower AND attribute to ice rune (not unattributed)
	V.reset(g)
	es = V.enemies(g, 2, 6.0, 0.35, 1e6)
	cb.ledger.start_wave(2)
	var ice5: Dictionary = g.rl.compile_recipe("ice5")
	var cold_op: Dictionary = {}
	for o in ice5.ops:
		if o.family == "ApplyStatus" and str(o.params.get("status", "")) == "cold":
			cold_op = o
			break
	t.check(not cold_op.is_empty() and float(cold_op.params.get("shards", 0)) > 0.0, "ice5 carries frozen-death shards")
	cb.freeze(es[0], cold_op, 3.0, cb.ctx_new(tidA, 0, null, 1.0), false)
	es[0].hp = 1.0
	cb.deal(es[0], 10.0, "fire", cb.ctx_new(tidB, 0, null, 1.0))
	var rowA: Dictionary = cb.ledger.row(tidA, "wave")
	var rowB: Dictionary = cb.ledger.row(tidB, "wave")
	t.check(float(rowA.by_rune.get("ice", 0.0)) > 0.0 and float(rowA.by_ability.get(str(cold_op.uid), 0.0)) > 0.0,
		"C2/C10: frozen-death shards credit the freezing tower with ice rune/ability attribution",
		str([rowA.by_rune, rowA.by_ability]))
	t.check(float(rowB.by_rune.get("ice", 0.0)) == 0.0,
		"C10: killer tower does not receive frozen-death shard credit", str(rowB.by_rune))

	# --- C2/C3/C10/G4: Arterial Link reflection on direct hit AND on propagator hop (chain -> link)
	V.reset(g)
	es = V.enemies(g, 4, 6.0, 0.4, 1e6)
	cb.ledger.start_wave(3)
	V.hit(g, "fire3{fire_hit:[blood5:arterial_link]}", es[0], tidA)
	rowA = cb.ledger.row(tidA, "wave")
	t.check(float(rowA.by_rune.get("blood", 0.0)) > 0.0 and float(rowA.by_node.get("r.fire_hit0.blood5", 0.0)) > 0.0,
		"C2/C10: direct-hit Arterial Link reflection credits the blood Link graft branch",
		str([rowA.by_rune, rowA.by_node]))

	V.reset(g)
	es = V.enemies(g, 5, 6.0, 0.4, 1e6)
	cb.ledger.start_wave(4)
	var refl0 := V.stat(g, "link.reflect")
	V.hit(g, "electric5{chain:[blood5:arterial_link]}", es[0], tidA)
	rowA = cb.ledger.row(tidA, "wave")
	t.check(V.stat(g, "link.reflect") > refl0 and float(rowA.by_rune.get("blood", 0.0)) > 0.0
		and float(rowA.by_node.get("r.chain0.blood5", 0.0)) > 0.0,
		"G4/A1: propagator-slot Arterial Link reflects hop damage and credits its own blood branch",
		str([V.stat(g, "link.reflect") - refl0, rowA.by_rune, rowA.by_node]))

	# --- A1/C2: propagator child graft (chain -> poison_tick) credits poison branch; Mode B G1 credits real ability
	V.reset(g)
	es = V.enemies(g, 4, 6.0, 0.4, 1e6)
	cb.ledger.start_wave(5)
	V.hit(g, "electric5{chain:[poison3:poison_tick]}", es[0], tidA)
	V.advance(g, 3.0, 0.5)
	rowA = cb.ledger.row(tidA, "wave")
	t.check(float(rowA.by_rune.get("poison", 0.0)) > 0.0 and float(rowA.by_node.get("r.chain0.poison3", 0.0)) > 0.0,
		"A1/C2: non-propagator graft inside chain slot credits its own poison branch",
		str([rowA.by_rune, rowA.by_node]))

	V.reset(g)
	es = V.enemies(g, 3, 6.0, 0.4, 1e6)
	cb.ledger.start_wave(6)
	V.hit(g, "fire3{fire_hit:[ice3:ice_hit]}", es[0], tidA)
	rowA = cb.ledger.row(tidA, "wave")
	var ab_keys: Array = rowA.by_ability.keys()
	t.check(float(rowA.by_rune.get("ice", 0.0)) > 0.0 and not ab_keys.any(func(k): return str(k).ends_with("native_attack")),
		"C2: Mode B InvokeNativeAttack credits the donor's real ability uid, not raw native_attack",
		str([rowA.by_rune, ab_keys]))

	# --- C2/C3/A1: bleed spread `intent_via` and native `.native.link` (B2 burn/poison body mult verified separately)
	V.reset(g)
	es = V.enemies(g, 4, 6.0, 0.35, 1e6)
	cb.ledger.start_wave(7)
	V.hit(g, "blood3{bleed:[electric3:chain]}", es[0], tidA)
	for e in es:
		cb.move(e, 1.5, false)
	rowA = cb.ledger.row(tidA, "wave")
	t.check(float(rowA.by_node.get("r.bleed0.electric3", 0.0)) > 0.0,
		"A1: bleed spread by a chain graft credits movement bleed damage to the chain branch",
		str(rowA.by_node))

	# B2: verify time-DoT (burn) scales with body rune_mult (bleed kept unscaled per existing V4 matrix balance)
	V.reset(g)
	es = V.enemies(g, 2, 6.0, 4.0, 1e6)
	cb.ledger.start_wave(8)
	twA.configure_body("hunter", 3)
	twB.body_id = ""
	var b_mult := Bodies.rune_mult("hunter", 3)
	t.check(b_mult > 1.0, "hunter G3 has rune_mult > 1.0", str(b_mult))
	V.hit(g, "fire3", es[0], tidA)
	V.hit(g, "fire3", es[1], tidB)
	var hp0: float = float(es[0].hp)
	var hp1: float = float(es[1].hp)
	V.advance(g, 2.0, 0.5)
	var dmg_body: float = hp0 - float(es[0].hp)
	var dmg_legacy: float = hp1 - float(es[1].hp)
	t.check(dmg_legacy > 0.0 and is_equal_approx(dmg_body / dmg_legacy, b_mult),
		"B2: body rune_mult scales time-DoT (burn) ticks",
		"body=%s legacy=%s ratio=%s expected=%s" % [dmg_body, dmg_legacy, dmg_body / maxf(1e-6, dmg_legacy), b_mult])

	V.reset(g)
	es = V.enemies(g, 2, 6.0, 0.4, 1e6)
	cb.ledger.start_wave(8)
	V.hit(g, "blood5", es[0], tidA)
	cb.move(es[0], 1.0, false)
	rowA = cb.ledger.row(tidA, "wave")
	t.check(not rowA.by_rune.has("bleed") and float(rowA.by_rune.get("blood", 0.0)) > 0.0,
		"C3: blood5 native bleed link folds cleanly to blood (no 'bleed' junk family)", str(rowA.by_rune))

	# --- C3: split_uid folds `.native.*` and excludes non-rune synthetic prefixes
	t.check(L.split_uid("r.fire5.burn.native.tick") == ["fire", "r.fire5"], "C3: replay tick folds to fire")
	t.check(L.ability_uid("r.fire5.burn.native.tick") == "r.fire5.burn", "C3: replay tick ability_uid folds cleanly")
	t.check(L.split_uid("r.conductive0.ice5.frost_nova.native.chill") == ["ice", "r.conductive0.ice5"], "C3: fallback chill folds to ice")
	t.check(L.split_uid("r.blood5.bleed.native.link") == ["blood", "r.blood5"], "C3: bleed native link folds to blood")
	for bad in ["spec.ash", "class.siege", "artifact.chill.r.poison3", "interaction:refract"]:
		t.check(L.split_uid(bad) == ["", ""], "C3: non-rune prefix never creates a fake rune family: " + bad, str(L.split_uid(bad)))

	# --- C4/S4: native Golem Intercept + Quake CC recorded under tower with rune family + stun counters
	V.reset(g)
	es = V.enemies(g, 3, 6.0, 0.3, 1e6)
	cb.ledger.start_wave(9)
	var g5: Dictionary = g.rl.compile_recipe("golem5")
	var g_summon: Dictionary = {}
	var g_attack: Array = []
	for o in g5.ops:
		if o.family == "SummonGolem":
			g_summon = o
			g_attack = o.slots.get("attack", [])
			break
	t.check(not g_summon.is_empty(), "golem5 compiles SummonGolem")
	var si0 := V.stat(g, "stun.intercept")
	var sq0 := V.stat(g, "stun.quake")
	cb.minis.hold(es[0], float(g_summon.params.intercept), tidA, str(g_summon.uid))
	var g_unit := {"pos": es[0].global_position, "n": int(g_summon.params.get("slam_every", 3)), "alive": true, "left": 10.0}
	SummonRuntime.ground_slam(cb, g_unit, g_summon, g_attack, es[1], cb.ctx_new(tidA, 0, null, 1.0))
	rowA = cb.ledger.row(tidA, "wave")
	t.check(V.stat(g, "stun.intercept") > si0 and V.stat(g, "stun.quake") > sq0,
		"C4/S4: Golem intercept and quake increment stun counters",
		str([V.stat(g, "stun.intercept") - si0, V.stat(g, "stun.quake") - sq0]))
	t.check(int(rowA.cc.get("stun", {}).get("count", 0)) >= 2 and float(rowA.cc.get("stun", {}).get("seconds", 0.0)) > 0.0
		and int(rowA.cc.get("slow", {}).get("count", 0)) >= 1 and int(rowA.cc_by_rune.get("golem", {}).get("stun", 0)) >= 2,
		"C4/S4: Golem intercept and quake CC record in tower ledger with golem rune attribution",
		str([rowA.cc, rowA.cc_by_rune]))

	# --- C6: body secondary hits (Ricochet/Prism/Piercer) record in `row.spread`
	V.reset(g)
	es = V.enemies(g, 3, 6.0, 0.35, 1e6)
	var was_instant: bool = Bodies.instant
	Bodies.instant = true
	cb.ledger.start_wave(10)
	twA.configure_body("ricochet", 3)
	twA.set_rune(g.rl.parse("stone3"))
	Bodies.attack(twA, es[0], false, 1.0)
	Bodies.instant = was_instant
	rowA = cb.ledger.row(tidA, "wave")
	t.check(float(rowA.spread) > 0.0 and float(rowA.spread) < float(rowA.total),
		"C6: Ricochet secondary bounce hits record in row.spread while primary does not",
		str([rowA.spread, rowA.total]))

	# --- G3: lethal DoT tick still runs post-tick spreaders
	V.reset(g)
	es = V.enemies(g, 3, 6.0, 0.25, 1e6)
	cb.ledger.start_wave(11)
	V.hit(g, "fire5{burn:[electric5:chain]}", es[0], tidA)
	es[0].hp = 1.0
	V.advance(g, 1.5, 0.25)
	t.check(not es[0].alive and (es[1].has("burn") or es[2].has("burn")),
		"G3: lethal burn tick still runs its post-tick chain graft to spread burn to neighbours",
		str([es[0].alive, es[1].has("burn"), es[2].has("burn")]))

	# --- E1: support pulse shortens stacking DoT `stack_left` timers
	V.reset(g)
	es = V.enemies(g, 2, 6.0, 0.3, 1e6)
	es[0].support = {"period": 2.0, "radius": 2.0, "heal_flat": 0.0, "heal_fraction": 0.0,
		"status_shorten": 0.25, "buff_duration": 3.0, "armor_up": 0.0, "control_resist_up": 0.0}
	es[1].st["poison|t0|p"] = {"left": 6.0, "stack_left": [4.0, 6.0], "stacks": 2, "op": {"params": {"heal_supp": 0.0}}}
	Support.pulse(es[0], [es[1]], g.now)
	var sl: Array = es[1].st["poison|t0|p"].stack_left
	t.check(is_equal_approx(float(sl[0]), 3.0) and is_equal_approx(float(sl[1]), 4.5)
		and is_equal_approx(float(es[1].st["poison|t0|p"].left), 4.5),
		"E1: support status_shorten reduces per-stack DoT timers in stack_left", str(sl))

	# --- C10: multi-tower isolation (Tower A fire + DoT/field vs Tower B water)
	V.reset(g)
	es = V.enemies(g, 4, 6.0, 0.3, 1e6)
	cb.ledger.start_wave(12)
	twA.configure_body("hunter", 2)
	twB.configure_body("hunter", 2)
	var tA0 := float(cb.stats.get("tower.%d" % tidA, 0.0))
	var tB0 := float(cb.stats.get("tower.%d" % tidB, 0.0))
	V.hit(g, "fire3", es[0], tidA)
	V.hit(g, "water5", es[0], tidB)
	V.advance(g, 3.0, 0.5)
	rowA = cb.ledger.row(tidA, "wave")
	rowB = cb.ledger.row(tidB, "wave")
	t.check(float(rowA.by_element.get("fire", 0.0)) > 0.0 and float(rowA.by_element.get("water", 0.0)) == 0.0
		and float(rowB.by_element.get("water", 0.0)) > 0.0 and float(rowB.by_element.get("fire", 0.0)) == 0.0
		and is_equal_approx(float(rowA.total), float(cb.stats.get("tower.%d" % tidA, 0.0)) - tA0)
		and is_equal_approx(float(rowB.total), float(cb.stats.get("tower.%d" % tidB, 0.0)) - tB0),
		"C10: concurrent fire DoT and water towers have zero cross-contamination and match combat counters",
		str([rowA.by_element, rowB.by_element]))

	t.finish()
