extends RefCounted
const T := preload("res://ui/i18n.gd")
const Probe := preload("res://tools/enemy_lane_probe.gd")
const PreBA18 := preload("res://tests/fixtures/pre_ba18.gd")

func run(g, t) -> void:
	t.context = "enemy_camps"
	var camps = g.camps
	# Every camp owns exactly five consecutive waves. No final reserve refill.
	for n in range(1, camps.last_wave() + 1):
		var owner: int = mini((n - 1) / 5, camps.camps.size() - 1)
		camps.prepare(n, g.wave_plan(n), true)
		var active_count := 0
		var nearest := -1
		var nearest_s := -INF
		for c in camps.camps:
			if c.status == "attacking": active_count += 1
			if not c.troops.is_empty() and float(c.s) > nearest_s:
				nearest = c.id; nearest_s = c.s
		t.check(active_count == 1 and camps.active == owner and owner == nearest, "wave %d: exactly one camp, nearest with reserve" % n)
		var left: int = 5 - (n - 1) % 5
		t.check(camps.inspect(owner).waves_left == left, "wave %d: five-wave reserve countdown" % n)
		var initial: int = camps.inspect(owner).total
		for i in g.wave_plan_count(n): camps.sent()
		t.check(camps.active == -1 and camps.inspect(owner).total == initial - g.wave_plan_count(n), "wave %d: whole wave consumes only its camp" % n)
		t.check(camps.inspect(owner).status == "waiting", "reserve exhaustion alone never destroys champion camp")
		if n % 5 == 0: camps.champion_killed()
		t.check(camps.finish_wave(), "wave resolves after champion gate")
		t.check(camps.inspect(owner).status == ("destroyed" if n % 5 == 0 else "waiting"), "wave %d: destruction only at reserve exhaustion" % n)
		if n % 5 == 0:
			camps.preview(n + 1)
			t.check(camps.owner(n + 1) == mini(owner + 1, camps.camps.size() - 1), "destruction advances next wave; final camp stays empty")
			if owner < camps.camps.size() - 1:
				t.check(camps.inspect(owner).status == "destroyed" and not camps.nodes[owner].get_child(0).visible, "destroyed camp props remain removed")
	# Real destruction tween, not only the next-wave reconstruction.
	camps.prepare(5, g.wave_plan(5), true)
	g.world_rt.vis.explore(camps.camps[0].cell); camps.update_visibility()
	g.vfx.set_cosmetics(true)
	var effects: int = g.vfx.kit.total_emits()
	for i in g.wave_plan_count(5): camps.sent()
	camps.champion_killed(); camps.finish_wave()
	t.check(g.vfx.kit.total_emits() > effects and camps.nodes[0].has_meta("collapse"), "explored camp emits dust and starts collapse")
	await t.wait_until(func(): return not camps.nodes[0].get_child(0).visible, 2000)
	t.check(is_equal_approx(camps.nodes[0].scale.y, 0.03) and not camps.nodes[0].get_child(0).visible and camps.at_cell(camps.camps[0].cell) == 0, "real collapse removes props; destroyed inspector stays selectable")
	# Inspector status, reserve, next camp and kind counts in both languages.
	var language: String = T.lang
	for lang in ["en", "tr"]:
		T.load_lang(lang)
		for mode in ["waiting", "attacking", "destroyed"]:
			camps.prepare(5 if mode == "destroyed" else 1, g.wave_plan(5 if mode == "destroyed" else 1), mode != "waiting")
			if mode == "destroyed":
				for i in g.wave_plan_count(5): camps.sent()
				camps.champion_killed(); camps.finish_wave()
			g.selected_camp = 0
			g.hud.camp_inspector.refresh()
			var row: Dictionary = camps.inspect(0)
			var panel = g.hud.camp_inspector
			var content: bool = panel.visible and panel.title.text == row.name
			for kind in row.counts:
				if int(row.counts[kind]) > 0: content = content and panel.text().contains(T.t("enemy_%s_name" % kind)) and panel.text().contains("×%d" % int(row.counts[kind]))   # names, not jobs (ENEMIES_V3 §2)
			content = content and panel.text().contains(T.t("camp_" + mode))
			t.check(content and panel.text().contains(T.t("camp_waves_n", {"n": row.waves_left})), lang + " inspector: " + mode)
	T.load_lang(language)
	camps.preview(1)
	var panel = g.hud.camp_inspector
	t.check(panel.get_parent() == g.hud.card_ui.margin and g.hud.tower_card.anchor_left == 0.0 and g.hud.tower_card.anchor_bottom == 1.0, "camp content shares bottom-left tower inspector")
	var cell: Vector2i = camps.camps[0].cell
	var explored: bool = g.world_rt.cell_visible(cell)
	camps.update_visibility()
	t.check(camps.nodes[0].visible == explored and (camps.at_cell(cell) == 0) == explored, "fog gates drawing and selection, never reserve")
	g.world_rt.vis.explore(cell); camps.update_visibility()
	var camera_transform: Transform3D = g.cam.global_transform
	var point: Vector3 = g.cell_world(cell)
	g.cam.global_position = point + Vector3(24, sqrt(2.0) * 24, 24)
	g.cam.look_at(point)
	g.world_click(MOUSE_BUTTON_LEFT, g.cam.unproject_position(point))
	t.check(g.selected_camp == 0 and g.selected_tower == null, "actual world click selects camp")
	g.world_click(MOUSE_BUTTON_RIGHT, g.cam.unproject_position(point))
	t.check(g.selected_camp == -1, "right click clears camp")
	g.cam.global_transform = camera_transform
	# Mid-chain save/load, both within a reserve and across a destruction boundary.
	for completed in [3, 5, 13, 25]:
		g.wave = completed; g.wave_state = "build"; camps.preview(completed + 1)
		var reserves := []
		for c in camps.camps: reserves.append(camps.inspect(c.id))
		var saved: Dictionary = g.serialize()
		var money := [g.mana, g.stones]
		var items: Array = t.items(g)
		camps.prepare(1, g.wave_plan(1), true)
		t.check(g.restore(saved), "mid-chain save restores at wave %d" % completed)
		var restored := []
		for c in camps.camps: restored.append(camps.inspect(c.id))
		t.check(reserves == restored and money == [g.mana, g.stones] and items == t.items(g), "reserve/order/destruction/items/currency survive load")
		var legacy := saved.duplicate(true); legacy.erase("camps")
		t.check(g.restore(legacy), "old v7 without camp state migrates")
		var invalid := saved.duplicate(true); invalid.camps.next_wave += 1
		t.check(not g.restore(invalid), "corrupt camp wave rejected atomically")
	# Serialization during a final wave replays that wave and never skips a destroyed reserve.
	g.wave = 5; g.wave_state = "spawning"; camps.prepare(5, g.wave_plan(5), true)
	for i in g.wave_plan_count(5): camps.sent()
	var interrupted: Dictionary = g.serialize()
	t.check(interrupted.wave == 4 and g.restore(interrupted) and camps.inspect(0).status == "waiting" and camps.inspect(0).waves_left == 1, "interrupted snapshot replays final wave without skipping camp")
	# Full production admission: a frozen gate releases the current wave, preserving future reserve.
	# Needs a first wave larger than one lane admits: the historical army (BA18 W1 has only 1-2 soldiers).
	var legacy: Dictionary = PreBA18.use(g)
	Probe.clear(g)
	g.wave = 0; g.wave_state = "build"; g.start_wave()
	var reserve: int = camps.inspect(0).total
	var all: int = g.to_spawn.size()
	for i in 300:
		g._waves(0.05)
		for e in g.enemies: e.frozen_until = 1000000.0
	t.check(g.enemies.size() == all and g.to_spawn.is_empty(), "frozen entry releases all wave troops without loss")
	t.check(camps.inspect(0).total == reserve - g.enemies.size(), "frozen gate preserves later-wave reserve")
	Probe.clear(g)
	PreBA18.restore(g, legacy)
	g.to_spawn.clear(); g.spawn_gaps.clear(); g.wave_state = "build"; camps.preview(g.wave + 1)
	var classic = load("res://scripts/game.gd").new()
	classic.world_kind = "classic"
	t.root.add_child(classic); classic.paused = true
	classic.camps.prepare(5, classic.wave_plan(5), true)
	for i in classic.wave_plan_count(5): classic.camps.sent()
	classic.camps.champion_killed(); classic.camps.finish_wave()
	t.check(classic.camps.inspect(0).status == "destroyed", "classic single camp destroys after five waves")
	classic.camps.preview(6)
	t.check(classic.camps.inspect(0).waves_left == 0 and classic.camps.inspect(0).status == "destroyed", "classic final camp never refills")
	t.root.remove_child(classic); classic.free()
	t.finish()
