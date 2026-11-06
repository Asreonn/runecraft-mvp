extends "res://scripts/combat.gd"
## Read-only delivery attribution around the unchanged combat implementation.
## Propagation drains its breadth-first deferred queue before returning; scopes nest.
var scope := "direct"
var delivery := {"direct": 0.0, "area": 0.0, "field": 0.0, "propagation": 0.0}

func deal(e, amount: float, element: String, ctx: Dictionary, armor_bypass: float = 0.0) -> void:
	var before: float = maxf(e.hp, 0.0)
	var role := scope
	super.deal(e, amount, element, ctx, armor_bypass)
	delivery[role] += maxf(0.0, before - maxf(e.hp, 0.0))

func propagate(p: Dictionary, carry: Array, target, pos: Vector2, ctx: Dictionary) -> void:
	var previous := scope
	scope = "area" if p.family == "AreaImpact" else "propagation"
	super.propagate(p, carry, target, pos, ctx)
	scope = previous

func update_fields(dt: float) -> void:
	var previous := scope
	scope = "field"
	super.update_fields(dt)
	scope = previous
