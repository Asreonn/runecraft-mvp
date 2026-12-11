extends RefCounted
## Generic modifier engine of a run's Specialization build (ST3, 2026-11-23). Built once at run start from the run's
## frozen build snapshot (`unlocks.spec_build.active_node_ids`, tree v3) — never from the live account.
##
## Every node effect is a typed entry {stat, kind, value, filter}; systems ask `value(stat, base, ctx)` with a small
## context ({dot, status, element, rune, native, summon, unit, body, mechanic …}). A filter matches when every key it
## names matches the context (list = any of). No content-specific code: a new rune / body / status gets every general
## modifier whose filter its tags satisfy.
##
## Order (data/meta/progression_v1.json mods.order): (base + Σflat) × (1 + Σinc) × Π(1 + more) → set (lowest wins) →
## cap. The tooltip text and the tree preview call this same function.

const Progression := preload("res://scripts/meta/progression.gd")
const STree := preload("res://scripts/meta/tree_engine.gd")

var entries: Array = []          # modifier entries (stat != effect_flag / unlock)
var flags: Dictionary = {}       # effect_flag id -> params (switched on in SpecEffects)
var nodes: Array = []
var _cache: Dictionary = {}
var _stats: Dictionary = {}      # stat -> true when any entry exists (fast "no modifier" path)


static func from_ids(ids: Array) -> RefCounted:
	var m = new()
	for id in ids:
		var n: Dictionary = STree.node("spec", str(id))
		if n.is_empty():
			continue
		m.nodes.append(str(id))
		for e in n.get("effects", []):
			if str(e.stat) == "effect_flag":
				m.flags[str(e.value)] = (e.get("params", {}) as Dictionary).duplicate(true)
			elif str(e.stat) != "unlock":
				m.entries.append(e)
				m._stats[str(e.stat)] = true
	return m


## Run v3: extra entries (owned v3 artifacts, later the faith tree) on top of a build.
func add_entries(es: Array) -> void:
	for e in es:
		if not (e is Dictionary) or not e.has("stat"): continue
		if str(e.stat) == "effect_flag":
			flags[str(e.get("value", ""))] = (e.get("params", {}) as Dictionary).duplicate(true)
			continue
		entries.append(e)
		_stats[str(e.stat)] = true
	_cache.clear()


static func empty() -> RefCounted:
	return new()


func any(stat: String) -> bool:
	return _stats.has(stat)


static func _matches(f: Dictionary, ctx: Dictionary) -> bool:
	for k in f:
		if not ctx.has(k):
			return false
		var want = f[k]
		var have = ctx[k]
		if want is Array:
			if not have in want: return false
		elif want is bool:
			if bool(have) != want: return false
		elif str(have) != str(want):
			return false
	return true


static func _key(ctx: Dictionary) -> String:
	var ks: Array = ctx.keys()
	ks.sort()
	var s := ""
	for k in ks:
		s += "%s=%s;" % [k, str(ctx[k])]
	return s


## Final value of `stat` for `base` in context `ctx`.
func value(stat: String, base: float, ctx: Dictionary = {}) -> float:
	if not _stats.has(stat):
		return _cap(stat, base)
	var key := stat + "|" + str(base) + "|" + _key(ctx)
	if _cache.has(key):
		return _cache[key]
	var flat := 0.0
	var inc := 0.0
	var more := 1.0
	var set_v = null
	for e in entries:
		if str(e.stat) != stat or not _matches(e.get("filter", {}), ctx):
			continue
		match str(e.kind):
			"flat": flat += float(e.value)
			"inc": inc += float(e.value)
			"more": more *= 1.0 + float(e.value)
			"set": set_v = float(e.value) if set_v == null else minf(float(set_v), float(e.value))
	var v := (base + flat) * (1.0 + inc) * more
	if set_v != null:
		v = float(set_v)
	v = _cap(stat, v)
	_cache[key] = v
	return v


## Σflat only (integer-ish counts: extra stacks, rerolls, bounces, threshold steps, slots).
func flat(stat: String, ctx: Dictionary = {}) -> float:
	if not _stats.has(stat):
		return 0.0
	var s := 0.0
	for e in entries:
		if str(e.stat) == stat and str(e.kind) == "flat" and _matches(e.get("filter", {}), ctx):
			s += float(e.value)
	return s


func has_flag(stat: String) -> bool:
	for e in entries:
		if str(e.stat) == stat and str(e.kind) == "flag" and (not e.value is bool or bool(e.value)):
			return true
	return false


## True when any entry for `stat` matches `ctx` (handles faith-tree flags converted to flat=1 and raw flags).
func has_entry(stat: String, ctx: Dictionary = {}) -> bool:
	if not _stats.has(stat):
		return false
	for e in entries:
		if str(e.stat) == stat and _matches(e.get("filter", {}), ctx):
			if str(e.kind) == "flag" and e.value is bool and not bool(e.value):
				continue
			return true
	return false


## Params dictionary of the first entry for `stat` matching `ctx` (empty if none).
func entry_params(stat: String, ctx: Dictionary = {}) -> Dictionary:
	if not _stats.has(stat):
		return {}
	for e in entries:
		if str(e.stat) == stat and _matches(e.get("filter", {}), ctx):
			var p = e.get("params", {})
			return p if p is Dictionary else {}
	return {}


## Values of a list stat (rune_pool_exclude tags).
func values(stat: String) -> Array:
	var out: Array = []
	for e in entries:
		if str(e.stat) == stat and not e.value in out: out.append(e.value)
	return out


static func _cap(stat: String, v: float) -> float:
	var caps: Dictionary = Progression.rules().mods.caps
	if caps.has(stat):
		return clampf(v, float(caps[stat][0]), float(caps[stat][1]))
	return v


# ------------------------------------------------------------------ shared contexts (one place builds them)

## Context of a damage op: hit or DoT tick, its status, element, rune, native vs graft, summon.
static func op_ctx(op: Dictionary, ctx: Dictionary, dot := false) -> Dictionary:
	var p: Dictionary = op.get("params", {})
	return {"dot": dot, "status": str(p.get("status", "")) if dot else "", "element": str(p.get("element", ctx.get("element", ""))),
		"rune": str(op.get("rune", "")), "native": int(op.get("depth", 0)) == 0 and not bool(ctx.get("mini_attack", false)),
		"summon": bool(ctx.get("mini_attack", false)) or bool(ctx.get("summon_attack", false))}
