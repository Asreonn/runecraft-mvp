extends Node
## Developer / verification session modes, split out of gd (they are not the game): --demo (scripted
## resources, towers and a craft), --shots and --uishots (captures), --econ (economy probe), --savetest,
## --auto (wave log). gd starts them from _ready(); nothing in the game calls them otherwise.

const T := preload("res://ui/i18n.gd")

var game
var _shot_i := 0


func setup(g) -> void:
	game = g


func _demo() -> void:
	# scripted session for headless verification captures
	game.mana = 4000.0
	game.stones = 60
	for rid in ["fire", "fire", "electric", "electric", "ice", "ice", "volcano", "mana", "water", "blood", "stone", "light"]:
		game.buy_rune(rid)
	game.combine(0, 1)
	game.combine(2, 3)
	game.combine(4, 5)
	var spots: Array = []
	var free: Array = game.wb.buildable.keys()          # large world: only explored cells are buildable
	free.sort_custom(func(a, b): return a.y < b.y if a.y != b.y else a.x < b.x)
	for reach in [1, 2, 3]:
		spots.clear()
		for c in free:
			var near := false
			for p in game.map.path:
				if absi(p.x - c.x) <= reach and absi(p.y - c.y) <= reach:
					near = true
			if near:
				spots.append(c)
		if spots.size() >= 10:
			break
	if spots.size() < 10:
		push_warning("demo: only %d tower spots near the route; demo towers skipped" % spots.size())
		return
	var picks := [spots[4], spots[spots.size() / 3], spots[spots.size() / 2], spots[(spots.size() * 2) / 3], spots[spots.size() - 6]]
	for c in picks:
		game.try_build(c)
	# craft: Fire G2 . burn <- Electric G2
	game.craft_set_base(0)
	game.craft_add("burn", 2)
	game.do_craft()
	game.take_output()
	game.socket(game.towers[0], _inv_find("fire"))
	game.socket(game.towers[1], _inv_find("volcano"))
	game.socket(game.towers[2], _inv_find("ice"))
	game.socket(game.towers[3], _inv_find("mana"))
	game.socket(game.towers[4], _inv_find("light"))
	# craft table showcase: Ice G3 base (3 ability slots), pending donors on two slots
	for i in 4:
		game.buy_rune("ice")
	var ices := []
	for i in game.INV_SIZE:
		if game.inventory[i] != null and game.inventory[i].rune == "ice" and int(game.inventory[i].grade) == 1:
			ices.append(i)
	game.combine(ices[0], ices[1])
	game.combine(ices[2], ices[3])
	game.combine(ices[0], ices[2])
	game.craft_set_base(ices[0])
	game.buy_rune("electric")
	game.craft_add("freeze", _inv_find("electric"))
	game.buy_rune("poison")
	game.craft_add("chill", _inv_find("poison"))
	game.hud.table.selected_ability = "freeze"
	game.select_tower(game.towers[0])
	var dir: String = game.args.get("shots", "")
	if dir != "":
		_shots(dir)
	if game.args.has("uishots"):
		_ui_shots(str(game.args.uishots))


## UI captures for the Craft tab / rune structure / inspector / tooltip / tower card (--demo --uishots DIR).
func _ui_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	# table: a crafted Fire G4 with nested grafts as the base, plus one pending donor
	game.store.clear_table()
	var base := {"rune": "ice", "grade": 3, "grafts": {
		"freeze": [{"rune": "electric", "grade": 3, "grafts": {"chain": [{"rune": "poison", "grade": 1, "grafts": {}}]}}],
		"chill": [{"rune": "water", "grade": 2, "grafts": {}}, {"rune": "mana", "grade": 1, "grafts": {}}]}}
	game.craft.base = base
	game.craft.pending = {"ice_hit": [{"rune": "stone", "grade": 1, "grafts": {}}]}
	for i in game.INV_SIZE:
		if game.inventory[i] == null:
			game.inventory[i] = {"rune": ["water", "golem", "hive", "meteor", "blood", "light"][i % 6], "grade": 1 + (i % 5), "grafts": {}}
			if i > 14:
				break
	game.towers[0].set_rune(base.duplicate(true))
	game.select_tower(game.towers[0])
	game.store.invalidate()
	game.hud.show_structure_of("base")
	game.changed.emit()
	await game.get_tree().create_timer(1.2).timeout
	await _snap(dir, "01_craft")
	var it = game.hud.struct_tree.root_item
	game.hud.struct_tree.selected = it.kids[2]
	game.hud.struct_tree.picked.emit(it.kids[2])
	await game.get_tree().create_timer(0.3).timeout
	await _snap(dir, "02_craft_ability")
	var donor = it.kids[2].kids[0]
	game.hud.struct_tree.selected = donor
	game.hud.struct_tree.picked.emit(donor)
	await game.get_tree().create_timer(0.2).timeout
	game.hud.show_tip(game.hud.tip_for(base), game.hud.inv_slots[20])
	await game.get_tree().create_timer(0.3).timeout
	await _snap(dir, "03_tooltip")
	game.hud.hide_tip(game.hud.tip_owner)
	var deep := {"rune": "fire", "grade": 4, "grafts": {
		"fire_hit": [{"rune": "electric", "grade": 3, "grafts": {"chain": [{"rune": "ice", "grade": 2, "grafts": {}}, {"rune": "poison", "grade": 1, "grafts": {}}]}},
			{"rune": "water", "grade": 3, "grafts": {"push": [{"rune": "blood", "grade": 1, "grafts": {}}]}}],
		"burn": [{"rune": "mana", "grade": 3, "grafts": {}}, {"rune": "stone", "grade": 2, "grafts": {"armor_shred": [{"rune": "light", "grade": 1, "grafts": {}}]}}],
		"fire_trail": [{"rune": "ice", "grade": 3, "grafts": {"freeze": [{"rune": "electric", "grade": 2, "grafts": {}}]}}, {"rune": "golem", "grade": 1, "grafts": {}}]}}
	game.towers[1].set_rune(deep)
	game.select_tower(game.towers[1])
	game.hud.inspect(deep, {"kind": "tower", "tower": game.towers[1]})
	await game.get_tree().create_timer(0.6).timeout
	await _snap(dir, "04_inspector")
	var itd = game.hud.inspector.item
	game.hud.inspector.tree.selected = itd.kids[0].kids[0]
	game.hud.inspector.tree.picked.emit(itd.kids[0].kids[0])
	await game.get_tree().create_timer(0.3).timeout
	await _snap(dir, "05_inspector_donor")
	game.hud.inspector.hide_inspector()
	game.hud.select_tab("shop")
	await game.get_tree().create_timer(0.4).timeout
	await _snap(dir, "06_shop")
	game.hud.select_tab("menu")
	game.hud.settings_box.visible = true
	await game.get_tree().create_timer(0.4).timeout
	await _snap(dir, "07_menu")
	game.get_tree().quit()


## Headless check: --savetest saves, reloads the scene from the save and prints both states.
func _savetest(after_load: bool) -> void:
	await game.get_tree().create_timer(1.0).timeout
	var state := "seed=%d wave=%d mana=%d stones=%d towers=%d inv=%d" % [game.seed_value, game.wave, int(game.mana), game.stones, game.towers.size(), game.inventory.filter(func(x): return x != null).size()]
	if after_load:
		print("SAVETEST loaded ", state)
		game.get_tree().quit()
		return
	print("SAVETEST saved  ", state)
	game.save_game()
	game.load_game()


## Headless economy probe: --econ <variant> builds the same 3 towers + one variant tower and plays waves at 3×,
## printing per-wave rune mana income. Variants: none, mana1, mana3, mana5, fire3+mana5 (Mana grafted on Fire).
func _econ_mode() -> void:
	game.mana = 0.0
	game.stones = 999
	var fixed := [{"rune": "fire", "grade": 3, "grafts": {}}, {"rune": "ice", "grade": 3, "grafts": {}}, {"rune": "electric", "grade": 3, "grafts": {}}]
	var v := str(game.args.econ)
	var extra = {"none": null, "mana1": {"rune": "mana", "grade": 1, "grafts": {}}, "mana3": {"rune": "mana", "grade": 3, "grafts": {}},
		"mana5": {"rune": "mana", "grade": 5, "grafts": {}},
		"fire3+mana5": {"rune": "fire", "grade": 3, "grafts": {"fire_hit": [{"rune": "mana", "grade": 5, "grafts": {}}]}}}.get(v, null)
	var spots: Array = []
	for c in game.map.buildable:
		for p in game.map.path:
			if absi(p.x - c.x) <= 1 and absi(p.y - c.y) <= 1:
				spots.append(c)
				break
	var picks := [spots[2], spots[spots.size() / 4], spots[spots.size() / 2], spots[(spots.size() * 3) / 4]]
	if game.args.has("front"):        # variant tower first on the path (it meets every enemy)
		picks = [picks[3], picks[1], picks[2], picks[0]]
	for i in 4:
		var t = game.place_tower(picks[i], 0)
		var r = fixed[i] if i < 3 else extra
		if r != null:
			t.set_rune(r)
	game.set_speed(3.0)
	var last_mana := 0.0
	var last_income := 0.0
	var waves := int(game.args.get("waves", "8"))
	game.start_wave()
	while game.wave <= waves and game.wave_state != "lost":
		await game.get_tree().process_frame
		if game.wave_state == "build":
			var inc: float = game.economy.total_rune_income
			print("ECON %s wave=%d rune_mana=%.1f total_mana_gain=%.1f hp=%d dmg=%.0f" % [v, game.wave, inc - last_income, game.mana - last_mana, game.castle_hp, game.combat.damage_real])
			last_income = inc
			last_mana = game.mana
			if game.wave >= waves:
				break
			game.start_wave()
	game.get_tree().quit()


var _auto_last := -1


func _auto_log() -> void:
	if game.wave != _auto_last and game.wave_state == "build" and game.wave > 0:
		_auto_last = game.wave
		print("AUTO wave=%d hp=%d mana=%d stones=%d towers=%d dmg=%.0f t=%.1f" % [game.wave, game.castle_hp, int(game.mana), game.stones, game.towers.size(), game.combat.damage_total, game.now])
	if game.wave_state == "build":
		game.start_wave.call_deferred()


func _inv_find(rid: String) -> int:
	for i in game.INV_SIZE:
		if game.inventory[i] != null and game.inventory[i].rune == rid:
			return i
	return -1


func _shots(dir: String) -> void:
	await game.get_tree().create_timer(1.0).timeout
	await _snap(dir, "00_build")
	if game.args.has("inspect"):
		# a 14-rune recipe with nested grafts, as an inspector readability check
		var deep := {"rune": "fire", "grade": 4, "grafts": {
			"fire_hit": [{"rune": "electric", "grade": 3, "grafts": {"chain": [{"rune": "ice", "grade": 2, "grafts": {}}, {"rune": "poison", "grade": 1, "grafts": {}}]}},
				{"rune": "water", "grade": 3, "grafts": {"push": [{"rune": "blood", "grade": 1, "grafts": {}}]}}],
			"burn": [{"rune": "mana", "grade": 3, "grafts": {}}, {"rune": "stone", "grade": 2, "grafts": {"armor_shred": [{"rune": "light", "grade": 1, "grafts": {}}]}}],
			"fire_trail": [{"rune": "ice", "grade": 3, "grafts": {"freeze": [{"rune": "electric", "grade": 2, "grafts": {}}]}}, {"rune": "golem", "grade": 1, "grafts": {}}]}}
		game.towers[0].set_rune(deep)
		game.select_tower(game.towers[0])
		game.hud.inspect(deep)
		await game.get_tree().create_timer(0.5).timeout
		await _snap(dir, "00_inspect")
		game.hud.inspector.hide_inspector()
	if game.args.has("tabs"):
		game.hud.select_tab("shop")
		await game.get_tree().create_timer(0.4).timeout
		await _snap(dir, "00_shop")
		game.hud.select_tab("menu")
		game.hud.settings_box.visible = true
		await game.get_tree().create_timer(0.4).timeout
		await _snap(dir, "00_menu")
		game.hud.select_tab("craft")
		await game.get_tree().create_timer(0.3).timeout
	game.start_wave()
	if game.args.has("burst"):
		await game.get_tree().create_timer(float(game.args.get("burst_at", "9"))).timeout
		var keep_pos: Vector3 = game.cam_rig.global_position
		var keep_size: float = game.cam.size
		for i in 12:
			await game.get_tree().create_timer(0.12).timeout
			if not game.enemies.is_empty():
				game.cam_rig.focus(game.enemies[0].global_position + Vector3(1.5, 0, -0.5), 12.0)
				game.cam_rig.snap_now()
			await RenderingServer.frame_post_draw
			game.get_viewport().get_texture().get_image().save_png("%s/burst_%02d.png" % [dir, i])
		game.cam_rig.focus(keep_pos, keep_size)
		game.cam_rig.snap_now()
	for t in [3.0, 4.0, 4.0, 5.0]:
		await game.get_tree().create_timer(t).timeout
		await _snap(dir, "%02d_wave" % (_shot_i))
	if game.args.has("quit-after"):
		game.get_tree().quit()


func _snap(dir: String, name: String) -> void:
	print("vfx movers=%d links=%d fx=%d floaters=%d fields=%d enemies=%d dmg=%.0f" % [game.vfx.movers.size(), game.vfx.links.size(), game.vfx.fx.size(), game.vfx.floaters.size(), game.combat.fields.size(), game.enemies.size(), game.combat.damage_total])
	if game.args.has("closeup") and not game.enemies.is_empty():
		var keep_pos: Vector3 = game.cam_rig.global_position
		var keep_size: float = game.cam.size
		game.cam_rig.focus(game.enemies[0].global_position + Vector3(2.5, 0, 0), 11.0)
		game.cam_rig.snap_now()
		await RenderingServer.frame_post_draw
		var img2: Image = game.get_viewport().get_texture().get_image()
		img2.save_png("%s/%s_close.png" % [dir, name])
		game.cam_rig.focus(keep_pos, keep_size)
		game.cam_rig.snap_now()
	await RenderingServer.frame_post_draw
	var img: Image = game.get_viewport().get_texture().get_image()
	_shot_i += 1
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
