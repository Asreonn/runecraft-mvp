extends Control
## Rune Language (Rün Dili) Run-End screen (summary_r8_7_kosu_sonu.png):
## - Centered 760px panel over the live undimmed world (no ColorRect scrim — user rule & test_meta_run_end)
## - Overlapping crimson defeat / gold victory title banner (meta__title-banner__defeat / victory)
## - Map · Wave pill, large KUTSAL RÜN PARÇASI breakdown with glowing KRP medallion,
##   YENİLEN KAMP BOSSLARI octagonal camp medallions with check badges,
##   DENEYİM before -> after rows with new-step badge, and ANA MENÜ / YENİ KOŞU / TEKRAR OYNA actions.

const Motion := preload("res://ui/ui_motion.gd")
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const UISkin := preload("res://ui/skin.gd")
const RU := preload("res://ui/rune_ui.gd")
const Parts := preload("res://ui/hudv3_parts.gd")
const HW := preload("res://ui/hud_widgets.gd")
const T := preload("res://ui/i18n.gd")
const RaritySlot := preload("res://ui/rarity_slot.gd")

const STAT_GLYPH := {
	"families_used_in_combat": "prism",
	"bodies_used_in_combat": "sentinel",
	"cross_family_crafts": "current",
	"camp_bosses_defeated": "rune/resource__icon__enemy",
	"maps_completed": "rune/resource__icon__wave",
}

var game
var panel: PanelContainer
var body: VBoxContainer
var _banner_holder: Control
var shown := false


func setup(g) -> void:
	game = g
	name = "RunEnd"
	theme = game.hud.root.theme
	mouse_filter = Control.MOUSE_FILTER_IGNORE      # world stays visible and undimmed
	visible = false

	panel = PanelContainer.new()
	panel.name = "RunEndPanel"
	panel.add_theme_stylebox_override("panel", Parts.body_like(UISkin.box("hud8_meta_panel", Vector4(30, 30, 30, 38), Vector4(24, Parts.TITLE_CONTENT_TOP, 24, 36))))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	preload("res://ui/hudv3_parts.gd").dress(panel)   # HUD v3 modal: rune channel, corner keystones, side pips

	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	panel.add_child(body)

	_banner_holder = Control.new()
	_banner_holder.name = "TitleBannerHolder"
	_banner_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner_holder)


func show_end(victory := false) -> void:
	if shown:
		return
	shown = true
	visible = true
	# Clear ALL competing HUD panels & top plaques so Run End commands exclusive focus over the undimmed world (summary_r8_7)
	if game != null and game.hud != null:
		var h = game.hud
		h.set_panel_collapsed(true, false, false)
		for ctrl in [h.next_row, h.next_mix, h.damage_panel, h.tower_card, h.right_panel, h.menu_button, h.toast, h.banner]:
			if is_instance_valid(ctrl): ctrl.visible = false
		for tk in h.tabs:
			if is_instance_valid(h.tabs[tk]): h.tabs[tk].visible = false
		if is_instance_valid(h.root):
			for nm in ["ResourcesPlaqueV8", "WavePlaque", "WaveMedallion", "RunMetaPlaque", "TopKeys", "BossBanner", "DamageKey"]:
				var n = h.root.get_node_or_null(nm)
				if n != null: n.visible = false
	_build(victory)
	_layout()
	Motion.open(self)
	_layout.call_deferred()


func _build(victory := false) -> void:
	for c in body.get_children():
		c.queue_free()
	for c in _banner_holder.get_children():
		c.queue_free()

	var sum: Dictionary = game.meta.run_summary() if game.meta != null else {
		"hrp": 0, "hrp_boss": 0, "hrp_poi": 0, "bosses": 0, "boss_camps": [],
		"maps": int(game.campaign.run.map_index), "wave": int(game.wave), "exp_deltas": []}

	var banner_title := T.t("tut_complete" if game.is_tutorial() else "run_end_victory") if victory else T.t("castle_fell")
	_banner_holder.add_child(RU.title_banner(banner_title, "victory" if victory else "defeat", 520.0, RU.BANNER_H))

	# Map · Wave centered carved pill (340×44, kit_v1.py:4084)
	var pill_wrap := HBoxContainer.new()
	pill_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	var wave_pill := PanelContainer.new()
	wave_pill.custom_minimum_size = Vector2(340, 44)
	wave_pill.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT, Color("#141520"), 10, Vector4(16, 6, 16, 6), 2))
	var wh := HBoxContainer.new()
	wh.alignment = BoxContainer.ALIGNMENT_CENTER
	wh.add_theme_constant_override("separation", 10)
	wh.add_child(RU.tex_rect("rune/resource__icon__wave", Vector2(22, 22)))
	var wlbl := S.label(RU.upper_tr(T.t("campaign_plaque", {"map": int(sum.maps), "wave": int(sum.wave)})), 17, RU.INK, "head")
	wh.add_child(wlbl)
	wave_pill.add_child(wh)
	pill_wrap.add_child(wave_pill)
	body.add_child(pill_wrap)
	if game.is_tutorial():
		_add_buttons(false)
		return
	if preload("res://scripts/run_v3.gd").active(game):
		_v3_faith_section()
		_add_buttons(true)
		return

	# Section 1: KUTSAL RÜN PARÇASI
	body.add_child(RU.section_head(T.t("acc_hrp_title"), "", "sentinel", 16))
	var krp_row := HBoxContainer.new()
	krp_row.add_theme_constant_override("separation", 20)

	# Left: 112×112 KRP medallion + "+N bu koşu" (kit_v1.py:4089-4091)
	var left_krp := HBoxContainer.new()
	left_krp.custom_minimum_size = Vector2(236, 112)
	left_krp.add_theme_constant_override("separation", 16)
	var med := Control.new()
	med.custom_minimum_size = Vector2(112, 112)
	med.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var mbg := RaritySlot.new()
	mbg.setup("legendary")
	mbg.size = Vector2(112, 112)
	mbg.position = Vector2.ZERO
	med.add_child(mbg)
	var mic := RU.tex_rect("rune/resource__icon__krp-64", Vector2(72, 72), true)
	mic.position = Vector2(20, 20)
	med.add_child(mic)
	left_krp.add_child(med)

	var delta_v := VBoxContainer.new()
	delta_v.alignment = BoxContainer.ALIGNMENT_CENTER
	delta_v.add_theme_constant_override("separation", 2)
	delta_v.add_child(S.label("+%d" % int(sum.hrp), 30, RU.GOLD_HI, "bold"))
	delta_v.add_child(S.label(T.t("run_end_this_run"), 15, RU.TEXT_DIM, "medium"))
	left_krp.add_child(delta_v)
	krp_row.add_child(left_krp)

	# Right: breakdown zebra table + spendable total
	var right_krp := VBoxContainer.new()
	right_krp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_krp.add_theme_constant_override("separation", 4)
	var boss_label := "%s ×%d" % [T.t("ledger_camp_boss"), int(sum.bosses)] if int(sum.bosses) > 0 else T.t("ledger_camp_boss")
	right_krp.add_child(_breakdown_row(0, "rune/resource__icon__enemy", boss_label, "+%d" % int(sum.hrp_boss), RU.GOOD if int(sum.hrp_boss) > 0 else RU.TEXT_MUTED))
	right_krp.add_child(_breakdown_row(1, "rune/resource__icon__relic", T.t("run_end_structures"), "+%d" % int(sum.hrp_poi), RU.GOOD if int(sum.hrp_poi) > 0 else RU.TEXT_MUTED))
	var div := ColorRect.new()
	div.color = Color("#4A4655", 0.85)
	div.custom_minimum_size = Vector2(0, 2)
	right_krp.add_child(div)
	var bal: int = int(game.account.balance()) if game.account != null else 0
	var bal_row := HBoxContainer.new()
	bal_row.custom_minimum_size.y = 32
	bal_row.add_theme_constant_override("separation", 8)
	var bl := S.label(T.t("acc_balance"), 15, RU.TEXT_DIM, "medium")
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bal_row.add_child(bl)
	bal_row.add_child(RU.tex_rect("rune/resource__icon__krp-24", Vector2(22, 22)))
	var bv := S.label(str(bal), 18, RU.INK, "bold")
	bv.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bal_row.add_child(bv)
	right_krp.add_child(bal_row)
	krp_row.add_child(right_krp)
	body.add_child(krp_row)

	# Section 2: YENİLEN KAMP BOSSLARI (72×72 octagons, 24px gap, kit_v1.py:4106-4116)
	var boss_camps: Array = sum.get("boss_camps", [])
	body.add_child(RU.section_head(T.t("run_end_bosses_sec"), str(int(sum.bosses)), "bell", 16))
	var camps_row := HBoxContainer.new()
	camps_row.add_theme_constant_override("separation", 24)
	var camp_ids: Array = []
	for cid in boss_camps:
		camp_ids.append(int(cid))
	var show_total := maxi(3, camp_ids.size())
	var next_unbeaten := 1
	while camp_ids.size() < show_total:
		while next_unbeaten in camp_ids:
			next_unbeaten += 1
		camp_ids.append(-next_unbeaten)
		next_unbeaten += 1
	for cval in camp_ids.slice(0, 6):
		var done: bool = cval > 0
		var cnum := absi(cval)
		var card_v := VBoxContainer.new()
		card_v.alignment = BoxContainer.ALIGNMENT_CENTER
		card_v.add_theme_constant_override("separation", 6)
		var badge := Control.new()
		badge.custom_minimum_size = Vector2(72, 72)
		var sbg := RaritySlot.new()
		sbg.name = "CampBadgeFrame"
		sbg.setup("epic" if done else "common", not done)
		sbg.size = Vector2(72, 72)
		sbg.position = Vector2.ZERO
		badge.add_child(sbg)
		var eic := RU.tex_rect("rune/resource__icon__enemy", Vector2(36, 36), true)
		eic.position = Vector2(18, 18)
		eic.modulate = Color("#D08CFF") if done else Color("#6E6974")
		badge.add_child(eic)
		if done:
			var chk := PanelContainer.new()
			chk.position = Vector2(46, 46)
			chk.size = Vector2(26, 26)
			chk.add_theme_stylebox_override("panel", RU.flat_box(Color("#DCE0EC"), Color("#141520"), 6, Vector4(4, 4, 4, 4), 1))
			chk.add_child(RU.sigil_icon("check", 16.0, RU.CARVED, Color(1, 1, 1, 0.5), 3.0))
			badge.add_child(chk)
		card_v.add_child(badge)
		var cname := S.label(RU.upper_tr(T.t("run_end_camp_n", {"n": cnum})), 12, RU.INK if done else RU.TEXT_MUTED, "head")
		cname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card_v.add_child(cname)
		camps_row.add_child(card_v)
	body.add_child(camps_row)

	# Section 3: DENEYİM (before -> after + glowing cyan tree sprout badge on new step, kit_v1.py:4119-4131)
	var deltas: Array = sum.get("exp_deltas", [])
	var shown_deltas: Array = deltas.filter(func(d): return int(d.after) > int(d.before))
	for d in deltas:
		if shown_deltas.size() >= 3:
			break
		if not shown_deltas.has(d):
			shown_deltas.append(d)
	shown_deltas = shown_deltas.slice(0, 4)
	body.add_child(RU.section_head(T.t("acc_stats"), "", "prism", 16))
	var exp_box := VBoxContainer.new()
	exp_box.add_theme_constant_override("separation", 2)
	# ST3: this run's real kills became player-level XP (settled once; +1 Grace point per level)
	var st: Dictionary = game.last_settlement if game.get("last_settlement") is Dictionary else {}
	if not st.is_empty():
		var lp := PanelContainer.new()
		lp.custom_minimum_size.y = 38
		lp.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT, Color(0, 0, 0, 0), 4, Vector4(10, 6, 10, 6), 0))
		var lh := HBoxContainer.new()
		lh.add_theme_constant_override("separation", 10)
		lh.add_child(RU.sigil_icon("tree", 20.0, RU.GOLD))
		var ll := S.label(T.t("st3_level_row"), 15, RU.INK, "medium")
		ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lh.add_child(ll)
		lh.add_child(S.label(T.t("st3_xp_gain", {"n": int(st.get("credited", 0)), "p": int(st.get("levels_gained", 0))}), 13, RU.TEXT_MUTED, "medium"))
		lh.add_child(S.label(str(int(st.before.level)), 16, RU.TEXT_MUTED, "bold"))
		lh.add_child(S.label("→", 15, Color("#7A8298"), "bold"))
		lh.add_child(S.label(str(int(st.after.level)), 16, RU.GOOD if int(st.levels_gained) > 0 else RU.INK, "bold"))
		lp.add_child(lh)
		exp_box.add_child(lp)
	for i in shown_deltas.size():
		var d: Dictionary = shown_deltas[i]
		var stat_id := str(d.stat)
		var before := int(d.before)
		var after := int(d.after)
		var grew := after > before
		var zp := PanelContainer.new()
		zp.custom_minimum_size.y = 38
		zp.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT if i % 2 == 0 else RU.FIELD_ALT, Color(0, 0, 0, 0), 4, Vector4(10, 6, 10, 6), 0))
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 10)
		var gic := RU.sigil_icon(STAT_GLYPH.get(stat_id, "prism"), 20.0, RU.GOLD)
		rh.add_child(gic)
		var sl := S.label(T.t("stat_" + stat_id), 15, RU.INK, "medium")
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(sl)
		rh.add_child(S.label(str(before), 16, RU.TEXT_MUTED, "bold"))
		rh.add_child(S.label("→", 15, Color("#7A8298"), "bold"))
		rh.add_child(S.label(str(after), 16, RU.GOOD if grew else RU.INK, "bold"))
		var sprout := PanelContainer.new()
		sprout.custom_minimum_size = Vector2(26, 26)
		sprout.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if grew:
			sprout.add_theme_stylebox_override("panel", RU.flat_box(Color("#1E2A3A"), Color("#141520"), 6, Vector4(3, 3, 3, 3), 1))
			sprout.add_child(RU.sigil_icon("tree", 18.0, RU.RUNE, RU.GROOVE, 2.6))
		else:
			sprout.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		rh.add_child(sprout)
		zp.add_child(rh)
		exp_box.add_child(zp)
	body.add_child(exp_box)

	var belt: Array = game.artifacts.belt_ids()
	if not belt.is_empty():
		body.add_child(RU.section_head(T.t("v8_artifacts"), str(belt.size()), "harvest", 16))
		body.add_child(preload("res://ui/hud_armory.gd").belt_summary(game.hud, belt))

	_add_buttons(true)

func _add_buttons(replay: bool) -> void:
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	var b_menu := HW.btn(T.t("mm_main_menu"), "btn", Vector2(168, 44), "", func(): game.end_run("menu"))
	var b_new := HW.btn(T.t("mm_new_run"), "btn", Vector2(168, 44), "", func(): game.end_run("new"))
	var b_replay := HW.btn(T.t("run_end_replay"), "btn_gold", Vector2(168, 44), "", func(): game.end_run("replay"))
	for b in [b_menu, b_new, b_replay]:
		b.add_theme_font_override("font", S.font("head"))
		b.add_theme_font_size_override("font_size", 14)
	buttons.add_child(b_menu)
	buttons.add_child(b_new)
	if replay: buttons.add_child(b_replay)
	else: b_replay.free()
	body.add_child(buttons)


func _breakdown_row(idx: int, icon_key: String, label_text: String, val_text: String, val_col: Color) -> Control:
	var zp := PanelContainer.new()
	zp.custom_minimum_size.y = 36
	zp.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT if idx % 2 == 0 else RU.FIELD_ALT, Color(0, 0, 0, 0), 4, Vector4(10, 5, 10, 5), 0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(RU.tex_rect(icon_key, Vector2(20, 20)))
	var l := S.label(label_text, 15, RU.INK, "medium")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(S.label(val_text, 16, val_col, "bold"))
	zp.add_child(h)
	return zp


func _layout() -> void:
	if panel == null or game == null or game.hud == null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = game.hud.ui_rect().size
	panel.size = Vector2.ZERO
	panel.reset_size()
	var want := panel.get_combined_minimum_size()
	var w := minf(maxf(want.x, 760.0), size.x - 48.0)
	var h := minf(want.y, size.y - 110.0)
	panel.size = Vector2(w, h)
	panel.position = Vector2(floorf((size.x - w) * 0.5), floorf((size.y - h) * 0.5 + 10.0))
	if _banner_holder != null and _banner_holder.get_child_count() > 0:
		var b: Control = _banner_holder.get_child(0)
		var bw := minf(b.custom_minimum_size.x, w - 40.0)   # the title hugs its text, inside the top channel's gap
		b.size = Vector2(bw, RU.BANNER_H)
		_banner_holder.position = Vector2(floorf(panel.position.x + (w - bw) * 0.5), panel.position.y + Parts.TITLE_INSET)
		preload("res://ui/hudv3_parts.gd").set_title_gap(panel, bw + 16.0)


## Run v3 (K4): the faith this run earned, the faith level and the open mechanic rights (spent in the faith tree).
func _v3_faith_section() -> void:
	var RunV3 := preload("res://scripts/run_v3.gd")
	var f: Dictionary = RunV3.faith_store(game.account)
	body.add_child(RU.section_head(T.t("v3_end_faith"), "", "sentinel", 16))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	var run_faith := roundi(float(game.v3_state().get("faith_run", 0.0)))
	row.add_child(S.label("+%d" % run_faith, 34, RU.GOLD, "head"))
	row.add_child(S.label(T.t("ft_level", {"n": RunV3.faith_level(float(f.get("total", 0.0)))}), 20, RU.INK, "head"))
	row.add_child(S.label(T.t("ft_rights", {"n": RunV3.mechanic_rights(game.account)}), 18, RU.INK))
	body.add_child(row)
