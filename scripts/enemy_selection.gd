extends RefCounted
const EnemyScript := preload("res://scripts/enemy.gd")
## Screen-space picking shares the world click path. No collision bodies or actor visual changes.

static func selectable(game, enemy) -> bool:
	return is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and game.enemies.has(enemy) and enemy.alive and not enemy.leaked and enemy.is_visible_in_tree() and game.cell_visible(enemy.cell())


static func under_screen(game, point: Vector2):
	if game.cam == null: return null
	var pixels: float = game.get_viewport().get_visible_rect().size.y / maxf(game.cam.size, 0.001)
	var best = null
	var closest := INF
	var best_depth := INF
	for enemy in game.enemies:
		if not selectable(game, enemy) or game.cam.is_position_behind(enemy.global_position): continue
		# final polish 2026-11-27 (user: "düşmanlara tıklamakta zorlanıyorum"): the pick capsule spans the REAL model
		# (bounds from the measured GLB: feet → head; was a fixed 0.25 / 0.48 that missed the body and head of the
		# taller enemy models) with the model's own radius, and never shrinks below 10 px at far zoom
		var b: Vector2 = EnemyScript.bounds_of(enemy)
		var base: Vector2 = game.cam.unproject_position(enemy.global_position + Vector3.UP * maxf(0.0, b.x))
		var top: Vector2 = game.cam.unproject_position(enemy.global_position + Vector3.UP * maxf(b.y, 0.25))
		var segment := top - base
		var fraction := clampf((point - base).dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
		var distance := point.distance_to(base + segment * fraction)
		var m: Dictionary = EnemyScript.metrics_for(str(enemy.kind))
		var r3: float = float(m.get("radius_3d", 0.20 if enemy.kind == "boss" else 0.13)) if not m.is_empty() else (0.20 if enemy.kind == "boss" else 0.13)
		var radius := maxf(10.0, r3 * 1.15 * pixels)
		var depth: float = game.cam.global_position.distance_squared_to(enemy.global_position)
		if distance <= radius and (distance < closest - 0.01 or (absf(distance - closest) <= 0.01 and depth < best_depth)):
			best = enemy
			closest = distance
			best_depth = depth
	return best
