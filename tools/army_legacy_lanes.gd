extends "res://scripts/enemy_lanes.gd"
## Historical movement for measurement-only pre/AN9 modes (matches captured lanes SHA).
## Retains the fractional-corner lookup defect so before tables remain actual history.
func position_at(s: float, offset: float) -> Vector3:
	var p := curve.sample_baked(clampf(s * 2.0, 0.0, curve.get_baked_length()))
	var tangent := curve.sample_baked(clampf(s * 2.0 + 0.04, 0.0, curve.get_baked_length())) - curve.sample_baked(maxf(0.0, s * 2.0 - 0.04))
	var nearby: Array = [corner_at[roundi(s)]] if corner_at.has(roundi(s)) else []
	for c in nearby:
		if absf(s - float(c.s)) >= CORNER_RADIUS: continue
		var t := clampf((s - float(c.s) + CORNER_RADIUS) / (2.0 * CORNER_RADIUS), 0.0, 1.0)
		var a: Vector3 = c.p - c.a * CORNER_RADIUS * 2.0
		var b: Vector3 = c.p + c.b * CORNER_RADIUS * 2.0
		p = a.lerp(c.p, t).lerp(c.p.lerp(b, t), t)
		tangent = (c.p - a).lerp(b - c.p, t)
		break
	tangent = tangent.normalized()
	return p + Vector3(-tangent.z, 0.0, tangent.x) * offset * 2.0
