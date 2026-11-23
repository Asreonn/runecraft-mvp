extends RefCounted
## Live damage ledger for the HUD damage panel and the tower "Extra Details" window (VN3-5c/5d, 2026-11-18).
## Fed by combat.deal / combat.kill (one record per damage application, the same call that already counts
## `tower.<tid>`), so nothing is computed twice and nothing new is simulated. Two scopes: "wave" (reset when a wave
## starts) and "run" (this map's towers, kept in the save). Towers do not cross maps (ids restart), so a map change
## folds the run rows into `past` (run-wide totals of earlier maps) instead of crediting them to new towers.
## Classification of one damage record (they overlap on purpose; `total` is the only sum):
##   src body/rune (VN3 K1) · dot (status tick lineage) · echo (Bell echo, artifact repeat) · spread (propagated:
##   chain / bounce / fragments / area; gen > 0 or a body's secondary hit) · rune (the rune family of the op that dealt
##   it) · node (graft source path, e.g. "r.burn0.poison3") · overkill (amount past the remaining HP).
## Support (Marker's mark, Resonance's aura) is credited with support() and never added to a tower's own damage.

const SCOPES := ["wave", "run"]

var wave: Dictionary = {}     # tid -> row
var run: Dictionary = {}
var wave_index := 0
var past: Dictionary = {"total": 0.0, "real": 0.0, "kills": 0}


static func _row() -> Dictionary:
	return {"total": 0.0, "real": 0.0, "overkill": 0.0, "body": 0.0, "rune": 0.0, "dot": 0.0, "echo": 0.0,
		"poison_tick": 0.0, "poison_hit": 0.0,      # F7 UP08: poison tick vs application damage (shown with the node)
		"spread": 0.0, "support": 0.0, "kills": 0, "hits": 0, "by_rune": {}, "by_node": {}, "by_element": {},
		"cc": {}, "cc_by_rune": {}, "by_ability": {}, "ability_element": {}, "cc_by_ability": {}}


## The ability an op uid belongs to (its native payload folded back): "r.chain0.fire5.wave.native0" → "r.chain0.fire5.wave".
static func ability_uid(uid: String) -> String:
	var i := uid.find(".native")
	if i < 0 and uid.begins_with("native."):
		return ""
	return uid.substr(0, i) if i >= 0 else uid


func _rows(tid: int) -> Array:
	if not wave.has(tid): wave[tid] = _row()
	if not run.has(tid): run[tid] = _row()
	return [wave[tid], run[tid]]


## Rune family and graft node of an op uid ("r.fire3.burn" → fire / "r"; "r.burn0.poison3.poison" → poison /
## "r.burn0.poison3"). Body hits and unknown uids give ["", ""].
static func split_uid(uid: String) -> Array:
	if uid == "" or uid == "unattributed" or uid.begins_with("body.") or uid.begins_with("spec.") \
			or uid.begins_with("class.") or uid.begins_with("artifact.") or uid.begins_with("interaction:"):
		return ["", ""]
	var parts := uid.split(".")
	# VN3 audit C3: an op's native payload ("…wave.native0", "…pool.native.Damage", "…burn.native.trail") belongs to the
	# op that carries it — fold it back so the family is the rune, not "native"
	for i in parts.size():
		if parts[i].begins_with("native"):
			parts = parts.slice(0, i)
			break
	if parts.size() < 2:
		return ["", ""]
	var node := ".".join(parts.slice(0, parts.size() - 1))
	var seg: String = parts[parts.size() - 2]
	var family := ""
	for ch in seg:
		if ch >= "0" and ch <= "9": break
		family += ch
	return [family, node]


func record(tid: int, amount: float, real: float, element: String, ctx: Dictionary) -> void:
	if tid < 0 or amount <= 0.0:
		return
	var src := str(ctx.get("src", "rune"))
	var dot := str(ctx.get("source_effect", "")) != ""
	var echo: bool = ctx.get("body_echo", false) or ctx.get("artifact_repeat", false)
	var spread: bool = int(ctx.get("gen", 0)) > 0 or ctx.get("body_secondary", false)
	# A1: damage a propagator delivered (incl. a status it spread) is credited to the propagator's node
	var via := str(ctx.get("intent_via", ""))
	var who := split_uid(via if via != "" else str(ctx.get("intent_uid", "")))
	var ab := ability_uid(via if via != "" else str(ctx.get("intent_uid", "")))
	if ab == "unattributed": ab = ""
	for row in _rows(tid):
		row.total += amount
		row.real += real
		row.overkill += maxf(0.0, amount - real)
		row.hits += 1
		row[src if src in ["body", "rune"] else "rune"] += amount
		if dot: row.dot += amount
		if element == "poison":
			if dot: row.poison_tick += amount
			else: row.poison_hit += amount
		if echo: row.echo += amount
		if spread: row.spread += amount
		row.by_element[element] = float(row.by_element.get(element, 0.0)) + amount
		if ab != "":
			row.by_ability[ab] = float(row.by_ability.get(ab, 0.0)) + amount
			var els: Dictionary = row.ability_element.get(ab, {})
			els[element] = float(els.get(element, 0.0)) + amount
			row.ability_element[ab] = els
		if who[0] != "":
			row.by_rune[who[0]] = float(row.by_rune.get(who[0], 0.0)) + amount
			row.by_node[who[1]] = float(row.by_node.get(who[1], 0.0)) + amount


## Crowd control applied by a tower (VN3 audit C4): `kind` (slow, wet, shred, blind, lit, conductive, cold, stun,
## freeze, push…) with its duration in seconds (0 for instant ones like push); `uid` attributes it to a rune family.
func cc(tid: int, kind: String, seconds: float, uid := "") -> void:
	if tid < 0 or kind == "":
		return
	var fam: String = split_uid(uid)[0]
	var ab := ability_uid(uid)
	for row in _rows(tid):
		if ab != "":
			var per: Dictionary = row.cc_by_ability.get(ab, {})
			var pc: Dictionary = per.get(kind, {"count": 0, "seconds": 0.0})
			pc.count = int(pc.count) + 1
			pc.seconds = float(pc.seconds) + maxf(0.0, seconds)
			per[kind] = pc
			row.cc_by_ability[ab] = per
		var c: Dictionary = row.cc.get(kind, {"count": 0, "seconds": 0.0})
		c.count = int(c.count) + 1
		c.seconds = float(c.seconds) + maxf(0.0, seconds)
		row.cc[kind] = c
		if fam != "":
			var by: Dictionary = row.cc_by_rune.get(fam, {})
			by[kind] = int(by.get(kind, 0)) + 1
			row.cc_by_rune[fam] = by


func kill(tid: int) -> void:
	if tid < 0: return
	for row in _rows(tid):
		row.kills += 1


func support(tid: int, amount: float) -> void:
	if tid < 0 or amount <= 0.0: return
	for row in _rows(tid):
		row.support += amount


func start_wave(index: int) -> void:
	wave_index = index
	wave = {}


## Next map: every tower is gone; their run rows become `past` totals, the wave scope starts empty.
func new_map() -> void:
	for tid in run:
		past.total += float(run[tid].total)
		past.real += float(run[tid].real)
		past.kills += int(run[tid].kills)
	run = {}
	wave = {}
	wave_index = 0


func row(tid: int, scope := "wave") -> Dictionary:
	var d: Dictionary = wave if scope == "wave" else run
	return d.get(tid, _row())


## The `n` strongest towers of a scope by damage dealt (total, ties by tower id), each [tid, row]. Only towers that
## still exist (`alive_tids`) are listed when given.
func top(n: int, scope := "wave", alive_tids: Array = []) -> Array:
	var d: Dictionary = wave if scope == "wave" else run
	var out: Array = []
	for tid in d:
		if alive_tids.is_empty() or tid in alive_tids:
			out.append([int(tid), d[tid]])
	out.sort_custom(func(a, b): return float(a[1].total) > float(b[1].total) if float(a[1].total) != float(b[1].total) else a[0] < b[0])
	return out.slice(0, n)


func serialize() -> Dictionary:
	var r := {}
	for tid in run:
		r[str(tid)] = run[tid].duplicate(true)
	return {"run": r, "wave_index": wave_index, "past": past.duplicate()}


func restore(blob) -> void:
	wave = {}
	run = {}
	if not blob is Dictionary:
		return
	for k in blob.get("run", {}):
		var row: Dictionary = _row()
		var src: Dictionary = blob.run[k]
		for f in row:
			if src.has(f): row[f] = src[f] if not row[f] is int else int(src[f])
		run[int(k)] = row
	wave_index = int(blob.get("wave_index", 0))
	var p = blob.get("past", {})
	if p is Dictionary:
		past = {"total": float(p.get("total", 0.0)), "real": float(p.get("real", 0.0)), "kills": int(p.get("kills", 0))}
