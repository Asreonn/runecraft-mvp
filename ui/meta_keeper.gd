extends Control
## Meta keeper (user 9 Dec 2026: "make the menu's top bar like the in-game level indicator, keep it fixed; in the game
## only mana and stones come in"). The in-game HUD v3 keeper — the level medallion (a chamfered square since 11 Dec) with the XP trace along its
## rim over a granite band with two wells — at the same pixels on every meta screen (main menu, account, faith tree).
## Menu wells: faith (mechanic rights at the right end, like the mana rate in a run) and the profile name. In a run the
## same band holds mana and stones (ui/hud_status.gd + ui/hud_run_meta.gd). View only; reads the account.

const V3 := preload("res://ui/hudv3_parts.gd")
const Kit := preload("res://ui/f2d.gd")
const Parts := preload("res://ui/f2d_controls.gd")
const RU := preload("res://ui/rune_ui.gd")
const T := preload("res://ui/i18n.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const Slots := preload("res://scripts/meta/slots.gd")

const BAND := Rect2(24, V3.BAND_Y, 328, V3.BAND_H)   # 11 Dec: the level square sits inside the band

var account
var medal: Control
var xp: Control
var level_lbl: Label
var faith_lbl: Label
var rights_lbl: Label
var profile_lbl: Label


func setup(acc) -> void:
	account = acc
	name = "MetaKeeper"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(BAND.end.x, BAND.end.y)
	var band := V3.band("MetaKeeperBand", BAND)
	add_child(band)
	var faith_well := V3.well(Rect2(96, 12, 220, 24))
	faith_well.name = "FaithWell"
	faith_well.mouse_filter = Control.MOUSE_FILTER_STOP
	band.add_child(faith_well)
	var prof_well := V3.well(Rect2(96, 40, 220, 24))
	prof_well.name = "ProfileWell"
	prof_well.mouse_filter = Control.MOUSE_FILTER_STOP
	band.add_child(prof_well)
	var gold := Color("#F2C14E")
	var f_icon := Parts.picture(Kit.icon_tight("ui", "faith", gold, 1), Vector2(18, 18))
	f_icon.position = Vector2(6, 3)
	faith_well.add_child(f_icon)
	faith_lbl = Parts.label("0", "counter", "color.text.number")
	faith_lbl.name = "MetaFaith"
	faith_lbl.position = Vector2(28, 0)
	faith_lbl.size = Vector2(120, 24)
	faith_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	faith_lbl.add_theme_font_size_override("font_size", 16)
	faith_lbl.add_theme_color_override("font_color", gold)
	faith_well.add_child(faith_lbl)
	var cyan := Color("#7FE3F0")
	var g_icon := Parts.picture(Kit.icon_tight("ui", "gem", cyan, 1), Vector2(16, 16))
	g_icon.name = "RightsIcon"
	g_icon.position = Vector2(170, 4)
	faith_well.add_child(g_icon)
	rights_lbl = Parts.label("0", "counter", "color.text.number")
	rights_lbl.name = "MetaRights"
	rights_lbl.position = Vector2(188, 0)
	rights_lbl.size = Vector2(26, 24)
	rights_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rights_lbl.add_theme_font_size_override("font_size", 15)
	rights_lbl.add_theme_color_override("font_color", cyan)
	faith_well.add_child(rights_lbl)
	var p_icon: Control = RU.sigil_icon("profile", 18.0, Color("#D9D2C0"), RU.GROOVE, 2.2)
	p_icon.position = Vector2(6, 3)
	prof_well.add_child(p_icon)
	profile_lbl = Parts.label("", "counter", "color.text.primary")
	profile_lbl.name = "MetaProfile"
	profile_lbl.position = Vector2(28, 0)
	profile_lbl.size = Vector2(186, 24)
	profile_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	profile_lbl.clip_text = true
	profile_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	profile_lbl.add_theme_font_size_override("font_size", 15)
	prof_well.add_child(profile_lbl)

	var spec: Dictionary = V3.MEDALLION.medallion_level
	var side := float(spec.r) * 2.0 + 8.0
	medal = Control.new()
	medal.name = "MetaLevel"
	medal.position = Vector2(68, V3.CY) - Vector2(side, side) * 0.5
	medal.size = Vector2(side, side)
	medal.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(medal)
	medal.add_child(V3.medallion("medallion_level", Vector2(side, side) * 0.5))
	xp = V3.PolyProgress.new(spec, Color("#FBF3D8"))
	medal.add_child(xp)
	level_lbl = Parts.label("0", "batch_d.type.level", "color.text.number")
	level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	level_lbl.add_theme_font_size_override("font_size", 28)
	level_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	medal.add_child(level_lbl)
	refresh()


func set_account(acc) -> void:
	account = acc
	refresh()


func refresh() -> void:
	if account == null:
		return
	var f: Dictionary = RunV3.faith_store(account)
	var total := float(f.get("total", 0.0))
	var lv := RunV3.faith_level(total)
	var lo := RunV3.faith_threshold(lv)
	var hi := RunV3.faith_threshold(lv + 1)
	var into := int(total - lo)
	var need := maxi(1, int(hi - lo))
	level_lbl.text = str(lv)
	xp.set_progress(clampf(float(into) / float(need), 0.0, 1.0))
	var rights := RunV3.mechanic_rights(account)
	faith_lbl.text = RU.fmt_int(floori(float(f.get("faith", 0.0))))
	rights_lbl.text = str(rights)
	var tip := T.t("run_faith_tip", {"lv": lv, "into": into, "need": need, "faith": floori(float(f.get("faith", 0.0))), "rights": rights})
	medal.tooltip_text = tip
	faith_lbl.get_parent().tooltip_text = tip
	var slot := Slots.find(Slots.selected())
	profile_lbl.text = str(slot.get("name", ""))
	profile_lbl.get_parent().tooltip_text = T.t("mm_account")
