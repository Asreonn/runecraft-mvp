extends RefCounted
## Final polish pass (27 Nov 2026, user requests during the pass):
## - hovering a damage-panel row spotlights its tower in the world (glow pulse + gold marker), and it clears on exit;
## - the damage ledger keeps the previous wave ("last" scope) for the panel until the new wave's first hit;
## - enemies can be picked by clicking their body / head (the pick capsule spans the measured model, not 0.25 u);
## - a spent structure keeps its own colours (desaturated shader per surface), not a flat grey override.

const Sel := preload("res://scripts/enemy_selection.gd")
const EnemyScript := preload("res://scripts/enemy.gd")


func run(_game, t) -> void:
	var g = await t.fresh_game()
	t.context = "final_polish"
	g.stones = 5000
	var castle: Vector2i = g.map.castle
	var cells: Array = g.wb.buildable.keys()
	cells.sort_custom(func(a, b): return (a - castle).length_squared() < (b - castle).length_squared())
	var tw = null
	for c in cells:
		if g.try_build(c):
			tw = g.tower_at_cell(c)
			break
	t.check(tw != null and tw.has_method("spotlight"), "a tower stands and can be spotlighted")
	if tw != null:
		var tower_transform: Transform3D = tw.transform
		tw.spotlight(true)
		tw._spot_tw.custom_step(0.19)
		t.check(tw.visual_root.scale.is_equal_approx(Vector3.ONE * 1.06) and tw.transform == tower_transform,
			"spotlight grows the view without changing the tower transform")
		tw.spotlight(false)
		tw._spot_tw.custom_step(0.19)
		t.check(tw.visual_root.scale.is_equal_approx(Vector3.ONE), "spotlight off restores the resting scale")

	# ledger: last wave survives into the next wave until its first hit
	var L = g.damage_ledger
	L.start_wave(1)
	L.record(tw.tid, 50.0, 50.0, "fire", {})
	L.start_wave(2)
	t.check(L.top(4, "wave").is_empty() and L.top(4, "last").size() == 1 and is_equal_approx(float(L.top(4, "last")[0][1].total), 50.0), "the new wave starts empty, the last wave keeps its rows")
	L.start_wave(3)
	t.check(L.top(4, "last").size() == 1, "an empty wave does not wipe the last real wave")

	# enemy picking at head height
	g.wave_state = "spawning"
	g._spawn("brute", (float(g.wb.curve.get_baked_length()) - 0.4) * 0.5 - 8.0, 1)
	var e = g.enemies.back()
	e.visible = true
	e.sync_position()
	if g.world_rt != null: g.world_rt.update_enemy(e)
	g.cam_rig.focus(e.global_position, 24.0)
	g.cam_rig.snap_now()
	await t.process_frame
	await t.process_frame
	if Sel.selectable(g, e):
		var b: Vector2 = EnemyScript.bounds_of(e)
		var head: Vector2 = g.cam.unproject_position(e.global_position + Vector3.UP * (b.x + (b.y - b.x) * 0.85))
		var feet: Vector2 = g.cam.unproject_position(e.global_position)
		t.check(Sel.under_screen(g, head) == e, "clicking the enemy's head picks it", str([b, head, feet]))
		t.check(Sel.under_screen(g, (head + feet) * 0.5) == e, "clicking the enemy's body picks it")
		t.check(Sel.under_screen(g, feet + Vector2(80, 0)) == null, "a click well beside it picks nothing")
	else:
		t.check(false, "the test enemy is selectable (visible, revealed)")

	# C4 (review: the screenshots showed 8 open relic slots — developer profile): a clean account's HUD belt has
	# exactly 6 open slots, the rest locked
	g.unlocks = preload("res://scripts/unlocks.gd").from_account(preload("res://scripts/meta/account.gd").memory())
	for aid in g.artifacts.ids(): g.artifacts.remove(aid)
	g.hud.refresh()
	await t.process_frame
	var slots: Array = g.hud.get_meta("artifact_slots") if g.hud.has_meta("artifact_slots") else []
	var open_n := slots.filter(func(sl): return not sl.locked).size()
	t.check(slots.size() == 8 and open_n == 6, "clean profile: the relic belt shows 6 open slots of its 8 cells (user 30 Nov: 8, not 16)", str([slots.size(), open_n]))

	# spent structure material keeps colours
	var Dress := preload("res://scripts/structure_dressing.gd")
	var src := StandardMaterial3D.new()
	src.vertex_color_use_as_albedo = true
	src.albedo_color = Color(0.8, 0.5, 0.3)
	var m = Dress._spent_material(src)
	t.check(m is ShaderMaterial and bool(m.get_shader_parameter("use_vcol")) and (m.get_shader_parameter("base") as Color).is_equal_approx(src.albedo_color), "spent look keeps the model's own colours (vertex colour + base)")
	t.finish()
