extends "res://scripts/combat.gd"
## Measurement-only observer; original event handling and power remain untouched.
var fired_node_instances: Dictionary = {}
var node_damage_real: Dictionary = {}
var node_control_seconds: Dictionary = {}
var node_push_events: Dictionary = {}
var node_push_tiles: Dictionary = {}
var deal_trace_stack: Array = []
var push_trace_stack: Array = []

func graft_trigger(o: Dictionary, e, ctx: Dictionary) -> void:
	super.graft_trigger(o, e, ctx)
	if int(o.get("depth", 0)) <= 0 or int(ctx.get("tower", -1)) < 0: return
	var path := str(o.uid).rsplit(".", true, 1)[0]
	fired_node_instances[str(ctx.tower) + "|" + path] = true

## Keep actual HP removed by the compiled source op (including overkill clipping and delayed ticks).
## Keys include the tower because identical recipes on separate towers are separate instances.
func deal(e, amount: float, element: String, ctx: Dictionary, armor_bypass: float = 0.0) -> void:
	var frame := {"before": damage_real, "nested": 0.0}
	deal_trace_stack.append(frame)
	super.deal(e, amount, element, ctx, armor_bypass)
	deal_trace_stack.pop_back()
	var real := damage_real - float(frame.before) - float(frame.nested)
	if not deal_trace_stack.is_empty():
		deal_trace_stack.back().nested = float(deal_trace_stack.back().nested) + damage_real - float(frame.before)
	if real <= 0.0:
		return
	var tower := int(ctx.get("tower", -1))
	var uid := str(ctx.get("intent_uid", "unattributed"))
	var key := str(tower) + "|" + uid
	node_damage_real[key] = float(node_damage_real.get(key, 0.0)) + real

## Per-node effective movement-control time. Freeze and slow are attributed only while they
## actually govern movement; independent node contributions can overlap only for concurrent
## freeze/slow applications whose source is still active. Stun has no source field in runtime.
func observe_node_control(e, dt: float) -> void:
	if not intent_measure or not e.alive or dt <= 0.0:
		return
	if e.frozen_by != null and game.now < e.frozen_until:
		_add_control(int(e.frozen_tower), str(e.frozen_by.get("uid", "unattributed")), dt)
		return
	if game.now < e.stun_until:
		return # runtime stun state has no retained source op; do not invent attribution
	var best = null
	var best_slow := 0.0
	for key in e.st.keys():
		var status: Dictionary = e.st[key]
		if float(status.get("left", 0.0)) <= 0.0:
			continue
		var slow: float=maxf(float(status.get("pct", 0.0)) if key.begins_with("slow|") else 0.0, float(status.get("slow_pct", 0.0)))
		if slow > best_slow:
			best = status
			best_slow = slow
	if best != null and best_slow > 0.0:
		var op: Dictionary = best.get("op", {})
		var slow_effect := minf(0.8, best_slow * e.control_factor())
		_add_control(int(best.get("phase20_tower", -1)), str(op.get("uid", "unattributed")), dt * slow_effect)

func _add_control(tower: int, uid: String, dt: float) -> void:
	var key := str(tower) + "|" + uid
	node_control_seconds[key] = float(node_control_seconds.get(key, 0.0)) + dt

func apply_status(e, o: Dictionary, ctx: Dictionary, stacks := 1) -> void:
	super.apply_status(e, o, ctx, stacks)
	var status := str(o.get("params", {}).get("status", ""))
	if status in ["slow", "wet", "blind"]:
		var key := status+"|" + str(o.get("uid", ""))
		if e.st.has(key):
			e.st[key]["phase20_tower"] = int(ctx.get("tower", -1))

func push(e, o: Dictionary, ctx: Dictionary) -> void:
	var before: float = float(e.s)
	var frame := {"eid": int(e.eid), "nested_delta": 0.0}
	push_trace_stack.append(frame)
	super.push(e, o, ctx)
	push_trace_stack.pop_back()
	var total_delta: float = float(e.s) - before
	var own_delta: float = total_delta - float(frame.nested_delta)
	if not push_trace_stack.is_empty() and int(push_trace_stack.back().eid) == int(e.eid):
		push_trace_stack.back().nested_delta = float(push_trace_stack.back().nested_delta) + total_delta
	if absf(own_delta) > 0.000001:
		var tower := int(ctx.get("tower", -1))
		var key := str(tower) + "|" + str(o.get("uid", "unattributed"))
		node_push_events[key] = int(node_push_events.get(key, 0)) + 1
		node_push_tiles[key] = float(node_push_tiles.get(key, 0.0)) + absf(own_delta)
