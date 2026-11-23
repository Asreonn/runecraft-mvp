extends RefCounted
## Run effect flags of ONE run (F7 ModifierPipeline, 2026-11-20; ST3 trees v3 2026-11-23). Built from the run's frozen
## build snapshot (`unlocks.spec_build`, taken at run start by Unlocks.from_account) — never from the live account.
## Systems ask `has(effect_id)` / `p(effect_id, key)`; effect params come from the node data (v3) or the registry
## (data/meta/meta_registry_v1.json, defaults + legacy builds). Numeric build modifiers live in build_mods.gd.
##
## Sources of the active set:
##   1. default effects every player has (progression_v1 default_effects: event counts, poison per source, DoT rows —
##      information is never sold by a tree);
##   2. v3 build: `effect_flag` entries of the active Specialization nodes (Long Aim, No Wasted Shot …) and the
##      Grace flags of the snapshot (Targeting Orders → run default / bulk change / poison modes);
##   3. legacy builds (tree v1/v2 node ids in an older save): the old registry rows, unchanged;
##   4. owned artifacts' `grants_effect` (sync_artifacts).

const Progression := preload("res://scripts/meta/progression.gd")
const BuildMods := preload("res://scripts/meta/build_mods.gd")
const REGISTRY := "res://data/meta/meta_registry_v1.json"

var active: Dictionary = {}      # effect_id -> params
var nodes: Array = []            # node ids that are on in this run
var granted: Dictionary = {}     # effect_id -> artifact id: effects switched on by owned artifacts

static var _rows: Dictionary = {}       # spec node id -> registry row
static var _by_effect: Dictionary = {}  # effect id -> params


static func _reg() -> void:
	if not _rows.is_empty():
		return
	var reg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REGISTRY))
	for r in reg.nodes:
		if str(r.tree) == "specialization":
			_rows[str(r.node_id)] = r
			if str(r.get("effect_id", "")) != "" and not _by_effect.has(str(r.effect_id)):
				_by_effect[str(r.effect_id)] = (r.get("params", {}) as Dictionary).duplicate(true)


## Registry default params of an effect id ({} when it has none).
static func params_of_effect(effect_id: String) -> Dictionary:
	_reg()
	return (_by_effect.get(effect_id, {}) as Dictionary).duplicate(true)


static func from_build(build: Dictionary) -> RefCounted:
	var fx = new()
	for eff in Progression.rules().get("default_effects", []):
		fx.active[str(eff)] = params_of_effect(str(eff))
	if int(build.get("tree_version", 0)) == 3:
		var m = BuildMods.from_ids(build.get("active_node_ids", []))
		fx.nodes = m.nodes.duplicate()
		for eff in m.flags:
			var p := params_of_effect(str(eff))
			p.merge(m.flags[eff], true)
			fx.active[str(eff)] = p
		var gf: Dictionary = build.get("grace_flags", {}) if build.get("grace_flags") is Dictionary else {}
		for eff in gf:
			var p := params_of_effect(str(eff))
			p.merge(gf[eff] if gf[eff] is Dictionary else {}, true)
			fx.active[str(eff)] = p
		return fx
	# legacy (tree v1 / v2 node ids in an older run save): the registry rows that were ready when it was saved
	_reg()
	var ready: Array = load("res://scripts/meta/account.gd").rules().get("spec", {}).get("ready_effects", [])
	for id in build.get("active_node_ids", []):
		var row: Dictionary = _rows.get(str(id), {})
		var eff := str(row.get("effect_id", ""))
		if eff == "" or eff.begins_with("spec:") or not eff in ready:
			continue
		fx.nodes.append(str(id))
		fx.active[eff] = (row.get("params", {}) as Dictionary).duplicate(true)
	return fx


## Developer / test helper: switch effects on directly ({effect_id: params-or-{}}); params default from the registry.
static func with(effects: Dictionary) -> RefCounted:
	var fx = new()
	for eff in effects:
		var base: Dictionary = params_of_effect(str(eff))
		base.merge(effects[eff] if effects[eff] is Dictionary else {}, true)
		fx.active[str(eff)] = base
	return fx


## Combat-rule effects carried by artifacts (`grants_effect` in data/artifacts_v1.json). The run's effect set =
## build effects ∪ effects of the owned artifacts; an artifact never overrides a build effect's params and removing
## it only drops what it added. Python twin: rules/python/sim.py.
func sync_artifacts(ids: Array, catalog: Dictionary) -> void:
	for eff in granted:
		active.erase(eff)
	granted.clear()
	for id in ids:
		var eff := str(catalog.get(str(id), {}).get("grants_effect", ""))
		if eff == "" or active.has(eff):
			continue
		active[eff] = params_of_effect(eff)
		granted[eff] = str(id)


func has(effect_id: String) -> bool:
	return active.has(effect_id)


func p(effect_id: String, key: String, default: Variant = 0.0) -> Variant:
	return active.get(effect_id, {}).get(key, default)
