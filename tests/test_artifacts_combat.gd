extends RefCounted
const Effects := preload("res://scripts/artifact_effects.gd")
const Combat := preload("res://scripts/combat.gd")
var rows := {}

func _op(s: String, extra: Dictionary = {}) -> Dictionary:
	var p := {"status": s, "dur": 4.0}
	match s:
		"burn": p.merge({"dps": 10.0})
		"poison": p.merge({"dps": 10.0, "max_stacks": 8, "stack_bonus": 0.5})
		"cold": p.merge({"per_hit": 1, "threshold": 4, "freeze": 2.0})
		"mana_mark": p.merge({"r":1.0})
		"charge": p.merge({"max": 5, "burst": 1.0})
		"bleed": p.merge({"max_int": 5, "per_tile": 2.0, "int_step": 0.25})
	p.merge(extra, true)
	return {"family": "ApplyStatus", "uid": "fixture." + s, "depth": 0, "slots": {}, "params": p}

func _damage(depth := 0) -> Dictionary:
	return {"family": "Damage", "uid": "fixture.damage", "depth": depth, "slots": {}, "params": {"amount": 10.0, "element": "physical"}}

func _field(native: Array = []) -> Dictionary:
	return {"family": "CreateGroundField", "uid": "fixture.field", "depth": 0, "slots": {}, "params": {"r": 0.1, "dur": 4.0, "kind": "fixture", "native": native}}

func _reset(g, ids: Array):
	for e in g.enemies: e.alive = false
	g.combat.minis.clear()
	g.combat.membership.clear()
	g.combat = Combat.new(g, g.spec)
	g.set_meta("test_artifacts", ids)
	# The exact contract helper prefers A's real core once the work copies are merged.
	if g.get("artifacts") != null:
		for id in Effects.owned(g): g.artifacts.remove(id)
		for id in ids: g.artifacts.add(id)
	g.now = 10.0
	return g.combat

func _enemy(g, id := 1, along := 8.0):
	g._spawn("normal")
	var e = g.enemies.back()
	e.eid = id
	e.hp = 1000000.0
	e.armor = 0.0
	e.control_resist = 0.0
	e.shield = 0.0
	e.navigation = null # Synthetic scenarios use the same centerline for both baseline/current.
	e.s = along
	e.sync_position()
	return e

func _status(e, s: String) -> Dictionary:
	for k in e.st:
		if k.begins_with(s + "|"): return e.st[k]
	return {}

func _direct(cb, tower: int) -> Dictionary:
	var c: Dictionary = cb.ctx_new(tower)
	c.direct_hit = true
	return c

func run(g, t) -> void:
	g.start_wave()
	var tower = t.build(g)
	if tower == null: t.finish(); return
	# The Python artifact reference has no tower bodies; B2 (20 Kas) scales DoT ticks by the body's rune_mult in Godot
	# only. Parity scenarios therefore run on a neutral (body-less) tower, as the Python rows assume.
	tower.body_id = ""
	var cb = _reset(g, ["R02"])
	var e = _enemy(g)
	for s in ["burn", "poison", "bleed", "cold", "charge", "slow", "wet", "shred", "blind", "lit", "mana_mark"]:
		e.st.clear()
		cb.apply_status(e, _op(s), cb.ctx_new(tower.tid))
		t.check(is_equal_approx(float(_status(e, s).left), 4.8), "R02 " + s + " duration applied once")
	e.st.clear()
	cb.freeze(e, _op("cold"), 2.0, cb.ctx_new(tower.tid), false)
	t.check(is_equal_approx(e.frozen_until - g.now, 2.4), "R02 freeze duration applied once")
	rows.R02 = {"status_duration": 4.8, "freeze_duration": e.frozen_until - g.now}

	cb = _reset(g, ["R03"])
	var old_path: Array = g.map.path
	g.map.path = [Vector2i(0,0), Vector2i(1,0), Vector2i(1,1), Vector2i(2,1)]
	cb.make_field(Vector2(1,0), _field(), cb.ctx_new(tower.tid))
	t.check(cb.fields.size() == 2 and cb.fields[1].pos == Vector2(1,-1), "R03 successor follows route corner")
	rows.R03 = {"fields": cb.fields.size()}
	cb.make_field(Vector2(2,-1), _field(), cb.ctx_new(tower.tid))
	t.check(cb.fields.size() == 3, "R03 route end has no phantom successor")
	cb.make_field(Vector2(9,9), _field(), cb.ctx_new(tower.tid))
	t.check(cb.fields.size() == 4, "R03 off-route field has no grass extension")

	cb = _reset(g, ["R04"])
	e = _enemy(g)
	cb.make_field(Vector2.ZERO, _field(), cb.ctx_new(tower.tid))
	cb.apply_status(e, _op("burn"), cb.ctx_new(tower.tid))
	rows.R04 = {"field_duration": cb.fields[0].dur, "status_duration": _status(e,"burn").left}
	t.check(cb.fields[0].dur == 5.0 and _status(e,"burn").left == 4.0, "R04 field and status durations stay separate")
	cb._burn_drop_trail(e, {"tower": tower.tid, "gen": 0, "op": _op("burn")}, {"trail_dps": 1.0, "trail_r": 0.1, "trail_dur": 4.0})
	t.check(cb.fields.back().dur == 5.0, "R04 native status trail lifetime")

	cb = _reset(g, ["R07"])
	e = _enemy(g)
	cb.run_event([_damage()], e, e.tile_pos(), _direct(cb,1))
	cb.run_event([_damage()], e, e.tile_pos(), _direct(cb,1))
	cb.run_event([_damage()], e, e.tile_pos(), _direct(cb,2))
	rows.R07 = {"damage": cb.damage_total, "bonuses": cb.stats.get("artifact.shared_target",0)}
	t.check(is_equal_approx(cb.damage_total,31.0), "R07 only second distinct tower gets bonus")
	cb.run_event([_damage()], e, e.tile_pos(), cb.ctx_new(3))
	t.check(is_equal_approx(cb.damage_total,41.0), "R07 field/summon/proc context gets no direct bonus")

	cb = _reset(g, ["E01"])
	e = _enemy(g)
	var n = _enemy(g, 2, 8.2)
	cb.apply_status(e, _op("poison"), cb.ctx_new(tower.tid), 5)
	cb.apply_status(e, _op("slow"), cb.ctx_new(tower.tid))
	cb.kill(e, cb.ctx_new(tower.tid))
	var copied := _status(n,"poison")
	t.check(not copied.is_empty() and copied.stacks == 3 and copied.left == 2.0, "E01 seeded random eligible family transfers bounded actual stacks and remaining time")
	rows.E01 = {"stacks": copied.get("stacks",0), "duration": copied.get("left",0), "transfers": cb.stats.get("artifact.mirage",0)}
	cb.apply_status(n, _op("slow"), cb.ctx_new(tower.tid))
	cb.kill(n, cb.ctx_new(tower.tid))
	t.check(cb.stats.get("artifact.mirage",0) == 1, "E01 copied death cannot transfer again")
	for control in ["frozen","stun"]:
		cb = _reset(g,["E01"])
		e = _enemy(g,0)
		n = _enemy(g,2,8.2)
		cb.apply_status(e,_op("poison"),cb.ctx_new(tower.tid))
		if control=="frozen": cb.freeze(e,_op("cold"),2.0,cb.ctx_new(tower.tid),false)
		else: cb.apply_status(e,_op("stun"),cb.ctx_new(tower.tid))
		cb.kill(e,cb.ctx_new(tower.tid))
		var remaining: float = (n.frozen_until if control=="frozen" else n.stun_until)-g.now
		t.check(is_equal_approx(remaining,1.0 if control=="frozen" else 2.0), "E01 bounded implicit " + control + " transfer")
		rows.E01[control+"_duration"] = remaining
	cb = _reset(g,["E01"])
	e = _enemy(g)
	n = _enemy(g,2,8.2)
	n.shield = 100.0
	var valid = _enemy(g,3,8.4)
	cb.apply_status(e,_op("poison"),cb.ctx_new(tower.tid),5)
	cb.apply_status(e,_op("slow"),cb.ctx_new(tower.tid))
	cb.kill(e,cb.ctx_new(tower.tid))
	t.check(n.st.is_empty() and _status(valid,"poison").get("stacks",0)==3, "E01 skips shielded nearest actor and finds nearest eligible recipient")
	rows.E01.shield_skip_stacks = _status(valid,"poison").get("stacks",0)

	cb = _reset(g, ["E02"])
	e = _enemy(g)
	tower.artifact_echo_count = 0
	for i in 3: cb.run_event([_damage(1)], e, e.tile_pos(), cb.ctx_new(tower.tid))
	rows.E02 = {"damage": cb.damage_total, "count": tower.artifact_echo_count, "repeats": cb.stats.get("artifact.echo_seed_repeat",0)}
	t.check(cb.damage_total == 40.0 and tower.artifact_echo_count == 3, "E02 every third successful graft repeats once and never counts itself")
	var denied: Dictionary = cb.ctx_new(tower.tid)
	denied.budget.left = 0
	cb.run_event([_damage(1)], e, e.tile_pos(), denied)
	t.check(tower.artifact_echo_count == 3, "E02 exhausted event does not count")
	var data: Dictionary = g.saves.serialize()
	t.check(data.towers[0].artifact_echo_count == 3, "E02 counter serialized with tower")
	# Last admitted application spends the final allowance; its repeat cannot mint another root.
	tower.artifact_echo_count = 2
	var capped: Dictionary = cb.ctx_new(tower.tid)
	capped.budget.left = 1
	var damage_before: float = cb.damage_total
	cb.run_event([_damage(1)], e, e.tile_pos(), capped)
	t.check(cb.damage_total == damage_before + 10.0 and capped.budget.left == 0, "E02 repeat shares exhausted root budget")
	cb = _reset(g,["E02"])
	e = _enemy(g)
	tower.artifact_echo_count = 0
	var companion := _damage(1)
	companion.uid = "fixture.other"
	for i in 3: cb.run_event([_damage(1),companion],e,e.tile_pos(),cb.ctx_new(tower.tid))
	t.check(tower.artifact_echo_count==3 and cb.stats.get("artifact.echo_seed_repeat",0)==1 and cb.damage_total==80.0, "E02 multi-op graft counts once and repeats complete donor group")

	cb = _reset(g, ["E03"])
	cb.make_field(Vector2.ZERO, _field(), cb.ctx_new(tower.tid))
	cb.update_fields(4.1)
	t.check(cb.fields.size() == 1 and cb.fields[0].pos == Vector2(1,0), "E03 expiry creates next route cell trace")
	rows.E03 = {"duration": cb.fields[0].dur, "power": cb.fields[0].power, "generation": cb.fields[0].gen}
	t.check(cb.fields[0].dur == 2.0 and cb.fields[0].power == 0.5, "E03 trace lifetime and power reduced once")
	cb.update_fields(2.1)
	t.check(cb.fields.is_empty(), "E03 trace cannot make a second generation")
	var child_e = _enemy(g,3)
	var weaker: Dictionary = cb.ctx_new(tower.tid)
	weaker.artifact_status_mult = 0.5
	cb.apply_status(child_e,_op("poison"),weaker)
	cb.tick_statuses(child_e,1.0)
	t.check(cb.damage_total==5.0, "E03 reduced field power also reduces carried status damage once")

	cb = _reset(g, ["E05"])
	e = _enemy(g)
	tower.timer = 5.0
	cb.apply_status(e, _op("poison"), cb.ctx_new(tower.tid))
	cb.tick_statuses(e,4.1)
	rows.E05 = {"cooldown": tower.timer, "resets": cb.stats.get("artifact.spark",0)}
	t.check(tower.timer == 0.0, "E05 last actual stack natural expiry resets last owner")
	tower.timer = 5.0
	g.now += 3.0
	cb.apply_status(e, _op("poison"), cb.ctx_new(tower.tid))
	cb.tick_statuses(e,4.1)
	t.check(tower.timer == 5.0 and cb.stats.get("artifact.spark",0)==1, "E05 target family can reset only once")
	cb.apply_status(e,_op("slow"),cb.ctx_new(tower.tid))
	cb.tick_statuses(e,4.1)
	t.check(tower.timer == 5.0, "E05 utility expiration is not an actual stack")
	cb = _reset(g,["E05"])
	var last_owner = t.build(g)
	if last_owner == null: t.finish(); return
	e = _enemy(g)
	tower.timer = 5.0
	last_owner.timer = 7.0
	cb.apply_status(e,_op("poison",{"dur":4.0}),cb.ctx_new(tower.tid))
	cb.apply_status(e,_op("poison",{"dur":3.0}),cb.ctx_new(last_owner.tid))
	cb.tick_statuses(e,3.1)
	t.check(tower.timer==5.0 and last_owner.timer==7.0, "E05 waits for last real record across all owners")
	cb.tick_statuses(e,1.0)
	t.check(tower.timer==5.0 and last_owner.timer==0.0, "E05 resets last applier even when an older owner's record expires last")
	last_owner.timer = 7.0
	n = _enemy(g,2)
	cb.apply_status(n,_op("poison"),cb.ctx_new(last_owner.tid))
	cb.tick_statuses(n,4.1)
	t.check(last_owner.timer==7.0, "E05 tower ICD blocks another target")
	g.now += 3.0
	n = _enemy(g,3)
	cb.apply_status(n,_op("poison"),cb.ctx_new(last_owner.tid))
	cb.kill(n,cb.ctx_new(last_owner.tid))
	cb.tick_statuses(n,4.1)
	t.check(last_owner.timer==7.0, "E05 death cannot reset attack cooldown")
	n = _enemy(g,4)
	cb.apply_status(n,_op("cold"),cb.ctx_new(last_owner.tid))
	_status(n,"cold").stacks = 0
	cb.tick_statuses(n,4.1)
	t.check(last_owner.timer==7.0, "E05 consumed actual stacks cannot reset on later timer expiry")

	cb = _reset(g, ["L01"])
	e = _enemy(g)
	for i in 15: cb.apply_status(e,_op("poison"),cb.ctx_new(tower.tid))
	rows.L01 = {"poison": _status(e,"poison").stacks, "chill": cb.stats.get("artifact.chill",0), "freezes": cb.stats.get("freeze",0)}
	t.check(_status(e,"poison").stacks == 10 and cb.stats.get("artifact.chill",0)==10, "L01 only newly added real poison grants Chill; increased cap")
	t.check(cb.stats.get("freeze",0)>0, "L01 generated cold uses normal freeze mechanism")
	cb.tick_statuses(e,1.0)
	t.check(cb.stats.get("artifact.chill",0)==10, "L01 poison ticks do not create Chill")

	cb = _reset(g, ["L02"])
	e = _enemy(g)
	for i in 2: cb.apply_status(e,_op("cold"),cb.ctx_new(tower.tid))
	rows.L02 = {"freezes": cb.stats.get("freeze",0), "cold": _status(e,"cold").stacks}
	t.check(cb.stats.get("freeze",0)==1 and _status(e,"cold").stacks==0, "L02 extra cold reaches normal threshold once")

	cb = _reset(g, ["L03"])
	e = _enemy(g)
	var summon := {"family": "SummonGolem", "uid": "fixture.golem", "depth": 1, "slots": {"attack": [_damage()]},
		"params": {"mini": 1, "hp": float(g.spec.runes.golem.grades["1"].hp), "life": 4.0, "icd": 6.0, "attack_s": 1.0, "speed": 1.0}}
	cb.minis.spawn(summon,e,e.tile_pos(),cb.ctx_new(tower.tid))
	rows.L03 = {"units": cb.minis.list.size(), "power": cb.minis.list[0].power}
	# the fixture spawns with event power 1.0 (ctx_new default), so the actors carry 0.67 of that — not the tower's own
	# power multiplier (a body tower multiplies its rune since 2026-11-19; this fixture bypasses the rune)
	t.check(cb.minis.list.size()==3 and is_equal_approx(cb.minis.list[0].power,0.67), "L03 three weaker separate summon actors")
	var actor: Dictionary = cb.minis.list[0]
	actor.pos = e.global_position
	actor.t = e
	actor.cd = 0.0
	cb.minis._melee(actor,actor.pos,4.0,0.5,1.0,0.01)
	t.check(is_equal_approx(cb.damage_total,6.7), "L03 actual actor attack damage reduced once")
	rows.L03.attack_damage = cb.damage_total
	t.check(cb.minis.list[0].node != cb.minis.list[1].node and cb.minis.list[1].node != cb.minis.list[2].node, "L03 three distinct visual nodes")
	for i in 10: cb.minis.spawn(summon,e,e.tile_pos(),cb.ctx_new(tower.tid))
	t.check(cb.minis.list.size()==24, "L03 active unit quota bounds full groups")
	cb.minis.clear_owner(tower.tid)
	t.check(cb.minis.list.is_empty(), "L03 owner cleanup removes every actor")
	for rid in ["golem", "volcano", "hive", "meteor"]:
		tower.set_rune(t.node(rid,3))
		cb.minis.clear()
		e.position = tower.position + Vector3(0,0,2)
		tower.timer = 0.0
		tower.step(0.01)
		# 30 Nov: the quota counts every attacking body (hive beetles included), the Python reference's rule.
		var bodies: int = cb.minis.list.size() + cb.minis.list.reduce(func(acc, m): return acc + m.get("children", []).size(), 0) + int(cb.minis.pending_meteors.get(tower.tid, 0))
		t.check(cb.minis.active_units(tower.tid)==bodies and (bodies > 3 if rid == "hive" else bodies == 3),
			"L03 native " + rid + " counts every attacking body (%d)" % bodies)
		if rid != "meteor":
			# Golem/Hive retain host HP wear (longer unhurt life); Volcano keeps its fixed timer.
			var unit: Dictionary = cb.minis.list[0]
			var life: float = float(tower.summon.params.life)
			if rid in ["golem", "hive"]:
				t.check(is_equal_approx(float(unit.max_hp) / float(unit.decay_per_s), life * float(g.spec.summon_decay.stretch)), "L03 native " + rid + " retains host HP wear")
			else:
				t.check(is_equal_approx(float(unit.left), life), "L03 native " + rid + " retains host lifetime")
	cb.minis.clear()
	tower.set_rune(null)

	cb = _reset(g, ["L04"])
	e = _enemy(g)
	cb.apply_status(e,_op("poison"),cb.ctx_new(tower.tid),5)
	for i in 3: cb.apply_status(e,_op("cold",{"threshold":20}),cb.ctx_new(tower.tid))
	var real_poison: int = _status(e,"poison").stacks
	cb.tick_statuses(e,1.0)
	rows.L04 = {"total": cb.effects.shared_total(e), "poison": real_poison, "cold": _status(e,"cold").stacks, "damage": cb.damage_total}
	t.check(real_poison==5 and _status(e,"cold").stacks==3 and cb.effects.shared_total(e)==8, "L04 real 5+3 remain separate, effective total 8")
	# vNext: every poison stack deals its full dps (no 0.5 stack bonus): 10 dps x the bounded effective total 8.
	t.check(cb.damage_total==80.0, "L04 effective poison damage uses bounded total", str(cb.damage_total))
	cb.apply_status(e,_op("cold"),cb.ctx_new(tower.tid))
	t.check(cb.stats.get("freeze",0)==1, "L04 new actual cold application checks total then consumes own cold")
	cb.apply_status(e,_op("charge"),cb.ctx_new(tower.tid))
	t.check(cb.stats.get("threshold.charge",0)==1, "L04 charge threshold uses existing real families")
	cb.apply_status(e,_op("bleed",{"rupture":2.0}),cb.ctx_new(tower.tid))
	t.check(_status(e,"bleed").int==1, "L04 bleed real intensity never becomes shared fake stacks")

	cb = _reset(g, ["L05"])
	e = _enemy(g)
	n = _enemy(g,2)
	cb.apply_status(e,_op("burn"),cb.ctx_new(tower.tid))
	cb.kill(e,cb.ctx_new(tower.tid))
	cb.update_fields(0.0)
	rows.L05 = {"fields": cb.fields.size(), "gardens": cb.stats.get("artifact.garden",0), "child": _status(n,"burn").get("artifact_child",false)}
	t.check(cb.fields.size()==1 and _status(n,"burn").get("artifact_child",false), "L05 death field periodically applies marked status")
	cb.kill(n,cb.ctx_new(tower.tid))
	t.check(cb.stats.get("artifact.garden",0)==1, "L05 garden affected death cannot create another field")

	cb = _reset(g, ["R02","R03","R04","E03","L01","L02","L04","L05"])
	e = _enemy(g)
	for i in 30: cb.apply_status(e,_op("poison"),cb.ctx_new(tower.tid))
	t.check(_status(e,"poison").stacks==10 and cb.stats.get("artifact.chill",0)==10, "winter/fate combination bounded and real stacks preserved")
	cb.make_field(Vector2.ZERO,_field(),cb.ctx_new(tower.tid))
	cb.update_fields(5.1)
	cb.update_fields(2.6)
	t.check(cb.fields.is_empty(), "R03 R04 E03 combined copies terminate")
	cb = _reset(g,["L01","L02","L04"])
	e = _enemy(g)
	e.hp = 30.0
	cb.audit_conv = true
	var poison := _op("poison")
	poison.slots.tick = [{"family":"ManaSiphon","uid":"fixture.mana.siphon","grade":1,"depth":1,"slots":{},"params":{"siphon":0.1}}]
	for i in 10: cb.apply_status(e,poison,cb.ctx_new(tower.tid))
	cb.tick_statuses(e,1.0)
	var audit: Array = cb.conv_audit[e.eid]
	t.check(cb.stats.get("kill",0)==1 and cb.damage_real==30.0, "winter/fate combination removes each HP and grants death exactly once")
	t.check(audit[1]<=audit[0] and audit[1]==30.0, "winter/fate combination cannot duplicate Mana conversion")
	rows.L04.real_damage = cb.damage_real
	rows.L04.converted_hp = audit[1]
	rows.L04.kills = cb.stats.get("kill",0)
	g.map.path = old_path

	# Frozen task-start result: no dependency on a staging folder or generated baseline source.
	cb = _reset(g, [])
	e = _enemy(g)
	var ops: Array = g.rl.compile_recipe("fire3{burn:[poison3]}").ops
	cb.run_event(ops,e,e.tile_pos(),cb.ctx_new(tower.tid))
	for i in 8:
		g.now += 0.25
		cb.tick_statuses(e,0.25)
	var actual := {"hp":e.hp,"stats":cb.stats,"damage":cb.damage_total,"statuses":e.st}
	var expected = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/artifact_no_owned_godot.json"))
	t.check(JSON.parse_string(JSON.stringify(actual))==expected, "no artifact equals original combat HP stats statuses and damage", JSON.stringify(actual))
	var args := OS.get_cmdline_user_args()
	var dump := args.find("--artifact-parity-out")
	if dump >= 0:
		var path: String = args[dump + 1] if dump + 1 < args.size() else ""
		var out := FileAccess.open(path, FileAccess.WRITE) if not path.is_empty() else null
		if out == null or not out.store_string(JSON.stringify(rows, "\t")):
			t.check(false, "could not write artifact parity dump", path)
		if out != null:
			out.close()
	g.remove_meta("test_artifacts")
	t.finish()
