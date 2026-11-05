extends "res://scripts/tower.gd"
var cpu := {}
func in_range() -> Array:
	var stamp := Time.get_ticks_usec()
	var result: Array = super.in_range()
	cpu["in_range"] = int(cpu.get("in_range", 0)) + Time.get_ticks_usec() - stamp
	return result
func step(dt: float) -> void:
	var stamp := Time.get_ticks_usec()
	super.step(dt)
	cpu["step"] = int(cpu.get("step", 0)) + Time.get_ticks_usec() - stamp
