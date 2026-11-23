extends RefCounted
## Short loot-style tooltip for runes; never covers its slot, hidden while the inspector is open.
## Part of the HUD, split out of hud.gd: hud.gd keeps every public member (tests, game.gd and the inspector use
## them), this file holds the code that builds / updates them through `hud`.

const V8 := preload("res://ui/style_v8.gd")
const Keywords := preload("res://ui/keyword_text.gd")
const S := preload("res://ui/style.gd")
const UISkin := preload("res://ui/skin.gd")
const Slot := preload("res://ui/slot.gd")
const Bar := preload("res://ui/bar.gd")
const CraftTable := preload("res://ui/craft_table.gd")
const RuneTree := preload("res://ui/rune_tree.gd")
const RV := preload("res://ui/rune_view.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")
const PANEL_X := 1464
const PANEL_W := 440
const PAD := 26

var hud
var locked := false
var alt_held := false
var nested: Array[PanelContainer] = []
var _outside_time := 0.0
var _viewport := Vector2.ZERO
var _tip_contents: VBoxContainer


func _init(h) -> void:
	hud = h


func _tooltip() -> void:
	hud.tip = PanelContainer.new()
	hud.tip.add_theme_stylebox_override("panel", preload("res://ui/rune_ui.gd").flat_box(Color("#25283C", 0.97), Color("#9EA6BE"), 10, Vector4(18, 16, 18, 16), 2))
	hud.tip.custom_minimum_size = Vector2(340, 0)
	hud.tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.tip.visible = false
	hud.tip_text = RichTextLabel.new()
	hud.tip_text.bbcode_enabled = true
	hud.tip_text.fit_content = true
	hud.tip_text.custom_minimum_size = Vector2(300, 0)
	hud.tip_text.add_theme_font_override("normal_font", S.font("body"))
	hud.tip_text.add_theme_font_override("bold_font", S.font("bold"))
	hud.tip_text.add_theme_font_size_override("normal_font_size", 14)
	hud.tip_text.add_theme_font_size_override("bold_font_size", 15)
	hud.tip_text.add_theme_color_override("default_color", S.TEXT_DIM)
	hud.tip_text.add_theme_constant_override("line_separation", 4)
	hud.tip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bind_keywords(hud.tip_text, 0)
	_tip_contents = VBoxContainer.new()
	_tip_contents.add_theme_constant_override("separation", 8)
	_tip_contents.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_contents.add_child(hud.tip_text)
	hud.tip.add_child(_tip_contents)
	hud.tip_layer = CanvasLayer.new()
	hud.tip_layer.layer = 100
	hud.add_child(hud.tip_layer)
	hud.tip.theme = hud.root.theme
	hud.tip_layer.add_child(hud.tip)


func tip_for(node, tower = null) -> String:
	if node == null:
		return ""
	if node.has("tower"):
		return Keywords.format(preload("res://ui/merchant_skin.gd").body_tip(node))
	var rl = hud.game.rl
	var g := int(node.grade)
	var out := "[b][color=#%s]%s[/color][/b]\n" % [RV.grade_color(g).lerp(S.TRIM_LIGHT, 0.4).to_html(false), rl.node_label(node)]
	out += "\n\n" + rl.rune_summary(node, 6)
	out += _event_reader(node, tower)
	out += "\n" + T.t("tip_alt")
	return Keywords.format(out)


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
	var ids: Array = per.keys()
	ids.sort_custom(func(a, b): return int(per[a]) > int(per[b]) if int(per[a]) != int(per[b]) else str(a) < str(b))
	var parts: Array = ids.map(func(ab): return "%s %d" % [g.rl.ability_name(str(node.rune), str(ab)), int(per[ab])])
	return "\n" + T.t("tip_ability_events", {"list": " · ".join(parts)})


func show_tip(text: String, owner: Control) -> void:
	if locked or text == "" or not is_instance_valid(owner) or hud.inspector.visible:
		return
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
	if not was_visible and not rm:
		var tw: Tween = hud.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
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
	var width := minf(348.0, vp.x - 16.0)
	hud.tip.custom_minimum_size = Vector2(width, 0)
	hud.tip_text.custom_minimum_size.x = width - 48.0
	hud.tip.reset_size()
	var max_h := vp.y - 16.0
	if hud.tip.size.y > max_h:
		hud.tip_text.fit_content = false
		hud.tip_text.custom_minimum_size.y = maxf(48.0, max_h - 48.0)
		hud.tip.size.y = max_h
	var r := _owner_rect(owner)
	var p := Vector2(r.position.x - hud.tip.size.x - 12.0, r.position.y)
	if p.x < 8.0:
		p.x = r.end.x + 12.0
	p.x = clampf(p.x, 8.0, maxf(8.0, vp.x - hud.tip.size.x - 8.0))
	p.y = clampf(p.y, 8.0, maxf(8.0, vp.y - hud.tip.size.y - 8.0))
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
	panel.theme = hud.root.theme
	panel.set_meta("keyword", id)
	panel.add_theme_stylebox_override("panel", preload("res://ui/rune_ui.gd").flat_box(Color("#25283C", 0.97), Color("#9EA6BE"), 10, Vector4(18, 16, 18, 16), 2))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size = Vector2(300, 0)
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.custom_minimum_size = Vector2(260, 0)
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.add_theme_font_override("normal_font", S.font("body"))
	label.add_theme_font_override("bold_font", S.font("bold"))
	label.add_theme_font_size_override("normal_font_size", 14)
	label.add_theme_color_override("default_color", S.TEXT_DIM)
	label.add_theme_constant_override("line_separation", 4)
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
	var r := parent.get_global_rect()
	var point := Vector2(r.end.x + 6, r.position.y + 22)
	if point.x + panel.size.x > vp.x - 8:
		point.x = r.position.x - panel.size.x - 6
	panel.position = _clamp(panel, point)

## Pointer grace permits crossing the small gutter, but never leaves detached locked tips behind.
func update(dt: float, pointer: Vector2) -> void:
	if not hud.tip.visible:
		return
	var vp: Vector2 = hud.ui_rect().size
	if locked:
		if vp != _viewport:
			hud.tip.position = _clamp(hud.tip, hud.tip.position)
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
	hud.tip_owner = null
	hud.tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.tip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_contents.mouse_filter = Control.MOUSE_FILTER_IGNORE
