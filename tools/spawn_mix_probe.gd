extends SceneTree
## Wave spawn-mix probe (quality pass 2026-11-27, contract §6.1): plays real waves of a new run headless with no towers
## and an unkillable castle, and measures how the enemy kinds mix — at spawn, along the path and near the castle.
##   godot --headless --path . --script res://tools/spawn_mix_probe.gd -- --out tests/artifacts/spawn_mix/base.json \
##       [--seeds 3,7,11] [--waves 3,8,13,18,23,28] [--dt 0.05] [--mix on|v1|off] [--towers none|spawn|mid|castle|spread]
## --mix: on = current spec (v2 spread meeting points), v1 = one meeting point (`at`), off = the old burst release.
## --towers (final polish 2026-11-27): a fixed battle set — AoE (meteor), chain (electric) and single-target (stone)
##   towers at the camp entry, mid-path, before the castle or spread over all three; the castle cannot fall. Adds kills,
##   leaks and the mean kill position (path fraction) per kind, and real damage per tower role.
## Per wave: planned vs spawned kind counts, longest same-kind run in spawn order, fast spawn times by thirds of the
## release window, and at path fractions 0.25/0.5/0.75/0.9: the share of fast units that pass the mark inside the
## non-fast army's span (between its last and first unit) and the share that pass ahead of the whole army.

var out_path := "tests/artifacts/spawn_mix/probe.json"
var seeds: Array = [3, 7, 11]
var waves: Array = [3, 8, 13, 18, 23, 28]
var dt := 0.05
var mix := "on"                   # "off" = the old burst release (spec waves.mix_release disabled) for the baseline
var towers := "none"
const TOWER_SET := [["meteor3", "aoe"], ["electric3", "chain"], ["stone3", "single"]]
const MARKS := [0.25, 0.5, 0.75, 0.9]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		match a[i]:
			"--out": out_path = a[i + 1]
			"--seeds": seeds = Array(a[i + 1].split(",")).map(func(s): return int(s))
			"--waves": waves = Array(a[i + 1].split(",")).map(func(s): return int(s))
			"--dt": dt = float(a[i + 1])
			"--mix": mix = a[i + 1]
			"--towers": towers = a[i + 1]
	_run.call_deferred()


func _game(s: int) -> Node:
	seed(s)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.paused = true
	g.castle_hp = 1000000000
	if mix == "off" and g.spec.waves.has("mix_release"):
		g.spec.waves.mix_release.enabled = false
	if mix == "v1" and g.spec.waves.has("mix_release"):
		g.spec.waves.mix_release.erase("meet")
	return g


## Places the fixed battle set; returns [[tower, role], ...].
func _place(g) -> Array:
	var spots: Array = []
	var path_len: float = (float(g.wb.curve.get_baked_length()) - 0.4) * 0.5
	var s0: float = float(g.camps.spawn_s()) if g.camps.active >= 0 else 0.0
	var span: float = path_len - s0
	# one AoE + one chain + one single-target tower (enough to kill part of a late wave, not all of it)
	match towers:
		"spawn": spots = [0.16, 0.16, 0.16]
		"mid": spots = [0.52, 0.52, 0.52]
		"castle": spots = [0.9, 0.9, 0.9]
		"spread": spots = [0.15, 0.5, 0.88]
		_: return []
	if g.world_rt != null:                 # whole map explored (towers only build / target on explored cells)
		var vis = g.world_rt.vis
		var cells: Array[Vector2i] = []
		for y in range(vis.rect.position.y, vis.rect.end.y):
			for x in range(vis.rect.position.x, vis.rect.end.x):
				if vis.explore(Vector2i(x, y)): cells.append(Vector2i(x, y))
		g.world_rt._on_revealed(cells)
	var out: Array = []
	for row in 1:
		for k in TOWER_SET.size():
			var want: Vector3 = g.path_point(s0 + span * (float(spots[k]) + 0.012 * k))
			var best = null
			var bd := INF
			for c in g.wb.buildable.keys():
				if g.tower_at_cell(c) != null: continue
				var d: float = (g.cell_world(c) - want).length()
				if d < bd: bd = d; best = c
			if best == null: continue
			var t = g.place_tower(best, 0)
			t.configure_body("hunter", 3)          # a body tower attacks (body-less towers do not fire)
			t.set_rune(g.rl.parse(str(TOWER_SET[k][0])))
			out.append([t, str(TOWER_SET[k][1])])
	return out


func _run() -> void:
	var rows: Array = []
	for s in seeds:
		for n in waves:
			var g = await _game(int(s))
			rows.append(await _wave(g, int(n), int(s)))
			root.remove_child(g)
			g.free()
			await process_frame
	var summary := _summary(rows)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_path.get_base_dir()))
	var f := FileAccess.open("res://" + out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"mix": mix, "seeds": seeds, "waves": waves, "dt": dt, "summary": summary, "rows": rows}, " "))
	f.close()
	print("SPAWN_MIX ", JSON.stringify(summary))
	quit(0)


func _wave(g, n: int, s: int) -> Dictionary:
	g.wave = n - 1
	g.wave_state = "build"
	g.castle_hp = 1000000000
	g.start_wave()
	var placed: Array = _place(g)          # after start_wave: the active camp's entry point is known
	var plan: Dictionary = {}
	for k in g.to_spawn: plan[str(k)] = int(plan.get(str(k), 0)) + 1
	var path_end: float = (float(g.wb.curve.get_baked_length()) - 0.4) * 0.5
	var spawned: Array = []           # [time, kind]
	var seen := {}
	var start_s := {}                 # eid -> spawn s
	var passed := {}                  # "eid|mark" -> true
	var fast_marks := {}
	for m in MARKS: fast_marks[m] = {"inside": 0, "ahead": 0, "behind": 0, "n": 0}
	var t := 0.0
	var end_t := 0.0
	var leaked_by_kind := {}
	var killed_by_kind := {}
	var kill_frac := {}               # kind -> [sum, n]
	var last_seen := {}               # eid -> [kind, last s, position] while alive
	var fast_crowd := [0, 0]          # fast kills with >= 2 non-fast enemies within 2 units (one tile) / all fast kills
	var battle := towers != "none"
	if battle:
		# projectiles / delayed hits advance in the game's own frame process: run it (fixed-fps 60, 3x) like the sandbox
		g.paused = false
		g.set_speed(3.0)
	while t < 900.0:
		if battle:
			await process_frame
			t = float(g.now)
		else:
			g._sim_step(dt)
		# an enemy that left the list was killed or leaked: classify by its last path position (the game removes the
		# dead inside its own frame in battle mode, so the flags alone would be missed)
		var now_ids := {}
		for e in g.enemies:
			now_ids[e.eid] = true
			if e.alive and not e.leaked: last_seen[e.eid] = [str(e.kind), float(e.s), e.global_position]
		for id in last_seen.keys():
			if now_ids.has(id) and g.enemies.any(func(x): return x.eid == id and x.alive and not x.leaked): continue
			var rec: Array = last_seen[id]
			last_seen.erase(id)
			var k0 := str(rec[0])
			var s00: float = float(start_s.get(id, 0.0))
			var frac: float = clampf((float(rec[1]) - s00) / maxf(1.0, path_end - s00), 0.0, 1.0)
			if frac >= 0.97: leaked_by_kind[k0] = int(leaked_by_kind.get(k0, 0)) + 1
			else:
				killed_by_kind[k0] = int(killed_by_kind.get(k0, 0)) + 1
				if k0 == "fast":
					var near := 0
					for x in g.enemies:
						if x.alive and str(x.kind) != "fast" and (x.global_position - (rec[2] as Vector3)).length() <= 2.0: near += 1
					fast_crowd[0] += 1 if near >= 2 else 0
					fast_crowd[1] += 1
				var kf: Array = kill_frac.get(k0, [0.0, 0])
				kf[0] += frac; kf[1] += 1
				kill_frac[k0] = kf
		if not battle:
			g._cleanup_dead()
			t += dt
		for e in g.enemies:
			if not seen.has(e.eid):
				seen[e.eid] = true
				spawned.append([snappedf(t, 0.01), str(e.kind)])
				start_s[e.eid] = float(e.s)
		# fast units crossing a mark: where is the rest of the army?
		var army_lo := INF
		var army_hi := -INF
		for e in g.enemies:
			if e.alive and str(e.kind) != "fast" and str(e.kind) != "boss":
				army_lo = minf(army_lo, float(e.s)); army_hi = maxf(army_hi, float(e.s))
		for e in g.enemies:
			if not e.alive or str(e.kind) != "fast": continue
			var s0: float = float(start_s.get(e.eid, 0.0))
			var span: float = maxf(1.0, path_end - s0)
			for m in MARKS:
				var key := "%d|%s" % [e.eid, str(m)]
				if passed.has(key) or float(e.s) < s0 + span * float(m): continue
				passed[key] = true
				var row: Dictionary = fast_marks[m]
				row.n += 1
				if army_hi == -INF or float(e.s) > army_hi + 0.5: row.ahead += 1
				elif float(e.s) < army_lo - 0.5: row.behind += 1
				else: row.inside += 1
		if g.to_spawn.is_empty() and g.enemies.is_empty() and t > 1.0:
			end_t = t
			break
		if g.wave_state == "lost": break
	var got: Dictionary = {}
	for r in spawned: got[str(r[1])] = int(got.get(str(r[1]), 0)) + 1
	var run := 0
	var best := 0
	var prev := ""
	for r in spawned:
		run = run + 1 if str(r[1]) == prev else 1
		prev = str(r[1])
		best = maxi(best, run)
	var first_t: float = float(spawned[0][0]) if not spawned.is_empty() else 0.0
	var last_t: float = float(spawned.back()[0]) if not spawned.is_empty() else 0.0
	var thirds := [0, 0, 0]
	var win: float = maxf(0.001, last_t - first_t)
	for r in spawned:
		if str(r[1]) == "fast": thirds[clampi(int((float(r[0]) - first_t) / win * 3.0), 0, 2)] += 1
	var marks: Dictionary = {}
	for m in MARKS:
		var row: Dictionary = fast_marks[m]
		var nn: int = maxi(1, int(row.n))
		marks[str(m)] = {"n": row.n, "inside": snappedf(float(row.inside) / nn, 0.01), "ahead": snappedf(float(row.ahead) / nn, 0.01), "behind": snappedf(float(row.behind) / nn, 0.01)}
	var dmg: Dictionary = {}
	for p in placed:
		var role := str(p[1])
		dmg[role] = float(dmg.get(role, 0.0)) + float(g.damage_ledger.row(p[0].tid).get("real", 0.0))
	var kpos: Dictionary = {}
	for k in kill_frac: kpos[k] = snappedf(float(kill_frac[k][0]) / maxf(1.0, kill_frac[k][1]), 0.01)
	return {"seed": s, "wave": n, "camp": (n - 1) / 5 + 1, "towers": towers, "killed": killed_by_kind, "leaked": leaked_by_kind,
		"kill_pos": kpos, "damage": dmg, "fast_crowd": fast_crowd, "path_tiles": snappedf(path_end - float(g.camps.spawn_s() if g.camps.active >= 0 else 0.0), 0.1),
		"plan": plan, "spawned": got, "counts_match": plan == got, "longest_run": best, "first_spawn_s": first_t, "last_spawn_s": last_t,
		"end_s": snappedf(end_t, 0.01), "fast_spawn_thirds": thirds, "fast_marks": marks, "order": spawned.map(func(r): return str(r[1]).substr(0, 2))}


func _summary(rows: Array) -> Dictionary:
	var out := {"waves": rows.size(), "counts_match": rows.all(func(r): return r.counts_match)}
	for m in MARKS:
		var inside := 0.0
		var ahead := 0.0
		var n := 0
		for r in rows:
			var fm: Dictionary = r.fast_marks[str(m)]
			if int(fm.n) == 0: continue
			inside += float(fm.inside) * int(fm.n); ahead += float(fm.ahead) * int(fm.n); n += int(fm.n)
		out["fast_inside_at_%s" % str(m)] = snappedf(inside / maxf(1.0, n), 0.01)
		out["fast_ahead_at_%s" % str(m)] = snappedf(ahead / maxf(1.0, n), 0.01)
	out["longest_run_max"] = rows.reduce(func(a, r): return maxi(a, int(r.longest_run)), 0)
	out["release_window_mean_s"] = snappedf(rows.reduce(func(a, r): return a + float(r.last_spawn_s) - float(r.first_spawn_s), 0.0) / maxf(1.0, rows.size()), 0.01)
	if towers != "none":
		var kills := {}
		var leaks := {}
		var kp := {}
		for r in rows:
			for k in r.killed: kills[k] = int(kills.get(k, 0)) + int(r.killed[k])
			for k in r.leaked: leaks[k] = int(leaks.get(k, 0)) + int(r.leaked[k])
			for k in r.kill_pos:
				var a: Array = kp.get(k, [0.0, 0]); a[0] += float(r.kill_pos[k]) * int(r.killed.get(k, 0)); a[1] += int(r.killed.get(k, 0)); kp[k] = a
		out["killed"] = kills
		out["leaked"] = leaks
		out["leaked_total"] = leaks.values().reduce(func(a, v): return a + int(v), 0)
		var kpm := {}
		for k in kp: kpm[k] = snappedf(float(kp[k][0]) / maxf(1.0, kp[k][1]), 0.01)
		out["kill_pos_mean"] = kpm
		var fc := [0, 0]
		for r in rows:
			fc[0] += int(r.fast_crowd[0]); fc[1] += int(r.fast_crowd[1])
		out["fast_killed_in_crowd"] = snappedf(float(fc[0]) / maxf(1.0, fc[1]), 0.01)
		var dm := {}
		for r in rows:
			for k in r.damage: dm[k] = float(dm.get(k, 0.0)) + float(r.damage[k])
		for k in dm: dm[k] = snappedf(dm[k], 1.0)
		out["damage"] = dm
	out["wave_end_mean_s"] = snappedf(rows.reduce(func(a, r): return a + float(r.end_s), 0.0) / maxf(1.0, rows.size()), 0.01)
	return out
