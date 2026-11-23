extends Control
## Structure, reveal, Seraph and artifact decisions — one controller, one panel per archetype (user, 2026-11-08: "every
## structure has its own panel: choose, gamble, reward pick, sacrifice, story"). Built only from the Penpot kit already in
## the game (panel13 frame, slot15 slots + grade light, relic frame [the passive15 Penpot exports], chest16 / altar16, seat counters, btn13).
## No explanation lines: a panel is its title and the decision (the receipt body is the outcome itself).
## QoL (user, 2026-11-19): the receipt carries exactly ONE action (the gold Continue; the duplicate option row is
## gone); no panel ever shows a scroll bar (the body is sized to its real content, hidden-bar safety net only);
## story text has its own voice (serif slant, aged ink, carved rule) and stands apart from the outcome lines.
## The controller (scripts/structures.gd) owns pause and every transaction.

const Motion := preload("res://ui/ui_motion.gd")
const Assets := preload("res://scripts/runtime_assets.gd")
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const RU := preload("res://ui/rune_ui.gd")
const UISkin := preload("res://ui/skin.gd")
const HW := preload("res://ui/hud_widgets.gd")
const T := preload("res://ui/i18n.gd")
const Decor := preload("res://ui/stone_decor.gd")

const TIER := {"common": 1, "uncommon": 2, "rare": 3, "epic": 4, "legendary": 5}
## card footprint per archetype (design px at 1080p; Penpot "07 Structures v16")
const CARD := {"pick": Vector2(112, 150), "relic": Vector2(132, 196), "shop": Vector2(132, 196), "chance": Vector2(176, 160),
	"replace": Vector2(132, 104), "sacrifice": Vector2(72, 72)}

var game
var panel: PanelContainer
var options: Array[Button] = []
var confirm_button: Button
var story_label: Label
var cancel_button: Button
var title_label: Label
var line_label: Label
var reward_row: HBoxContainer           # receipt rewards as icon + coloured amount chips (user 2026-11-19)
var option_grid: GridContainer
var option_scroll: ScrollContainer
var body: VBoxContainer
var feature: Control            # archetype header: cave depth + bag, altar ring
var actions: HBoxContainer
var story_rule: ColorRect        # thin carved rule under the story block (keeps story and outcome apart)
var selected := -1
var archetype := "story"
var _signature := ""
var _focus_before: Control


func setup(g) -> void:
	game = g
	name = "StructureDecision"
	theme = game.hud.root.theme
	mouse_filter = Control.MOUSE_FILTER_STOP
	var scrim := ColorRect.new()
	scrim.color = Color(0.03, 0.03, 0.05, 0.72)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)
	panel = PanelContainer.new()
	panel.name = "DecisionPanel"
	panel.add_theme_stylebox_override("panel", V8.box("hud8_tower"))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	panel.add_child(stack)
	title_label = S.label("", 22, S.TEXT, "head")
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(title_label)
	# QoL (user 2026-11-19): no decision panel ever shows a scroll bar. The body is laid out exactly and the
	# panel hugs its content; the container stays as the safety net for pathological text (its bar mode is
	# SHOW_NEVER, so it never draws one and real content never engages it — see _layout and the layout test).
	option_scroll = ScrollContainer.new()
	option_scroll.name = "OptionsScroll"
	option_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	option_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	option_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	stack.add_child(option_scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	option_scroll.add_child(body)
	# M03 (user 2026-11-09: "ödül öncesi/sonrası tanrıların kısa hikâye metinleri ve değişken tepkileri"): one or two
	# story sentences from the structure's voice; QoL 2026-11-19: story text gets its own look (serif slant, aged
	# parchment ink) and its own block, so it never reads as one more outcome line like "+480 mana".
	story_label = S.label("", 15, V8.MAGIC, "story")
	story_label.name = "DecisionStory"
	story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(story_label)
	story_rule = ColorRect.new()
	story_rule.name = "StoryRule"
	story_rule.color = Color(V8.GROOVE, 0.9)
	story_rule.custom_minimum_size = Vector2(0, 2)
	body.add_child(story_rule)
	line_label = S.label("", 16, V8.INK)
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(line_label)
	reward_row = HBoxContainer.new()
	reward_row.name = "RewardRow"
	reward_row.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_row.add_theme_constant_override("separation", 14)
	body.add_child(reward_row)
	option_grid = GridContainer.new()
	option_grid.name = "DecisionOptions"
	option_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	option_grid.add_theme_constant_override("h_separation", 12)
	option_grid.add_theme_constant_override("v_separation", 12)
	body.add_child(option_grid)
	actions = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	stack.add_child(actions)
	confirm_button = HW.btn(T.t("structure_confirm"), "btn_gold", Vector2(150, 48), "", _confirm)
	V8.skin_button(confirm_button, "gold")
	confirm_button.name = "DecisionConfirm"
	confirm_button.focus_mode = Control.FOCUS_ALL
	actions.add_child(confirm_button)
	cancel_button = HW.btn(T.t("structure_cancel"), "btn", Vector2(150, 48), "", _cancel)
	V8.skin_button(cancel_button, "stone")
	cancel_button.name = "DecisionCancel"
	cancel_button.focus_mode = Control.FOCUS_ALL
	actions.add_child(cancel_button)
	game.hud.root.resized.connect(_layout)
	visible = false
	_layout()
	refresh()


## Panel width follows the archetype's real content (cards per row × card width), clamped to the screen —
## and to the free half when the right panel is open (round 2, review #10: the centred panel must overlap
## nothing, like damage_report / tower_details / pack_stage).
## No scrollbar anywhere (user 2026-11-19): the body height is laid out exactly and the panel hugs it; when
## a plain row list would not fit the screen it gains columns instead of scrolling.
func _layout() -> void:
	if panel == null: return
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = game.hud.ui_rect().size
	var count := options.size()
	var max_width: float = minf(size.x - 40.0, 2.0 * preload("res://ui/pack_stage.gd").free_half_width(game.hud, size.x))
	var width := 440.0
	var columns := 1
	if CARD.has(archetype):
		var cw: float = CARD[archetype].x
		var want: int = {"sacrifice": 8, "replace": 4}.get(archetype, 4)
		columns = clampi(count, 1, want)
		while columns > 1 and columns * (cw + 12.0) - 12.0 + 56.0 > max_width: columns -= 1
		width = maxf(columns * (cw + 12.0) - 12.0 + 56.0, 380.0)
	elif archetype == "depth":
		width = 560.0
	else:
		width = 520.0 if archetype in ["story"] else 440.0
	width = minf(width, max_width)
	var inner := width - 56.0
	var content_width := inner
	var title_height := _text_height(title_label, inner)
	var action_height := maxf(confirm_button.get_combined_minimum_size().y, cancel_button.get_combined_minimum_size().y if cancel_button.visible else 0.0)
	var chrome := 52.0 + title_height + 14.0 + 14.0 + action_height
	var available := maxf(220.0, size.y - 52.0 - chrome)
	line_label.add_theme_font_size_override("font_size", 16)
	var story_height := _text_height(story_label, content_width) + 6.0 if story_label.visible else 0.0
	var line_height := _text_height(line_label, content_width) + 12.0 if line_label.visible else 0.0
	var feature_height := feature.custom_minimum_size.y + 12.0 if feature != null else 0.0
	# If a stress receipt has dozens of lines, widen up to max_width and step down font size so it never needs a scrollbar.
	if archetype == "receipt" and line_label.visible and story_height + line_height + 16.0 > available:
		width = minf(max_width, 960.0)
		inner = width - 56.0
		content_width = inner
		title_height = _text_height(title_label, inner)
		chrome = 52.0 + title_height + 14.0 + 14.0 + action_height
		available = maxf(220.0, size.y - 52.0 - chrome)
		story_height = _text_height(story_label, content_width) + 6.0 if story_label.visible else 0.0
		var lf := 16
		while lf > 8 and story_height + _text_height(line_label, content_width) + 42.0 > available:
			lf -= 1
			line_label.add_theme_font_size_override("font_size", lf)
		line_height = _text_height(line_label, content_width) + 12.0
	# fixed wrap widths, and the wrap HEIGHT pinned onto each label: a Label re-wraps its text only during the
	# container pass, so an unpinned minimum is stale one frame late and the panel would under-size the body
	# (a hidden scroll remainder of exactly the unwrapped-line height). Pinning makes the measured minimum
	# the real one, so normal content never leaves a scrollable remainder.
	title_label.custom_minimum_size = Vector2(inner, title_height + 2.0)
	var line_h := _text_height(line_label, content_width) + 2.0
	var story_h := _text_height(story_label, content_width) + 2.0
	line_label.custom_minimum_size = Vector2(content_width, line_h if line_label.visible else 0.0)
	story_label.custom_minimum_size = Vector2(content_width, story_h if story_label.visible else 0.0)
	var rows_height := 0.0
	if CARD.has(archetype):
		var ch: float = CARD[archetype].y
		columns = clampi(count, 1, {"sacrifice": 8, "replace": 4}.get(archetype, 4))
		var rows := int(ceil(float(count) / float(columns)))
		rows_height = rows * ch + maxf(0, rows - 1) * 12.0
		for o in options: o.custom_minimum_size = CARD[archetype]
	else:
		var row_h := func(o: Button) -> float:
			var label: Label = o.get_meta("text_labels")[0]
			return maxf(48.0, _text_height(label, content_width + label.offset_right - label.offset_left) + 24.0)
		for o in options:
			o.custom_minimum_size = Vector2(content_width, row_h.call(o))
			rows_height += row_h.call(o)
		rows_height += maxf(0, count - 1) * 12.0
		if count > 1 and feature_height + story_height + line_height + rows_height > available:
			columns = 2                            # a tall text list wraps into two columns, never scrolls
			content_width = (inner - 12.0) * 0.5
			line_label.custom_minimum_size = Vector2(content_width, _text_height(line_label, content_width) + 2.0)
			story_label.custom_minimum_size = Vector2(content_width, _text_height(story_label, content_width) + 2.0)
			rows_height = 0.0
			for o in options:
				o.custom_minimum_size = Vector2(content_width, maxf(48.0, _text_height(o.get_meta("text_labels")[0], content_width + o.get_meta("text_labels")[0].offset_right - o.get_meta("text_labels")[0].offset_left) + 24.0))
				rows_height += o.custom_minimum_size.y
			rows_height += maxf(0.0, ceilf(float(count) * 0.5) - 1.0) * 12.0
	option_grid.columns = columns
	option_grid.visible = count > 0
	story_rule.visible = story_label.visible and (line_label.visible or count > 0)
	# Real content minimum, never an estimate: the scroll area gets exactly the body's own height, so normal
	# content never leaves a scrollable remainder (the bar stays hidden and unengaged). Only a body taller than
	# the free screen clamps into the hidden-bar area.
	var body_min: float = body.get_combined_minimum_size().y
	option_scroll.custom_minimum_size.y = clampf(body_min + 1.0, 0.0, available)
	panel.size = Vector2(width, minf(size.y - 48.0, body_min + chrome + 8.0)).ceil()
	panel.position = ((size - panel.size) * 0.5).round()


func _text_height(label: Label, width: float) -> float:
	return RU.text_height(label, width)


func refresh() -> void:
	if game == null or game.structures == null: return
	var view: Dictionary = game.structures.decision_view()
	if not game.structures.is_open() or view.is_empty():
		if visible and is_instance_valid(_focus_before): _focus_before.grab_focus()
		Motion.close(self)
		_signature = ""
		return
	Motion.restore(self)
	var was_open: bool = visible
	var signature := var_to_str(view)
	if signature == _signature: return
	if not visible:
		_focus_before = get_viewport().gui_get_focus_owner()
		game.hud.tips.close_all()
	_signature = signature
	selected = -1
	option_scroll.scroll_vertical = 0
	for old: Node in option_grid.get_children():
		option_grid.remove_child(old)
		old.queue_free()
	options.clear()
	if feature != null:
		body.remove_child(feature)
		feature.queue_free()
		feature = null
	archetype = str(view.get("archetype", "story"))
	title_label.text = str(view.get("title", ""))
	# explanation lines are gone; only the receipt's outcome lines are body text
	line_label.text = str(view.get("line", "")) if archetype == "receipt" else ""
	for c in reward_row.get_children():
		reward_row.remove_child(c)
		c.queue_free()
	var rewards: Array = view.get("rewards", []) if archetype == "receipt" else []
	for r in rewards:
		reward_row.add_child(_reward_chip(r))
	if not rewards.is_empty():
		line_label.text = ""                    # the chips carry the rewards; no duplicate text line
	reward_row.visible = not rewards.is_empty()
	line_label.visible = not line_label.text.is_empty()
	story_label.text = str(view.get("story", ""))
	story_label.visible = not story_label.text.is_empty()
	confirm_button.text = str(view.get("confirm_text", T.t("structure_confirm")))
	cancel_button.text = str(view.get("cancel_text", T.t("structure_cancel")))
	cancel_button.visible = bool(view.get("cancel", false))
	match archetype:
		"depth": _depth_feature(view)
		"sacrifice": _altar_feature()
	var rows: Array = view.get("options", [])
	if archetype == "chance" and rows.size() == 1 and str(rows[0].get("icon", "")) != "seal8":
		# the caravan search is one decision; three chests are its ritual — any chest opens it
		for look: String in ["supply", "merchant", "sealed"]:
			_add(_chest(rows[0], look, 0))
	else:
		for i: int in rows.size():
			_add(_option(rows[i], i))
	# QoL (user 2026-11-19): the receipt's single action is the gold Continue button itself.
	confirm_button.disabled = archetype != "receipt"
	if options.size() == 1 and not options[0].disabled: _select(0)
	visible = true
	move_to_front()
	_layout()
	if not was_open: Motion.open(panel)
	if archetype == "receipt":
		confirm_button.grab_focus()
		return
	for button: Button in options:
		if not button.disabled:
			button.grab_focus()
			return
	if cancel_button.visible: cancel_button.grab_focus()


func _add(button: Button) -> void:
	var index := options.size()
	RU.attach_button_fx(button)
	button.name = "DecisionOption%d" % index
	button.pressed.connect(func() -> void:
		_select(index))
	button.toggled.connect(func(_on: bool) -> void: _update_ink(button))
	button.mouse_entered.connect(func() -> void: _update_ink(button))
	button.mouse_exited.connect(func() -> void: _update_ink(button))
	button.focus_entered.connect(func() -> void: _update_ink(button))
	button.focus_exited.connect(func() -> void: _update_ink(button))
	option_grid.add_child(button)
	options.append(button)


# ------------------------------------------------------------------ option faces

func _base_button(row: Dictionary, choice: int) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_ALL
	button.disabled = bool(row.get("disabled", false))
	button.tooltip_text = str(row.get("reason", ""))
	button.set_meta("choice", choice)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return button


func _option(row: Dictionary, index: int) -> Button:
	match archetype:
		"pick": return _slot_card(row, index, int(row.get("grade", 1)))
		"relic", "shop": return _relic_card(row, index)
		"replace": return _relic_slot(row, index)
		"sacrifice": return _rune_slot(row, index)
		"chance": return _seal_card(row, index)
	return _row(row, index)


## Rune Stone / reward pick: Rune Language octagonal slot + grade beads + icon, name and amount under it.
func _slot_card(row: Dictionary, index: int, grade: int) -> Button:
	var b := _base_button(row, index)
	var at := Vector2((CARD.pick.x - 88.0) * 0.5, 0)
	_frame(b, at, Vector2(88, 88))
	_pic(b, _icon_key(str(row.get("icon", ""))), at + Vector2(14, 14), Vector2(60, 60))
	if grade > 0:
		var beads := _pic(b, "rune/card__grade-beads__g%d" % clampi(grade, 1, 5), at + Vector2(16, 70), Vector2(56, 12))
		beads.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var name := _text(b, str(row.get("label", "")), 14, V8.INK, Rect2(0, 92, CARD.pick.x, 22))
	var amount := _text(b, str(row.get("cost", "")), 15, V8.GOLD, Rect2(0, 116, CARD.pick.x, 24))
	b.set_meta("text_labels", [name, amount])
	return b


## Artifact offer / keeper: the relic card reuses the Penpot passive15_* exports (rim = rarity) with the
## relic icon in its medallion. VN3-2b: these are ART-ASSET FILE NAMES (assets/ui/passive15_*.png) kept on
## purpose — the passive ITEM cards are gone, and no equivalent relic frame exists without new art.
func _relic_card(row: Dictionary, index: int) -> Button:
	var b := _base_button(row, index)
	var tier: int = TIER.get(str(row.get("rarity", "common")), 1)
	_pic(b, "passive15_window", Vector2.ZERO, Vector2(132, 180))
	_pic(b, "passive15_glow_%d" % tier, Vector2.ZERO, Vector2(132, 180))
	_pic(b, "passive15_frame", Vector2.ZERO, Vector2(132, 180))
	_pic(b, "passive15_rim_%d" % tier, Vector2.ZERO, Vector2(132, 180))
	_pic(b, "medallion15_%d" % tier, Vector2(34, 12), Vector2(64, 64))
	_pic(b, _icon_key(str(row.get("icon", ""))), Vector2(46, 24), Vector2(40, 40))
	# Inside the stone rim (≈13 px each side): long names wrap instead of touching the bricks.
	var name := _text(b, str(row.get("label", "")), 14, V8.INK, Rect2(15, 82, 102, 64))
	_pic(b, "seat15", Vector2(10, 152), Vector2(112, 22))
	var cost := _text(b, str(row.get("cost", "")), 12, V8.STONE_INK, Rect2(10, 153, 112, 20))
	cost.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.set_meta("text_labels", [name, cost])
	return b


## Replacing a full artifact belt: compact octagonal relic slots (icon + name).
func _relic_slot(row: Dictionary, index: int) -> Button:
	var b := _base_button(row, index)
	_frame(b, Vector2(34, 0), Vector2(64, 64))
	_pic(b, _icon_key(str(row.get("icon", ""))), Vector2(46, 12), Vector2(40, 40))
	var name := _text(b, str(row.get("label", "")), 13, V8.INK, Rect2(0, 68, 132, 34))
	b.set_meta("text_labels", [name])
	return b


## Altar targets: the runes themselves, as octagonal inventory slots with white grade beads.
func _rune_slot(row: Dictionary, index: int) -> Button:
	var b := _base_button(row, index)
	var key := str(row.get("icon", ""))
	var grade := clampi(int(key.get_slice("_g", 1)) if key.contains("_g") else 1, 1, 5)
	_frame(b, Vector2(4, 4), Vector2(64, 64))
	_pic(b, _icon_key(key), Vector2(12, 10), Vector2(48, 48))
	var beads := _pic(b, "rune/card__grade-beads__g%d" % grade, Vector2(14, 54), Vector2(44, 10))
	beads.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.tooltip_text = str(row.get("label", "")) + ("\n" + str(row.get("reason", "")) if row.has("reason") else "")
	b.set_meta("text_labels", [])
	return b


## Seraph: one sealed chest — what is at stake, never the odds.
func _seal_card(row: Dictionary, index: int) -> Button:
	return _chest(row, "sealed", index, str(row.get("label", "")))


func _chest(row: Dictionary, look: String, choice: int, caption := "") -> Button:
	var b := _base_button(row, choice)
	_pic(b, "chest16_" + look, Vector2(3, 0), Vector2(170, 130))
	var name := _text(b, caption if caption != "" else T.t("structure_chest_" + look), 13, V8.DIM, Rect2(0, 134, CARD.chance.x, 22), "head")
	b.set_meta("text_labels", [name])
	b.set_meta("frame_rect", Rect2(0, 0, CARD.chance.x, 132))
	return b


## Story choices, reveal targets and the receipt's continue: a well row, the price seat on the right.
func _row(row: Dictionary, index: int) -> Button:
	var b := _base_button(row, index)
	for state: String in ["normal", "disabled"]:
		b.add_theme_stylebox_override(state, UISkin.box("well", Vector4(8, 8, 8, 8), Vector4(16, 10, 16, 10)))
	for state: String in ["hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(state, UISkin.box("slot15_frame_selected", Vector4(12, 12, 12, 12), Vector4(16, 10, 16, 10)))
	var label := S.label(str(row.get("label", "")), 16, V8.INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 16
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var labels: Array[Label] = [label]
	b.add_child(label)
	if not str(row.get("cost", "")).is_empty():
		var cost := S.label(str(row.cost), 13, V8.STONE_INK, "bold")
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# the seat grows with its price on one line ("104 mana / 16 mana taşı")
		var seat_w := clampf(ceilf(cost.get_theme_font("font").get_string_size(cost.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x) + 28.0, 112.0, 220.0)
		label.offset_right = -seat_w - 20.0
		var seat := HW.tex_rect("seat15", Vector2(seat_w, 28))
		seat.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		seat.offset_left = -seat_w - 12.0; seat.offset_right = -12; seat.offset_top = -14; seat.offset_bottom = 14
		b.add_child(seat)
		cost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		seat.add_child(cost)
		labels.append(cost)
	else:
		label.offset_right = -16
	b.set_meta("text_labels", labels)
	return b


# ------------------------------------------------------------------ archetype headers

## Mysterious Cave: the depth you stand at, the price of the next step only, and what this cave has already given.
func _depth_feature(view: Dictionary) -> void:
	feature = HBoxContainer.new()
	feature.name = "DepthFeature"
	(feature as HBoxContainer).add_theme_constant_override("separation", 12)
	feature.custom_minimum_size = Vector2(0, 168)
	body.add_child(feature)
	body.move_child(feature, 0)
	var shaft := PanelContainer.new()
	shaft.custom_minimum_size = Vector2(176, 168)
	shaft.add_theme_stylebox_override("panel", UISkin.box("well", Vector4(8, 8, 8, 8), Vector4(12, 12, 12, 12)))
	feature.add_child(shaft)
	var depth := S.label("%d" % int(view.get("depth", 1)), 54, V8.INK, "head")
	depth.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	depth.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shaft.add_child(depth)
	var bag := PanelContainer.new()
	bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag.add_theme_stylebox_override("panel", UISkin.box("well", Vector4(8, 8, 8, 8), Vector4(12, 12, 12, 12)))
	feature.add_child(bag)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	bag.add_child(col)
	var counters := HBoxContainer.new()
	counters.add_theme_constant_override("separation", 8)
	col.add_child(counters)
	var b: Dictionary = view.get("bag", {})
	counters.add_child(_counter("icon_mana", "%+d" % int(b.get("mana", 0)), V8.MANA_INK))
	counters.add_child(_counter("icon_stone", "%+d" % int(b.get("stones", 0)), V8.STONE_INK))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	var items: Array = b.get("items", [])
	for i in 10:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(48, 48)
		_pic(slot, "slot15_bg", Vector2.ZERO, Vector2(48, 48))
		if i < items.size():
			_pic(slot, _reward_icon(items[i]), Vector2(6, 6), Vector2(36, 36))
		_pic(slot, "slot15_frame_normal", Vector2.ZERO, Vector2(48, 48))
		grid.add_child(slot)


## Ancient Altar: the ritual ring; the rune slots below are the choices.
func _altar_feature() -> void:
	feature = Control.new()
	feature.name = "AltarFeature"
	feature.custom_minimum_size = Vector2(0, 200)
	body.add_child(feature)
	body.move_child(feature, 0)
	var ring := HW.tex_rect("altar16", Vector2(200, 200))
	ring.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	ring.offset_left = -100; ring.offset_right = 100; ring.offset_top = 0; ring.offset_bottom = 200
	feature.add_child(ring)
	var mult := S.label("×%s" % str(game.structures.data().blessing.multiplier).replace(".", ","), 26, V8.GOLD, "head")
	mult.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	mult.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mult.offset_left = -60; mult.offset_right = 60; mult.offset_top = -18; mult.offset_bottom = 18
	feature.add_child(mult)


# ------------------------------------------------------------------ helpers

func _counter(icon: String, value: String, ink: Color) -> Control:
	var seat := Control.new()
	seat.custom_minimum_size = Vector2(104, 30)
	_pic(seat, "seat15", Vector2.ZERO, Vector2(104, 30))
	_pic(seat, icon, Vector2(10, 7), Vector2(16, 16))
	var l := S.label(value, 14, ink, "bold")
	l.position = Vector2(32, 5)
	seat.add_child(l)
	return seat


func _pic(parent: Control, key: String, at: Vector2, sz: Vector2) -> TextureRect:
	var t := HW.tex_rect(key, sz)
	t.position = at
	parent.add_child(t)
	return t


func _frame(parent: Control, at: Vector2, sz: Vector2) -> void:
	var f := _pic(parent, "rune/slot__inventory__empty", at, sz)
	f.name = "SlotFrame"
	parent.set_meta("slot_frame", f)


func _text(parent: Control, s: String, size: int, ink: Color, r: Rect2, kind := "bold") -> Label:
	var l := S.label(s, size, ink, kind)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.position = r.position
	l.size = r.size
	parent.add_child(l)
	return l


func _icon_key(key: String) -> String:
	if key.is_empty(): return "icon_lock"
	if Assets.exists("res://assets/ui/%s.png" % key): return key
	return "icon_" + key


func _reward_icon(r: Dictionary) -> String:
	var item: Dictionary = r.get("item", {})
	match str(r.get("kind", "")):
		"rune": return "rune_%s_g%d" % [str(item.get("rune", "fire")), clampi(int(item.get("grade", 1)), 1, 5)]
		"passive":
			# VN3-2b: only an old save's bag can still hold one; it pays its shop value when granted.
			return "icon_stone"
		"body":
			var Bodies := preload("res://scripts/bodies.gd")
			return str(Bodies.def(str(item.get("tower", ""))).get("icon", "icon_cl_" + str(item.get("tower", "volley"))))
		"hrp": return "rune/resource__icon__krp" if Assets.exists("res://assets/ui/rune/resource__icon__krp.png") else preload("res://scripts/structures.gd").HRP_ICON
	return "icon_lock"


## One reward as a chip: its icon, a big coloured amount and its kind underneath (mana blue, stones violet, items
## by name). Penpot art only: icon_mana / icon_stone / the rune and body icons, the well box.
func _reward_chip(r: Dictionary) -> Control:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UISkin.box("well", Vector4(8, 8, 8, 8), Vector4(16, 10, 18, 10)))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	chip.add_child(hb)
	var kind := str(r.get("kind", ""))
	var icon_key: String = {"mana": "icon_mana", "stones": "icon_stone"}.get(kind, _reward_icon(r))
	var colour: Color = {"mana": S.MANA.lightened(0.25), "stones": Color("#C9A6FF"), "trap": S.BAD}.get(kind, S.GOLD)
	var icon := TextureRect.new()
	icon.texture = UISkin.tex(icon_key)
	icon.custom_minimum_size = Vector2(40, 40)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if kind in ["mana", "stones"]:
		icon.modulate = colour
	hb.add_child(icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(v)
	var amount = r.get("amount", 0)
	if kind in ["mana", "stones"]:
		v.add_child(S.label("+%d" % roundi(float(amount)), 28, colour, "head"))
		v.add_child(S.label(T.t("reward_kind_" + kind), 13, S.TEXT_DIM, "bold"))
	else:
		v.add_child(S.label(str(r.get("name", "")), 18, colour, "bold"))
	chip.resized.connect(func():
		Motion.pop(chip)
		preload("res://ui/ui_fx.gd").land(chip, chip.size * 0.5, colour, 64.0), CONNECT_ONE_SHOT)
	return chip


func _update_ink(button: Button) -> void:
	var highlighted: bool = button.button_pressed or button.is_hovered() or button.has_focus()
	var frame = button.get_meta("slot_frame") if button.has_meta("slot_frame") else null
	if frame is TextureRect:
		frame.texture = UISkin.tex("rune/slot__inventory__empty")
	var outline = button.get_node_or_null("SelectOutline")
	if button.has_meta("frame_rect") and outline == null:
		outline = HW.tex_rect("slot15_frame_selected", (button.get_meta("frame_rect") as Rect2).size)
		outline.name = "SelectOutline"
		outline.position = (button.get_meta("frame_rect") as Rect2).position
		button.add_child(outline)
	if outline != null: outline.visible = button.button_pressed or highlighted


func _select(index: int) -> void:
	if index < 0 or index >= options.size() or options[index].disabled: return
	selected = index
	for i: int in options.size(): options[i].button_pressed = i == selected
	confirm_button.disabled = false


func _confirm() -> void:
	if selected >= 0:
		game.structures.choose(int(options[selected].get_meta("choice", selected)))
		refresh()
	elif archetype == "receipt":
		# a receipt has one outcome already decided; the gold Continue commits it (choose ignores the index)
		game.structures.choose(0)
		refresh()


func _cancel() -> void:
	game.structures.cancel()
	refresh()
