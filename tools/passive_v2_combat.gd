extends "res://scripts/combat.gd"
## ARCHIVED research adapter (passive v2). Since decision 20 (2026-11-02) the game itself behaves like arm B, so
## arm A here no longer reproduces the old penalty. A delegates every application to shipped combat.
## B splits poison's existing threshold from its pre-passive stack cap.
## Nothing in the shipped scene loads this script.
var penalty_removed := false
var threshold_trace: Array = []

func apply_status(e, o: Dictionary, ctx: Dictionary, stacks := 1) -> void:
	var before := float(stats.get("threshold.poison", 0.0))
	if penalty_removed and str(o.params.get("status", "")) == "poison" and o.params.has("_v2_cap"):
		_poison_without_penalty(e, o, ctx, stacks)
	else:
		super.apply_status(e, o, ctx, stacks)
	if float(stats.get("threshold.poison", 0.0)) > before:
		threshold_trace.append({"time": game.now, "eid": e.eid, "tower": ctx.tower, "uid": o.uid})

func _poison_without_penalty(e, o: Dictionary, ctx: Dictionary, stacks: int) -> void:
	var p: Dictionary = o.params
	var threshold := int(p.max_stacks) # Still the shipped Fracture threshold: native - 1.
	var cap := int(p._v2_cap) # Taken from the same compiler output before passive modification.
	count("status.poison")
	if ctx.get("mini_attack", false):
		count("mini_payload.status.poison")
	var key := "poison|t%d|%s" % [int(ctx.tower), o.uid]
	var cur = e.st.get(key)
	var fire := false
	if cur:
		var was := int(cur.stacks)
		cur.stacks = mini(cap, was + stacks)
		cur.left = float(p.dur)
		fire = (threshold > 1 and was < threshold and cur.stacks >= threshold) or (threshold == 1 and p.get("threshold_modified", false))
	else:
		e.st[key] = {"op": o, "stacks": mini(cap, stacks), "left": float(p.dur), "rate": tick_rate(int(ctx.tower), o),
			"next": 1.0 / tick_rate(int(ctx.tower), o), "gen": int(ctx.gen), "tower": ctx.tower, "spread": false}
		fire = p.get("threshold_modified", false) and mini(cap, stacks) >= threshold
	if fire:
		count("threshold.poison")
		var subs: Array = o.slots.get("threshold", [])
		if not subs.is_empty():
			run_event(subs, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))

func tick_statuses(e, dt: float) -> void:
	# Integrate at the real simulation step, not at sandbox's sparse sampling cadence.
	# Uptime = live-enemy time carrying at least one poison, divided by live-enemy time.
	if e.alive and not e.leaked:
		count("v2.enemy_seconds", dt)
		var active := 0.0
		for v: Dictionary in e.get_all("poison"):
			var covered := minf(dt, maxf(0.0, float(v.left)))
			active = maxf(active, covered)
			count("v2.poison_instance_seconds", covered)
			count("v2.poison_stack_seconds", covered * int(v.stacks))
		count("v2.poison_enemy_seconds", active)
	super.tick_statuses(e, dt)

static func annotate_caps(compiled: Dictionary, unmodified: Dictionary) -> void:
	var caps := {}
	for o: Dictionary in Towers.walk(unmodified.ops):
		if o.family == "ApplyStatus" and o.params.get("status", "") == "poison":
			caps[o.uid] = int(o.params.get("max_stacks", 1))
	for o: Dictionary in Towers.walk(compiled.ops):
		if o.family == "ApplyStatus" and o.params.get("status", "") == "poison" and o.params.get("threshold_modified", false):
			o.params["_v2_cap"] = int(caps[o.uid])
