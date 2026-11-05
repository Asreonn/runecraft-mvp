extends "res://tests/fixtures/crowd_scan_lanes.gd"
## Probe-only inclusive CPU timings: nested calls overlap.
var timings := {}
func position_at(s: float, offset: float) -> Vector3:
	var tick := Time.get_ticks_usec()
	var result = super.position_at(s, offset)
	timings["position_at"] = int(timings.get("position_at", 0)) + Time.get_ticks_usec() - tick
	return result
func clear_at(e, s: float, offset: float) -> bool:
	var tick := Time.get_ticks_usec()
	var result = super.clear_at(e, s, offset)
	timings["clear_at"] = int(timings.get("clear_at", 0)) + Time.get_ticks_usec() - tick
	return result
func advance(e, distance: float) -> float:
	var tick := Time.get_ticks_usec()
	var result = super.advance(e, distance)
	timings["advance"] = int(timings.get("advance", 0)) + Time.get_ticks_usec() - tick
	return result
func layout_bars() -> void:
	var tick := Time.get_ticks_usec()
	super.layout_bars()
	timings["layout_bars"] = int(timings.get("layout_bars", 0)) + Time.get_ticks_usec() - tick
