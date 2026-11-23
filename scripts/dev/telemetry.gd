extends RefCounted
## Developer Lab diagnostics: a bounded ring of combat events (graft triggers, spawns, ticks) recorded through the
## combat._log hook. Recording never changes combat: it only copies ids and numbers. Exports go to user://dev_lab/.

const CAP := 4000
const DIR := "user://dev_lab"

var events: Array = []          # {t, kind, uid, family, node, tower, depth, lineage, target}
var dropped := 0                # older events overwritten (the counters in combat.stats stay complete)
var enabled := true


func record(kind: String, o: Dictionary, ctx: Dictionary, target, now: float) -> void:
	if not enabled:
		return
	var row := {"t": snappedf(now, 0.001), "kind": kind, "uid": str(o.get("uid", "")), "family": str(o.get("family", "")),
		"node": str(o.get("node", o.get("params", {}).get("pressure", {}).get("node", ""))), "tower": int(ctx.get("tower", -1)),
		"depth": int(o.get("depth", 0)), "lineage": ctx.get("lineage", {}).size(),
		"target": int(target.eid) if target != null and is_instance_valid(target) else -1}
	events.append(row)
	if events.size() > CAP:
		events.pop_front()
		dropped += 1


func clear() -> void:
	events.clear()
	dropped = 0


func recent(n: int, filter := "") -> Array:
	var out: Array = []
	for i in range(events.size() - 1, -1, -1):
		var e: Dictionary = events[i]
		if filter.is_empty() or str(e.uid).contains(filter) or str(e.kind).contains(filter) or str(e.family).contains(filter):
			out.append(e)
			if out.size() >= n:
				break
	return out


## Per graft node: projected N / N0 / R / multiplier from the compiled program and realized contacts now.
static func node_rows(game) -> Array:
	var rows: Array = []
	for tw in game.towers:
		if tw.compiled.is_empty():
			continue
		var seen: Dictionary = {}
		for op in game.rl.walk(tw.compiled.ops):
			var pr: Dictionary = op.params.get("pressure", {})
			if pr.is_empty() or seen.has(str(pr.get("node", ""))):
				continue
			seen[str(pr.node)] = true
			var real: float = game.combat.pressure_realized(int(tw.tid), str(pr.node))
			var n0: float = float(pr.get("n0", 0.0))
			var rr: float = maxf(1.0, real / n0) if n0 > 0.0 else 1.0
			rows.append({"tower": int(tw.tid), "recipe": game.rl.canonical(tw.rune), "node": str(pr.node), "family": str(op.family),
				"ability": ", ".join(op.abilities), "n": float(pr.get("n", 0.0)), "n0": n0, "r": float(pr.get("r", 1.0)),
				"m": float(pr.get("m", 1.0)), "realized_6s": real, "r_realized": rr,
				"runtime_mult": game.combat.pressure_hit(op, {"tower": tw.tid, "pressure_counted": true})})
	return rows


func export_json(game, extra: Dictionary = {}) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := "%s/telemetry_%d.json" % [DIR, int(Time.get_unix_time_from_system())]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify({"seed": game.seed_value, "time": game.now, "stats": game.combat.stats,
		"nodes": node_rows(game), "events": events, "dropped": dropped}.merged(extra), "\t"))
	f.close()
	return ProjectSettings.globalize_path(path)


func export_csv(game) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := "%s/telemetry_%d.csv" % [DIR, int(Time.get_unix_time_from_system())]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_line("t,kind,uid,family,node,tower,depth,lineage,target")
	for e in events:
		f.store_line("%s,%s,%s,%s,%s,%d,%d,%d,%d" % [e.t, e.kind, e.uid, e.family, e.node, e.tower, e.depth, e.lineage, e.target])
	f.store_line("")
	f.store_line("counter,value")
	var keys: Array = game.combat.stats.keys()
	keys.sort()
	for k in keys:
		f.store_line("%s,%s" % [k, str(game.combat.stats[k])])
	f.close()
	return ProjectSettings.globalize_path(path)
