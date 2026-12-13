extends Control
## Floating rune inspector: a carved stone panel in the middle of the screen with the rune's FULL Rune Language graph
## (every nested graft) and, on the right, a stone plaque with what the picked node does. The compact tree in the
## Craft tab shows abilities + direct donors; this read-only graph shows the whole recipe.
## Open: right-click any rune, "Inspect" on the tower card, "Details" in the Craft tab.
## Close: ✕, Esc, or a click outside the panel. While open, an invisible catcher blocks the world (no accidental
## building or selecting) and hotkeys are swallowed except the speed keys; the game is NOT paused (no tactical pause, Model A).
## 2026-11-22 (user: "the inspector's rune detail screen was never updated"): Rune Language look — no screen dim, no
## moss, no identity sub-line, a dark carved well for the description, and a panel that hugs its content.
## The shown rune is re-validated on every game change: if its tower now holds another rune the view follows it;
## if the rune left the player's hands (sold, consumed, load) the inspector closes.

const Motion := preload("res://ui/ui_motion.gd")
const S := preload("res://ui/style.gd")
const UISkin := preload("res://ui/skin.gd")
const RV := preload("res://ui/rune_view.gd")
const InspectorGraph := preload("res://ui/rune_inspector_graph.gd")
const T := preload("res://ui/i18n.gd")
const RU := preload("res://ui/rune_ui.gd")

var game
var hud
var panel: Panel
var tree
var title: Label
var subtitle: Label
var icon_rect: Control
var detail: RichTextLabel
var close_btn: Button
var node = null
var _icon_node = null               # immutable presentation retained until the exit echo disappears
var source := {}
var item = null
var picked_item = null
var _sig := ""                    # content signature of the shown rune (in-place edits rebuild the view)


func _init(g, h) -> void:
	game = g
	hud = h
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP           # the veil: clicks outside the panel close it
	visible = false
	var veil := ColorRect.new()
	veil.color = Color(0, 0, 0, 0)                     # centre panels never darken the screen (user preference)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	panel = Panel.new()
	panel.add_theme_stylebox_override("panel", preload("res://ui/f2d.gd").box("hudv3.band"))   # HUD v3 granite body (30 Nov: softer, less dense speckle)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var V3 := preload("res://ui/hudv3_parts.gd")
	V3.dress(panel, true, 42.0)   # channel stops short of the close key
	# header: rune on its grade light, name, one line of identity
	icon_rect = Control.new()
	icon_rect.custom_minimum_size = Vector2(76, 76)
	icon_rect.draw.connect(_draw_icon)
	panel.add_child(icon_rect)
	title = S.label("", 24, S.TRIM_LIGHT, "head")
	panel.add_child(title)
	subtitle = S.label("", 14, S.TEXT_MUTED, "medium")
	subtitle.visible = false                           # no helper sub-lines (DECISIONS: title + decision only)
	subtitle.clip_text = true
	subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	panel.add_child(subtitle)
	close_btn = V3.place_close(panel, hide_inspector, T.t("close_hint"))
	tree = InspectorGraph.new(game)
	tree.compact = false
	tree.picked.connect(func(it): picked_item = it; _show_detail(it))
	tree.hovered.connect(func(it): _show_detail(it if it != null else picked_item))
	panel.add_child(tree)
	var plaque := PanelContainer.new()
	plaque.name = "Plaque"
	plaque.add_theme_stylebox_override("panel", RU.flat_box(RU.WELL, RU.RULE_HI, 4, Vector4(22, 20, 22, 20), 1))   # carved Rune Language well (30 Nov: more air)
	panel.add_child(plaque)
	detail = RichTextLabel.new()
	detail.bbcode_enabled = true
	detail.scroll_active = true
	# No visible scroll bar anywhere (user 2026-11-19): a very deep recipe can still overflow the plaque, and
	# the wheel keeps scrolling it — but the bar itself is never drawn (empty trough style, invisible grabbers).
	var no_bar := Theme.new()
	no_bar.set_stylebox("scroll", "ScrollBar", StyleBoxEmpty.new())
	var invisible := ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	for grabber: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		no_bar.set_icon(grabber, "ScrollBar", invisible)
	detail.theme = no_bar
	detail.add_theme_font_override("normal_font", S.font("body"))
	detail.add_theme_font_override("bold_font", S.font("bold"))
	detail.add_theme_font_size_override("normal_font_size", 16)
	detail.add_theme_font_size_override("bold_font_size", 17)
	# 30 Nov (user: "the tip panel's lower part could read better"): open line + paragraph spacing, brighter body
	detail.add_theme_constant_override("line_separation", 4)
	detail.add_theme_constant_override("paragraph_separation", 10)
	detail.add_theme_color_override("default_color", Color("#D9D3C4"))
	detail.add_theme_constant_override("line_separation", 3)
	plaque.add_child(detail)
	hud.tips.bind_keywords(detail)
	resized.connect(_layout)


func _layout() -> void:
	var vp := size
	var w := minf(1060.0, vp.x - 64.0)
	var h := minf(vp.y - 64.0, maxf(560.0, vp.y * 0.62))
	# Keep the inspector beside the visible side panel in HUD coordinates.
	var x := (vp.x - w) * 0.5
	if hud != null and is_instance_valid(hud.right_panel) and hud.right_panel.is_visible_in_tree():
		var craft_left: float = (get_global_transform().affine_inverse() * hud.right_panel.get_global_rect().position).x
		var right_edge := floorf(craft_left - 12.0)
		w = minf(w, maxf(1.0, right_edge - 24.0))
		x = minf(x, right_edge - w)
	panel.size = Vector2(w, h).round()
	panel.position = Vector2(roundf(maxf(24.0, x)), roundf((vp.y - h) * 0.5))
	icon_rect.position = Vector2(36, 30)
	icon_rect.size = Vector2(76, 76)
	title.position = Vector2(128, 48)
	title.size = Vector2(w - 220, 40)
	subtitle.position = Vector2(130, 76)
	subtitle.size = Vector2(w - 220, 22)
	var pw := minf(clampf(w * 0.34, 300.0, 380.0), maxf(1.0, (w - 64.0) * 0.6))
	tree.position = Vector2(30, 120)
	tree.size = Vector2(w - pw - 64, h - 150)
	var plaque: Control = panel.get_node("Plaque")
	plaque.position = Vector2(w - pw - 30, 124)
	plaque.size = Vector2(pw, h - 156)


func _draw_icon() -> void:
	if _icon_node == null:
		return
	var r := Rect2(Vector2.ZERO, icon_rect.size)
	# one frame only (QA claude_ui_pass1): RuneIcon.draw already draws the slot frame around the icon
	preload("res://ui/rune_icon.gd").draw(icon_rect, r.grow(-r.size.x * 4.0 / 48.0), _icon_node, game, false, 0.0, Callable(), r)


## source: {"kind": "tower", "tower": t} | {"kind": "item"} — what the shown rune belongs to (for re-validation).
func show_rune(n, src := {}) -> void:
	if n == null:
		return
	node = n
	_icon_node = n.duplicate(true)
	source = src
	_sig = var_to_str(n)
	item = RV.build(game, n)
	picked_item = item
	tree.set_item(item)
	title.text = game.rl.node_label(n)
	title.add_theme_color_override("font_color", RV.grade_color(int(n.grade)).lerp(S.TRIM_LIGHT, 0.45))
	subtitle.text = game.rl.rune_identity(n.rune)
	_show_detail(item)
	icon_rect.queue_redraw()
	move_to_front()          # user 3 Dec: the inspector must never open under the craft view / tower details
	if not visible:
		Motion.restore(self)
		visible = true
		_layout()
		Motion.open(panel)


func hide_inspector() -> void:
	Motion.close(self)
	node = null
	item = null
	picked_item = null
	source = {}
	if has_meta("motion_exit"):
		var echo: Control = get_meta("motion_exit").echo
		if not echo.tree_exiting.is_connected(_clear_closed_view):
			echo.tree_exiting.connect(_clear_closed_view, CONNECT_ONE_SHOT)
	else:
		_clear_closed_view()


func _clear_closed_view() -> void:
	if visible: return
	_icon_node = null
	tree.set_item(null)
	icon_rect.queue_redraw()


## Called after every game change (HUD refresh).
func revalidate() -> void:
	if not visible or node == null:
		return
	if source.get("kind") == "tower":
		var t = source.tower
		if not is_instance_valid(t) or not game.towers.has(t) or t.rune == null:
			hide_inspector()
			return
		if not is_same(t.rune, node) or var_to_str(t.rune) != _sig:
			show_rune(t.rune, source)          # the tower got another rune (or it changed): follow it
		return
	for x in game.all_items():
		if is_same(x, node):
			if var_to_str(node) != _sig:
				show_rune(node, source)        # edited in place (e.g. ungraft on the table)
			return
	hide_inspector()                           # consumed by a craft / combine, or replaced by a load


func _show_detail(it) -> void:
	detail.text = RV.describe(game, it, true) if it != null else ""
	detail.scroll_to_line(0)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		if not panel.get_global_rect().has_point(ev.global_position):
			hide_inspector()
		accept_event()


func _unhandled_input(ev: InputEvent) -> void:
	if not visible:
		return
	if ev is InputEventKey and ev.pressed:
		if ev.keycode == KEY_ESCAPE:
			hide_inspector()
		elif ev.keycode in [KEY_1, KEY_2, KEY_3]:
			return                             # speed keys stay available
		get_viewport().set_input_as_handled()
