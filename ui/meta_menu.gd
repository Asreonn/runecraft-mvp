extends Control
## Rune Language (Rün Dili) Main Menu + Account & Profile + the two skill trees (ST3: ui/meta_trees_view.gd, Specialization
## up / Grace down from one centre) over a live calm 3D voxel map (summary_r8_4..6, 9, 10).
## The top plaque also shows the ST3 player level: a level badge + a thin XP bar beside the HRP indicator, the Lütuf
## nav button carries the unspent-Grace-point badge and level-ups get ONE short fading notice per menu session.
## Backend: scripts/meta/account.gd, tree_engine.gd, progression.gd.

const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const UISkin := preload("res://ui/skin.gd")
const RU := preload("res://ui/rune_ui.gd")
const HW := preload("res://ui/hud_widgets.gd")
const T := preload("res://ui/i18n.gd")
const RaritySlot := preload("res://ui/rarity_slot.gd")
const Account := preload("res://scripts/meta/account.gd")
const STree := preload("res://scripts/meta/tree_engine.gd")
const Prog := preload("res://scripts/meta/progression.gd")
const TT := preload("res://scripts/meta/tree_text.gd")
const Backdrop := preload("res://ui/meta_backdrop.gd")
const Motion := preload("res://ui/ui_motion.gd")
const TreesView := preload("res://ui/meta_trees_view.gd")      # ST3: both trees in one composition

const GAME_SCENE := "res://main.tscn"
const GAME_SCRIPT := "res://scripts/game.gd"
const SAVE_PATH := "user://runecraft_save.json"
const SETTINGS_PATH := "user://runecraft_settings.json"
const GRACE_PER_PAGE := 12
const GAME_ARGS := ["--seed", "--world", "--econ", "--demo"]

const STAT_GLYPH := {
	"families_used_in_combat": "prism",
	"bodies_used_in_combat": "sentinel",
	"cross_family_crafts": "current",
	"camp_bosses_defeated": "rune/resource__icon__enemy",
	"maps_completed": "rune/resource__icon__wave",
}

static var autostart := true
static var lang_override := ""

var account
var account_panel: Control         # active right/full-screen surface container (tested by run_ui.gd)
var account_body: VBoxContainer    # Account & Profile content container (tested by test_meta_account/spec)
var continue_btn: Button
var page := "home"                 # "home" | "account" | "grace" | "spec"
var grace_page := 0
var _locale_runes: Dictionary = {}
var _renaming_profile_id := ""

var _ui_root: Control
var _top_left_bar: HBoxContainer
var _back_btn: Button
var _plaque_krp: Label
var _plaque_profile: Label
var _plaque_level: Label           # ST3: the player level badge next to the HRP indicator
var _plaque_xp: Control            # ST3: thin XP bar to the next level (RU SegmentedBar)
var _grace_badge: PanelContainer   # ST3: unspent-Grace-point badge on the Lütuf nav button
var _grace_badge_lbl: Label
var _notice_chip: PanelContainer   # ST3: the one short level-up notice line
var _notice_lbl: Label
var _notice_tw: Tween
var _nav_panel: Panel
var _nav_btns: Dictionary = {}
var _account_frame: Panel
var _account_lintel: Control
var _grace_view: Control
var _spec_view: Control


static func _game_args() -> bool:
	for a in OS.get_cmdline_user_args():
		if a in GAME_ARGS: return true
	return false


class SpecPipBar48 extends Control:
	var count := 0
	var max_count := 48

	func _init(n := 0, m := 48) -> void:
		count = n
		max_count = m
		custom_minimum_size = Vector2(262, 34)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in max_count:
			var r := i / 24
			var c := i % 24
			var x := float(c) * 11.0
			var y := 2.0 + float(r) * 16.0
			draw_rect(Rect2(x, y, 9.0, 13.0), Color("#141520"))
			draw_rect(Rect2(x + 1.0, y + 1.0, 7.0, 11.0), RU.GOLD if i < count else Color("#1D2030"))


func _ready() -> void:
	if autostart and _game_args():
		_start.call_deferred(false)
		return
	var lang := "en"
	if FileAccess.file_exists(SETTINGS_PATH):
		var st = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
		if st is Dictionary: lang = str(st.get("lang", "en"))
	if lang_override != "": lang = lang_override
	T.load_lang(lang)
	account = Account.shared()
	set_anchors_preset(Control.PRESET_FULL_RECT)

	# Calm live 3D voxel world backdrop (summary_r8_4..6, 9, 10)
	add_child(Backdrop.new())

	_ui_root = Control.new()
	_ui_root.name = "MetaUIRoot"
	_ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui_root)

	_build_top_plaque()
	_build_nav_column()

	# Surface wrapper for Account / Grace / Spec
	account_panel = Control.new()
	account_panel.name = "MetaSurface"
	account_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(account_panel)

	# Account & Profile panel frame (exact kit_v1.py:3658 rect x=520..1896, y=76..1048)
	_account_frame = Panel.new()
	_account_frame.name = "AccountFrame"
	_account_frame.add_theme_stylebox_override("panel", UISkin.box("hud8_meta_panel"))
	_account_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	account_panel.add_child(_account_frame)

	var am := MarginContainer.new()
	am.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["margin_left", "margin_right"]: am.add_theme_constant_override(k, 24)
	am.add_theme_constant_override("margin_top", 38)
	am.add_theme_constant_override("margin_bottom", 34)
	_account_frame.add_child(am)

	var ascroll := ScrollContainer.new()
	ascroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ascroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	am.add_child(ascroll)

	account_body = VBoxContainer.new()
	account_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	account_body.add_theme_constant_override("separation", 20)
	ascroll.add_child(account_body)

	_account_lintel = Control.new()
	_account_lintel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_account_lintel.add_child(RU.lintel(T.t("mm_account"), 384.0, 44.0, 22))
	_ui_root.add_child(_account_lintel)

	# ST3: one view, Specialization up + Grace down from one centre ("grace" / "spec" pages focus its halves)
	_spec_view = TreesView.new()
	_spec_view.name = "TreesView"
	_spec_view.visible = false
	_spec_view.setup(account)
	_spec_view.back_requested.connect(func(): _show("home"))
	_spec_view.changed.connect(_sync_top_plaque)
	account_panel.add_child(_spec_view)
	_grace_view = _spec_view

	get_viewport().size_changed.connect(_fit)
	_rebuild_account_body()
	_show("home")
	_show_level_notice()


func _build_top_plaque() -> void:
	_top_left_bar = HBoxContainer.new()
	_top_left_bar.name = "MetaTopBar"
	_top_left_bar.position = Vector2(RU.EDGE, RU.TOP)
	_top_left_bar.size = Vector2(600, RU.BAR_H)
	_top_left_bar.add_theme_constant_override("separation", 12)
	_top_left_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(_top_left_bar)

	_back_btn = RU.icon_button("icon-prev", Vector2(44, 44), func(): _show("home"), T.t("back"))
	_back_btn.visible = false
	_top_left_bar.add_child(_back_btn)

	var plaque := PanelContainer.new()
	plaque.custom_minimum_size = Vector2(540, RU.BAR_H)     # KRP + level badge + XP bar + profile name (ST3)
	plaque.add_theme_stylebox_override("panel", UISkin.box("hud8_resources", Vector4(18, 16, 18, 26), Vector4(16, 8, 16, 8)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	plaque.add_child(h)
	h.add_child(RU.tex_rect("rune/resource__icon__krp-24", Vector2(24, 24)))
	_plaque_krp = S.label("0", 17, RU.INK, "bold")
	_plaque_krp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_plaque_krp)
	var krp_unit := S.label(T.t("hrp_short"), 12, RU.TEXT_DIM, "bold")
	krp_unit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(krp_unit)
	# ST3: the player level badge (number) + a thin XP bar to the next level, beside the HRP indicator.
	# The badge + bar use MOUSE_FILTER_STOP (S.label / SegmentedBar default to IGNORE, which gui_find_control
	# skips): STOP keeps the "Seviye N — X / Y öldürme" tooltip hoverable — without it the cursor hits the
	# plaque instead and the tooltip never shows.
	var lsep := ColorRect.new()
	lsep.color = Color("#4A4655", 0.75)
	lsep.custom_minimum_size = Vector2(2, 22)
	lsep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(lsep)
	h.add_child(RU.sigil_icon("tree", 20.0, RU.GOLD))
	_plaque_level = S.label("1", 17, RU.GOLD, "bold")
	_plaque_level.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_plaque_level.mouse_filter = Control.MOUSE_FILTER_STOP
	h.add_child(_plaque_level)
	_plaque_xp = RU.segmented_bar(0.0, RU.GOLD, 10, Vector2(96, 10))
	_plaque_xp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_plaque_xp.mouse_filter = Control.MOUSE_FILTER_STOP
	h.add_child(_plaque_xp)
	var sep := ColorRect.new()
	sep.color = Color("#4A4655", 0.75)
	sep.custom_minimum_size = Vector2(2, 22)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(sep)
	h.add_child(RU.sigil_icon("profile", 20.0, RU.TEXT_DIM, RU.GROOVE, 2.4))
	_plaque_profile = S.label("", 16, RU.INK, "head")
	_plaque_profile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plaque_profile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_plaque_profile.clip_text = true
	_plaque_profile.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(_plaque_profile)
	_top_left_bar.add_child(plaque)


func _build_nav_column() -> void:
	_nav_panel = Panel.new()
	_nav_panel.name = "NavColumn"
	_nav_panel.add_theme_stylebox_override("panel", UISkin.box("hud8_meta_panel"))
	_nav_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui_root.add_child(_nav_panel)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["margin_left", "margin_right"]: m.add_theme_constant_override(k, 24)
	m.add_theme_constant_override("margin_top", 28)
	m.add_theme_constant_override("margin_bottom", 34)
	_nav_panel.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	m.add_child(v)

	# Golden RuneCraft emblem (exact 128px, summary_r8_4_ana_menu.png)
	var emb_wrap := HBoxContainer.new()
	emb_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	var emb := RU.tex_rect("rune/meta__emblem", Vector2(132, 132), true)
	emb_wrap.add_child(emb)
	v.add_child(emb_wrap)

	# RUNECRAFT carved lintel (340×44, 28px Cinzel, kit_v1.py:3589)
	var title_wrap := HBoxContainer.new()
	title_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	title_wrap.add_child(RU.lintel("RuneCraft", 340.0, 44.0, 26))
	v.add_child(title_wrap)

	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	v.add_child(gap)

	var has_save := _saved_run() != null
	continue_btn = _nav_button("continue", T.t("mm_continue"), "play", "gold" if has_save else "stone", func(): _start(true))
	continue_btn.disabled = not has_save
	v.add_child(continue_btn)
	v.add_child(_nav_button("new_run", T.t("mm_new_run"), "plus", "stone" if has_save else "gold", func(): _start(false)))
	v.add_child(_nav_button("account", T.t("mm_account"), "profile", "stone", func(): _show("home" if page == "account" else "account")))
	v.add_child(_nav_button("grace", T.t("mm_grace"), "tree", "stone", func(): _show("grace")))
	_attach_grace_badge()
	v.add_child(_nav_button("spec", T.t("mm_spec"), "gate", "stone", func(): _show("spec")))
	v.add_child(_nav_button("quit", T.t("mm_quit"), "door", "danger", func(): get_tree().quit()))


func _nav_button(key: String, label_text: String, icon_name: String, family: String, cb: Callable) -> Button:
	var b := Button.new()
	b.name = "Nav_" + key
	b.custom_minimum_size = Vector2(0, 48)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	V8.skin_button(b, family)
	b.text = ""
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10; h.offset_right = -14; h.offset_top = 4; h.offset_bottom = -6
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)

	var well := PanelContainer.new()
	well.custom_minimum_size = Vector2(32, 32)
	well.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var well_bg := Color("#7A4A10") if family == "gold" else (Color("#1D1418") if family == "danger" else Color("#34394E"))
	well.add_theme_stylebox_override("panel", RU.flat_box(well_bg, Color("#141520"), 6, Vector4(5, 5, 5, 5), 1))
	var icon_col := Color("#FFE9A8") if family == "gold" else (Color("#FFB0A0") if family == "danger" else RU.INK)
	if RU.normalize_sigil(icon_name) != "":
		well.add_child(RU.sigil_icon(icon_name, 19.0, icon_col, RU.GROOVE, 2.6))
	else:
		var ic := HW.icon(icon_name, 18)
		ic.modulate = icon_col
		well.add_child(ic)
	h.add_child(well)

	var lbl := S.label(RU.upper_tr(label_text), 16, Color("#3A240A") if family == "gold" else (Color("#FFF1E6") if family == "danger" else RU.CARVED), "head")
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0))
	h.add_child(lbl)

	b.pressed.connect(cb)
	_nav_btns[key] = b
	return b


## ST3: a small number badge on the Lütuf nav button's corner — the unspent Grace points (Penpot `badge8`
## plate, the same texture the rune slots use for stack counts). Hidden when there is nothing to spend.
func _attach_grace_badge() -> void:
	var b: Button = _nav_btns["grace"]
	_grace_badge = PanelContainer.new()
	_grace_badge.name = "GraceBadge"
	_grace_badge.add_theme_stylebox_override("panel", UISkin.box("badge8", Vector4(5, 5, 5, 5), Vector4(6, 2, 6, 2)))
	_grace_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grace_badge_lbl = S.label("0", 11, Color.WHITE, "bold")
	_grace_badge.add_child(_grace_badge_lbl)
	_grace_badge.anchor_left = 1.0
	_grace_badge.anchor_right = 1.0
	_grace_badge.offset_left = -42.0
	_grace_badge.offset_right = -12.0
	_grace_badge.offset_top = -4.0
	_grace_badge.offset_bottom = 14.0
	_grace_badge.visible = false
	b.add_child(_grace_badge)


func _saved_run():
	if not FileAccess.file_exists(SAVE_PATH):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return d if d is Dictionary and d.has("seed") and d.has("version") else null


func _start(resume: bool) -> void:
	var game_script = load(GAME_SCRIPT)
	if resume:
		var d = _saved_run()
		if d == null: return
		game_script.pending_load = preload("res://scripts/save_system.gd").ints(d)
	else:
		var old = _saved_run()
		if old != null and account != null:      # ST3: the replaced run's kills count once (it can no longer continue)
			preload("res://scripts/meta/progression.gd").settle_saved_blob(account, old, "replaced")
		game_script.menu_new_run = true
	get_tree().change_scene_to_file(GAME_SCENE)


func _sync_top_plaque() -> void:
	if account == null:
		return
	_plaque_krp.text = str(account.balance())
	_plaque_profile.text = RU.upper_tr(str(account.selected_profile().get("name", "")))
	# ST3: the player level badge + thin XP bar (the same engine numbers the account page and tree view show)
	var info: Dictionary = Prog.level_info(Prog.total_kills(account))
	_plaque_level.text = str(int(info.level))
	var frac := float(info.into) / float(maxi(1, int(info.need))) if int(info.need) > 0 else 1.0
	_plaque_xp.set("ratio", frac)
	var tip := ""
	if int(info.need) > 0:
		tip = T.t("st3_level_tip", {"n": int(info.level), "a": int(info.into), "b": int(info.need)})
	else:
		tip = T.t("st3_level_tip_max", {"n": int(info.level)})
	_plaque_level.tooltip_text = tip
	_plaque_xp.tooltip_text = tip
	# ST3: the Lütuf nav badge counts the unspent Grace points
	if _grace_badge != null:
		var pts := STree.grace_available(account)
		_grace_badge.visible = pts > 0
		_grace_badge_lbl.text = str(pts)


## ST3: ONE short level-up notice per menu session — `Prog.take_level_notice` consumes the pending level-ups, so a
## second menu open (or a second call) shows nothing. A single fading line under the top plaque for ~3.4 s;
## no popup, no modal, no repeat. Returns the number of announced levels (0 = nothing shown).
func _show_level_notice() -> int:
	if account == null:
		return 0
	var n := Prog.take_level_notice(account)
	if n <= 0:
		return 0
	if _notice_chip == null:
		_notice_chip = PanelContainer.new()
		_notice_chip.name = "LevelNotice"
		_notice_chip.add_theme_stylebox_override("panel", RU.flat_box(Color("#3A2E12"), RU.GOLD, 8, Vector4(14, 6, 14, 6), 1))
		_notice_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui_root.add_child(_notice_chip)
		_notice_lbl = S.label("", 15, RU.GOLD, "bold")
		_notice_chip.add_child(_notice_lbl)
	_notice_lbl.text = T.t("st3_level_notice", {"n": n, "p": n * int(Prog.rules().level.points_per_level)})
	_notice_chip.position = Vector2(RU.EDGE, RU.TOP + RU.BAR_H + 10.0)
	_notice_chip.reset_size()
	if _notice_tw != null and _notice_tw.is_valid():
		_notice_tw.kill()
	_notice_tw = _notice_chip.create_tween()
	Motion.open(_notice_chip)
	_notice_tw.tween_interval(3.4)
	_notice_tw.tween_callback(func(): Motion.close(_notice_chip))
	return n


func _show(which: String) -> void:
	page = which
	_sync_top_plaque()
	var is_home := which == "home"
	var is_acc := which == "account"
	var is_grace := which == "grace"
	var is_spec := which == "spec"

	_top_left_bar.visible = not (is_spec or is_grace)
	_back_btn.visible = false
	_nav_panel.visible = is_home or is_acc
	account_panel.visible = not is_home
	_account_frame.visible = is_acc
	_account_lintel.visible = is_acc
	_spec_view.visible = is_grace or is_spec

	if is_acc or is_home:
		_rebuild_account_body()
	if is_grace or is_spec:
		_spec_view.refresh()
		_spec_view.focus_half.call_deferred("spec" if is_spec else "grace")
	_fit()


func _fit() -> void:
	var vp := get_viewport_rect().size
	if vp.x < 100.0 or vp.y < 100.0:
		return
	# Exact kit_v1.py:3579 NavColumn (64, 196, 424, 708) & kit_v1.py:3658 AccountFrame (520, 76, 1376, 972) at 1920x1080
	var nav_w := clampf(424.0, 320.0, vp.x * 0.28)
	var nav_h := minf(708.0, vp.y - 110.0)
	var nav_x := clampf(64.0, 24.0, maxf(24.0, vp.x * 0.035))
	var nav_y := maxf(84.0, floorf((vp.y - nav_h) * 0.5 + 10.0))
	_nav_panel.position = Vector2(nav_x, nav_y)
	_nav_panel.size = Vector2(nav_w, nav_h)

	if page == "account":
		var ax := nav_x + nav_w + 32.0
		var ay := RU.PANEL_TOP
		var aw := maxf(520.0, vp.x - ax - RU.EDGE)
		var ah := maxf(400.0, vp.y - ay - RU.EDGE - 8.0)
		account_panel.position = Vector2(ax, ay)
		account_panel.size = Vector2(aw, ah)
		_account_frame.position = Vector2.ZERO
		_account_frame.size = Vector2(aw, ah)
		var lintel_child: Control = _account_lintel.get_child(0)
		var lw := minf(maxf(384.0, lintel_child.custom_minimum_size.x), aw - 40.0)
		lintel_child.size = Vector2(lw, 44.0)
		_account_lintel.position = Vector2(floorf(ax + (aw - lw) * 0.5), floorf(ay - 24.0))
	else:
		account_panel.position = Vector2.ZERO
		account_panel.size = vp
		pass


# ------------------------------------------------------------------ Account & Profile panel (summary_r8_5_hesap.png)

func _rebuild_account_body() -> void:
	for c in account_body.get_children():
		c.queue_free()
	_sync_top_plaque()

	# Row 1: Two columns — Left: KUTSAL RÜN PARÇASI | Right: İLERLEME (kit_v1.py:3667-3691)
	var top_cols := HBoxContainer.new()
	top_cols.add_theme_constant_override("separation", 32)
	account_body.add_child(top_cols)

	# Left: KRP Wallet
	var wal_v := VBoxContainer.new()
	wal_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wal_v.add_theme_constant_override("separation", 12)
	wal_v.add_child(RU.section_head(T.t("acc_hrp_title"), "", "sentinel", 16))
	var wal_h := HBoxContainer.new()
	wal_h.add_theme_constant_override("separation", 14)
	var med := Control.new()
	med.custom_minimum_size = Vector2(96, 96)
	med.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var mbg := RaritySlot.new()
	mbg.setup("legendary")
	mbg.size = Vector2(96, 96)
	mbg.position = Vector2.ZERO
	med.add_child(mbg)
	var mic := RU.tex_rect("rune/resource__icon__krp-64", Vector2(64, 64), true)
	mic.position = Vector2(16, 16)
	med.add_child(mic)
	wal_h.add_child(med)
	wal_h.add_child(RU.number_box(str(account.balance()), T.t("acc_balance"), "accent", Vector2(148, 86)))
	wal_h.add_child(RU.number_box(str(account.earned()), T.t("acc_earned"), "neutral", Vector2(148, 86)))
	wal_h.add_child(RU.number_box(str(account.spent()), T.t("acc_spent"), "muted", Vector2(148, 86)))
	wal_v.add_child(wal_h)
	top_cols.add_child(wal_v)

	# Right: İLERLEME (Specialization points + Grace Tree)
	var prog_v := VBoxContainer.new()
	prog_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prog_v.add_theme_constant_override("separation", 12)
	prog_v.add_child(RU.section_head(T.t("acc_progress"), "", "current", 16))

	# ST3: player level (real kills, +1 Grace point per level) and the HRP allocated in the Specialization tree
	var info: Dictionary = Prog.level_info(Prog.total_kills(account))
	var sp_row := HBoxContainer.new()
	sp_row.add_theme_constant_override("separation", 12)
	var sp_info := VBoxContainer.new()
	sp_info.custom_minimum_size.x = 138
	sp_info.add_theme_constant_override("separation", 0)
	sp_info.add_child(S.label(T.t("st3_level_row"), 14, RU.TEXT_DIM, "medium"))
	sp_info.add_child(S.label(str(int(info.level)), 26, RU.INK, "bold"))
	sp_row.add_child(sp_info)
	var xp_bar := RU.segmented_bar(float(info.into) / float(maxi(1, int(info.need))) if int(info.need) > 0 else 1.0, RU.GOLD, 10, Vector2(262, 18))
	xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sp_row.add_child(xp_bar)
	sp_row.add_child(S.label(T.t("st3_grace_points", {"n": STree.grace_available(account)}), 15, RU.GOLD, "bold"))
	prog_v.add_child(sp_row)

	var ids_sel: Array = STree.spec_ids(account.selected_profile())
	var gr_row := HBoxContainer.new()
	gr_row.add_theme_constant_override("separation", 12)
	var gr_info := VBoxContainer.new()
	gr_info.custom_minimum_size.x = 138
	gr_info.add_theme_constant_override("separation", 0)
	gr_info.add_child(S.label(T.t("acc_spec_short"), 14, RU.TEXT_DIM, "medium"))
	gr_info.add_child(S.label("%d / %d" % [STree.spec_used(ids_sel), STree.spec_budget(account)], 26, RU.INK, "bold"))
	gr_row.add_child(gr_info)
	var gr_bar := RU.segmented_bar(STree.grace_completion(account), RU.GOLD, 8, Vector2(262, 18))
	gr_bar.name = "SpecBar"
	gr_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# PASS (SegmentedBar defaults to IGNORE, which kills the tooltip) keeps the completion bar hoverable
	# inside the account ScrollContainer while unhandled drag/wheel events still reach the scroll area.
	gr_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	gr_bar.tooltip_text = T.t("st3_completion", {"n": roundi(STree.grace_completion(account) * 100.0)})
	gr_row.add_child(gr_bar)
	var go_tree := HW.btn(RU.upper_tr(T.t("acc_go_tree")), "btn", Vector2(210, 40), "", func(): _show("grace"))
	go_tree.add_theme_font_override("font", S.font("head"))
	go_tree.add_theme_font_size_override("font_size", 14)
	gr_row.add_child(go_tree)
	prog_v.add_child(gr_row)
	top_cols.add_child(prog_v)

	# Row 2: Two columns — Left: DENEYİM | Right: SON İŞLEMLER
	var mid_cols := HBoxContainer.new()
	mid_cols.add_theme_constant_override("separation", 32)
	account_body.add_child(mid_cols)

	var exp_v := VBoxContainer.new()
	exp_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_v.add_theme_constant_override("separation", 2)
	exp_v.add_child(RU.section_head(T.t("acc_stats"), "", "prism", 16))
	var stat_ids := ["families_used_in_combat", "bodies_used_in_combat", "cross_family_crafts", "camp_bosses_defeated", "maps_completed"]
	for i in stat_ids.size():
		var sid: String = stat_ids[i]
		var zp := PanelContainer.new()
		zp.custom_minimum_size.y = 36
		zp.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT if i % 2 == 0 else RU.FIELD_ALT, Color(0, 0, 0, 0), 4, Vector4(10, 5, 12, 5), 0))
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 10)
		rh.add_child(RU.sigil_icon(STAT_GLYPH.get(sid, "prism"), 20.0, RU.GOLD))
		var sl := S.label(T.t("stat_" + sid), 15, RU.INK, "medium")
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(sl)
		rh.add_child(S.label(str(account.stat(sid)), 16, RU.INK, "bold"))
		zp.add_child(rh)
		exp_v.add_child(zp)
	mid_cols.add_child(exp_v)

	var led_v := VBoxContainer.new()
	led_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	led_v.add_theme_constant_override("separation", 2)
	led_v.add_child(RU.section_head(T.t("acc_ledger"), "", "harvest", 16))
	var recents: Array = account.recent_ledger(5)
	for i in 5:
		var zp := PanelContainer.new()
		zp.custom_minimum_size.y = 36
		zp.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT if i % 2 == 0 else RU.FIELD_ALT, Color(0, 0, 0, 0), 4, Vector4(10, 5, 10, 5), 0))
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 10)
		if i < recents.size():
			var t_entry: Dictionary = recents[i]
			var earn: bool = str(t_entry.kind) == "earn"
			var src := str(t_entry.get("source", t_entry.get("purpose", "dev")))
			var tr_lbl := T.t("ledger_" + src)
			var disp := tr_lbl if tr_lbl != "ledger_" + src else src
			rh.add_child(S.label("→" if earn else "←", 15, RU.GOOD if earn else RU.BAD, "bold"))
			var ll := S.label(disp, 15, RU.INK, "medium")
			ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ll.clip_text = true
			ll.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			rh.add_child(ll)
			rh.add_child(S.label(("+%d" if earn else "−%d") % int(t_entry.amount), 16, RU.GOOD if earn else RU.BAD, "bold"))
			rh.add_child(RU.tex_rect("rune/resource__icon__krp-24", Vector2(20, 20)))
		else:
			var empty_l := S.label(" ", 14, RU.TEXT_MUTED)
			rh.add_child(empty_l)
		zp.add_child(rh)
		led_v.add_child(zp)
	mid_cols.add_child(led_v)

	# Row 3: PROFİLLER (3×2 grid, exact 188px height, summary_r8_5_hesap.png)
	var profs: Array = account.profiles()
	var max_p: int = int(Account.rules().profiles.max)
	account_body.add_child(RU.section_head(T.t("acc_profiles"), "%d / %d" % [profs.size(), max_p], "marker", 16))
	var pgrid := GridContainer.new()
	pgrid.columns = 3
	pgrid.add_theme_constant_override("h_separation", 16)
	pgrid.add_theme_constant_override("v_separation", 14)
	account_body.add_child(pgrid)
	for i in max_p:
		if i < profs.size():
			pgrid.add_child(_profile_card(profs[i]))
		else:
			pgrid.add_child(_empty_profile_card())


func _profile_card(p: Dictionary) -> Control:
	var pid := str(p.id)
	var selected: bool = pid == str(account.data.selected_profile_id)
	var renaming: bool = pid == _renaming_profile_id
	var used_pts := STree.spec_used(STree.spec_ids(p))
	var cap_pts: int = STree.spec_budget(account)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(280, 184)
	var border_col := RU.GOLD if selected else Color("#40465E")
	card.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD, border_col, 12, Vector4(16, 14, 16, 14), 2 if selected else 1))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	# Header: chamfered profile socket with crisp vector profile glyph + editable name field
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var av := PanelContainer.new()
	av.custom_minimum_size = Vector2(52, 52)
	av.add_theme_stylebox_override("panel", RU.flat_box(RU.WELL, RU.GOLD if selected else Color("#4C526B"), 10, Vector4(10, 10, 10, 10), 2))
	av.add_child(RU.sigil_icon("profile", 26.0, RU.GOLD if selected else RU.INK, RU.GROOVE, 2.5))
	head.add_child(av)

	var name_edit := LineEdit.new()
	name_edit.text = str(p.name)
	name_edit.max_length = 24
	name_edit.editable = renaming
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_edit.custom_minimum_size.y = 40
	name_edit.add_theme_font_override("font", S.font("bold"))
	name_edit.add_theme_font_size_override("font_size", 16)
	name_edit.add_theme_color_override("font_color", RU.INK)
	name_edit.add_theme_color_override("font_uneditable_color", RU.INK)
	name_edit.add_theme_stylebox_override("normal", RU.flat_box(RU.WELL, RU.RUNE if renaming else Color("#2F3348"), 8, Vector4(12, 4, 12, 4), 2 if renaming else 1))
	name_edit.add_theme_stylebox_override("read_only", RU.flat_box(RU.WELL, Color("#2F3348"), 8, Vector4(12, 4, 12, 4), 1))
	name_edit.text_submitted.connect(func(txt):
		_renaming_profile_id = ""
		account.rename_profile(pid, txt)
		_rebuild_account_body())
	head.add_child(name_edit)
	if renaming:
		name_edit.call_deferred("grab_focus")
	v.add_child(head)

	# Specialization progress row
	var prog := HBoxContainer.new()
	prog.add_theme_constant_override("separation", 10)
	prog.add_child(S.label(T.t("acc_spec_short"), 14, RU.TEXT_DIM, "medium"))
	var bar := RU.segmented_bar(float(used_pts) / float(maxi(1, cap_pts)), RU.GOLD, 8, Vector2(100, 14))
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prog.add_child(bar)
	prog.add_child(S.label("%d / %d" % [used_pts, cap_pts], 14, RU.INK, "bold"))
	v.add_child(prog)

	# Action row: SEÇİLİ/SEÇ + Open Spec Web (gate) + Rename/Confirm (pen/check) + Delete (trash) — all crisp vector glyphs!
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 8)
	var sel_txt := RU.upper_tr(T.t("acc_selected")) if selected else RU.upper_tr(T.t("acc_select"))
	var sel := HW.btn(sel_txt, "btn_gold" if selected else "btn", Vector2(128, 40), "", func():
		if not selected:
			account.select_profile(pid)
			_rebuild_account_body())
	sel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sel.add_theme_font_override("font", S.font("head"))
	sel.add_theme_font_size_override("font_size", 14)
	if selected:
		var ck := RU.sigil_icon("check", 18.0, Color("#3A240A"), Color("#FFE9A8", 0.5), 3.0)
		ck.position = Vector2(14, 10)
		sel.add_child(ck)
	acts.add_child(sel)

	var web_btn := RU.glyph_button("gate", "stone", Vector2(44, 40), func():
		account.select_profile(pid)
		_show("spec"), T.t("mm_spec"))
	acts.add_child(web_btn)

	var ren_btn := RU.glyph_button("check" if renaming else "pen", "gold" if renaming else "stone", Vector2(44, 40), func():
		if renaming:
			_renaming_profile_id = ""
			account.rename_profile(pid, name_edit.text)
		else:
			_renaming_profile_id = pid
		_rebuild_account_body(), T.t("acc_rename"))
	acts.add_child(ren_btn)

	var del_btn := RU.glyph_button("trash", "danger", Vector2(44, 40), func():
		account.delete_profile(pid)
		_rebuild_account_body(), T.t("acc_delete"))
	del_btn.disabled = account.profiles().size() <= 1
	acts.add_child(del_btn)
	v.add_child(acts)
	return card


func _empty_profile_card() -> Control:
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(280, 184)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", RU.flat_box(Color("#1A1D2B"), Color("#343952"), 12, Vector4(12, 12, 12, 12), 1))
	btn.add_theme_stylebox_override("hover", RU.flat_box(Color("#222638"), RU.RUNE, 12, Vector4(12, 12, 12, 12), 1))
	btn.add_theme_stylebox_override("pressed", RU.flat_box(Color("#1D2030"), RU.GOLD, 12, Vector4(12, 12, 12, 12), 1))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(v)
	var plus_wrap := HBoxContainer.new()
	plus_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	plus_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plus_box := PanelContainer.new()
	plus_box.custom_minimum_size = Vector2(54, 54)
	plus_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plus_box.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD, Color("#4D536B"), 12, Vector4(12, 12, 12, 12), 2))
	plus_box.add_child(RU.sigil_icon("plus", 26.0, RU.RUNE, RU.GROOVE, 3.0))
	plus_wrap.add_child(plus_box)
	v.add_child(plus_wrap)
	var lbl := S.label(RU.upper_tr(T.t("acc_new_profile")), 15, RU.INK, "head")
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(lbl)
	btn.pressed.connect(func():
		account.create_profile()
		_rebuild_account_body())
	return btn


# ------------------------------------------------------------------ Public helpers (preserved for tests & views)

func effect_label(id: String) -> String:
	var l: Array = TT.lines("grace", id)
	return str(l[0]) if not l.is_empty() else TT.name_of(id)


func _rune_name(rid: String) -> String:
	if _locale_runes.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/locale/%s.json" % T.lang))
		_locale_runes = d.get("runes", {}) if d is Dictionary else {}
	return str(_locale_runes.get(rid, {}).get("name", rid))


func grace_frontier() -> Array:
	var out: Array = []
	for n in STree.nodes("grace"):
		if STree.grace_state(account, str(n.id)).state == "available":
			out.append(str(n.id))
	return out


func spec_name(id: String) -> String:
	return TT.name_of(id)
