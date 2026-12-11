extends RefCounted
## Differential progress/rank oracle + exact clearance and bounded-work CPU guard. No GPU or balance overrides.
const Lanes := preload("res://scripts/enemy_lanes.gd")
const Scan := preload("res://tests/fixtures/crowd_scan_lanes.gd")
class Actor extends RefCounted:
	var eid := 0
	var lane := 0
	var kind := "normal"
	var alive := true
	var leaked := false
	var navigation = true
	var s := 0.0
	var lateral_offset := 0.0
	var position := Vector3.ZERO
	var hp := 10.0
	var max_hp := 10.0
	var factor := 1.0
	func speed_factor(_now: float) -> float: return factor
class Crowd extends RefCounted:
	var enemies: Array = []
	var wb := {"curve": Curve3D.new()}
	var now := 0.0

func _crowd(n: int) -> Crowd:
	var crowd := Crowd.new()
	for p in [Vector3.ZERO,Vector3(20,0,0),Vector3(20,0,-20),Vector3(400,0,-20)]: crowd.wb.curve.add_point(p)
	for i in n:
		var e := Actor.new()
		e.eid = i; e.s = (i/3)*0.3 + 0.02
		e.kind = ["normal","fast","brute"][i%3]
		e.lateral_offset = [-1,0,1][i%3]*0.21
		e.set_meta("army_rank",i/3); e.set_meta("army_rank_size",3)
		crowd.enemies.append(e)
	return crowd

func _snapshot(source, target) -> void:
	for i in source.enemies.size():
		var a = source.enemies[i]; var b = target.enemies[i]
		b.s = a.s; b.lateral_offset = a.lateral_offset; b.position = a.position
		b.alive = a.alive; b.leaked = a.leaked; b.navigation = a.navigation
		b.hp = a.hp; b.factor = a.factor
		for key in b.get_meta_list(): b.remove_meta(key)
		for key in a.get_meta_list(): b.set_meta(key,a.get_meta(key))

func run(_g, t) -> void:
	t.context = "crowd_cpu"
	var crowd := _crowd(90)
	var reference := _crowd(90)
	var lanes := Lanes.new(crowd)
	var scan := Scan.new(reference)
	for i in crowd.enemies.size():
		crowd.enemies[i].position = lanes.position_at(crowd.enemies[i].s,crowd.enemies[i].lateral_offset)
		reference.enemies[i].position = scan.position_at(reference.enemies[i].s,reference.enemies[i].lateral_offset)
	var first_mismatch := ""
	var blocked := 0
	var clear := 0
	var progress_ok := true
	var rank_ok := true
	var dissolved := {5: 20, 8: 30, 12: 40, 14: 50}
	for step in 40:
		# Damage, speed mismatch, casualties and forced movement dissolve ranks identically.
		if step == 5:
			crowd.enemies[20].hp = 9.0; reference.enemies[20].hp = 9.0
		if step == 8:
			crowd.enemies[30].factor = 0.5; reference.enemies[30].factor = 0.5
		if step == 12:
			crowd.enemies[40].alive = false; reference.enemies[40].alive = false
		if step == 14:
			crowd.enemies[50].leaked = true; reference.enemies[50].leaked = true
		lanes.begin_step()
		for i in range(89,-1,-1):
			if step == 18 and i == 70:
				crowd.enemies[60].alive = false; reference.enemies[60].alive = false
			if step == 19 and i == 70:
				crowd.enemies[55].navigation = null; reference.enemies[55].navigation = null
			var a = crowd.enemies[i]; var b = reference.enemies[i]
			if not a.alive or a.leaked: continue
			var distance := -1.2 if step == 20 and i%7 == 0 else 0.055
			# Compare identical live geometry; bounded steering may choose different
			# cosmetics from a full scan, so two divergent simulations are no oracle.
			var before: float = a.s
			var start := lanes.position_at(a.s,a.lateral_offset)
			var ref_start := scan.position_at(b.s,b.lateral_offset)
			for offset in [-0.21,0.0,0.21]:
				var finish := lanes.position_at(maxf(0.0,a.s+distance),offset)
				var ref_finish := scan.position_at(maxf(0.0,b.s+distance),offset)
				var expected := scan.swept_clear(b,ref_start,ref_finish)
				if expected:
					clear += 1
				else:
					blocked += 1
				var actual := lanes._motion_clear(a,start,finish)
				if first_mismatch.is_empty() and (actual != expected or not start.is_equal_approx(ref_start) or not finish.is_equal_approx(ref_finish)):
					first_mismatch = "step=%d eid=%d s=%.5f offset=%.2f indexed=%s scan=%s" % [step,i,a.s,offset,actual,expected]
			var actual: float = lanes.advance(a,distance)
			progress_ok = progress_ok and is_equal_approx(actual,absf(a.s-before)) and actual <= absf(distance)+0.00001
			if distance < 0.0:
				rank_ok = rank_ok and not a.has_meta("army_rank")
			a.position = lanes.position_at(a.s,a.lateral_offset)
			_snapshot(crowd,reference)
		lanes.end_step()
		if dissolved.has(step):
			var rank_start: int = (int(dissolved[step]) / 3) * 3
			for member in range(rank_start,rank_start+3):
				var actor = crowd.enemies[member]
				if actor.alive and not actor.leaked:
					rank_ok = rank_ok and not actor.has_meta("army_rank")
	t.check(first_mismatch.is_empty() and blocked > 0 and clear > 0,"indexed swept clearance and positions equal full scan",first_mismatch)
	t.check(progress_ok,"reported motion equals route displacement within the requested distance")
	t.check(rank_ok and crowd.enemies[88].has_meta("army_rank"),"damage, control, death, leaks and pushes dissolve ranks while intact ranks survive")
	# Queries on either side of fractional and integer bucket boundaries, including direct fixture edits.
	var clearance := scan
	var boundaries := true
	for s in [0.0,0.49999,0.5,0.99999,1.0,1.5,9.59999,10.0,10.4,19.5,20.0]:
		for offset in [-0.21,0.0,0.21]:
			lanes.begin_step()
			boundaries = boundaries and lanes.clear_at({"kind":"boss"},s,offset) == clearance.clear_at({"kind":"boss"},s,offset)
			lanes.end_step()
	t.check(boundaries,"broad phase preserves exact clearance at bucket and corner boundaries")
	crowd.enemies[0].s = 100.0; reference.enemies[0].s = 100.0
	crowd.enemies[0].position = lanes.position_at(100.0,0.0); reference.enemies[0].position = scan.position_at(100.0,0.0)
	t.check(lanes.clear_at({"kind":"normal"},100.0,0.0) == clearance.clear_at({"kind":"normal"},100.0,0.0),"outside step queries use live data after direct fixture edits")
	# Long movement is subdivided and bypasses distant blockers. Test both signs.
	var exact := true
	for direction in [1.0,-1.0]:
		var sparse := _crowd(3)
		var flow := Lanes.new(sparse)
		for i in 3:
			var actor = sparse.enemies[i]
			actor.s = [30.0,30.0+direction*1.8,90.0][i]
			actor.lateral_offset = 0.0
			actor.remove_meta("army_rank")
			actor.position = flow.position_at(actor.s,0.0)
		flow.begin_step()
		var moved: float = flow.advance(sparse.enemies[0],direction*4.2)
		exact = exact and is_equal_approx(moved,4.2) and is_equal_approx(sparse.enemies[0].s,30.0+direction*4.2)
		var actor = sparse.enemies[0]
		actor.position = flow.position_at(actor.s,actor.lateral_offset)
		exact = exact and not flow.clear_at({"kind":"normal"},actor.s,actor.lateral_offset)
		flow.end_step()
	t.check(exact,"long moves cross blockers in both directions and relocate route bucket exactly")
	# Spatial workload guard catches a return to whole-army scans without relying on clock speed.
	var big := _crowd(900)
	var indexed := Lanes.new(big)
	for e in big.enemies: e.position = indexed.position_at(e.s,e.lateral_offset)
	indexed.begin_step()
	t.check(indexed._near_route(45.0).size() <= 45,"local clearance visits <=45 of 900 actors")
	indexed.end_step()
	# Even pathological pile-ups cap cosmetic candidates; relocation swaps O(1).
	for e in big.enemies:
		e.s = 45.0; e.position = indexed.position_at(e.s,e.lateral_offset)
	indexed.begin_step()
	t.check(indexed._near_route(45.0,indexed.STEERING_PER_BUCKET).size() <= indexed.STEERING_PER_BUCKET,"900 overlapping actors have bounded steering candidates")
	var stamp_dense := Time.get_ticks_usec()
	for e in big.enemies:
		indexed.advance(e,1.1)
		e.position = indexed.position_at(e.s,e.lateral_offset)
	t.check(big.enemies.all(func(e): return is_equal_approx(e.s,45.0)),"invalid 900-body pile is conservatively solid; no centre tunnelling")
	print("CROWD_DENSE_900_MS ",(Time.get_ticks_usec()-stamp_dense)/1000.0)
	indexed.end_step()
	# An unsampled twenty-fifth core cannot be hidden by the bounded broad phase.
	var saturated := _crowd(25)
	saturated.wb.curve.clear_points()
	saturated.wb.curve.add_point(Vector3.ZERO); saturated.wb.curve.add_point(Vector3(400,0,0))
	var guard := Lanes.new(saturated)
	for i in 25:
		var actor = saturated.enemies[i]
		actor.s = 45.18 if i == 24 else 45.005
		actor.lateral_offset = 0.0
		actor.position = guard.position_at(actor.s,0.0)
	guard.begin_step()
	var hidden := guard.position_at(45.18,0.0)
	t.check(not guard._motion_clear({"kind":"normal"},hidden,hidden),"saturated cell cannot hide a twenty-fifth solid core")
	var outside := guard.position_at(45.5,0.0)
	t.check(guard._motion_clear({"kind":"normal"},outside,outside),"saturated cell does not block a distant empty corridor")
	guard.end_step()
	# Benchmark: five 900-actor / 1200-query samples, including index rebuild.
	var times := []
	for repeat in 5:
		var stamp := Time.get_ticks_usec()
		indexed.begin_step()
		for query in 1200: indexed.clear_at({"kind":"normal"},float(query%90)+0.15,0.0)
		indexed.end_step()
		times.append((Time.get_ticks_usec()-stamp)/1000.0)
	times.sort()
	print("CROWD_CPU_BENCHMARK_MS max=",times.back()," samples=",times)
	t.finish()
