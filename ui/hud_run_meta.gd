extends RefCounted

const AudioDirector := preload("res://scripts/audio/audio_director.gd")
## Run progress strip + centre-screen gain beat (user 2026-11-24: "oyunda kazandığımız XP'yi run sırasında görebilelim
## ya da HRP daha belirgin olsun; bir şey kazandık mı, seviye atladık mı — belki ekranın ortasında bir animasyon").
## Under the top-left resources plaque: player level badge + XP bar including this run's not-yet-settled kills
## (projected; the account credits them when the run ends, scripts/meta/progression.gd) + this run's HRP.
## A projected level-up or a new HRP grant plays one short centre beat. View only; reads the account and the run.

const RU := preload("res://ui/rune_ui.gd")
const Kit := preload("res://ui/f2d.gd")
const Parts := preload("res://ui/f2d_controls.gd")
const Meter := preload("res://ui/f2d_meter.gd")
const T := preload("res://ui/i18n.gd")
const Prog := preload("res://scripts/meta/progression.gd")

const POLL_S := 0.25
const BEAT_S := 2.2

var hud
var plaque: Control
var level_lbl: Label
var xp_bar: Control
var xp_lbl: Label
var hrp_lbl: Label
var hrp_icon: Control
var beat: PanelContainer
var beat_title: Label
var beat_sub: Label
var _t := 0.0
var _shown_level := -1
var _shown_hrp := -1
var _queue: Array = []
var _beat_left := 0.0


func _init(h) -> void:
	hud = h


func build() -> void:
	## HUD v3: the level lives in the keeper's level medallion (a chamfered square since 11 Dec); XP fills along its own border (kept fill + this
	## run's projected gain as a ghost). The HRP gain sits in the stones well of the keeper band.
	var V3 := preload("res://ui/hudv3_parts.gd")
	var spec: Dictionary = V3.MEDALLION.medallion_level
	var centre := Vector2(68, V3.CY)
	plaque = Control.new()
	plaque.name = "RunMetaPlaque"
	var side := float(spec.r) * 2.0 + 8.0
	plaque.position = centre - Vector2(side, side) * 0.5
	plaque.size = Vector2(side, side)
	plaque.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.root.add_child(plaque)
	var face := V3.medallion("medallion_level", Vector2(side, side) * 0.5)
	plaque.add_child(face)
	xp_bar = V3.PolyProgress.new(spec, Color("#FBF3D8"))
	plaque.add_child(xp_bar)
	level_lbl = Parts.label("1", "batch_d.type.level", "color.text.number")
	level_lbl.name = "RunLevel"
	level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	level_lbl.add_theme_font_size_override("font_size", 28)
	level_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plaque.add_child(level_lbl)
	xp_lbl = Parts.label("", "batch_d.type.xp_label", "color.text.number")
	xp_lbl.name = "RunXp"
	xp_lbl.visible = false
	plaque.add_child(xp_lbl)
	var well: Control = hud.status.stone_well if hud.get("status") != null and hud.status.stone_well != null else plaque
	var krp := RU.tex_rect("rune/resource__icon__krp-24", Vector2(18, 18))
	krp.position = Vector2(well.size.x - 58, 3)
	hrp_icon = krp
	well.add_child(krp)
	hrp_lbl = Parts.label("+0", "caption", "color.text.number")
	hrp_lbl.name = "RunHrp"
	hrp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hrp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hrp_lbl.position = Vector2(well.size.x - 42, 0)
	hrp_lbl.size = Vector2(34, 24)
	hrp_lbl.add_theme_font_size_override("font_size", 14)
	well.add_child(hrp_lbl)

	beat = PanelContainer.new()
	beat.name = "GainBeat"
	beat.add_theme_stylebox_override("panel", Kit.box("tooltip.rich"))
	beat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beat.visible = false
	hud.root.add_child(beat)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beat.add_child(v)
	beat_title = Parts.label("", "panel_title", "color.text.number")
	beat_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(beat_title)
	beat_sub = Parts.label("", "secondary", "color.text.primary")
	beat_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(beat_sub)
	refresh(true)


## Projected progress: account XP + this run's kills not yet credited. {} when there is no account (dev maps).
func progress() -> Dictionary:
	var g = hud.game
	if g == null or g.get("account") == null or g.get("campaign") == null or bool(g.get("dev_map")) or g.is_tutorial():
		return {}
	var acc = g.account
	if preload("res://scripts/run_v3.gd").active(g):
		return _faith_progress(acc)
	var rid := str(g.campaign.run.get("run_id", ""))
	var kills := int(g.campaign.run.get("kills", 0))
	var credited := 0
	var runs = acc.data.get("progress", {}).get("runs", {}) if acc.data.get("progress") is Dictionary else {}
	if runs is Dictionary and rid != "":
		credited = int(runs.get(rid, {}).get("kills", 0))
	var pending := maxi(0, kills - credited) * int(Prog.rules().level.xp_per_kill)
	var accounted: int = Prog.total_kills(acc)
	var info: Dictionary = Prog.level_info(accounted + pending)
	var hrp := 0
	if g.get("meta") != null and g.meta.has_method("run_summary"):
		hrp = int(g.meta.run_summary().get("hrp", 0))
	var settled: Dictionary = info if pending == 0 else Prog.level_info(accounted)
	return {"info": info, "settled": settled, "pending": pending, "hrp": hrp}


## Run v3 (user 8 Dec): the level medallion shows the Faith level; its border fills toward the next level. Faith is credited
## live on every kill (scripts/run_v3.gd earn_faith), so there is no pending part.
func _faith_progress(acc) -> Dictionary:
	var RunV3 := preload("res://scripts/run_v3.gd")
	var f: Dictionary = RunV3.faith_store(acc)
	if f.is_empty(): return {}
	var total := float(f.total)
	var lv := RunV3.faith_level(total)
	var lo := RunV3.faith_threshold(lv)
	var hi := RunV3.faith_threshold(lv + 1)
	var info := {"level": lv, "into": int(total - lo), "need": int(hi - lo)}
	return {"faith": true, "info": info, "settled": info, "pending": 0, "hrp": 0,
		"faith_now": int(f.faith), "rights": RunV3.mechanic_rights(acc)}


func step(dt: float) -> void:
	if plaque == null:
		return
	_t += dt
	if _t >= POLL_S:
		_t = 0.0
		refresh(false)
	if _beat_left > 0.0:
		_beat_left -= dt
		if _beat_left <= 0.0:
			beat.visible = false
	if _beat_left <= 0.0 and not _queue.is_empty():
		_play(_queue.pop_front())


func refresh(first: bool) -> void:
	var p := progress()
	plaque.visible = not p.is_empty()
	if p.is_empty():
		return
	var info: Dictionary = p.info
	level_lbl.text = str(int(info.level))
	var ratio := 1.0 if int(info.need) <= 0 else clampf(float(info.into) / float(info.need), 0.0, 1.0)
	var settled: Dictionary = p.settled
	var kept := clampf(float(settled.into) / maxf(1.0, float(settled.need)), 0.0, ratio) if settled.level == info.level else 0.0
	xp_bar.set_progress(kept, ratio - kept)
	xp_lbl.text = T.t("run_xp", {"n": int(p.pending)})
	hrp_lbl.text = "+%d" % int(p.hrp)
	# Claude (R-1 review): zero gains are noise on the strip; the numbers appear once something is earned.
	xp_lbl.visible = false   # HUD v3: the gain shows as the ghost on the medallion border; text kept for tests and tooltips
	hrp_lbl.visible = int(p.hrp) > 0
	hrp_icon.visible = int(p.hrp) > 0
	if p.get("faith", false):
		plaque.tooltip_text = T.t("run_faith_tip", {"lv": int(info.level), "into": int(info.into), "need": int(info.need), "faith": int(p.faith_now), "rights": int(p.rights)})
	else:
		plaque.tooltip_text = T.t("run_meta_tip", {"n": int(p.pending), "into": int(info.into), "need": int(info.need), "lv": int(info.level), "hrp": int(p.hrp)})
	if first or _shown_level < 0:
		_shown_level = int(info.level)
		_shown_hrp = int(p.hrp)
		return
	if int(info.level) > _shown_level:
		AudioDirector.emit_at(hud, "meta.level_up")
		var gained := int(info.level) - _shown_level
		if p.get("faith", false):
			_queue.append({"title": T.t("run_faith_level_up", {"n": int(info.level)}), "sub": T.t("run_faith_right", {"n": gained})})
		else:
			_queue.append({"title": T.t("run_level_up", {"n": int(info.level)}),
				"sub": T.t("run_level_points", {"n": gained * int(Prog.rules().level.points_per_level)})})
		_shown_level = int(info.level)
	if int(p.hrp) > _shown_hrp:
		_queue.append({"title": T.t("run_hrp_gain", {"n": int(p.hrp) - _shown_hrp}), "sub": T.t("run_hrp_total", {"n": int(p.hrp)})})
		_shown_hrp = int(p.hrp)


## One centre beat: pop in (scale) with a soft fade, hold, fade out. Reduced motion: no scale, fade only.
func _play(b: Dictionary) -> void:
	beat_title.text = str(b.title)
	beat_sub.text = str(b.sub)
	beat.visible = true
	beat.reset_size()
	var vp: Vector2 = hud.root.size
	beat.position = Vector2(roundf((vp.x - beat.size.x) * 0.5), roundf(vp.y * 0.30 - beat.size.y * 0.5))
	beat.pivot_offset = beat.size * 0.5
	_beat_left = BEAT_S
	beat.modulate.a = 0.0
	beat.scale = Vector2.ONE if RU.reduced_motion else Vector2(0.6, 0.6)
	var tw: Tween = beat.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(beat, "modulate:a", 1.0, 0.18)
	if not RU.reduced_motion:
		tw.tween_property(beat, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(BEAT_S - 0.6)
	tw.chain().tween_property(beat, "modulate:a", 0.0, 0.4)
