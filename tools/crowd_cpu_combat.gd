extends "res://scripts/combat.gd"
## Probe-only inclusive microsecond timings; nested categories overlap.
var cpu := {}
var field_counts := {}
func tick_statuses(e, dt: float) -> void:
	var stamp := Time.get_ticks_usec()
	super.tick_statuses(e, dt)
	cpu["tick_statuses"] = int(cpu.get("tick_statuses", 0)) + Time.get_ticks_usec() - stamp
func move(e, distance: float, forced: bool, event_budget = null) -> void:
	var stamp := Time.get_ticks_usec()
	super.move(e, distance, forced, event_budget)
	cpu["move"] = int(cpu.get("move", 0)) + Time.get_ticks_usec() - stamp
func update_fields(dt: float) -> void:
	var stamp := Time.get_ticks_usec()
	super.update_fields(dt)
	cpu["update_fields"] = int(cpu.get("update_fields", 0)) + Time.get_ticks_usec() - stamp
func nearest(pos: Vector2, exclude: Dictionary, within: float, prefer := "") -> Variant:
	var stamp := Time.get_ticks_usec()
	var result = super.nearest(pos, exclude, within, prefer)
	cpu["nearest"] = int(cpu.get("nearest", 0)) + Time.get_ticks_usec() - stamp
	return result
func add_field(f: Dictionary, event_budget = null) -> void:
	var previous_id: int = _fid
	var stamp := Time.get_ticks_usec()
	super.add_field(f, event_budget)
	cpu["add_field"] = int(cpu.get("add_field", 0)) + Time.get_ticks_usec() - stamp
	var key: String = ("field_created." if _fid != previous_id else "field_refreshed.") + str(f.kind)
	field_counts[key] = int(field_counts.get(key,0)) + 1
