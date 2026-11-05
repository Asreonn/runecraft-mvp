extends "res://scripts/combat.gd"
## Measurement-only observer; original event handling and power remain untouched.
var fired_node_instances: Dictionary = {}

func graft_trigger(o: Dictionary, e, ctx: Dictionary) -> void:
	super.graft_trigger(o, e, ctx)
	if int(o.get("depth", 0)) <= 0 or int(ctx.get("tower", -1)) < 0: return
	var path := str(o.uid).rsplit(".", true, 1)[0]
	fired_node_instances[str(ctx.tower) + "|" + path] = true
