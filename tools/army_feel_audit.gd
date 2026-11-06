extends "res://scripts/combat.gd"
## Instrumentation lives only in the probe subclass.
var born := {}
var samples := {}
func deal(e, amount: float, element: String, ctx: Dictionary, armor_bypass: float = 0.0) -> void:
	if not born.has(e.eid): born[e.eid] = game.now
	super.deal(e, amount, element, ctx, armor_bypass)
func kill(e, ctx: Dictionary) -> void:
	if not samples.has(e.kind): samples[e.kind] = []
	samples[e.kind].append(game.now-float(born.get(e.eid,game.now)))
	super.kill(e,ctx)
func update_fields(dt: float) -> void:
	for f in fields:
		if f.left > dt and game.now + 0.0001 >= f.next_tick: count("field.tick")
	super.update_fields(dt)
func summarize_ttk() -> Dictionary:
	var result := {}
	for kind in samples:
		var values: Array = samples[kind].duplicate(); values.sort()
		result[kind] = {"n": values.size(), "median_s": values[values.size()/2], "min_s": values.front(), "max_s": values.back()}
	return result
