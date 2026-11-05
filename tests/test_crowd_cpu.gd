extends RefCounted
## Differential movement oracle + generous host CPU guard. No GPU or balance overrides.
const Lanes := preload("res://scripts/enemy_lanes.gd")
const Scan := preload("res://tests/fixtures/crowd_scan_lanes.gd")
class Actor extends RefCounted:
	var eid := 0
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

func run(_g, t) -> void:
	t.context = "crowd_cpu"
	var crowd := _crowd(90)
	var reference := _crowd(90)
	var lanes := Lanes.new(crowd)
	var scan := Scan.new(reference)
	for i in crowd.enemies.size():
		crowd.enemies[i].position = lanes.position_at(crowd.enemies[i].s,crowd.enemies[i].lateral_offset)
		reference.enemies[i].position = scan.position_at(reference.enemies[i].s,reference.enemies[i].lateral_offset)
	var matches := true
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
			var actual: float = lanes.advance(a,distance)
			var expected: float = scan.advance(b,distance)
			a.position = lanes.position_at(a.s,a.lateral_offset); b.position = scan.position_at(b.s,b.lateral_offset)
			matches = matches and actual == expected and a.s == b.s and a.position == b.position and a.get_meta("army_rank",-1) == b.get_meta("army_rank",-1)
		lanes.end_step()
	t.check(matches,"indexed traffic equals frozen scan through ranks, corners, damage, control, death, leaks and pushes")
	# Queries on either side of fractional and integer bucket boundaries, including direct fixture edits.
	var boundaries := true
	for s in [0.0,0.49999,0.5,0.99999,1.0,1.5,9.59999,10.0,10.4,19.5,20.0]:
		for offset in [-0.21,0.0,0.21]:
			lanes.begin_step()
			boundaries = boundaries and lanes.clear_at({"kind":"boss"},s,offset) == scan.clear_at({"kind":"boss"},s,offset)
			lanes.end_step()
	t.check(boundaries,"broad phase preserves exact clearance at bucket and corner boundaries")
	crowd.enemies[0].s = 100.0; reference.enemies[0].s = 100.0
	crowd.enemies[0].position = lanes.position_at(100.0,0.0); reference.enemies[0].position = scan.position_at(100.0,0.0)
	t.check(lanes.clear_at({"kind":"normal"},100.0,0.0) == scan.clear_at({"kind":"normal"},100.0,0.0),"outside step queries use live data after direct fixture edits")
	# A sweep must include a blocker outside the starting +/-1.5 window, in both directions.
	var sweeps_match := true
	for direction in [1.0,-1.0]:
		var sparse := _crowd(3); var sparse_ref := _crowd(3)
		var fast := Lanes.new(sparse); var old := Scan.new(sparse_ref)
		for i in 3:
			for group in [sparse,sparse_ref]:
				var actor = group.enemies[i]
				actor.s = [30.0,30.0+direction*1.8,90.0][i]
				actor.lateral_offset = 0.0
				actor.remove_meta("army_rank")
			for pair in [[sparse,fast],[sparse_ref,old]]:
				pair[0].enemies[i].position = pair[1].position_at(pair[0].enemies[i].s,0.0)
		fast.begin_step()
		var moved: float = fast.advance(sparse.enemies[0],direction*4.2)
		var expected: float = old.advance(sparse_ref.enemies[0],direction*4.2)
		for pair in [[sparse,fast],[sparse_ref,old]]:
			pair[0].enemies[0].position = pair[1].position_at(pair[0].enemies[0].s,0.0)
		sweeps_match = sweeps_match and moved == expected and moved < 1.8
		for query in [30.0,sparse.enemies[0].s]:
			sweeps_match = sweeps_match and fast.clear_at({"kind":"boss"},query,0.0) == old.clear_at({"kind":"boss"},query,0.0)
		fast.end_step()
	t.check(sweeps_match,"long forward/backward sweeps find distant blockers and relocate the actor's bucket exactly")
	# Spatial workload guard catches a return to whole-army scans without relying on clock speed.
	var big := _crowd(900)
	var indexed := Lanes.new(big)
	for e in big.enemies: e.position = indexed.position_at(e.s,e.lateral_offset)
	indexed.begin_step()
	t.check(indexed._near_route(45.0).size() <= 45,"local clearance visits <=45 of 900 actors")
	indexed.end_step()
	# Generous CPU guard: 900 actors / 1200 queries, build costs included, 250 ms p95.
	var times := []
	for repeat in 5:
		var stamp := Time.get_ticks_usec()
		indexed.begin_step()
		for query in 1200: indexed.clear_at({"kind":"normal"},float(query%90)+0.15,0.0)
		indexed.end_step()
		times.append((Time.get_ticks_usec()-stamp)/1000.0)
	times.sort()
	t.check(times[4] < 250.0,"CPU regression: 900 actors / 1200 queries <250ms including index rebuild",str(times))
	print("CROWD_CPU_REGRESSION_MS ",times)
	t.finish()
