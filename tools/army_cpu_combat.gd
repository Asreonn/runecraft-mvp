extends "res://tools/army_feel_audit.gd"
## Probe-only inclusive CPU timings: nested calls overlap.
var timings := {}
func tick_statuses(e, dt: float) -> void:
	var tick := Time.get_ticks_usec()
	super.tick_statuses(e, dt)
	timings["tick_statuses"] = int(timings.get("tick_statuses", 0)) + Time.get_ticks_usec() - tick
func move(e, distance: float, forced: bool, event_budget = null) -> void:
	var tick := Time.get_ticks_usec()
	super.move(e, distance, forced, event_budget)
	timings["move"] = int(timings.get("move", 0)) + Time.get_ticks_usec() - tick
func update_fields(dt: float) -> void:
	var tick := Time.get_ticks_usec()
	super.update_fields(dt)
	timings["update_fields"] = int(timings.get("update_fields", 0)) + Time.get_ticks_usec() - tick
