extends RefCounted
const T := preload("res://ui/i18n.gd")
const Probe := preload("res://tools/enemy_lane_probe.gd")

func run(g, t) -> void:
	t.context = "enemy_camps"
	var camps = g.camps
	camps.prepare(5, g.wave_plan(5), true)
	t.check(camps.plan(1).size() == 1 and camps.plan(5).size() == 2, "stage entries are permanent front/rear camps")
	var total := 0
	for c in camps.camps: total += c.troops.size()
	t.check(total == g.wave_plan_count(5), "camps partition wave without cloning troops")
	var front: int = camps.active
	var rear: int = camps.plan(5)[1]
	t.check(camps.camps[front].status == "sending" and camps.camps[rear].status == "waiting", "rear waits for front reserve")
	while camps.active == front: camps.sent()
	t.check(camps.camps[front].status == "exhausted" and camps.active == rear and camps.camps[rear].status == "sending", "front exhausted immediately activates rear")
	while camps.active >= 0: camps.sent()
	t.check(camps.active == -1 and camps.camps[rear].status == "exhausted", "last camp exhaustion ends sending")
	camps.preview(5)
	g.selected_camp = front
	g.hud.camp_inspector.refresh()
	var row: Dictionary = camps.inspect(front)
	var panel = g.hud.camp_inspector
	t.check(panel.visible and panel.title.text == row.name and panel.detail.text.contains(str(row.total)) and panel.detail.text.contains(row.next), "bottom-right camp card shows name, total, next camp")
	var kinds := true
	for kind in row.counts: kinds = kinds and panel.detail.text.contains(T.t("camp_kind_" + kind))
	t.check(kinds and panel.detail.text.contains(T.t("camp_waiting")), "inspector shows every troop kind and status")
	t.check(panel.anchor_right == 1.0 and panel.anchor_bottom == 1.0 and panel.offset_right < 0.0, "camp inspector is anchored bottom-right, independent of world position")
	var camp_cell: Vector2i = camps.camps[front].cell
	g.world_rt.vis.explore(camp_cell)
	camps.update_visibility()
	var camera_transform: Transform3D = g.cam.global_transform
	var point: Vector3 = g.cell_world(camp_cell)
	g.cam.global_position = point + Vector3(24, sqrt(2.0) * 24, 24)
	g.cam.look_at(point)
	g.world_click(MOUSE_BUTTON_LEFT, g.cam.unproject_position(point))
	t.check(g.selected_camp == front and g.selected_tower == null, "actual world click selects explored camp")
	g.world_click(MOUSE_BUTTON_RIGHT, g.cam.unproject_position(point))
	t.check(g.selected_camp == -1, "right click cancels camp selection")
	g.cam.global_transform = camera_transform
	g.select_tower(null)
	panel.refresh()
	t.check(not panel.visible and g.selected_camp == -1, "tower/empty selection clears camp")
	# Between-wave save boundary: no new format or items/currency migration needed.
	g.wave = 4
	g.wave_state = "build"
	camps.preview(5)
	var saved: Dictionary = g.serialize()
	var reserve: Dictionary = camps.inspect(front)
	var money: Array = [g.mana, g.stones]
	t.check(g.saves.check(saved) == "", "additive camp state validates in save v7")
	camps.prepare(20, g.wave_plan(20), true)
	t.check(g.restore(saved) and camps.inspect(front) == reserve, "save restore regenerates exact upcoming camp reserve")
	t.check([g.mana, g.stones] == money, "camp save/load preserves currencies")
	var legacy := saved.duplicate(true); legacy.erase("camps")
	t.check(g.restore(legacy) and camps.inspect(front) == reserve, "old v7 save without camps migrates deterministically")
	var invalid := saved.duplicate(true); invalid.camps.next_wave = 100
	t.check(not g.restore(invalid), "corrupt camp wave rejected")
	# Full wave through production spawn admission, including a completely blocked entry.
	Probe.clear(g)
	g.wave = 0; g.wave_state = "build"; g.start_wave()
	var all: int = g.to_spawn.size()
	for i in 300:
		g._waves(0.05)
		for e in g.enemies: e.frozen_until = 1000000.0
	t.check(g.enemies.size() > 0 and g.to_spawn.size() > 0 and g.to_spawn.size() + g.enemies.size() == all, "blocked lanes retain troops inside camp")
	var inside := 0
	for c in camps.camps: inside += c.troops.size()
	t.check(inside == g.to_spawn.size(), "camp reserve matches blocked wave queue")
	Probe.clear(g)
	g.to_spawn.clear(); g.spawn_gaps.clear(); g.wave_state = "build"; camps.preview(g.wave + 1)
	var classic = load("res://scripts/game.gd").new()
	classic.world_kind = "classic"
	t.root.add_child(classic)
	classic.paused = true
	classic.camps.prepare(20, classic.wave_plan(20), true)
	t.check(classic.camps.camps.size() == 1 and classic.camps.inspect(0).total == classic.wave_plan_count(20), "classic route: single camp holds whole wave")
	while classic.camps.active >= 0: classic.camps.sent()
	t.check(classic.camps.inspect(0).status == "exhausted" and classic.camps.inspect(0).next == T.t("camp_none"), "single camp exhausts without a rear camp")
	t.root.remove_child(classic); classic.free()
	t.finish()
