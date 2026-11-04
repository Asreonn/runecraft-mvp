extends PanelContainer
## Bottom-right world inspection. Uses the same approved Penpot slab as the tower card.
const S := preload("res://ui/style.gd")
const T := preload("res://ui/i18n.gd")
var game
var title: Label
var detail: Label
var _signature := ""

func setup(g) -> void:
	game = g
	name = "CampInspector"
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -378
	offset_right = -24
	offset_top = -294
	offset_bottom = -24
	add_theme_stylebox_override("panel", preload("res://ui/style_v8.gd").box("hud8_tower"))
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	title = S.label("", 22, S.TRIM_LIGHT, "head")
	column.add_child(title)
	detail = S.label("", 14, S.TEXT_MUTED)
	column.add_child(detail)
	visible = false

func refresh() -> void:
	visible = game.selected_camp >= 0
	if not visible:
		return
	var row: Dictionary = game.camps.inspect(game.selected_camp)
	var signature: String = str(row) + T.lang + game.wave_state
	if signature == _signature:
		return
	_signature = signature
	title.text = str(row.name)
	var lines := [T.t("camp_wave_next" if game.wave_state == "build" else "camp_wave", {"n": row.wave}),
		T.t("camp_" + str(row.status)), T.t("camp_waves_left", {"n": row.waves_left})]
	for kind in row.counts:
		lines.append(T.t("camp_kind_" + kind) + "  " + str(row.counts[kind]))
	lines.append(T.t("camp_total", {"n": row.total}))
	lines.append(T.t("camp_next", {"name": row.next}))
	detail.text = "\n".join(lines)
