extends "res://scripts/field_membership.gd"
## Probe-only inclusive microsecond timings; nested categories overlap.
var cpu := {}
func step() -> void:
	var stamp := Time.get_ticks_usec()
	super.step()
	cpu["step"] = int(cpu.get("step", 0)) + Time.get_ticks_usec() - stamp
func moved(e, forced: bool, event_budget = null) -> void:
	var stamp := Time.get_ticks_usec()
	super.moved(e, forced, event_budget)
	cpu["moved"] = int(cpu.get("moved", 0)) + Time.get_ticks_usec() - stamp
func add(f: Dictionary, event_budget = null) -> void:
	var stamp := Time.get_ticks_usec()
	super.add(f, event_budget)
	cpu["add"] = int(cpu.get("add", 0)) + Time.get_ticks_usec() - stamp
