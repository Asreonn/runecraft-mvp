extends RefCounted
const T := preload("res://ui/i18n.gd")
const Selection := preload("res://scripts/enemy_selection.gd")

func run(g, t) -> void:
	t.context = "ui_inspect"
	var panel = g.hud.camp_inspector
	var card = g.hud.tower_card
	var tower = t.build(g)
	g.select_tower(tower)
	g.hud.refresh()
	t.check(card.visible and g.hud.card_ui.content.visible and not panel.visible, "tower uses the single inspector frame")
	g.select_camp(0)
	g.hud.refresh()
	t.check(panel.visible and card.visible and not g.hud.card_ui.content.visible and panel.get_parent() == g.hud.card_ui.margin, "camp replaces tower content within the same frame")
	t.check(panel.title.text == T.t("camp_name", {"n": 1}) and panel.text().contains(T.t("enemy_boss_name")), "camp number, boss and army shown")   # names, not jobs (ENEMIES_V3)
	t.check(panel.text().contains(T.t("camp_waves_n", {"n": g.camps.inspect(0).waves_left})), "remaining camp waves shown")
	g._spawn("shielded", g.camps.camps[0].s)
	var enemy = g.enemies.back()
	var cell: Vector2i = enemy.cell()
	var explored: bool = g.cell_visible(cell)
	if not explored:
		g.select_enemy(enemy)
		t.check(g.selected_enemy == null and g.selected_camp == 0, "fogged enemy rejected without changing selection")
	g.world_rt.vis.explore(cell)
	g.world_rt.on_spawn(enemy)
	# Move the camera onto this actor to exercise actual projection and world_click.
	var camera: Transform3D = g.cam.global_transform
	var at: Vector3 = enemy.global_position
	g.cam.global_position = at + Vector3(24, sqrt(2.0) * 24, 24)
	g.cam.look_at(at)
	var mouse: Vector2 = g.cam.unproject_position(at + Vector3(0, 0.12, 0))
	t.check(Selection.under_screen(g, mouse) == enemy, "screen-space body click resolves visible actor")
	g.world_click(MOUSE_BUTTON_LEFT, mouse)
	g.hud.refresh()
	t.check(g.selected_enemy == enemy and g.selected_camp == -1 and g.selected_tower == null and g.selected_body == -1, "world click selects enemy exclusively, including at camp")
	var language: String = T.lang
	for lang: String in ["en", "tr"]:
		T.load_lang(lang)
		enemy.hp = 37.25; enemy.max_hp = 100.0
		enemy.shield = 12.5; enemy.max_shield = 50.0
		enemy.armor = 0.30; enemy.control_resist = 0.20
		enemy.base_speed = 1.0; enemy.haste = 0.1
		enemy.st = {"burn|a": {"left": 4.0}, "burn|b": {"left": 2.0}, "poison|a": {"left": 3.0, "stacks": 3}, "cold|a": {"left": 2.0, "stacks": 2},
			"wet|a": {"left": 5.0}, "slow|a": {"left": 2.0, "pct": 0.25}, "shred|a": {"left": 2.0, "pct": 0.1}, "support_buff|a": {"left": 2.0, "armor_up": 0.05, "control_resist_up": 0.1}, "blind|expired": {"left": 0.0}, "trailing|a": {"left": 2.0}}
		enemy.frozen_until = g.now + 1.5
		enemy.stun_until = g.now + 1.0
		g.hud._update_live(0.0)
		t.check(panel.visible and card.visible and not g.hud.card_ui.content.visible and panel.title.text == T.t("enemy_shielded_name"), lang + " enemy replaces content")
		t.check(panel.text().contains("37 / 100") and panel.text().contains("12 / 50") and is_equal_approx(panel.hp_bar.value, 0.3725) and is_equal_approx(panel.shield_bar.value, 0.25), lang + " live health/shield pools")
		t.check(panel._labels.armor.text == ("%" + "25" if lang == "tr" else "25%") and panel._labels.resist.text == ("%" + "30" if lang == "tr" else "30%") and panel._labels.speed.text == _dec(lang, "0.00"), lang + " effective armor/resistance and frozen speed")
		for status in ["burn", "poison", "cold", "wet", "slow", "shred", "support_buff", "frozen", "stun", "trailing"]:
			t.check(panel.text().contains(T.t("inspect_status_" + status)), lang + " active " + status)
		t.check(not panel.text().contains(T.t("inspect_status_blind")), lang + " expired status excluded")
		enemy.hp = 22.0; enemy.shield = 0.0; enemy.st.clear(); enemy.frozen_until = -1.0; enemy.stun_until = -1.0
		g.hud._update_live(0.0)
		t.check(panel.text().contains("22 / 100") and panel._labels.speed.text == _dec(lang, "1.10") and not panel.text().contains(T.t("inspect_status_burn")), lang + " live damage, thaw and status expiry without changed signal")
		enemy.aura = {"haste": 0.2, "radius": 3.0}
		enemy.support = {"period": 4.0, "radius": 3.0, "heal_fraction": 0.1, "armor_up": 0.1, "control_resist_up": 0.12}
		g.hud._update_live(0.0)
		# ENEMIES_V3 (4 Dec): the kind's one-sentence description replaces the old support detail rows
		var info: Dictionary = preload("res://scripts/enemy_info.gd").info(str(enemy.kind), g, -1, enemy)
		t.check(panel.text().contains(T.t("inspect_aura", {"n": "20", "radius": _dec(lang, "3.0")})) and panel.text().contains(str(info.desc)), lang + " aura and support shown")
		enemy.aura = {}; enemy.support = {}
	T.load_lang(language)
	g.select_tower(tower); g.hud.refresh()
	t.check(g.selected_enemy == null and g.hud.card_ui.content.visible and not panel.visible and card.size.y < preload("res://ui/hud_tower_card.gd").CARD_H + 8.0, "tower selection restores original compact card")   # VN3: taller labelled-action card
	g.select_enemy(enemy)
	g.world_click(MOUSE_BUTTON_RIGHT, mouse); g.hud.refresh()
	t.check(g.selected_enemy == null and not card.visible, "right click cancels enemy inspection")
	g.select_enemy(enemy)
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE; escape.pressed = true
	t.root.push_input(escape)
	await t.process_frame
	g.hud.refresh()
	t.check(g.selected_enemy == null and not card.visible and not g.hud.menu_open, "Escape clears enemy before opening menu")
	g.select_enemy(enemy); enemy.leaked = true
	g.hud._update_live(0.0)
	t.check(g.selected_enemy == null and not card.visible and panel.title.text.is_empty() and panel.detail.get_child_count() == 0, "leak clears live inspector")
	enemy.leaked = false; g.select_enemy(enemy); enemy.alive = false
	g._cleanup_dead(); g.hud.refresh()
	t.check(g.selected_enemy == null and not card.visible, "death cleanup clears selection immediately")
	g._spawn("normal", g.camps.camps[0].s)
	enemy = g.enemies.back(); enemy.visible = true
	g.select_enemy(enemy); enemy.free()
	g.enemies.erase(enemy)
	g.hud._update_live(0.0)
	t.check(g.selected_enemy == null and not card.visible, "freed actor reference is safe")
	g._spawn("normal", g.camps.camps[0].s)
	enemy = g.enemies.back(); enemy.visible = true
	g.select_enemy(enemy); enemy.visible = false
	g.hud._update_live(0.0)
	t.check(g.selected_enemy == null and not card.visible, "hidden actor clears inspection")
	enemy.visible = true; g.select_enemy(enemy)
	var saved: Dictionary = g.serialize()
	t.check(g.restore(saved), "save restore succeeds")
	g.hud.refresh()
	t.check(g.selected_enemy == null and not card.visible, "load clears transient enemy selection")
	g.cam.global_transform = camera
	t.finish()


## The inspector writes decimals with the locale separator (TR: comma).
func _dec(lang: String, s: String) -> String:
	return s.replace(".", ",") if lang == "tr" else s
