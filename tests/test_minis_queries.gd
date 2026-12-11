extends RefCounted
## Differential target ordering, including exact ties and arbitrary preference depth.
func _reference(g, pos: Vector2, excluded: Dictionary, within: float, prefer: Variant):
	var best = null
	var bk: Array = [9, 1e9, 1 << 30]
	var priorities: Array = prefer if prefer is Array else ([prefer] if str(prefer) != "" else [])
	for e in g.enemies:
		if not e.alive or e.leaked or excluded.has(e.eid): continue
		var distance: float = (e.tile_pos() - pos).length()
		if distance > within: continue
		var rank: int = priorities.size()
		for i in priorities.size():
			if e.has(str(priorities[i])):
				rank = i
				break
		var key: Array = [rank, distance, e.eid]
		if key[0] < bk[0] or (key[0] == bk[0] and (key[1] < bk[1] or (key[1] == bk[1] and key[2] < bk[2]))):
			bk = key
			best = e
	return best

func run(g, t) -> void:
	t.context = "minis_queries"
	for e in g.enemies: e.alive = false
	var actors: Array = []
	for i in 20:
		g._spawn("normal", 0.0)
		var e = g.enemies.back()
		e.global_position = Vector3(float(i % 5) * 0.5, 0, float(i / 5) * 0.5)
		if i % 3 == 0: e.st["focus|query"] = {"left": 10.0}
		if i % 4 == 0: e.st["wet|query"] = {"left": 10.0}
		e.leaked = i == 8
		e.alive = i != 11
		actors.append(e)
	# A deterministic same-distance tie must keep the lower eid even in reverse insertion order.
	actors[1].global_position = actors[0].global_position
	g.enemies.reverse()
	for prefer in ["", "focus", ["wet", "focus"], ["a", "b", "c", "d", "e", "f", "g", "h", "i", "wet"]]:
		for pos in [Vector2.ZERO, Vector2(0.5, 0.5), Vector2(0.99, 0.24)]:
			for radius in [0.0, 0.5, 2.5]:
				var excluded: Dictionary = {actors[2].eid: true}
				var expected = _reference(g, pos, excluded, radius, prefer)
				var actual = g.combat.nearest(pos, excluded, radius, prefer)
				t.check(actual == expected, "target matches reference order, boundary and live/exclusion filters", str([prefer, pos, radius]))
	# Exercise array path validation and transactional rejection using the research tool's public helper.
	var source: GDScript = load("res://tools/sandbox.gd")
	var spec: Dictionary = {"rows": [{"caps": {"mage": 0}}]}
	t.check(source.checked_overrides({"rows.0.caps.mage": 2}, [spec]) == "" and spec.rows[0].caps.mage == 2,
		"sandbox scalar override traverses a valid array index")
	for path in ["rows.-1.caps.mage", "rows.1.caps.mage", "rows.bad.caps.mage"]:
		t.check(source.checked_overrides({path: 3}, [spec]) != "" and spec.rows[0].caps.mage == 2,
			"invalid array index is rejected without a partial write", path)
	t.check(source.checked_overrides({"rows.0.caps.mage": 3, "rows.bad.caps.mage": 4}, [spec]) != "" and spec.rows[0].caps.mage == 2,
		"a later invalid override rejects all earlier writes atomically")
	t.check(source.checked_overrides({"rows.0.caps": {}}, [spec]) != "", "containers cannot replace scalar override leaves")
	t.finish()
