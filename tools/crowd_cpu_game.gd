extends "res://scripts/game.gd"
## Probe-only inclusive microsecond timings; nested categories overlap.
var cpu := {}
func _waves(dt: float) -> void:
	var stamp := Time.get_ticks_usec()
	super._waves(dt)
	cpu["_waves"] = int(cpu.get("_waves", 0)) + Time.get_ticks_usec() - stamp
func _spawn(kind: String, entry := -1.0, lane_id := 99) -> void:
	var stamp := Time.get_ticks_usec()
	super._spawn(kind, entry, lane_id)
	cpu["_spawn"] = int(cpu.get("_spawn", 0)) + Time.get_ticks_usec() - stamp
func _update_indicators() -> void:
	var stamp := Time.get_ticks_usec()
	super._update_indicators()
	cpu["_update_indicators"] = int(cpu.get("_update_indicators", 0)) + Time.get_ticks_usec() - stamp

# Same construction as game.place_tower; only the tower subclass records timings.
func place_tower(c: Vector2i, paid: int):
	wb.take_cell(c)
	var t := Node3D.new()
	t.set_script(load("res://tools/crowd_cpu_tower.gd"))
	add_child(t)
	t.position = cell_world(c)
	t.setup(self, next_tid, c)
	t.set_meta("paid", paid)
	next_tid += 1
	towers.append(t)
	return t

func cell_visible(c: Vector2i) -> bool:
	var stamp := Time.get_ticks_usec()
	var result: bool = super.cell_visible(c)
	cpu["cell_visible"] = int(cpu.get("cell_visible", 0)) + Time.get_ticks_usec() - stamp
	return result
