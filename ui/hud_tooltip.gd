extends RefCounted

const AudioDirector := preload("res://scripts/audio/audio_director.gd")
## Short loot-style tooltip for runes; never covers its slot, hidden while the inspector is open.
## Part of the HUD, split out of hud.gd: hud.gd keeps every public member (tests, game.gd and the inspector use
## them), this file holds the code that builds / updates them through `hud`.

const SupportData := preload("res://scripts/support/support_data.gd")
const Keywords := preload("res://ui/keyword_text.gd")
const S := preload("res://ui/style.gd")
const T := preload("res://ui/i18n.gd")
const Kit := preload("res://ui/f2d.gd")
const Tokens := preload("res://ui/tokens.gd")

const TIP_PADDING := Vector2(22, 18)

var hud
var locked := false
var alt_held := false
var nested: Array[PanelContainer] = []
var _outside_time := 0.0
var _viewport := Vector2.ZERO
var _tip_contents: VBoxContainer
var _card_header: HBoxContainer


func _init(h) -> void:
	hud = h


func _tooltip() -> void:
	hud.tip = PanelContainer.new()
	hud.tip.name = "TooltipPanel"
	hud.tip.add_theme_stylebox_override("panel", _tip_box())
	hud.tip.custom_minimum_size = Vector2(340, 0)
	hud.tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.tip.visible = false
	hud.tip_text = _rich_label(300)
	hud.tip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bind_keywords(hud.tip_text, 0)
	_tip_contents = VBoxContainer.new()
	_tip_contents.add_theme_constant_override("separation", 10)
	_tip_contents.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_header = HBoxContainer.new()
	_card_header.name = "TowerCardHeader"
	_card_header.add_theme_constant_override("separation", 14)
	_card_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_header.visible = false
	_tip_contents.add_child(_card_header)
	_tip_contents.add_child(hud.tip_text)
	hud.tip.add_child(_tip_contents)
	hud.tip_layer = CanvasLayer.new()
	hud.tip_layer.name = "TooltipLayer"
	hud.tip_layer.layer = 100
	hud.add_child(hud.tip_layer)
	hud.tip.theme = hud.root.theme
	hud.tip_layer.add_child(hud.tip)


static func _tip_box() -> StyleBox:
	var style: StyleBox = Kit.box("tooltip.rich").duplicate()
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		style.set_content_margin(side, TIP_PADDING.x)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		style.set_content_margin(side, TIP_PADDING.y)
	return style


static func _rich_label(width: float) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.meta_underlined = true
	label.custom_minimum_size.x = width
	# Keep scrolling available on both the main and keyword tooltips.
	label.get_v_scroll_bar().self_modulate.a = 0.0
	label.add_theme_font_override("normal_font", Tokens.font("tooltip.body"))
	label.add_theme_font_override("bold_font", Tokens.font("body_strong"))
	# The title uses RichTextLabel's separate inline font slot.
	label.add_theme_font_override("bold_italics_font", Tokens.font("card_title"))
	label.add_theme_font_size_override("normal_font_size", Tokens.font_size("tooltip.body"))
	label.add_theme_font_size_override("bold_font_size", Tokens.font_size("body_strong"))
	label.add_theme_color_override("default_color", Tokens.color("color.text.primary"))
	label.add_theme_constant_override("line_separation", 4)
	return label


func tip_for(node, tower = null) -> String:
	if node == null:
		return ""
	if node.has("tower"):
		return Keywords.format(preload("res://ui/merchant_skin.gd").body_tip(node))
	if node.has("artifact") and hud.game.get("artifacts") != null:
		return Keywords.format(hud.game.artifacts.tooltip(str(node.artifact)))
	var rl = hud.game.rl
	var out := "[font_size=%d][b][i][color=#%s]%s[/color][/i][/b][/font_size]\n" % [
		Tokens.font_size("card_title"), Tokens.color("color.text.accent").to_html(false), rl.node_label(node)]
	if is_instance_valid(tower) and tower.role() == "supporter":
		return Keywords.format(out + "\n" + support_summary(tower))
	out += "\n\n" + rl.rune_summary(node, 6)
	out += _event_reader(node, tower)
	out += "\n" + T.t("tip_alt")
	return Keywords.format(out)


func support_summary(tower) -> String:
	var runtime = hud.game.combat.support
	var lines: PackedStringArray = []
	for effect: Dictionary in SupportData.describe(tower.support_program, tower.support_mode, runtime.potency(tower)):
		var kind := str(effect.kind)
		var multiplier := float(effect.scale)
		var parts: PackedStringArray = []
		var ability: String = hud.game.rl.rune_name(effect.rune) if str(effect.ability).is_empty() else hud.game.rl.ability_name(effect.rune, effect.ability)
		var key := "support_tip_" + kind
		if T.has(key):
			parts.append(T.t(key, {"p": _support_number(100.0 * float(effect.pct) * multiplier)}))
		for stat in effect.add:
			var base := int(effect.add[stat])
			var amount := maxi(1, floori(absf(base) * multiplier / 1.5 + 0.0001)) * signi(base)
			parts.append("%+d %s" % [amount, T.t("support_stat_" + str(stat))])
		for stat in effect.mult:
			var factor := 1.0 + (float(effect.mult[stat]) - 1.0) * minf(multiplier, 2.0)
			parts.append("×%s %s" % [_support_number(factor), T.t("support_stat_" + str(stat))])
		for stat in effect.patch:
			var amount := float(effect.patch[stat]) * minf(multiplier, 2.0)
			parts.append("+%s %s" % [_support_number(amount), T.t("support_stat_" + str(stat))])
		if bool(effect.grant):
			var status := str(effect.status)
			var status_key := "support_status_" + status
			parts.append(T.t("support_tip_grant", {"effect": T.t(status_key) if T.has(status_key) else ability}))
		if not parts.is_empty():
			var text := "%s · %s" % [ability, " · ".join(parts)]
			if bool(effect.event_scoped): text += " " + T.t("support_tip_parent_event")
			elif bool(effect.conditional): text += " " + T.t("support_tip_parent")
			lines.append(text)
	return "\n".join(lines)


static func _support_number(value: float) -> String:
	var result := str(snappedf(value, 0.01))
	return result.replace(".", ",") if T.lang == "tr" else result


## F7 Specialization UC01: last wave's event count per host ability of the tower carrying this rune.
func _event_reader(node, tower) -> String:
	var g = hud.game
	if g.spec_fx == null or not g.spec_fx.has("craft.event_reader"):
		return ""
	if tower == null and g.selected_tower != null and is_instance_valid(g.selected_tower) and g.selected_tower.rune == node:
		tower = g.selected_tower
	if tower == null:
		return ""
	var per: Dictionary = g.combat.ability_events_last.get(int(tower.tid), {})
	if per.is_empty():
		return ""
	# Counts belong to the tower, not the rune: after a rune swap the last wave's ids can be another rune's abilities
	# (user's 30 Nov session: 13 failed lookups). Only this rune's own abilities are named.
	var own: Array = g.rl.spec.runes.get(str(node.rune), {}).get("abilities", []).map(func(a): return str(a.get("id", "")))
	var ids: Array = per.keys().filter(func(ab): return own.has(str(ab)))
	if ids.is_empty():
		return ""
	ids.sort_custom(func(a, b): return int(per[a]) > int(per[b]) if int(per[a]) != int(per[b]) else str(a) < str(b))
	var parts: Array = ids.map(func(ab): return "%s %d" % [g.rl.ability_name(str(node.rune), str(ab)), int(per[ab])])
	return "\n" + T.t("tip_ability_events", {"list": " · ".join(parts)})


func show_tip(text: String, owner: Control) -> void:
	if locked or text == "" or not is_instance_valid(owner) or hud.inspector.visible:
		return
	if _card_header != null:
		_card_header.visible = false
	_show_tip_common(text, owner)


## D6: Tower hover opens the full tower purchase card face (CardV8 1:1) with name, rarity, grade,
## 2-3 concrete stats (power, attacks/s, range) and a single keyworded "what it does" sentence.
func show_body_tip(item: Dictionary, owner: Control, extra_line := "") -> void:
	if locked or item.is_empty() or not item.has("tower") or not is_instance_valid(owner) or hud.inspector.visible:
		return
	var M := preload("res://ui/merchant_skin.gd")
	var CardV8 := preload("res://ui/card_v8.gd")
	var Towers := preload("res://scripts/towers.gd")
	var Bodies := preload("res://scripts/bodies.gd")
	if _card_header != null:
		for old in _card_header.get_children():
			_card_header.remove_child(old)
			old.queue_free()
		var face := CardV8.new()
		face.setup(item, 0, "stones", false)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_card_header.add_child(face)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 5)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card_header.add_child(info)
		var id := str(item.tower)
		var grade := clampi(int(item.get("grade", 1)), 1, 5)
		var rar := Bodies.rarity(id) if Towers.is_v2_body(item) else str(item.get("rarity", "common"))
		var rcol: Color = M.colour(rar)
		var nm := S.label(M.body_name(item), 19, Tokens.color("color.bone.50"), "head")
		info.add_child(nm)
		var meta_lbl := S.label("%s · G%d" % [T.t("rarity_" + rar), grade], 13, rcol, "bold")
		info.add_child(meta_lbl)
		if Towers.is_v2_body(item):
			if Bodies.role(id) == "supporter":
				var pot: float = float(Bodies.def(id).get("potency", 1.0)) * preload("res://scripts/support/support_data.gd").grade_potency(grade)
				info.add_child(_stat_pair(T.t("body_stat_support"), "×" + M.exact_number(pot)))
			else:
				info.add_child(_stat_pair(T.t("body_stat_power"), "×" + M.number(Bodies.rune_mult(id, grade))))
				info.add_child(_stat_pair(T.t("body_stat_aps"), T.t("body_stat_aps_val", {"n": M.number(Bodies.aps(id, grade))})))
			info.add_child(_stat_pair(T.t("body_stat_range"), T.t("body_stat_tiles", {"n": M.exact_number(M.body_range_tiles(id))})))
		_card_header.visible = true
	var desc := M.body_mechanic_line(str(item.tower), int(item.get("grade", 1))) if Towers.is_v2_body(item) else M.body_tip(item)
	if extra_line != "":
		desc += "\n[color=#FF9EA8]%s[/color]" % extra_line
	_show_tip_common(desc, owner)


static func _stat_pair(k: String, v: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kl := S.label(k, 13, Tokens.color("color.text.secondary"), "medium")
	kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(kl)
	var vl := S.label(v, 14, Tokens.color("color.text.number"), "bold")
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(vl)
	return row


func _show_tip_common(text: String, owner: Control) -> void:
	hud.tip_owner = owner
	hud.tip_text.fit_content = true
	hud.tip_text.custom_minimum_size = Vector2(300, 0)
	hud.tip_text.text = Keywords.format(text)
	var was_visible: bool = hud.tip.visible
	if hud.tip.has_meta("tip_tw"):
		var prev_tw = hud.tip.get_meta("tip_tw")
		if prev_tw is Tween and (prev_tw as Tween).is_valid():
			(prev_tw as Tween).kill()
	hud.tip.visible = true
	var rm: bool = preload("res://ui/rune_ui.gd").reduced_motion
	hud.tip.modulate.a = 1.0 if (was_visible or rm) else 0.0
	_place_tip(owner)
	if not was_visible:
		AudioDirector.emit_at(hud, "ui.tooltip")
	if not was_visible and not rm:
		var tw: Tween = hud.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hud.tip.set_meta("tip_tw", tw)
		tw.tween_property(hud.tip, "modulate:a", 1.0, 0.09)
	if alt_held:
		set_alt(true)
	# Containers finish text wrapping on the next frame; re-clamp the final rect as well.
	await hud.get_tree().process_frame
	if is_instance_valid(hud) and hud.tip_owner == owner and is_instance_valid(owner) and not locked:
		_place_tip(owner)


func _place_tip(owner: Control) -> void:
	var vp: Vector2 = hud.ui_rect().size
	var width := minf(Kit.size("tooltip.rich").x, vp.x - 16.0)
	hud.tip.custom_minimum_size = Vector2(width, 0)
	hud.tip_text.custom_minimum_size.x = width - TIP_PADDING.x * 2.0
	hud.tip.reset_size()
	# A tip opened from inside a card (e.g. the tower card's corner rune badge) sits beside the whole card,
	# never over it: an ancestor marked "tip_anchor" replaces the owner rect.
	var anchor: Control = owner
	var n: Node = owner
	while n != null and n != hud.root:
		if n is Control and n.has_meta("tip_anchor"):
			anchor = n
			break
		n = n.get_parent()
	var or_ := _owner_rect(owner)
	var r := _owner_rect(anchor)
	var p := Vector2(r.position.x - hud.tip.size.x - 12.0, or_.position.y)
	if p.x < 8.0:
		p.x = r.end.x + 12.0
	p.x = clampf(p.x, 8.0, maxf(8.0, vp.x - hud.tip.size.x - 8.0))
	var top := 8.0
	var column := Rect2(Vector2(p.x, 0), Vector2(hud.tip.size.x, vp.y))
	for chrome: Control in [hud.status.resources_plaque, hud.status.wave_plaque, hud.status.wave_medal, hud.next_row, hud.status.double_btn]:
		if is_instance_valid(chrome) and chrome.is_visible_in_tree():
			var bounds := _owner_rect(chrome)
			if column.intersects(bounds):
				top = maxf(top, ceilf(bounds.end.y) + 12.0)
	var max_h := vp.y - top - 8.0
	if hud.tip.size.y > max_h or not hud.tip_text.fit_content:
		hud.tip_text.fit_content = false
		var chrome_height := TIP_PADDING.y * 2.0
		if _card_header.visible:
			chrome_height += _card_header.get_combined_minimum_size().y + _tip_contents.get_theme_constant("separation")
		hud.tip_text.custom_minimum_size.y = maxf(48.0, max_h - chrome_height)
		hud.tip.size.y = max_h
	p.y = clampf(p.y, top, maxf(top, vp.y - hud.tip.size.y - 8.0))
	hud.tip.position = p.round()


## Drag previews live in the viewport canvas, while HUD tips use the scaled UI
## canvas. Convert once so their hover anchor stays correct at every UI scale.
func _owner_rect(owner: Control) -> Rect2:
	var transform: Transform2D = hud.tip.get_canvas_transform().affine_inverse() * owner.get_global_transform_with_canvas()
	return transform * Rect2(Vector2.ZERO, owner.size)


func hide_tip(owner: Control) -> void:
	if not locked and hud.tip_owner == owner:
		close_all()


## Also bind permanent rich captions: Alt + a keyword starts the same top-layer tip stack.
func bind_keywords(label: RichTextLabel, depth := -1) -> void:
	# Remember the keyword under the mouse, so pressing Alt while already on it opens it too (user, 2026-11-04: "I
	# can't open keywords with Alt while inspecting a rune" — the link only reacted when Alt was held before hovering).
	label.meta_hover_started.connect(func(meta):
		if str(meta).begins_with("kw:"):
			_hovered = {"label": label, "meta": str(meta), "depth": depth}
		_open_hovered_meta(label, str(meta), depth))
	label.meta_hover_ended.connect(func(meta):
		if _hovered.get("label") == label and _hovered.get("meta") == str(meta):
			_hovered = {})


var _hovered: Dictionary = {}          # {label, meta, depth}: the keyword link under the mouse


func _open_hovered_meta(label: RichTextLabel, meta: String, depth: int) -> void:
	if not alt_held or not meta.begins_with("kw:") or not is_instance_valid(label):
		return
	if depth < 0:
		if locked and hud.tip_owner != label:
			return
		if locked:
			# Alt still held, moved to another keyword of the same caption: switch the tip to it (AM15)
			while not nested.is_empty():
				var old: PanelContainer = nested.pop_back()
				old.visible = false
				old.queue_free()
		hud.tip_owner = label
		if _card_header != null:
			_card_header.visible = false
		hud.tip_text.text = Keywords.definition(meta.trim_prefix("kw:"))
		hud.tip_text.fit_content = true
		hud.tip_text.custom_minimum_size.y = 0
		hud.tip.visible = true
		_place_tip(label)
		set_alt(true)
	else:
		open_keyword(meta.trim_prefix("kw:"), depth)

func set_alt(held: bool) -> void:
	var was_held := alt_held
	alt_held = held
	if not held:
		if locked:
			close_all()
		return
	var pending: Dictionary = _hovered if not was_held and not _hovered.is_empty() and is_instance_valid(_hovered.label) and _hovered.label.is_visible_in_tree() else {}
	if not pending.is_empty() and int(pending.depth) < 0:
		_open_hovered_meta(pending.label, pending.meta, -1)    # a permanent caption: its tip opens and locks
		return
	if hud.tip.visible:
		locked = true
		_outside_time = 0.0
		hud.tip.mouse_filter = Control.MOUSE_FILTER_STOP
		hud.tip_text.mouse_filter = Control.MOUSE_FILTER_STOP
		_tip_contents.mouse_filter = Control.MOUSE_FILTER_STOP
	if not pending.is_empty():
		_open_hovered_meta(pending.label, pending.meta, int(pending.depth))   # a link inside the tip stack

func open_keyword(id: String, parent_depth: int) -> void:
	if not locked or not alt_held or parent_depth < 0 or parent_depth > nested.size():
		return
	var text := Keywords.definition(id)
	if text == "":
		return
	# Keep the branch while moving from the link to its child panel.
	if nested.size() > parent_depth and nested[parent_depth].get_meta("keyword") == id:
		return
	while nested.size() > parent_depth:
		var old: PanelContainer = nested.pop_back()
		old.visible = false
		old.queue_free()
	var panel := PanelContainer.new()
	panel.name = "TooltipNested_" + id
	panel.theme = hud.root.theme
	panel.set_meta("keyword", id)
	panel.add_theme_stylebox_override("panel", _tip_box())
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size = Vector2(300, 0)
	var label := _rich_label(260)
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.text = text
	bind_keywords(label, parent_depth + 1)
	panel.add_child(label)
	hud.tip_layer.add_child(panel)
	nested.append(panel)
	_outside_time = 0.0
	_place_nested(parent_depth)
	await hud.get_tree().process_frame
	if is_instance_valid(panel) and nested.has(panel):
		_place_nested(parent_depth)

func _clamp(panel: Control, point: Vector2) -> Vector2:
	var vp: Vector2 = hud.ui_rect().size
	return Vector2(clampf(point.x, 8, maxf(8, vp.x - panel.size.x - 8)), clampf(point.y, 8, maxf(8, vp.y - panel.size.y - 8))).round()

func _place_nested(index: int) -> void:
	var panel := nested[index]
	var parent: Control = hud.tip if index == 0 else nested[index - 1]
	var vp: Vector2 = hud.ui_rect().size
	panel.reset_size()
	var label: RichTextLabel = panel.get_child(0)
	var max_h := vp.y - 16.0
	if panel.size.y > max_h:
		label.fit_content = false
		label.custom_minimum_size.y = max_h - 48.0
		panel.size.y = max_h
	var used: Array[Rect2] = [hud.tip.get_global_rect()]
	for k in index:
		if is_instance_valid(nested[k]):
			used.append(nested[k].get_global_rect())
	var r := parent.get_global_rect()
	var prefer_left := false
	if index == 0:
		prefer_left = r.get_center().x > vp.x * 0.5
	else:
		var grand: Control = hud.tip if index == 1 else nested[index - 2]
		prefer_left = r.position.x < grand.get_global_rect().position.x
	var min_x := r.position.x
	var max_x := r.end.x
	for u in used:
		min_x = minf(min_x, u.position.x)
		max_x = maxf(max_x, u.end.x)
	var left_pt := Vector2(r.position.x - panel.size.x - 6.0, r.position.y + 22.0)
	var right_pt := Vector2(r.end.x + 6.0, r.position.y + 22.0)
	var cands: Array[Vector2] = []
	if prefer_left:
		cands.append(left_pt)
		cands.append(right_pt)
	else:
		cands.append(right_pt)
		cands.append(left_pt)
	cands.append(Vector2(min_x - panel.size.x - 6.0, r.position.y + 22.0))
	cands.append(Vector2(max_x + 6.0, r.position.y + 22.0))
	cands.append(Vector2(r.position.x, r.end.y + 6.0))
	cands.append(Vector2(r.position.x, r.position.y - panel.size.y - 6.0))
	var best := _clamp(panel, cands[0])
	var best_area := 1e12
	for cand in cands:
		var pt := _clamp(panel, cand)
		var rect := Rect2(pt, panel.size)
		var area := 0.0
		for u in used:
			var inter := rect.intersection(u)
			if inter.has_area():
				area += inter.get_area()
		if area < best_area:
			best_area = area
			best = pt
			if area <= 0.01:
				break
	panel.position = best

## Pointer grace permits crossing the small gutter, but never leaves detached locked tips behind.
func update(dt: float, pointer: Vector2) -> void:
	if not hud.tip.visible:
		return
	var vp: Vector2 = hud.ui_rect().size
	if locked:
		if vp != _viewport and is_instance_valid(hud.tip_owner):
			_place_tip(hud.tip_owner)
			for i in nested.size():
				_place_nested(i)
		var inside: bool = hud.tip.get_global_rect().grow(8).has_point(pointer)
		for panel in nested:
			inside = inside or panel.get_global_rect().grow(8).has_point(pointer)
		# Owner remains a bridge while the pointer starts moving into the locked tip.
		if is_instance_valid(hud.tip_owner):
			inside = inside or _owner_rect(hud.tip_owner).has_point(pointer)
		_outside_time = 0.0 if inside else _outside_time + dt
		if _outside_time > 0.25 or not is_instance_valid(hud.tip_owner):
			close_all()
	elif is_instance_valid(hud.tip_owner):
		_place_tip(hud.tip_owner)
	else:
		close_all()
	_viewport = vp

func close_all() -> void:
	locked = false
	for panel in nested:
		panel.visible = false
		panel.queue_free()
	nested.clear()
	hud.tip.visible = false
	if _card_header != null:
		_card_header.visible = false
	hud.tip_owner = null
	hud.tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.tip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_contents.mouse_filter = Control.MOUSE_FILTER_IGNORE
