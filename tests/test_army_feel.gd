extends RefCounted
const PreBA18 := preload("res://tests/fixtures/pre_ba18.gd")
## AP feel contracts: count/threat, real damage delivery, control and field payload.
## Base-wave contract: run with the campaign ramp neutral (as test_army_waves.gd); the ramp has its own test_campaign.gd.
func run(g, t) -> void:
	var legacy: Dictionary = PreBA18.use(g) # historical-army regression (BA18 locked data has its own contracts)
	var ramp: Dictionary = g.campaign.cfg.ramp.duplicate(true)
	for section in ["per_wave", "per_camp", "per_map"]:
		for axis in g.campaign.cfg.ramp[section]: g.campaign.cfg.ramp[section][axis] = 1.0
	g.campaign.cfg.ramp.boss = {"hp": 1.0, "escort": 1.0}
	_run_base(g, t)
	g.campaign.cfg.ramp = ramp
	PreBA18.restore(g, legacy)


func _run_base(g, t) -> void:
	t.context = "army_feel"
	const Enemy := preload("res://scripts/enemy.gd")
	const Clear := preload("res://tools/enemy_lane_probe.gd")
	var frozen: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/army_balance_before.json"))
	for n in [1,5,10,15,20,25]:
		var old: Array = frozen.schedules[str(n)][0]
		var ratio: float = float(g.wave_plan_count(n))/old.size()
		t.check(ratio >= 1.45 and ratio <= 1.55,"wave %d: 50%% larger army" % n)
		var old_hp := 0.0; var new_hp := 0.0
		# vNext: the frozen AP army used the pre-vNext growth 1.22; the threat comparison follows the current spec growth.
		for kind in old: old_hp += 14.0 * pow(float(g.spec.waves.hp_growth),n-1) * 0.67 * float(Enemy.TYPES[kind].hp)
		for kind in g.wave_plan(n): new_hp += g.wave_hp(n)*float(Enemy.TYPES[kind].hp)
		t.check(absf(new_hp/old_hp-1.0) < 0.10,"wave %d: total HP threat within 10%%" % n)
		Clear.clear(g); g.wave = n
		g._spawn("normal", 6.0, 0)
		var e = g.enemies.back()
		var hp: float = e.hp
		var grade: int = mini(5, 1+(n-1)/5)
		# vNext (2026-11-09): the heavy single hit is Stone's; a single hit now carries ~35-60 % of its grade budget (the
		# rest is shrapnel, fracture, stagger), so the feel band is 4-55 % of a normal enemy's HP. Flagged for review.
		var hit: Dictionary = g.rl.compile_recipe("stone"+str(grade))
		g.combat.run_event(hit.ops.filter(func(o): return o.family=="Damage"),e,e.tile_pos(),g.combat.ctx_new(0,0,null,g.pace("hit_damage")))
		var share: float = (hp-e.hp)/hp
		t.check(share >= 0.04 and share <= 0.55,"wave %d: single heavy (Stone) hit removes about 4–55%% HP" % n,str(share))
		Clear.clear(g)
	for grade in [3,4,5]:
		var ops: Array = g.rl.compile_recipe("ice"+str(grade)).ops
		var cold: Dictionary = ops.filter(func(o): return o.family=="ApplyStatus" and o.params.status=="cold")[0]
		t.check(cold.params.threshold == (1 if grade == 5 else 2) and cold.params.freeze >= 1.2,"ice G%d: reachable threshold and visible freeze" % grade)
		g._spawn("normal",6.0,0); var e = g.enemies.back()
		for i in int(cold.params.threshold): g.combat.apply_status(e,cold,g.combat.ctx_new(0))
		t.check(e.frozen_until >= g.now+float(cold.params.freeze)-0.0001,"ice G%d: real threshold freezes" % grade)
		Clear.clear(g)
	for grade in [2,3,4,5]:
		var chains: Array = g.rl.compile_recipe("electric"+str(grade)).ops.filter(func(o): return o.family=="ChainTransfer")
		t.check(chains.size()==1 and int(chains[0].params.hops)==grade,"electric G%d: monotone bounce count" % grade)
	# Exact AF2 recipe must create a long-lived damaging field carrying the selected slow.
	var combo: Dictionary = g.rl.compile_recipe("ice4{freeze:[fire3:fire_trail{fire_trail:[ice2:chill]}]}")
	var fields := []
	for op in g.rl.walk(combo.ops):
		if op.family=="CreateGroundField": fields.append(op)
	t.check(fields.size()==1 and fields[0].params.dur>=4.0 and fields[0].params.r>=0.6,"AF2 field survives several ticks and spans a rank")
	var cb = load("res://scripts/combat.gd").new(g,g.spec)
	var original = g.combat; g.combat = cb
	for lane in [-1,0,1]:
		g._spawn("normal",6.0,lane)
		var e = g.enemies.back(); e.hp=1000.0; e.max_hp=1000.0; e.sync_position()
	var target = g.enemies[1]
	var cold: Dictionary = combo.ops.filter(func(o): return o.family=="ApplyStatus" and o.params.status=="cold")[0]
	for i in int(cold.params.threshold): cb.apply_status(target,cold,cb.ctx_new(0))
	var before: float = cb.damage_real
	# V4 (K-V4-06): ground fields start their tick clock on creation and deliver their first tick after field_tick_s.
	var tick_s: float = float(g.spec.reference.get("field_tick_s", 1.0))
	g.now += tick_s + 0.05
	cb.update_fields(tick_s + 0.05)
	t.check(cb.fields.size()==1 and cb.damage_real>before,"AF2 freeze really delivers fire field damage")
	t.check(g.enemies.all(func(e): return e.has("slow")),"AF2 field slows three real rank neighbours")
	var cold_child := false
	for op in g.rl.walk(fields[0].slots.get("field",[])):
		if op.family=="ApplyStatus" and op.params.status=="cold": cold_child=true
	t.check(not cold_child,"G2 Chill keeps its unlock: slow only, no invented cold/freeze")
	Clear.clear(g); cb.minis.combat=null; g.combat=original
	t.finish()
