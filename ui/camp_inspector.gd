extends VBoxContainer
## Camp/enemy content inside the existing bottom-left tower card; one frame, mutually exclusive bodies.
const S := preload("res://ui/style.gd")
const T := preload("res://ui/i18n.gd")
const Selection := preload("res://scripts/enemy_selection.gd")
var game
var title: Label
var detail: Label
var scroll: ScrollContainer
var _signature := ""

func setup(g) -> void:
	game = g
	name = "WorldInspectorContent"
	add_theme_constant_override("separation", 8)
	title = S.label("", 22, S.TRIM_LIGHT, "head")
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(title)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	# Readable at a glance (user, 2026-11-08: "not readable, the spacing is tiring"): one line per value, bright
	# text, a gap only between groups (stats / army or statuses), so a camp or enemy fits without scrolling.
	detail = S.label("", 17, S.TEXT)
	detail.add_theme_constant_override("line_spacing", 3)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(detail)
	visible = false

func refresh() -> void:
	var enemy = game.selected_enemy
	if enemy != null and not Selection.selectable(game, enemy):
		game.selected_enemy = null
		enemy = null
	var camp: bool = game.selected_camp >= 0 and game.selected_camp < game.camps.camps.size()
	visible = is_instance_valid(enemy) or camp
	game.hud.card_ui.content.visible = is_instance_valid(game.selected_tower) and not visible
	game.hud.tower_card.visible = visible or game.hud.card_ui.content.visible
	# Selecting during the entrance slide must not let the old tower-height tween collapse this body
	# on every frame (that also resets the ScrollContainer to the first line).
	if visible and game.hud.tower_card.has_meta("intro_tween"):
		var intro: Tween = game.hud.tower_card.get_meta("intro_tween")
		if intro != null and intro.is_valid(): intro.kill()
		game.hud.tower_card.remove_meta("intro_tween")
		game.hud.tower_card.modulate.a = 1.0
		game.hud.tower_card.offset_bottom = -24.0
	# Keep the existing frame and bottom-left anchor; taller text bodies scroll within its safe interior.
	game.hud.tower_card.offset_top = -324.0 if visible else -206.0
	if not visible:
		_signature = ""
		title.text = ""
		detail.text = ""
		return
	var heading: String
	var text: String
	var identity: String
	if is_instance_valid(enemy):
		heading = T.t("inspect_enemy_" + str(enemy.kind))
		text = _enemy_text(enemy)
		identity = "enemy:%d" % enemy.eid
	else:
		var row: Dictionary = game.camps.inspect(game.selected_camp)
		heading = str(row.name)
		var lines := [T.t("camp_wave_next" if game.wave_state == "build" else "camp_wave", {"n": row.wave}),
			T.t("camp_" + str(row.status)), T.t("camp_waves_left", {"n": row.waves_left}), ""]
		for kind in row.counts:
			lines.append(T.t("camp_kind_" + kind) + "  " + str(row.counts[kind]))
		lines.append(T.t("camp_total", {"n": row.total}))
		lines.append(T.t("camp_next", {"name": row.next}))
		text = "\n".join(lines)
		identity = "camp:%d" % game.selected_camp
	if _signature != identity:
		scroll.scroll_vertical = 0
	_signature = identity
	if title.text != heading: title.text = heading
	if detail.text != text: detail.text = text

func _enemy_text(e) -> String:
	var lines := [T.t("inspect_hp", {"hp": "%.1f" % maxf(0.0, e.hp), "max": "%.1f" % e.max_hp}),
		T.t("inspect_armor", {"n": "%.0f" % (e.effective_armor() * 100.0)}),
		T.t("inspect_shield", {"hp": "%.1f" % maxf(0.0, e.shield), "max": "%.1f" % e.max_shield}),
		T.t("inspect_speed", {"n": "%.2f" % (e.base_speed * e.speed_factor(game.now))}),
		T.t("inspect_resist", {"n": "%.0f" % (e.effective_control_resist() * 100.0)})]
	var active := {}
	for key in e.st:
		var status: Dictionary = e.st[key]
		if float(status.get("left", 0.0)) <= 0.0: continue
		var family: String = str(key).get_slice("|", 0)
		if not active.has(family): active[family] = {"left": 0.0, "stacks": 0}
		active[family].left = maxf(float(active[family].left), float(status.left))
		active[family].stacks += int(status.get("stacks", status.get("int", 1)))
	if e.frozen_until > game.now: active["frozen"] = {"left": e.frozen_until - game.now, "stacks": 1}
	if e.stun_until > game.now: active["stun"] = {"left": e.stun_until - game.now, "stacks": 1}
	lines.append("")
	lines.append(T.t("inspect_statuses"))
	var families: Array = active.keys()
	families.sort()
	for family: String in families:
		lines.append(T.t("inspect_status_line", {"name": T.t("inspect_status_" + family) if T.has("inspect_status_" + family) else family,
			"n": active[family].stacks, "seconds": "%.1f" % active[family].left}))
	if active.is_empty(): lines.append(T.t("inspect_none"))
	if e.haste > 0.0: lines.append(T.t("inspect_haste", {"n": "%.0f" % (e.haste * 100.0)}))
	if not e.aura.is_empty():
		lines.append(T.t("inspect_aura", {"radius": "%.1f" % float(e.aura.get("radius", 0.0)), "n": "%.0f" % (float(e.aura.get("haste", 0.0)) * 100.0)}))
	if not e.support.is_empty():
		lines.append(T.t("inspect_support", {"radius": "%.1f" % float(e.support.get("radius", 0.0)), "period": "%.1f" % float(e.support.get("period", 0.0)),
			"heal": "%.0f" % (float(e.support.get("heal_fraction", 0.0)) * 100.0), "flat": "%.1f" % float(e.support.get("heal_flat", 0.0)),
			"cleanse": "%.0f" % (float(e.support.get("status_shorten", 0.0)) * 100.0)}))
		lines.append(T.t("inspect_support_buff", {"armor": "%.0f" % (float(e.support.get("armor_up", 0.0)) * 100.0),
			"resist": "%.0f" % (float(e.support.get("control_resist_up", 0.0)) * 100.0), "seconds": "%.1f" % float(e.support.get("buff_duration", 0.0))}))
	return "\n".join(lines)
