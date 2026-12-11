extends RefCounted
## Membership infrastructure only; never modifies field tick payloads.
## Cell buckets avoid scanning every field for every moving actor. Expanded fields
## retain their existing radius rule. Callbacks drain after membership is committed.
const CombatRoutes := preload("res://scripts/combat_routes.gd")

var combat_ref: WeakRef
var counts: Dictionary = {}
var _cells: Dictionary = {}
var _expanded: Array = []
var _actors: Dictionary = {}
var _dirty: bool = true
var _pending: Array = []
var _dispatching: bool = false

func _init(combat) -> void:
	combat_ref = weakref(combat)

func clear() -> void:
	_cells.clear()
	_expanded.clear()
	_actors.clear()
	_pending.clear()
	_dirty = true

func invalidate() -> void:
	_dirty = true

func _index() -> void:
	if not _dirty:
		return
	_cells.clear()
	_expanded.clear()
	for f in combat_ref.get_ref().fields:
		if not _cells.has(f.pos):
			_cells[f.pos] = []
		_cells[f.pos].append(f)
		if f.has("route_flow") or bool(f.get("strip", false)) or float(f.get("expand", 0.0)) > 0.0:
			_expanded.append(f)
	_dirty = false

func _inside(f: Dictionary, e) -> bool:
	if f.has("route_flow"):
		return CombatRoutes.eligible(combat_ref.get_ref(), e, str(f.route_id), f.get("route_curve")) and CombatRoutes.inside(f, e)
	if bool(f.get("strip", false)):
		return preload("res://scripts/combat_fields.gd").point_in_strip(f, e.tile_pos())
	var cb = combat_ref.get_ref()
	return cb._cellv(e.tile_pos()) == f.pos or (float(f.get("expand", 0.0)) > 0.0 and (e.tile_pos() - f.pos).length() <= float(f.r))

func _observe(f: Dictionary, e, carrier: String, reason: String, admitted: bool) -> void:
	var key: String = carrier + ("." + reason if reason != "" else "")
	counts[key] = int(counts.get(key, 0)) + 1
	if admitted and not f.get("event_ops", {}).get(carrier, []).is_empty():
		_pending.append({"field": f, "target": weakref(e), "pos": e.tile_pos(), "carrier": carrier, "reason": reason})

func _enter(f: Dictionary, e) -> void:
	var cb = combat_ref.get_ref()
	var admitted: bool = cb.game.now + 0.000001 >= float(f.reentry.get(e.eid, -1.0))
	if admitted:
		f.reentry[e.eid] = cb.game.now + float(cb.BUD.field_reentry_icd_s)
	f.members[e.eid] = {"target": weakref(e), "admitted": admitted}
	if not _actors.has(e.eid):
		_actors[e.eid] = {}
	_actors[e.eid][f.fid] = f
	_observe(f, e, "field_enter", "", admitted)

func _exit(f: Dictionary, eid: int, reason: String) -> void:
	if not f.members.has(eid):
		return
	var record: Dictionary = f.members[eid]
	f.members.erase(eid)
	if _actors.has(eid):
		_actors[eid].erase(f.fid)
		if _actors[eid].is_empty():
			_actors.erase(eid)
	if reason in ["died", "leaked", "despawned"]:
		f.reentry.erase(eid)
	var e = record.target.get_ref()
	if e != null:
		_observe(f, e, "field_exit", reason, bool(record.admitted))
	else:
		var key: String = "field_exit.despawned"
		counts[key] = int(counts.get(key, 0)) + 1

func _sync(f: Dictionary, e, forced: bool) -> void:
	if e.alive and not e.leaked and _inside(f, e):
		if not f.members.has(e.eid):
			_enter(f, e)
	elif f.members.has(e.eid):
		_exit(f, e.eid, "leaked" if e.leaked else ("died" if not e.alive else ("pushed_out" if forced else "walked_out")))

func add(f: Dictionary, event_budget = null) -> void:
	f.members = {}
	f.reentry = {}
	invalidate()
	for e in combat_ref.get_ref().game.enemies:
		_sync(f, e, false)
	_flush(event_budget)

func remove(f: Dictionary, reason: String, event_budget = null) -> void:
	for eid in f.members.keys():
		_exit(f, eid, reason)
	f.reentry.clear()
	invalidate()
	_flush(event_budget)

func remove_enemy(e, reason: String, event_budget = null) -> void:
	var owned: Dictionary = _actors.get(e.eid, {}).duplicate()
	for f in owned.values():
		_exit(f, e.eid, reason)
	# Remove stale ICD entries too: dead/despawned actors must not accumulate.
	for f in combat_ref.get_ref().fields:
		f.reentry.erase(e.eid)
	_flush(event_budget)

func moved(e, forced: bool, event_budget = null, defer_events := false) -> void:
	_index()
	var cb = combat_ref.get_ref()
	var candidates: Dictionary = _actors.get(e.eid, {}).duplicate()
	for f in _cells.get(cb._cellv(e.tile_pos()), []):
		candidates[f.fid] = f
	for f in _expanded:
		candidates[f.fid] = f
	for f in candidates.values():
		_sync(f, e, forced)
	if not defer_events:
		_flush(event_budget)

## Repeated accepted contacts by this owner charge the existing cell, never create a new field.
func feed(tower: int, target, pos: Vector2, event_budget: Dictionary, hit_uid := "") -> void:
	_index()
	var cb = combat_ref.get_ref()
	for f in _cells.get(cb._cellv(pos), []):
		var cap := int(f.get("field_charge_cap", 0))
		if int(f.tower) != tower or cap <= 0 or bool(f.get("field_discharged", false)):
			continue
		if int(f.get("field_charge", 0)) < cap:
			var seen: Dictionary = f.get("field_feed_seen", {})
			if hit_uid != "" and seen.has(hit_uid):
				continue
			if hit_uid != "":
				seen[hit_uid] = true
			f["field_feed_seen"] = seen
			f.field_charge = mini(cap, int(f.get("field_charge", 0)) + 1)
			cb.count("field.charge")
		if int(f.field_charge) < cap or target == null or not target.alive or target.leaked or not _inside(f, target):
			continue
		if not f.get("event_ops", {}).get("field_enter", []).is_empty():
			_pending.append({"field": f, "target": weakref(target), "pos": target.tile_pos(), "carrier": "field_enter", "reason": "charged"})
	_flush(event_budget)

func step() -> void:
	var cb = combat_ref.get_ref()
	if cb.fields.is_empty():
		return
	var need_cells := false
	for f in cb.fields:
		if not f.has("route_flow") and not bool(f.get("strip", false)) and float(f.get("expand", 0.0)) <= 0.0:
			need_cells = true
			break
	var occupants: Dictionary = {}
	var present: Dictionary = {}
	for e in cb.game.enemies:
		present[e.eid] = e
		if need_cells and e.alive and not e.leaked:
			var cell: Vector2 = cb._cellv(e.tile_pos())
			if not occupants.has(cell):
				occupants[cell] = []
			occupants[cell].append(e)
	var now: float = cb.game.now
	for f in cb.fields:
		# Prune expired cooldowns; memory is bounded by recent visits, not all visitors.
		if not f.reentry.is_empty():
			for eid in f.reentry.keys():
				if float(f.reentry[eid]) <= now:
					f.reentry.erase(eid)
		if not f.members.is_empty():
			for eid in f.members.keys():
				if not present.has(eid):
					_exit(f, eid, "despawned")
				else:
					_sync(f, present[eid], false)
		var candidates: Array = cb.game.enemies if f.has("route_flow") or bool(f.get("strip", false)) or float(f.get("expand", 0.0)) > 0.0 else occupants.get(f.pos, [])
		for e in candidates:
			_sync(f, e, false)
	_flush()

func _flush(event_budget = null) -> void:
	if _dispatching:
		return
	_dispatching = true
	var cb = combat_ref.get_ref()
	var budget: Dictionary = event_budget if event_budget != null else {"left": int(cb.BUD.applications_per_root_event)}
	while not _pending.is_empty():
		var record: Dictionary = _pending.pop_front()
		var f: Dictionary = record.field
		if f.has("route_flow") and cb._epoch(int(f.tower)) != int(f.epoch):
			continue
		var e = record.target.get_ref()
		if e == null or int(f.gen) + 1 > int(cb.BUD.max_generation_hard) or int(budget.left) <= 0:
			continue
		var entries: Array = f.get("event_entries", {}).get(record.carrier,
			[{"ops": f.event_ops[record.carrier], "meta": f.get("event_meta", {}).get(record.carrier, {})}])
		var ready: Array = []
		for entry in entries:
			var meta: Dictionary = entry.meta
			if entry.get("ops", []).is_empty():
				continue
			if record.carrier == "field_exit" and record.reason not in meta.get("exit_reasons", cb.field_policy.default_exit_reasons):
				continue
			var target = e
			if not e.alive or e.leaked or record.reason == "despawned":
				if not bool(meta.get("allow_dead", cb.field_policy.allow_dead)):
					continue
				if e.alive:
					target = null # escaped/removed actors cannot receive single-target payloads
			ready.append({"entry": entry, "target": target})
		if ready.is_empty():
			continue
		var charge_cap: int = maxi(0, int(f.get("field_charge_cap", 0)))
		if charge_cap > 0:
			if bool(f.get("field_discharged", false)):
				continue
			if record.carrier != "field_enter" and int(f.get("field_charge", 0)) < charge_cap:
				continue
			f.field_discharged = true
			cb.count("field.discharge")
		for item in ready:
			var entry: Dictionary = item.entry
			var target = item.target
			var ctx: Dictionary = cb.ctx_new(int(f.tower), int(f.gen) + 1, budget, float(f.get("power", 1.0)))
			ctx["non_decompressive"] = f.get("non_decompressive", false)
			if f.has("route_flow"):
				ctx = cb.child_ctx(f.ctx, int(f.gen) + 1, float(f.get("power", 1.0)))
				ctx.budget = budget
				ctx.lineage = f.ctx.get("propagation_lineage", {}).duplicate()
				ctx = cb.with_lineage(ctx, str(f.source))
			ctx["element"] = str(f.get("element", ctx.element))
			ctx.artifact_child = f.get("artifact_child", false)
			ctx.artifact_status_mult = f.get("artifact_status_mult", 1.0)
			ctx["field_id"] = f.fid
			ctx["field_exit_reason"] = record.reason
			cb.run_event(entry.ops, target, record.pos, ctx)
	_dispatching = false
