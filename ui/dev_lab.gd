extends CanvasLayer
## Developer Lab: the control panel of the Developer Test Map (Settings → Developer Mode → Enter Developer Test Map).
## Every button drives the REAL game: rune store, towers, compiler, combat, campaign wave generator. Developer tooling
## is English-only; its strings live in TXT below. Collapsible sections keep the map readable; "Hide" leaves only
## the DEVELOPER SANDBOX badge.

const S := preload("res://ui/style.gd")
const UISkin := preload("res://ui/skin.gd")
const Towers := preload("res://scripts/towers.gd")
const WaveLab := preload("res://scripts/dev/wave_lab.gd")
const Telemetry := preload("res://scripts/dev/telemetry.gd")
const Validation := preload("res://scripts/dev/vnext_validation.gd")
const DevSession := preload("res://scripts/dev/dev_session.gd")

const TXT := {
	"badge": "DEVELOPER SANDBOX",
	"exit": "Exit Developer Test Map", "reset": "Reset sandbox", "hide": "Hide panel", "show": "Show Developer Lab",
	"sec_view": "View & simulation", "sec_items": "Resources & items", "sec_builder": "Rune / graft builder",
	"sec_wave": "Wave Lab (campaign waves)", "sec_units": "Unit spawner & benchmarks", "sec_diag": "Diagnostics",
	"sec_valid": "Rune vNext validation",
	"fog": "Fog of war", "path": "Path overlay", "grid": "Placement cells", "ranges": "Tower ranges", "numbers": "Damage numbers",
	"ids": "Event IDs above targets", "slowmo": "Slow motion (×0.25)", "record": "Record telemetry",
	"pause": "Pause", "resume": "Resume", "step": "Step 1 frame",
	"grant": "Grant", "grant_all": "Grant all 13 runes (G5)", "grant_body": "Grant tower body", "grant_grade": "Body grade",
	"grant_artifact": "Add artifact", "clear_fx": "Clear temporary effects (statuses, fields, units, pending events)",
	"recipe": "Recipe", "examples": "Load example build…", "host_ability": "Host ability", "donor": "Donor", "add_graft": "Add graft",
	"build": "Build tower with this rune", "replace": "Put on selected tower", "to_inv": "Grant to inventory", "copy": "Copy recipe",
	"paste": "Paste recipe", "atk": "Attack speed ×", "pow": "Damage ×", "apply_sel": "Apply to selected tower",
	"remove_sel": "Remove selected tower", "clear_towers": "Remove all towers",
	"map": "Map", "camp": "Camp", "wave": "Wave", "run_seed": "Run seed", "resolve": "Preview source wave",
	"run_orig": "Run original wave", "run_custom": "Run customized wave", "stop": "Stop", "restart": "Restart same seed",
	"clear_enemies": "Clear all enemies", "reset_test": "Reset test",
	"count": "Count (0 = source)", "count_mult": "Count ×", "groups": "Simultaneous group", "interval": "Spawn interval s (0 = source)",
	"duration": "Wave duration s (0 = source)", "subwaves": "Subwaves", "hp_mult": "HP ×", "dmg_mult": "Enemy damage ×",
	"armor": "Armor (−1 = source)", "speed_mult": "Speed ×", "heal_mult": "Healing ×", "ctrl": "Control resist (−1 = source)",
	"level": "Difficulty ×", "boss": "Boss", "weights": "Composition kind:weight,…", "entry": "Entry distance (tiles)",
	"kind": "Enemy type", "n": "Number", "at": "At path distance", "invuln": "Invulnerable dummy", "still": "Stand still",
	"spawn": "Spawn", "window": "Window", "search": "Filter counters / events", "export_json": "Export JSON", "export_csv": "Export CSV",
	"export_scn": "Export scenario", "import_scn": "Import last scenario", "run_suite": "Run Rune vNext Validation Suite",
}

const EXAMPLES := [
	["Burn + Poison Tick (T01)", "fire2{burn:[poison1:poison_tick]}"],
	["Burn + Toxic Stacks (T02)", "fire2{burn:[poison2:toxic_stack]}"],
	["Contagious Burn (T03)", "fire2{burn:[poison4:contagion]}"],
	["Intensifying Burn", "fire2{burn:[blood2:intensity]}"],
	["Electric Shrapnel (T04)", "electric4{chain:[meteor3:meteor_fragments]}"],
	["Meteor rain on every burn tick (T05)", "fire2{burn:[meteor5:meteor_shower]}"],
	["Deep tree ending in Volcano Call", "fire2{burn:[ice3:freeze{freeze:[electric2:chain{chain:[volcano1:lava_blob]}]}]}"],
	["Burn stacks + rupture", "fire2{burn:[poison2:toxic_stack{toxic_stack:[blood4:rupture]}]}"],
	["Golem slam everywhere", "electric5{chain:[golem3:ground_slam,golem1:golem_punch]}"],
	["Swarm relay + reproduction", "hive5{beetle_bite:[hive2:brood,hive4:swarm_relay]}"],
	["Mana economy chain", "mana5{mana_siphon:[mana2:harvest,mana4:mana_echo]}"],
]

var game
var lab
var telemetry
var root: Control
var panel: PanelContainer
var body: VBoxContainer
var badge: Label
var dyn: Dictionary = {}          # live labels
var refresh_t := 0.0
var path_mesh: MeshInstance3D
var overlay = null
var w: Dictionary = {}            # named inputs
var last_scenario := ""


func setup(g) -> void:
	game = g
	layer = 30
	lab = WaveLab.new(game)
	telemetry = Telemetry.new()
	game.combat.telemetry = telemetry
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	badge = Label.new()
	badge.text = TXT.badge
	badge.add_theme_font_size_override("font_size", 22)
	badge.add_theme_color_override("font_color", Color("#FFD36B"))
	badge.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.02))
	badge.add_theme_constant_override("outline_size", 8)
	badge.position = Vector2(480, 8)
	root.add_child(badge)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UISkin.box("chip", Vector4(-1, -1, -1, -1), Vector4(10, 8, 10, 8)))
	panel.position = Vector2(8, 8)
	panel.custom_minimum_size = Vector2(460, 0)
	panel.size = Vector2(460, 1060)
	root.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(440, 1040)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER   # no visible bar (user 2026-11-19)
	panel.add_child(scroll)
	body = VBoxContainer.new()
	body.custom_minimum_size = Vector2(430, 0)
	body.add_theme_constant_override("separation", 4)
	scroll.add_child(body)
	_build()


func _label(t: String, size := 13, col := Color(0.92, 0.9, 0.84)) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(420, 0)
	return l


func _btn(t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(cb)
	return b


func _row(items: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for it in items:
		h.add_child(it)
	return h


func _spin(key: String, lo: float, hi: float, step: float, val: float, label := "") -> HBoxContainer:
	var s := SpinBox.new()
	s.min_value = lo; s.max_value = hi; s.step = step; s.value = val
	s.allow_greater = true
	s.custom_minimum_size = Vector2(110, 0)
	w[key] = s
	var l := _label(label if label != "" else TXT.get(key, key), 12)
	l.custom_minimum_size = Vector2(250, 0)
	return _row([l, s])


func _opt(key: String, items: Array, sel := 0) -> OptionButton:
	var o := OptionButton.new()
	for it in items:
		o.add_item(str(it))
	if o.item_count > 0:
		o.select(clampi(sel, 0, o.item_count - 1))
	o.custom_minimum_size = Vector2(130, 0)
	w[key] = o
	return o


func _check(key: String, on: bool, cb: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = TXT.get(key, key)
	c.button_pressed = on
	c.add_theme_font_size_override("font_size", 13)
	c.toggled.connect(cb)
	w[key] = c
	return c


func _section(title: String, open := false) -> VBoxContainer:
	var head := _btn(("▼ " if open else "► ") + title, func(): pass)
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_theme_font_size_override("font_size", 15)
	var box := VBoxContainer.new()
	box.visible = open
	box.add_theme_constant_override("separation", 3)
	head.pressed.connect(func():
		box.visible = not box.visible
		head.text = ("▼ " if box.visible else "► ") + title)
	body.add_child(head)
	body.add_child(box)
	return box


## ST3 developer grant of a Grace v3 node: written only to this map's sandbox account copy and applied to the running
## session's unlocks at once (never saved, never the player's account).
func _account_line() -> void:
	var a = game.account
	var P = preload("res://scripts/meta/progression.gd")
	dyn.account.text = "sandbox=%s  hrp %d  level %d (kills %d)  grace owned %d" % [str(a.sandbox), a.earned(), P.level(a), P.total_kills(a), preload("res://scripts/meta/tree_engine.gd").grace_owned(a).size()]


func _dev_grace(id: String) -> void:
	var a = game.account
	if not a.sandbox:
		return
	if not a.data.get("grace_v3") is Dictionary: a.data["grace_v3"] = {"owned": [], "legacy": []}
	if not id in a.data.grace_v3.owned: a.data.grace_v3.owned.append(id)
	for e in preload("res://scripts/meta/tree_engine.gd").node("grace", id).get("effects", []):
		if str(e.stat) == "unlock" and game.unlocks != null: game.unlocks.apply_unlock(str(e.category), e.value)
	game.notify("%s: dev" % id)
	game.changed.emit()
	_account_line()


func _build() -> void:
	dyn.head = _label("", 13, Color("#FFD36B"))
	body.add_child(dyn.head)
	body.add_child(_row([_btn(TXT.exit, func(): game.exit_dev_map()), _btn(TXT.reset, _reset_sandbox), _btn(TXT.hide, _toggle_panel)]))
	# --- view & simulation
	var v := _section(TXT.sec_view, true)
	v.add_child(_row([_check("fog", false, _set_fog), _check("path", true, _set_path)]))
	v.add_child(_row([_check("grid", false, func(_on): _refresh_overlay()), _check("ranges", false, func(_on): _refresh_overlay())]))
	v.add_child(_row([_check("numbers", bool(game.settings.get("numbers", true)), func(on): game.apply_setting("numbers", on)), _check("ids", false, func(_on): pass)]))
	v.add_child(_row([_check("slowmo", false, func(on): game.speed = 0.25 if on else 1.0), _check("record", true, func(on): telemetry.enabled = on)]))
	var sp := _row([_btn(TXT.pause, func(): game.paused = true), _btn(TXT.resume, func(): game.paused = false), _btn(TXT.step, func(): game.paused = true; game.step_once = true)])
	for m in [0.25, 1.0, 2.0, 3.0, 6.0]:
		sp.add_child(_btn("×%s" % str(m), func(): game.speed = m; game.paused = false))
	v.add_child(sp)
	_set_fog(false)
	_set_path(true)
	# --- items
	var it := _section(TXT.sec_items)
	var runes: Array = game.spec.runes.keys()
	it.add_child(_row([_opt("g_rune", runes), _label("G", 13), _spin_inline("g_grade", 1, 5, 5), _spin_inline("g_count", 1, 24, 1), _btn(TXT.grant, _grant_rune)]))
	it.add_child(_btn(TXT.grant_all, _grant_all))
	var Bodies := preload("res://scripts/bodies.gd")
	# VN3-2b: the dev lab grants v2 bodies; the passive grant went with the passive system.
	it.add_child(_row([_opt("b_body", Bodies.ids()), _spin_inline("b_grade", 1, 5, 5), _btn(TXT.grant_body, _grant_body)]))
	it.add_child(_row([_opt("a_id", game.artifacts.known_ids()), _btn(TXT.grant_artifact, func(): game.artifacts.add(_sel("a_id")); game.changed.emit())]))
	it.add_child(_btn(TXT.clear_fx, _clear_fx))
	# --- F2: the dev map's account is a memory sandbox copy (game.account.sandbox); nothing here reaches the player file
	var ac := _section(preload("res://ui/i18n.gd").t("dev_account"))
	dyn.account = _label("", 13)
	ac.add_child(dyn.account)
	ac.add_child(_row([_btn(preload("res://ui/i18n.gd").t("dev_account_grant"), func():
			game.account.earn("dev:%d" % Time.get_ticks_usec(), 5, "dev"); _account_line()),
		_btn(preload("res://ui/i18n.gd").t("dev_account_reset"), func():
			game.account.data = preload("res://scripts/meta/account.gd").fresh_data(); _account_line())]))
	var grace_ids: Array = preload("res://scripts/meta/tree_engine.gd").nodes("grace").map(func(n): return str(n.id))
	ac.add_child(_row([_opt("grace_id", grace_ids), _btn(preload("res://ui/i18n.gd").t("dev_account_grace"), func(): _dev_grace(_sel("grace_id")))]))
	_account_line()
	# --- builder
	var b := _section(TXT.sec_builder, true)
	var ex := _opt("example", [TXT.examples] + EXAMPLES.map(func(e): return e[0]))
	ex.item_selected.connect(func(i): if i > 0: _set_recipe(EXAMPLES[i - 1][1]))
	b.add_child(ex)
	var le := LineEdit.new()
	le.text = "fire2{burn:[meteor5:meteor_shower]}"
	le.custom_minimum_size = Vector2(420, 0)
	le.text_changed.connect(func(_t): _preview())
	w.recipe = le
	b.add_child(le)
	b.add_child(_row([_label(TXT.host_ability, 12), _opt("host_ability", [])]))
	var donor := _opt("d_rune", runes)
	donor.item_selected.connect(func(_i): _fill_donor_abilities())
	b.add_child(_row([_label(TXT.donor, 12), donor, _spin_inline("d_grade", 1, 5, 5, _fill_donor_abilities), _opt("d_ability", [])]))
	b.add_child(_btn(TXT.add_graft, _add_graft))
	dyn.preview = RichTextLabel.new()
	dyn.preview.bbcode_enabled = true
	dyn.preview.fit_content = true
	dyn.preview.custom_minimum_size = Vector2(420, 120)
	dyn.preview.add_theme_font_size_override("normal_font_size", 12)
	dyn.preview.add_theme_font_size_override("bold_font_size", 12)
	b.add_child(dyn.preview)
	b.add_child(_row([_opt("t_body", Bodies.ids()), _spin_inline("t_grade", 1, 5, 5)]))
	b.add_child(_row([_btn(TXT.build, _build_tower), _btn(TXT.replace, _replace_selected), _btn(TXT.to_inv, _recipe_to_inv)]))
	b.add_child(_row([_btn(TXT.copy, func(): DisplayServer.clipboard_set(w.recipe.text)), _btn(TXT.paste, func(): _set_recipe(DisplayServer.clipboard_get()))]))
	b.add_child(_spin("atk", 0.1, 50.0, 0.1, 1.0))
	b.add_child(_spin("pow", 0.0, 1000.0, 0.1, 1.0))
	b.add_child(_row([_btn(TXT.apply_sel, _apply_selected), _btn(TXT.remove_sel, _remove_selected), _btn(TXT.clear_towers, _clear_towers)]))
	_fill_donor_abilities()
	_preview()
	# --- wave lab
	var wl := _section(TXT.sec_wave, true)
	var camps: Array = []
	for i in WaveLab.camps_per_map(): camps.append("Camp %d" % (i + 1))
	wl.add_child(_row([_label(TXT.map, 12), _spin_inline("wl_map", 1, 99, 1), _opt("wl_camp", camps), _opt("wl_wave", ["Wave 1", "Wave 2", "Wave 3", "Wave 4", "Wave 5 (boss)"])]))
	var parked = DevSession.parked
	var default_seed: int = int(parked.get("run", {}).get("seed", parked.get("seed", 1))) if parked is Dictionary else 1
	wl.add_child(_spin("wl_seed", 0, 2147483646, 1, default_seed, TXT.run_seed))
	wl.add_child(_btn(TXT.resolve, _resolve))
	dyn.wave_src = _label("", 12, Color("#CFE8FF"))
	wl.add_child(dyn.wave_src)
	for row in [["ov_count", 0, 100000, 1, 0], ["ov_count_mult", 0, 1000, 0.1, 1], ["ov_groups", 1, 500, 1, 1], ["ov_interval", 0, 60, 0.05, 0],
			["ov_duration", 0, 600, 1, 0], ["ov_subwaves", 1, 100, 1, 1], ["ov_hp_mult", 0, 10000, 0.1, 1], ["ov_dmg_mult", 0, 1000, 0.1, 1],
			["ov_armor", -1, 0.95, 0.05, -1], ["ov_speed_mult", 0, 20, 0.1, 1], ["ov_heal_mult", 0, 100, 0.1, 1], ["ov_ctrl", -1, 0.95, 0.05, -1],
			["ov_level", 0, 1000, 0.1, 1], ["ov_entry", 0, 400, 0.5, 0]]:
		wl.add_child(_spin(row[0], row[1], row[2], row[3], row[4], TXT.get(str(row[0]).trim_prefix("ov_").replace("dmg_mult", "dmg_mult").replace("ctrl", "ctrl").replace("level", "level").replace("entry", "entry"), row[0])))
	wl.add_child(_row([_label(TXT.boss, 12), _opt("ov_boss", ["auto", "on", "off"])]))
	var wt := LineEdit.new()
	wt.placeholder_text = TXT.weights
	wt.custom_minimum_size = Vector2(420, 0)
	w.ov_weights = wt
	wl.add_child(wt)
	wl.add_child(_row([_btn(TXT.run_orig, func(): _run_wave(false)), _btn(TXT.run_custom, func(): _run_wave(true))]))
	wl.add_child(_row([_btn(TXT.pause, func(): game.paused = true), _btn(TXT.resume, func(): game.paused = false), _btn(TXT.step, func(): game.paused = true; game.step_once = true), _btn(TXT.stop, func(): lab.stop())]))
	wl.add_child(_row([_btn(TXT.restart, _restart_wave), _btn(TXT.clear_enemies, func(): lab.clear_enemies()), _btn(TXT.reset_test, _reset_sandbox)]))
	dyn.wave_status = _label("", 12, Color("#FFE7A8"))
	wl.add_child(dyn.wave_status)
	# --- units & benchmarks
	var un := _section(TXT.sec_units)
	var kinds: Array = preload("res://scripts/enemy.gd").get_types(game.spec).keys()
	un.add_child(_row([_opt("u_kind", kinds), _spin_inline("u_n", 1, 5000, 1), _btn(TXT.spawn, _spawn_units)]))
	un.add_child(_spin("u_at", 0, 400, 0.5, 6.0, TXT.at))
	un.add_child(_row([_check("invuln", false, func(_on): pass), _check("still", false, func(_on): pass)]))
	for id in WaveLab.BENCHMARKS:
		un.add_child(_btn(str(WaveLab.BENCHMARKS[id].label), func(): lab.benchmark(id)))
	# --- diagnostics
	var dg := _section(TXT.sec_diag, true)
	dg.add_child(_row([_label(TXT.window, 12), _opt("window", ["current 6 s (graft nodes)", "lifetime (all counters)"])]))
	var se := LineEdit.new()
	se.placeholder_text = TXT.search
	se.custom_minimum_size = Vector2(420, 0)
	w.search = se
	dg.add_child(se)
	dyn.perf = _label("", 12, Color("#B9F5C9"))
	dg.add_child(dyn.perf)
	dyn.diag = RichTextLabel.new()
	dyn.diag.bbcode_enabled = true
	dyn.diag.fit_content = true
	dyn.diag.custom_minimum_size = Vector2(420, 260)
	dyn.diag.add_theme_font_size_override("normal_font_size", 11)
	dyn.diag.add_theme_font_size_override("bold_font_size", 11)
	dg.add_child(dyn.diag)
	dg.add_child(_row([_btn(TXT.export_json, func(): _notify("Saved " + telemetry.export_json(game))), _btn(TXT.export_csv, func(): _notify("Saved " + telemetry.export_csv(game)))]))
	dg.add_child(_row([_btn(TXT.export_scn, _export_scenario), _btn(TXT.import_scn, _import_scenario)]))
	# --- validation
	var va := _section(TXT.sec_valid)
	va.add_child(_btn(TXT.run_suite, _run_suite))
	dyn.valid = RichTextLabel.new()
	dyn.valid.bbcode_enabled = true
	dyn.valid.fit_content = true
	dyn.valid.custom_minimum_size = Vector2(420, 60)
	dyn.valid.add_theme_font_size_override("normal_font_size", 11)
	dyn.valid.add_theme_font_size_override("bold_font_size", 11)
	va.add_child(dyn.valid)
	_audio_lab()


func _spin_inline(key: String, lo: float, hi: float, val: float, cb = null) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = lo; s.max_value = hi; s.step = 1; s.value = val
	s.custom_minimum_size = Vector2(70, 0)
	if cb != null:
		s.value_changed.connect(func(_v): cb.call())
	w[key] = s
	return s


func _sel(key: String) -> String:
	var o: OptionButton = w[key]
	return o.get_item_text(o.selected) if o.selected >= 0 else ""


func _notify(t: String) -> void:
	game.notify(t)


func _toggle_panel() -> void:
	panel.visible = not panel.visible
	if not panel.visible:
		var b := _btn(TXT.show, func(): pass)
		b.position = Vector2(8, 8)
		b.pressed.connect(func(): panel.visible = true; b.queue_free())
		root.add_child(b)


# ------------------------------------------------------------------ view

func _set_fog(on: bool) -> void:
	if game.world_rt != null and game.world_rt.fog != null and game.world_rt.fog is Node3D:
		game.world_rt.fog.visible = on


func _set_path(on: bool) -> void:
	if path_mesh == null:
		path_mesh = MeshInstance3D.new()
		var im := ImmediateMesh.new()
		var mat := preload("res://scripts/world/path_highlight.gd").material(true)
		im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, mat)
		var length: float = game.wb.curve.get_baked_length()
		var step := 0.5
		var d := 0.0
		while d <= length:
			im.surface_add_vertex(game.wb.curve.sample_baked(d) + Vector3(0, 0.15, 0))
			d += step
		im.surface_end()
		path_mesh.mesh = im
		game.add_child(path_mesh)
	path_mesh.visible = on


func _refresh_overlay() -> void:
	if overlay == null:
		overlay = preload("res://scripts/grid_overlay.gd").new()
		game.add_child(overlay)
	var circles: Array = []
	if w.has("ranges") and w.ranges.button_pressed:
		for t in game.towers:
			circles.append([Vector2(t.cell), t.range_tiles()])
	if w.has("grid") and w.grid.button_pressed:
		overlay.show_cells(game.wb.buildable.keys(), func(c): return game.cell_height(c), Color(0.4, 0.9, 0.5, 0.18), Color(0.4, 0.9, 0.5, 0.6))
	elif not circles.is_empty():
		overlay.show_circles(circles, func(c): return game.cell_height(c), Color(1.0, 0.85, 0.4, 0.08), Color(1.0, 0.85, 0.4, 0.5))
	else:
		overlay.show_cells([], func(c): return 0.0, Color.TRANSPARENT, Color.TRANSPARENT)


# ------------------------------------------------------------------ items

func _node_from(rune: String, grade: int) -> Dictionary:
	return {"rune": rune, "grade": grade, "grafts": {}}


func _grant_rune() -> void:
	var n := 0
	for i in int(w.g_count.value):
		if game.store.put(_node_from(_sel("g_rune"), int(w.g_grade.value))):
			n += 1
	_notify("Granted %d rune(s)%s" % [n, "" if n == int(w.g_count.value) else " (inventory full)"])
	game.changed.emit()


func _grant_all() -> void:
	var n := 0
	for rid in game.spec.runes:
		if game.store.put(_node_from(rid, 5)):
			n += 1
	_notify("Granted %d G5 runes (inventory holds %d free slots)" % [n, game.store.free_slots()])
	game.changed.emit()


func _grant_body() -> void:
	# VN3-2b: grants a v2 body item (armory holds bodies only).
	var ok: bool = game.store.put_armory({"tower": _sel("b_body"), "grade": int(w.b_grade.value)})
	_notify("Tower body %s" % ("granted" if ok else "not granted (armory full)"))
	game.changed.emit()


func _clear_fx() -> void:
	for e in game.enemies:
		e.st.clear()
		e.frozen_until = -1.0
		e.stun_until = -1.0
	var cb = game.combat
	cb.minis.clear()
	cb.scheduled.clear()
	for f in cb.fields:
		game.vfx.field_end(f)
	cb.fields.clear()
	cb.auras.clear()
	_notify("Temporary effects cleared")


func _reset_sandbox() -> void:
	lab.stop()
	lab.clear_enemies()
	_clear_fx()
	game.combat.stats.clear()
	game.combat.counters.clear()
	game.combat.pressure_window.clear()
	telemetry.clear()
	game.paused = false
	game.speed = 1.0
	_notify("Sandbox reset")


# ------------------------------------------------------------------ builder

func _set_recipe(t: String) -> void:
	w.recipe.text = t.strip_edges()
	_preview()


func _parsed() -> Dictionary:
	return game.rl.parse(w.recipe.text.strip_edges())


func _preview() -> void:
	var n := _parsed()
	if n.has("error"):
		dyn.preview.text = "[color=#FF8A7A]%s[/color]" % n.error.message
		return
	var c: Dictionary = game.rl.compile_recipe(n)
	if c.has("error"):
		dyn.preview.text = "[color=#FF8A7A]%s[/color]" % c.error.message
		return
	var lines: Array = [game.rl.describe(c)]
	lines.append("[color=#9FD3FF]Compiled graph (what combat runs):[/color]")
	for op in game.rl.walk(c.ops):
		var pr: Dictionary = op.params.get("pressure", {})
		var tail := ""
		if not pr.is_empty() and float(pr.get("n0", 0.0)) > 0.0:
			tail = "  N %.1f / N0 %.1f → R %.2f, ×%.2f per contact" % [pr.n, pr.n0, pr.r, pr.m]
		lines.append("%s%s %s%s" % ["  ".repeat(int(op.depth)), op.family, str(op.params.get("status", op.params.get("element", ""))), tail])
	dyn.preview.text = "\n".join(lines)
	# host ability list for the graft helper
	var ha: OptionButton = w.host_ability
	ha.clear()
	for a in game.spec.runes[n.rune].abilities:
		if int(a.grade) <= int(n.grade):
			ha.add_item(str(a.id))


func _fill_donor_abilities() -> void:
	var o: OptionButton = w.d_ability
	o.clear()
	for a in game.spec.runes[_sel("d_rune")].abilities:
		if int(a.grade) <= int(w.d_grade.value):
			o.add_item(str(a.id))


func _add_graft() -> void:
	var n := _parsed()
	if n.has("error") or w.host_ability.item_count == 0 or w.d_ability.item_count == 0:
		return
	var ab := _sel("host_ability")
	if not n.grafts.has(ab):
		n.grafts[ab] = []
	n.grafts[ab].append({"rune": _sel("d_rune"), "grade": int(w.d_grade.value), "pick": _sel("d_ability"), "grafts": {}})
	_set_recipe(game.rl.canonical(n))


func _next_cell() -> Variant:
	var cells: Array = game.wb.buildable.keys()
	var target: Vector3 = game.path_point(game.wb.curve.get_baked_length() * 0.25)
	var best = null
	var bd := 1e9
	for c in cells:
		if game.tower_at_cell(c) != null or game.merchants.at_cell(c) != "":
			continue
		var d: float = (game.cell_world(c) - target).length() + float(game.towers.size()) * 0.0
		if d < bd:
			bd = d
			best = c
	return best


func _build_tower() -> void:
	var n := _parsed()
	if n.has("error"):
		return
	var c = game.selected_cell if game.get("selected_cell") != null and game.tower_at_cell(game.selected_cell) == null else _next_cell()
	if c == null:
		_notify("No free placement cell")
		return
	var t = game.place_tower(c, 0)
	# VN3-2b: the dev lab builds a body tower (a body is the live tower identity); the legacy class
	# configure() stays only for the neutral sim tower (K4).
	t.configure_body(_sel("t_body"), int(w.t_grade.value))
	t.set_rune(n)
	game.select_tower(t)
	_refresh_overlay()
	game.changed.emit()


func _replace_selected() -> void:
	var t = game.selected_tower
	var n := _parsed()
	if t == null or n.has("error"):
		_notify("Select a tower first")
		return
	t.set_rune(n)
	game.changed.emit()


func _recipe_to_inv() -> void:
	var n := _parsed()
	if not n.has("error"):
		_notify("Granted" if game.store.put(n) else "Inventory full")
		game.changed.emit()


func _apply_selected() -> void:
	var t = game.selected_tower
	if t == null:
		_notify("Select a tower first")
		return
	t.rolls["attack"] = float(w.atk.value)
	t.rolls["power"] = float(w.pow.value)
	t.configure_body(_sel("t_body"), int(w.t_grade.value))
	t.refresh_program()
	_notify("Tower %d: attack ×%.2f, damage ×%.2f" % [t.tid, w.atk.value, w.pow.value])


func _remove_selected() -> void:
	var t = game.selected_tower
	if t == null:
		return
	_remove_tower(t)
	game.selected_tower = null
	game.changed.emit()


func _remove_tower(t) -> void:
	t.cleanup()
	game.wb.release_cell(t.cell)
	game.towers.erase(t)
	t.queue_free()


func _clear_towers() -> void:
	for t in game.towers.duplicate():
		_remove_tower(t)
	game.selected_tower = null
	_refresh_overlay()
	game.changed.emit()


# ------------------------------------------------------------------ wave lab

var _last_src: Dictionary = {}
var _last_ov: Dictionary = {}

func _resolve() -> Dictionary:
	var src: Dictionary = lab.resolve(int(w.wl_map.value), w.wl_camp.selected + 1, w.wl_wave.selected + 1, int(w.wl_seed.value))
	dyn.wave_src.text = lab.describe(src)
	return src


func _overrides(custom: bool) -> Dictionary:
	var ov := {"entry_s": float(w.ov_entry.value)}
	if not custom:
		return ov
	ov.merge({"count": int(w.ov_count.value), "count_mult": float(w.ov_count_mult.value), "groups": int(w.ov_groups.value),
		"interval": float(w.ov_interval.value), "duration": float(w.ov_duration.value), "subwaves": int(w.ov_subwaves.value),
		"hp_mult": float(w.ov_hp_mult.value), "damage_mult": float(w.ov_dmg_mult.value), "armor": float(w.ov_armor.value),
		"speed_mult": float(w.ov_speed_mult.value), "heal_mult": float(w.ov_heal_mult.value), "control_resist": float(w.ov_ctrl.value),
		"level_mult": float(w.ov_level.value), "boss": _sel("ov_boss")}, true)
	var weights := {}
	for part in str(w.ov_weights.text).split(",", false):
		var kv := part.split(":")
		if kv.size() == 2 and kv[1].strip_edges().is_valid_float():
			weights[kv[0].strip_edges()] = float(kv[1])
	if not weights.is_empty():
		ov["weights"] = weights
	return ov


func _run_wave(custom: bool) -> void:
	_last_src = _resolve()
	_last_ov = _overrides(custom)
	lab.start(_last_src, _last_ov)
	_notify("Wave Lab: %s%s" % [_last_src.label, " (customized)" if custom else ""])


func _restart_wave() -> void:
	if _last_src.is_empty():
		_run_wave(false)
		return
	lab.clear_enemies()
	lab.start(_last_src, _last_ov)


func _spawn_units() -> void:
	lab.spawn_units(_sel("u_kind"), int(w.u_n.value), float(w.u_at.value),
		{"invulnerable": w.invuln.button_pressed, "stand_still": w.still.button_pressed,
		"hp_mult": float(w.ov_hp_mult.value), "armor": float(w.ov_armor.value), "control_resist": float(w.ov_ctrl.value),
		"heal_mult": float(w.ov_heal_mult.value), "damage_mult": float(w.ov_dmg_mult.value)})


# ------------------------------------------------------------------ diagnostics

func _process(dt: float) -> void:
	_audio_lab_step(dt)
	refresh_t -= dt
	if refresh_t > 0.0:
		return
	refresh_t = 0.25
	dyn.head.text = "Preset: %s · seed %d · %s" % [DevSession.PRESETS.get(DevSession.active_preset, {}).get("label", "?"), game.seed_value,
		"campaign parked (restored on exit)" if DevSession.parked != null else "no campaign parked"]
	dyn.wave_status.text = lab.status_text()
	var director: Dictionary = DevSession.parked_director
	if not director.is_empty():
		var rows: Array[String] = []
		for i in director.schedule.size():
			rows.append("W%d %s" % [int(director.completed) + i + 1, str(director.schedule[i])])
		var lines: Array[String] = []
		for start in range(0, rows.size(), 3):
			lines.append(" · ".join(rows.slice(start, start + 3)))
		dyn.wave_status.text += "\n" + "\n".join(lines)
	var fps := Engine.get_frames_per_second()
	dyn.perf.text = "FPS %d · frame %.1f ms · sim %.1f s · speed ×%.2f%s · enemies %d · towers %d · units %d (+%d LOD) · fields %d · scheduled %d · telemetry %d (dropped %d)" % [
		fps, 1000.0 / maxf(1.0, fps), game.now, game.speed, " PAUSED" if game.paused else "", game.enemies.size(), game.towers.size(),
		game.combat.minis.list.size(), game.combat.minis.visual_lod, game.combat.fields.size(), game.combat.scheduled.size(), telemetry.events.size(), telemetry.dropped]
	if dyn.diag.is_visible_in_tree():
		dyn.diag.text = _diag_text()
	if w.has("ids") and w.ids.button_pressed:
		for ev in telemetry.recent(6):
			if float(ev.t) > game.now - 0.3 and int(ev.target) >= 0:
				for e in game.enemies:
					if e.eid == int(ev.target):
						game.vfx.float_text(e.global_position, "%s %s" % [ev.family, str(ev.uid).get_slice(".", 2)], Color("#9FD3FF"), 20)
						break


func _diag_text() -> String:
	var f := str(w.search.text)
	var out: Array = []
	out.append("[b]Graft nodes[/b] (projected N / N0 → R, realized contacts in the last 6 s, runtime ×):")
	for r in Telemetry.node_rows(game):
		if f.is_empty() or str(r.node).contains(f) or str(r.recipe).contains(f) or str(r.family).contains(f):
			out.append("T%d %s · %s [%s] N %.1f / N0 %.1f → R %.2f ×%.2f · real %.0f (R %.2f) ×%.2f" % [r.tower, r.node, r.family, r.ability, r.n, r.n0, r.r, r.m, r.realized_6s, r.r_realized, r.runtime_mult])
	var e = game.selected_enemy
	if e != null and is_instance_valid(e):
		out.append("[b]Selected enemy %d (%s)[/b] HP %.0f / %.0f · armor %.2f · control res %.2f%s" % [e.eid, e.kind, e.hp, e.max_hp, e.effective_armor(), float(e.get_meta("cc_res", 0.0)), " · INVULNERABLE" if e.has_meta("dev_invulnerable") else ""])
		for k in e.st:
			var v: Dictionary = e.st[k]
			out.append("  %s · tower %s · stacks %s · intensity %s · left %.1f s%s" % [k, str(v.get("tower", "?")), str(v.get("stacks", "-")), str(v.get("int", "-")), float(v.get("left", 0.0)),
				(" · tick %.3f s" % game.combat.dot_interval(v)) if v.has("stack_left") else ""])
	var lifetime: bool = w.window.selected == 1
	out.append("[b]Counters (%s)[/b]" % ("lifetime" if lifetime else "event families"))
	var keys: Array = game.combat.stats.keys()
	keys.sort()
	var shown := 0
	for k in keys:
		if not f.is_empty() and not str(k).contains(f):
			continue
		if not lifetime and not (str(k).begins_with("prop.") or str(k).begins_with("meteor") or str(k).begins_with("unit.") or str(k).begins_with("tick.") or str(k).begins_with("status.") or str(k).begins_with("lineage") or str(k).begins_with("every") or str(k).begins_with("contagion") or str(k).begins_with("kill")):
			continue
		out.append("  %s = %s" % [k, str(snappedf(float(game.combat.stats[k]), 0.01))])
		shown += 1
		if shown > 80:
			break
	out.append("[b]Timeline[/b] (newest first):")
	for ev in telemetry.recent(25, f):
		out.append("  %.2f %s %s %s T%d lineage %d → %d" % [ev.t, ev.kind, ev.family, ev.uid, ev.tower, ev.lineage, ev.target])
	return "\n".join(out)


func _export_scenario() -> void:
	var data := {"seed": game.seed_value, "preset": DevSession.active_preset, "towers": [], "wave": {"source": _last_src, "overrides": _last_ov}}
	for t in game.towers:
		if t.rune != null:
			data.towers.append({"cell": [t.cell.x, t.cell.y], "recipe": game.rl.canonical(t.rune), "body_id": t.body_id, "body_grade": t.body_grade, "rolls": t.rolls})
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Telemetry.DIR))
	last_scenario = "%s/scenario_%d.json" % [Telemetry.DIR, int(Time.get_unix_time_from_system())]
	var f := FileAccess.open(last_scenario, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()
		_notify("Scenario saved: " + ProjectSettings.globalize_path(last_scenario))


func _import_scenario() -> void:
	var path := last_scenario
	if path.is_empty():
		var files := DirAccess.get_files_at(Telemetry.DIR) if DirAccess.dir_exists_absolute(Telemetry.DIR) else PackedStringArray()
		var sc: Array = Array(files).filter(func(x): return str(x).begins_with("scenario_"))
		sc.sort()
		if sc.is_empty():
			_notify("No exported scenario in " + Telemetry.DIR)
			return
		path = Telemetry.DIR + "/" + str(sc.back())
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary:
		return
	_clear_towers()
	for row in d.get("towers", []):
		var c := Vector2i(int(row.cell[0]), int(row.cell[1]))
		if not game.wb.buildable.has(c) or game.tower_at_cell(c) != null:
			continue
		var t = game.place_tower(c, 0)
		if row.has("body_id") or row.has("body"):
			t.configure_body(str(row.get("body_id", row.get("body", "sentinel"))), int(row.get("body_grade", row.get("grade", 1))))
		else:
			# Import legacy scenarios by retaining their original class/rarity semantics.
			t.configure(str(row.get("class", row.get("tower_class", "sharpshooter"))), str(row.get("rarity", "common")), row.get("rolls", {}))
		var n: Dictionary = game.rl.parse(str(row.recipe))
		if not n.has("error"):
			t.set_rune(n)
	if d.get("wave", {}).get("source", {}) is Dictionary and not d.wave.source.is_empty():
		_last_src = d.wave.source
		_last_ov = d.wave.get("overrides", {})
	_notify("Scenario loaded: %d towers" % game.towers.size())


func _run_suite() -> void:
	dyn.valid.text = "Running…"
	var res: Dictionary = await Validation.run_all(game)
	var lines: Array = ["[b]%d / %d checks passed[/b]" % [res.passed, res.total]]
	for r in res.results:
		lines.append("%s [b]%s[/b] %s" % ["[color=#8FE39A]PASS[/color]" if r.ok else "[color=#FF8A7A]FAIL[/color]", r.name, r.title])
		for row in r.checks:
			if not row.ok:
				lines.append("    %s: expected %s, got %s" % [row.name, str(row.expected), str(row.actual)])
			else:
				lines.append("    [color=#9AA]%s: %s[/color]" % [row.name, str(row.actual)])
	dyn.valid.text = "\n".join(lines)
	_notify("Validation: %d / %d" % [res.passed, res.total])


var _audio_stats: Label
var _audio_stress_left := 0.0
var _audio_spawn_credit := 0.0

func _audio_lab() -> void:
	var tr: bool = game.settings.get("lang", "en") == "tr"
	var section := _section("Ses Laboratuvarı" if tr else "Audio Lab")
	section.add_child(_opt("audio_event", game.audio.events.keys()))
	var candidate := _check("audio_candidates", bool(game.settings.audio_candidates), func(on):
		game.apply_setting("audio_candidates", on))
	candidate.text = "Aday sesler" if tr else "Candidate audio"
	section.add_child(_row([candidate, _btn("Çal" if tr else "Play", func():
		game.audio.play(_sel("audio_event")))]))
	section.add_child(_row([
		_label("Kule" if tr else "Towers"), _spin_inline("audio_towers", 1, 100, 20),
		_label("Atış/sn" if tr else "Shots/s"), _spin_inline("audio_rate", 1, 20, 4)]))
	section.add_child(_btn("Yük testi (10 sn)" if tr else "Stress (10 s)", func():
		_audio_stress_left = 10.0
		_audio_spawn_credit = 0.0))
	_audio_stats = _label("")
	section.add_child(_audio_stats)


func _audio_lab_step(dt: float) -> void:
	if _audio_stats == null:
		return
	if _audio_stress_left > 0.0:
		var used := minf(dt, _audio_stress_left)
		_audio_stress_left -= used
		_audio_spawn_credit += used * float(w.audio_towers.value) * float(w.audio_rate.value)
		var event := _sel("audio_event")
		var origin: Vector3 = game.cell_world(game.map.get("castle", Vector2i.ZERO))
		while _audio_spawn_credit >= 1.0:
			game.audio.play(event, origin, {"tower": int(_audio_spawn_credit) % int(w.audio_towers.value)})
			_audio_spawn_credit -= 1.0
	if _audio_stats.is_visible_in_tree():
		var stats: Dictionary = game.audio.statistics
		var values := [game.audio.voices.size(), stats.coalesced, stats.culled, stats.dropped, _audio_stress_left]
		var tr: bool = game.settings.get("lang", "en") == "tr"
		_audio_stats.text = ("Etkin %d · birleşen %d · kadraj dışı %d · düşen %d · %.1f sn" if tr
			else "Active %d · coalesced %d · culled %d · dropped %d · %.1f s") % values
