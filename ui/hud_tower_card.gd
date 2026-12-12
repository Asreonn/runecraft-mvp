extends RefCounted
## Selected tower presentation. The shared shell still hosts the camp and enemy inspectors.

const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const UISkin := preload("res://ui/skin.gd")
const RU := preload("res://ui/rune_ui.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")
const DamagePanel := preload("res://ui/damage_panel.gd")
const Fx := preload("res://ui/ui_fx.gd")
const Kit := preload("res://ui/f2d.gd")
const Parts := preload("res://ui/f2d_controls.gd")
const Tokens := preload("res://ui/tokens.gd")
const V3 := preload("res://ui/hudv3_parts.gd")
const RuneIcon := preload("res://ui/rune_icon.gd")

## HUD v3 (user 30 Nov: "too big for a small detail panel; the proportions are good"): the same card laid out natively
## at 340×256 (was 420×316) — granite body, 76 px portrait well, 72 px body render, all art 1:1.
const CARD_W := 360.0     # 30 Nov round 3: airier (user: "too cramped — open it up without growing it much")
const CARD_H := 282.0

var hud
var content: Control
var margin: MarginContainer
var inspector_background: Panel
var _hero_slot: Control
var _body: TextureRect
var _halo: TextureRect
var _well: TextureRect
var _grade_tab: GradeTab
var _lintel: Panel
var _body_material: ShaderMaterial
var _portrait_key := ""
var class_label: Label
var rarity_label: Label
var _stat_rows: Array = []
var remove_btn: Button
var details_btn: Button
var sell_btn: Button
var policy_btn: Button


## I–V grade tab on the portrait frame's lower lip, the same tab every rune slot draws (asrin 12 Dec: "add it").
class GradeTab extends Control:
	var grade := 0
	func _draw() -> void:
		if grade > 0:
			RuneIcon.draw_grade_beads(self, Rect2(Vector2.ZERO, size), grade)


class CornerSocket extends "res://ui/slot.gd":
	func _draw() -> void:
		var family := "neutral" if node == null else str(node.rune)
		var frame := Kit.tex("card.tower", "badge_" + family)
		if frame == null:
			frame = Kit.tex("card.tower", "badge_neutral")
		var ink := Tokens.color("color.state.danger") if bad_t > drop_t else Tokens.color("color.rune.cyan")
		var tint := Color.WHITE.lerp(ink, maxf(drop_t, bad_t) * 0.35)
		draw_texture_rect(frame, Rect2(Vector2.ZERO, size), false, tint)
		if node != null:
			var texture := UISkin.tex("rune_%s_g%d" % [family, node.grade])
			draw_texture_rect(texture, Rect2(Vector2(3, 3), size - Vector2(6, 6)), false)
			RuneIcon.draw_grade_beads(self, Rect2(Vector2.ZERO, size), int(node.grade))   # I–V tab, as on every rune slot
		else:
			var icon := Kit.icon("ui", "plus", Tokens.color("color.rune.cyan"))
			draw_texture_rect(icon, Rect2(Vector2(2, 2), size - Vector2(4, 4)), false)


func _init(h) -> void:
	hud = h


func _tower_card() -> void:
	var card := Control.new()
	hud.tower_card = card
	card.set_meta("tip_anchor", true)
	card.name = "TowerCardPanel"
	card.set_meta("audit_rim", RU.PANEL_RIM.hud)
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = RU.EDGE
	card.offset_right = RU.EDGE + CARD_W
	card.offset_top = -RU.EDGE - CARD_H
	card.offset_bottom = -RU.EDGE
	card.pivot_offset = Vector2(0, CARD_H)
	card.resized.connect(func(): card.pivot_offset = Vector2(0, card.size.y))
	hud.root.add_child(card)

	inspector_background = Panel.new()
	inspector_background.add_theme_stylebox_override("panel", preload("res://ui/hudv3_parts.gd").body_like(V8.box("hud8_tower")))
	inspector_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(inspector_background)
	margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36 if side == "bottom" else 24)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)

	content = Panel.new()
	content.add_theme_stylebox_override("panel", Kit.box("hudv3.band"))
	content.size = Vector2(CARD_W, CARD_H)
	# portrait frame = the tower slot in the rune / tower slot grade language (asrin 12 Dec: "the runes' one was
	# better"): 92 px stone octagon, grade trim baked per G1–G5, 72 px body render centred in its well, 1:1
	_well = Parts.picture(Kit.tex("hudv3.tower_slot", "default_92"), Vector2(92, 92))
	_place(content, _well, Rect2(8, 8, 92, 92))
	card.add_child(content)

	_halo = Parts.picture(Kit.tex("card.tower", "halo_neutral"), Vector2(88, 88))
	_place(content, _halo, Rect2(10, 10, 88, 88))
	_body = Parts.picture(null, Vector2(72, 72))
	_body_material = ShaderMaterial.new()
	_body_material.shader = preload("res://shaders/f2d_body_portrait.gdshader")
	_place(content, _body, Rect2(18, 18, 72, 72))
	_hero_slot = Control.new()
	_bind_tip(_hero_slot, func(t): return _tower_tip(t))
	_place(content, _hero_slot, Rect2(16, 16, 76, 76))
	_grade_tab = GradeTab.new()
	_grade_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(content, _grade_tab, Rect2(6, 8, 92, 92))   # 2 px left of the frame centre: keeps 2.6 px clear of the corner socket

	hud.sock_slot = CornerSocket.new(hud.game, "socket", -1, Vector2(40, 40))
	hud.sock_slot.on_click = func(_dbl): hud.show_structure_of("tower")
	hud.sock_slot.can_drop = func(d):
		var t = hud.game.selected_tower
		if t == null: return false
		if d.src == "armory": return d.node.has("tower") and hud.game.can_use_tower_body(int(d.idx), t.cell)
		return d.src in ["inv", "output"] and d.node.has("rune")
	hud.sock_slot.on_drop = func(d):
		if d.src == "armory":
			var t = hud.game.selected_tower
			if d.node.has("tower"): hud.game.use_tower_body(int(d.idx), t.cell)
			return
		if d.src == "output":
			hud.game.socket_output(hud.game.selected_tower)
			HW.pop(hud.sock_slot)
			Fx.land(hud.fx_layer, hud.sock_slot.get_global_rect().get_center(), RU.RUNE, 58.0)
			return
		hud.game.socket(hud.game.selected_tower, d.idx)
		HW.pop(hud.sock_slot)
		var rcol: Color = S.FAMILY_TINT.get(str(d.node.get("rune", "")), RU.RUNE)
		Fx.land(hud.fx_layer, hud.sock_slot.get_global_rect().get_center(), rcol, 58.0)
	hud.sock_slot.drop_hint = func(d):
		if d.node.has("tower"): return T.t("body_place_hint")
		var st = hud.game.selected_tower
		if st != null and hud.game.store.tower_combine_ok(st, d.node):
			return T.t("drop_combine", {"g": int(st.rune.grade) + 1, "n": hud.game.combine_fee(int(st.rune.grade))})
		return T.t("drop_socket") if st and st.rune == null else T.t("drop_swap")
	hud.sock_slot.tooltip_fn = func():
		var tower = hud.game.selected_tower
		return hud.tips.tip_for(tower.rune, tower) if is_instance_valid(tower) else ""

	_place(content, hud.sock_slot, Rect2(71, 62, 40, 40))   # 7 px right so the portrait I–V tab stays clear, 2 px up so its own tab ends above the stats

	_lintel = Panel.new()
	_lintel.name = "TowerNameLintel"
	_lintel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lintel.add_theme_stylebox_override("panel", Kit.box("card.tower", "lintel"))
	_place(content, _lintel, Rect2(112, 18, 232, 36))
	class_label = Parts.label("", "batch_d.type.tower_name", "color.text.on_light")
	class_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	class_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	class_label.clip_text = true
	class_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_bind_tip(class_label, func(t): return _tower_tip(t))
	_place(_lintel, class_label, Rect2(14, -2, 204, 36))      # inside lintel, lifted 2px for Eczar baseline
	rarity_label = Parts.label("", "caption", "color.text.secondary")
	_place(content, rarity_label, Rect2(114, 60, 230, 18))

	hud.tower_name = Parts.label("", "batch_d.type.tower_subline", "color.text.secondary")
	hud.tower_name.clip_text = true
	hud.tower_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(content, hud.tower_name, Rect2(114, 79, 230, 22))

	var stats := Control.new()
	stats.name = "TowerStats2Col"
	_bind_tip(stats, func(t): return _tower_tip(t))
	_place(content, stats, Rect2(16, 110, 328, 78))
	for i in 3:
		var y := 26 * i
		var key := Parts.label("", "batch_d.type.stat_label", "color.text.secondary")
		key.add_theme_font_size_override("font_size", 16)
		var value := Parts.label("", "batch_d.type.stat_value", "color.text.number")
		value.add_theme_font_size_override("font_size", 18)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var leader := Parts.picture(Kit.tex("row.stat"), Vector2.ZERO)
		leader.stretch_mode = TextureRect.STRETCH_TILE      # the dotted leader repeats at 1:1, never scaled
		_place(stats, leader, Rect2(0, y + 12, 328, 2))
		_place(stats, key, Rect2(0, y, 328, 26))
		_place(stats, value, Rect2(0, y, 328, 26))
		_stat_rows.append([key, value, leader])
	card.visibility_changed.connect(func():
		if not card.visible:
			hud.hide_tip(stats))

	policy_btn = _button(func(t): _policy_click(t), func(t): return _policy_tip(t))
	policy_btn.name = "PolicyBtn"
	Parts.skin_button(policy_btn, "card.tower", "details")
	policy_btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	policy_btn.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	_place(content, policy_btn, Rect2(16, 192, 104, 28))

	# 30 Nov (user): one bottom row of three actions — Details · Remove rune · Sell (HBox prevents EN/TR collisions)
	var actions_row := HBoxContainer.new()
	actions_row.name = "TowerActionsRow"
	actions_row.add_theme_constant_override("separation", 6)
	actions_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(content, actions_row, Rect2(16, 229, 328, 39))

	details_btn = _button(func(t): hud.tower_details.open(t), func(_t): return T.t("details_open"))
	details_btn.name = "TowerDetailsBtn"
	_skin_card_action(details_btn, "secondary", 0.90)
	details_btn.text = T.t("details_short")
	actions_row.add_child(details_btn)

	remove_btn = _button(func(t):
		if hud.game.unsocket(t):
			Fx.pop(hud.sock_slot, 0.10), func(_t): return T.t("remove"))
	remove_btn.name = "RemoveRuneBtn"
	_skin_card_action(remove_btn, "secondary", 1.25)
	remove_btn.text = T.t("remove_rune")
	actions_row.add_child(remove_btn)

	sell_btn = _button(func(t): hud.game.sell_tower(t), func(t): return T.t("sell_refund", {"n": hud.game.economy.tower_refund(t)}))
	sell_btn.name = "TowerSellBtn"
	_skin_card_action(sell_btn, "danger", 0.95)
	actions_row.add_child(sell_btn)


func _skin_card_action(b: Button, kind: String, ratio: float) -> void:
	V3.set_button_kind(b, kind)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var sb: StyleBox = b.get_theme_stylebox(st)
		if sb != null:
			var dup := sb.duplicate()
			dup.content_margin_left = 10.0
			dup.content_margin_right = 10.0
			b.add_theme_stylebox_override(st, dup)
	b.add_theme_font_override("font", Tokens.font("button"))
	b.add_theme_font_size_override("font_size", 14)
	b.custom_minimum_size = Vector2(0, 39)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = ratio


func _place(parent: Control, node: Control, bounds: Rect2) -> void:
	parent.add_child(node)
	node.position = bounds.position
	node.size = bounds.size


func _portrait(t, rarity: String) -> void:
	var family: String = "neutral" if t.rune == null else str(t.rune.rune)
	var grade := clampi(int(t.body_grade), 1, 5)
	var key := "%s_g%d" % [str(t.body_id), grade]
	var portrait_key := key + "/" + family + "/" + str(t.tower_class) + "/" + rarity
	if _portrait_key == portrait_key:
		return
	_portrait_key = portrait_key
	_halo.texture = Kit.tex("card.tower", "halo_" + family)
	_well.texture = Kit.tex("hudv3.tower_slot", ("g%d_92" % grade) if t.body_id != "" else "default_92")
	_grade_tab.grade = grade if t.body_id != "" else 0
	_grade_tab.queue_redraw()
	if t.body_id == "":
		_body.material = null
		_body.texture = UISkin.tex("icon_cl_" + str(t.tower_class))
		if _body.texture == null:
			_body.texture = Kit.icon("ui", "home", Tokens.color("color.text.secondary"))
		return
	_body.texture = Kit.tex("portrait.body72", key)
	_body.material = _body_material
	_body_material.set_shader_parameter("rune_mask", Kit.tex("portrait.body_mask72", key))
	var base := Tokens.color("color.rune.cyan")
	var tint := base if family == "neutral" else Tokens.color("color.element." + family)
	_body_material.set_shader_parameter("tint_ratio", Vector3(tint.r / base.r, tint.g / base.g, tint.b / base.b))


func _button(action: Callable, tip: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func():
		var tower = hud.game.selected_tower
		if is_instance_valid(tower):
			action.call(tower))
	RU.attach_button_fx(b, false)
	_bind_tip(b, tip)
	return b


func refresh(t) -> void:
	var Bodies := preload("res://scripts/bodies.gd")
	var HT := preload("res://ui/hud_towers.gd")
	var rarity: String = Bodies.rarity(t.body_id) if t.body_id != "" else t.rarity
	_portrait(t, rarity)
	class_label.text = RU.upper_tr(t.display_name()) if t.has_method("display_name") else RU.upper_tr(HT.body_name(t.body_id))   # N13
	_fit_label(class_label, 18, 12, 196)    # 30 Nov: "the name font is too big"
	var font := class_label.get_theme_font("font")
	var text_width := font.get_string_size(class_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, class_label.get_theme_font_size("font_size")).x
	_lintel.size.x = minf(232.0, maxf(120.0, ceilf(text_width) + 36.0))     # 18 px clear space each side (border included)
	class_label.position = Vector2(12.0, -2.0)
	class_label.size = Vector2(_lintel.size.x - 24.0, _lintel.size.y)
	rarity_label.text = RU.upper_tr(HT.body_name(t.body_id)) if t.body_id != "" else RU.upper_tr(T.t("class_" + t.tower_class))   # N13: body under the tower name
	rarity_label.clip_text = true
	rarity_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rarity_label.add_theme_color_override("font_color", Tokens.color("color.rarity." + rarity))
	if t.body_id != "" and Bodies.role(t.body_id) == "supporter":
		var reach: float = preload("res://scripts/support/support_data.gd").reach(t.body_id)
		var potency: float = hud.game.combat.support.potency(t) if hud.game.combat != null and hud.game.combat.get("support") != null else float(Bodies.def(t.body_id).get("potency", 1.0)) * preload("res://scripts/support/support_data.gd").grade_potency(t.body_grade)
		var power_text := "×" + RU.fmt_dec(potency, 2)
		var reach_text := T.t("v8_support_reach", {"n": RU.fmt_dec(reach, 1)})
		_stat_rows[0][0].text = T.t("v8_stat_support_power")
		_stat_rows[0][1].text = power_text
		_stat_rows[1][0].text = T.t("v8_stat_coverage")
		_stat_rows[1][1].text = reach_text
		_stat_rows[2][0].text = T.t("v8_stat_role")
		_stat_rows[2][1].text = T.t("role_supporter")
	elif t.body_id != "":
		var row: Dictionary = hud.game.damage_ledger.row(t.tid, "wave")
		var dmg_val: String = DamagePanel._num(float(row.total))
		var aps_val: String = RU.fmt_dec(Bodies.aps(t.body_id, t.body_grade), 2)
		var rng_val: String = RU.fmt_dec(t.range_tiles(), 1)
		_stat_rows[0][0].text = T.t("v8_stat_damage")
		_stat_rows[0][1].text = dmg_val
		_stat_rows[1][0].text = T.t("v8_stat_aps")
		_stat_rows[1][1].text = aps_val
		_stat_rows[2][0].text = T.t("v8_stat_range")
		_stat_rows[2][1].text = rng_val
	else:
		var cls: Dictionary = preload("res://scripts/towers.gd").data().classes.get(t.tower_class, {})
		var atk_val := RU.fmt_dec(float(t.rolls.get("attack", 1.0)) * float(cls.get("attack", 1.0)), 2) + "×"
		var pwr_val := RU.fmt_dec(float(t.rolls.get("power", 1.0)) * float(cls.get("power", 1.0)), 2) + "×"
		var rng_val := RU.fmt_dec(t.range_tiles(), 1)
		_stat_rows[0][0].text = T.t("v8_stat_attack")
		_stat_rows[0][1].text = atk_val
		_stat_rows[1][0].text = T.t("v8_stat_power")
		_stat_rows[1][1].text = pwr_val
		_stat_rows[2][0].text = T.t("v8_stat_range")
		_stat_rows[2][1].text = rng_val
	remove_btn.disabled = t.rune == null
	details_btn.text = T.t("details_short")
	remove_btn.text = T.t("remove_rune")
	policy_btn.visible = hud.game.policies_open() or t.role() == "supporter"
	# Supporter: the same button switches Dost/Düşman (the player's only choice; targets are automatic)
	policy_btn.text = T.t("support_mode_" + str(t.support_mode)) if t.role() == "supporter" else T.t("target_policy_" + str(t.target_policy))
	_fit_button(policy_btn, 11, 9)
	sell_btn.text = "%s · %d" % [T.t("sell"), hud.game.economy.tower_refund(t)]
	_fit_action_btn(details_btn, 14, 12, 74.0)
	_fit_action_btn(remove_btn, 14, 12, 108.0)
	_fit_action_btn(sell_btn, 14, 12, 78.0)
	for stat in _stat_rows:
		var start: float = stat[0].get_minimum_size().x + 12.0
		var finish: float = 328.0 - stat[1].get_minimum_size().x - 12.0
		stat[2].position.x = start
		stat[2].size.x = maxf(0.0, finish - start)


func _policy_click(t) -> void:
	var g = hud.game
	if t.role() == "supporter":
		var ms: Array = preload("res://scripts/support/support_data.gd").modes()
		g.set_support_mode(t, ms[(ms.find(str(t.support_mode)) + 1) % ms.size()])
		Fx.pop(policy_btn, 0.08)
		if hud.tip_owner == policy_btn:
			hud.show_tip(_policy_tip(t), policy_btn)
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		g.set_run_policy(str(t.target_policy))
		return
	var pols: Array = g.tower_policies(t)
	var next: String = pols[(pols.find(str(t.target_policy)) + 1) % pols.size()]
	if Input.is_key_pressed(KEY_SHIFT) and g.bulk_policy_ready():
		g.bulk_set_policy(next)
	else:
		g.set_tower_policy(t, next)
	Fx.pop(policy_btn, 0.08)
	if hud.tip_owner == policy_btn:
		hud.show_tip(_policy_tip(t), policy_btn)


func _policy_tip(t) -> String:
	var g = hud.game
	if t.role() == "supporter":
		return T.t("support_mode_tip", {"p": T.t("support_mode_" + str(t.support_mode))})
	var lines: Array = [T.t("target_policy_tip", {"p": T.t("target_policy_" + str(t.target_policy))})]
	if g.spec_fx != null and g.spec_fx.has("target.run_default"):
		lines.append(T.t("target_policy_tip_default"))
	if g.bulk_policy_ready():
		lines.append(T.t("target_policy_tip_bulk"))
	return "\n".join(lines)


func _tower_tip(t) -> String:
	if t.body_id != "":
		return preload("res://ui/merchant_skin.gd").body_tip({"tower": t.body_id, "grade": t.body_grade})
	return preload("res://ui/merchant_skin.gd").body_tip({"tower": t.tower_class, "rarity": t.rarity, "rolls": t.rolls}, t.tower_class == "sharpshooter" and t.rolls.is_empty())


func _bind_tip(control: Control, describe: Callable) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	control.mouse_entered.connect(func():
		var tower = hud.game.selected_tower
		if is_instance_valid(tower): hud.show_tip(describe.call(tower), control))
	control.mouse_exited.connect(func(): hud.hide_tip(control))


## Shrinks a label from max_fs toward min_fs until it fits `w` with the real font; past min_fs it wraps (full name stays in the tooltip).
static func _fit_label(l: Label, max_fs: int, min_fs: int, w: float) -> void:
	var f: Font = l.get_theme_font("font")
	var fs := max_fs
	while fs > min_fs and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
		fs -= 1
	l.add_theme_font_size_override("font_size", fs)



## Fits a short button label cleanly inside the utility pill without pushing siblings out.
static func _fit_button(b: Button, max_fs: int, min_fs: int) -> void:
	var f: Font = b.get_theme_font("font")
	var fs := max_fs
	while fs > min_fs and f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 56.0:
		fs -= 1
	b.add_theme_font_size_override("font_size", fs)
	b.custom_minimum_size.x = clampf(ceilf(f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) + 16.0, 62.0, 82.0)


static func _fit_action_btn(b: Button, max_fs: int, min_fs: int, max_text_w: float) -> void:
	var f: Font = b.get_theme_font("font")
	var fs := max_fs
	while fs > min_fs and f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_text_w:
		fs -= 1
	b.add_theme_font_size_override("font_size", fs)
