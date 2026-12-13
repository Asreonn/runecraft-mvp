extends VBoxContainer
## Camp / enemy inspector inside the shared bottom-left card (Penpot "07 Structures v16" S8 / S9).
## Enemy: portrait slot, name, health + shield bars, two-column stats, status slots (icon, live count).
## Classic camps show their army counts. Directed camps show the enemy kinds seen so far and attacks remaining.
## The node tree is rebuilt only when its shape changes (selection, status set, army kinds); values update in place.
const Assets := preload("res://scripts/runtime_assets.gd")
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")
const UISkin := preload("res://ui/skin.gd")
const Bar := preload("res://ui/bar.gd")
const Kit := preload("res://ui/f2d.gd")
const Parts := preload("res://ui/f2d_controls.gd")
const Meter := preload("res://ui/f2d_meter.gd")
const Motion := preload("res://ui/ui_motion.gd")
const Tokens := preload("res://ui/tokens.gd")
const RaritySlot := preload("res://ui/rarity_slot.gd")
const Selection := preload("res://scripts/enemy_selection.gd")
const Camps := preload("res://scripts/enemy_camps.gd")
const RU := preload("res://ui/rune_ui.gd")
const WIDTH := 440.0
const NARROW := 356.0
## families without their own status glyph borrow the nearest ability glyph
const STATUS_ICON := {"frozen": "icon_ab_freeze", "trailing": "icon_ab_fire_trail", "support_buff": "icon_ab_stone_skin", "static": "icon_st_charge", "ramp": "icon_ab_intensity"}

var game
var title: Label
var scroll: ScrollContainer
var detail: VBoxContainer
var portrait: Control
var bars: VBoxContainer
var hp_bar
var _boss_view: Control
var _boss_meter: Control
var _boss_title: Label
var _boss_amount: Label
var shield_bar
var pips: HBoxContainer
var _labels: Dictionary = {}
var _signature := ""
var _shape := ""


func setup(g) -> void:
	game = g
	name = "WorldInspectorContent"
	add_theme_constant_override("separation", 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var boss_view := Control.new()
	_boss_view = boss_view
	boss_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_view.hide()
	add_child(boss_view)
	_boss_meter = Meter.new("bar.boss", Rect2(80, 33, 560, 22))
	boss_view.add_child(_boss_meter)
	_boss_meter.add_child(Parts.picture(Kit.tex("bar.boss", "caps"), Kit.size("bar.boss")))
	_boss_title = Parts.label("", "batch_d.type.boss_title", "color.text.risk")
	_boss_title.position = Vector2(80, 0)
	_boss_title.size = Vector2(540, 28)
	_boss_meter.add_child(_boss_title)
	_boss_amount = Parts.label("", "batch_d.type.boss_hp", "color.text.primary")
	_boss_amount.position = Vector2(80, 33)
	_boss_amount.size = Vector2(560, 22)
	_boss_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_amount.add_theme_color_override("font_outline_color", Tokens.color("color.ink.900"))
	_boss_amount.add_theme_constant_override("outline_size", 4)
	_boss_meter.add_child(_boss_amount)
	boss_view.resized.connect(_fit_boss_view)
	add_child(head)
	portrait = _slot(UISkin.tex("icon_enemy"), 64)
	head.add_child(portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	head.add_child(col)
	title = S.label("", 22, S.TRIM_LIGHT, "head")
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(title)
	bars = VBoxContainer.new()
	bars.add_theme_constant_override("separation", 4)
	col.add_child(bars)
	hp_bar = Bar.new("hp", Vector2(0, 20))
	bars.add_child(hp_bar)
	shield_bar = Bar.new("mana", Vector2(0, 12))
	bars.add_child(shield_bar)
	pips = HBoxContainer.new()
	pips.add_theme_constant_override("separation", 6)
	col.add_child(pips)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# QoL (user 2026-11-19: no panel shows a scroll bar): the shared bottom-left card keeps its fixed frame, so
	# very long status lists still scroll — but the bar is never drawn (wheel/drag keeps working).
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	detail = VBoxContainer.new()
	detail.name = "InspectorBody"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 12)
	scroll.add_child(detail)
	visible = false


func refresh() -> void:
	var enemy = game.selected_enemy
	if enemy != null and not Selection.selectable(game, enemy):
		game.selected_enemy = null
		enemy = null
	var camp_row: Dictionary = game.camps.inspect(game.selected_camp)
	var camp := not camp_row.is_empty()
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
	# The camp and enemy views keep the shared inspector's original dimensions.
	var Card := preload("res://ui/hud_tower_card.gd")
	game.hud.card_ui.inspector_background.visible = visible
	game.hud.tower_card.offset_bottom = -24.0
	game.hud.tower_card.offset_top = -24.0 - (RU.BL_H if visible else Card.CARD_H)
	game.hud.tower_card.offset_right = 24.0 + (RU.BL_W if visible else Card.CARD_W)
	var rest_scale := Vector2.ONE * (RU.BL_SCALE if visible else 1.0)
	if Motion.rest_scale(game.hud.tower_card) != rest_scale:
		Motion.stop(game.hud.tower_card)
		game.hud.tower_card.set_meta("motion_rest_scale", rest_scale)
		game.hud.tower_card.scale = rest_scale
		game.hud.tower_card.modulate.a = 1.0
	if not visible:
		_signature = ""
		_shape = ""
		title.text = ""
		_clear()
		return
	var identity: String = ("enemy:%d" % enemy.eid) if is_instance_valid(enemy) else ("camp:%d" % game.selected_camp)
	if _signature != identity: scroll.scroll_vertical = 0
	_signature = identity
	if is_instance_valid(enemy): _enemy(enemy)
	else:
		_camp(camp_row)
		# the army never scrolls: the card hugs its rows instead of leaving an empty well
		var h := get_combined_minimum_size().y - scroll.get_combined_minimum_size().y + detail.get_combined_minimum_size().y + 64.0
		game.hud.tower_card.offset_top = -24.0 - clampf(ceilf(h), 176.0, RU.BL_H)


func _fit_boss_view() -> void:
	# 1:1 (29 Nov): the meter takes the view's width (its factory bar tiles) instead of being scaled down
	_boss_meter.size.x = minf(560.0, _boss_view.size.x)
	_boss_view.custom_minimum_size.y = ceilf(_boss_meter.size.y)


## Every visible word of the inspector, including the status slots' names (their tooltips) — for content checks.
func text() -> String:
	var parts: Array[String] = [title.text]
	for node in _all(self):
		if node == title or not node.is_visible_in_tree(): continue
		if node is Label: parts.append(node.text)
		elif node is Control and not (node as Control).tooltip_text.is_empty(): parts.append((node as Control).tooltip_text)
	return "\n".join(parts)


func labels() -> Array[Label]:
	var out: Array[Label] = []
	for node in _all(detail):
		if node is Label: out.append(node)
	return out


# ------------------------------------------------------------------ enemy (S8)

func _enemy(e) -> void:
	var active := _statuses(e)
	var families: Array = active.keys()
	families.sort()
	var extra := _extra_lines(e)
	var shape := "enemy|%s|%s|%d|%d" % [e.kind, ",".join(families), int(e.max_shield > 0.0), extra.size()]
	if shape != _shape:
		_shape = shape
		_clear()
		# HUD v3: the boss's HP lives in the war-banner under the crest; the inspector shows the normal health row
		var boss := false
		_boss_view.visible = boss
		portrait.visible = not boss
		title.visible = not boss
		hp_bar.visible = not boss
		bars.visible = not boss or e.max_shield > 0.0
		pips.visible = false
		var grid := _stat_grid(["hp", "armor", "speed", "resist"] + (["shield"] if e.max_shield > 0.0 else []))
		detail.add_child(grid)
		if not families.is_empty():
			var flow := HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 8)
			flow.add_theme_constant_override("v_separation", 8)
			detail.add_child(flow)
			for family: String in families:
				var slot := _slot(UISkin.tex(_status_icon(family)), 48)
				var n := S.label("", 12, S.TEXT, "bold")
				n.add_theme_constant_override("outline_size", 4)
				n.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.06, 0.95))
				n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				n.position = Vector2(2, 28); n.size = Vector2(42, 18)
				slot.add_child(n)
				slot.mouse_filter = Control.MOUSE_FILTER_STOP
				flow.add_child(slot)
				_labels["st:" + family] = [slot, n]
		for i in extra.size():
			var line := S.label("", 14, V8.DIM)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			detail.add_child(line)
			_labels["extra%d" % i] = line
	var face: TextureRect = portrait.get_child(1)
	var face_tex := _enemy_texture(e.portrait_id())
	if face.texture != face_tex:
		_place_slot_picture(face, face_tex, 64)
	# Same name as the next-wave card (enemy_info); the short inspect_ key stays for old kinds without a card.
	var heading := T.t(e.display_name_key) if str(e.get("display_name_key")) != "" else (T.t("enemy_%s_name" % e.kind) if T.has("enemy_%s_name" % e.kind) else T.t("inspect_enemy_" + str(e.kind)))
	if title.text != heading: title.text = heading
	var health := clampf(e.hp / maxf(1.0, e.max_hp), 0.0, 1.0)
	if _boss_view.visible:
		HW.set_text(_boss_title, heading)
		HW.set_text(_boss_amount, "%.0f / %.0f" % [maxf(0.0, e.hp), e.max_hp])
		_boss_meter.set_progress(health)
	else:
		hp_bar.value = health
		hp_bar.queue_redraw()
	shield_bar.visible = e.max_shield > 0.0
	shield_bar.value = clampf(e.shield / maxf(1.0, e.max_shield), 0.0, 1.0); shield_bar.queue_redraw()
	_put("hp", "%.0f / %.0f" % [maxf(0.0, e.hp), e.max_hp])
	_put("armor", ("%" + "%.0f" % (e.effective_armor() * 100.0)) if T.lang == "tr" else ("%.0f" % (e.effective_armor() * 100.0) + "%"))
	_put("speed", RU.fmt_dec(e.base_speed * e.speed_factor(game.now), 2))
	_put("resist", ("%" + "%.0f" % (e.effective_control_resist() * 100.0)) if T.lang == "tr" else ("%.0f" % (e.effective_control_resist() * 100.0) + "%"))
	if e.max_shield > 0.0: _put("shield", "%.0f / %.0f" % [maxf(0.0, e.shield), e.max_shield])
	for family: String in families:
		var pair: Array = _labels["st:" + family]
		var a: Dictionary = active[family]
		var line := T.t("inspect_status_line", {"name": T.t("inspect_status_" + family) if T.has("inspect_status_" + family) else family, "n": a.stacks, "seconds": RU.fmt_dec(a.left, 1)})
		if pair[0].tooltip_text != line: pair[0].tooltip_text = line
		var count: String = ("×%d" % a.stacks) if int(a.stacks) > 1 else ("%.0f" % ceilf(a.left))
		if pair[1].text != count: pair[1].text = count
	for i in extra.size():
		if _labels["extra%d" % i].text != extra[i]: _labels["extra%d" % i].text = extra[i]


func _statuses(e) -> Dictionary:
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
	return active


## What this enemy does to others (haste taken, aura, support) — real numbers, no hints.
func _extra_lines(e) -> Array[String]:
	var out: Array[String] = []
	if e.haste > 0.0: out.append(T.t("inspect_haste", {"n": "%.0f" % (e.haste * 100.0)}))
	if not e.aura.is_empty():
		out.append(T.t("inspect_aura", {"radius": RU.fmt_dec(float(e.aura.get("radius", 0.0)), 1), "n": "%.0f" % (float(e.aura.get("haste", 0.0)) * 100.0)}))
	var info := preload("res://scripts/enemy_info.gd").info(str(e.kind), game, -1, e)
	if not info.is_empty():
		out.append(str(info.desc))
	var spec = game.get("spec_fx")
	if spec != null and spec.has("poison.source_view"):
		# F7 UP03: poison stacks per source tower (records are already per tower)
		var keys: Array = e.st.keys().filter(func(k): return str(k).begins_with("poison|") and float(e.st[k].get("left", 0.0)) > 0.0)
		keys.sort_custom(func(a, b): return int(e.st[a].get("tower", 0)) < int(e.st[b].get("tower", 0)))
		for k in keys:
			var v: Dictionary = e.st[k]
			out.append(T.t("inspect_poison_source", {"t": int(v.get("tower", 0)) + 1, "n": int(v.get("stacks", 1)), "seconds": RU.fmt_dec(float(v.get("left", 0.0)), 1)}))
	return out


func _stat_grid(keys: Array) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	for key: String in keys:
		var name_label := S.label(T.t("inspect_l_" + key), 14, V8.DIM)
		grid.add_child(name_label)
		var value := S.label("", 17, S.TEXT)
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(value)
		_labels[key] = value
	return grid


## Orthographic renders of the real enemy models (tools/render_enemy_icons.gd).
func _enemy_texture(kind: String) -> Texture2D:
	var render := Kit.tex("render.enemy44", kind)
	if render != null:
		return render
	return UISkin.tex("enemy_" + kind if Assets.exists("res://assets/ui/enemy_%s.png" % kind) else "icon_enemy")


func _status_icon(family: String) -> String:
	var key: String = STATUS_ICON.get(family, "icon_st_" + family)
	var factory_id := UISkin.legacy_f2d(key)
	if not factory_id.is_empty() and Kit.size("icon." + factory_id) != Vector2.ZERO:
		return key
	return key if Assets.exists("res://assets/ui/%s.png" % key) else "icon_enemy"


# ------------------------------------------------------------------ camp (S9)

func _camp(row: Dictionary) -> void:
	var directed := row.has("seen_kinds")
	var kinds: Array = row.get("seen_kinds", []).duplicate()
	if not directed:
		for kind in row.counts:
			if int(row.counts[kind]) > 0: kinds.append(str(kind))
	var champion := str(row.get("champion", {}).get("glb", ""))
	var shape := "camp|%s|%s|%s|%s" % [row.name, ",".join(kinds), T.lang, champion]
	if shape != _shape:
		_shape = shape
		_clear()
		portrait.visible = false
		title.visible = true
		_boss_view.hide()
		bars.visible = false
		pips.visible = true
		for _i in (0 if directed else Camps.WAVES_PER_CAMP):
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(14, 14)
			pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pips.add_child(pip)
		var state := S.label("", 14, V8.DIM)
		pips.add_child(state)
		_labels["state"] = state
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 10)
		detail.add_child(grid)
		for kind: String in kinds:
			var cell := HBoxContainer.new()
			cell.add_theme_constant_override("separation", 8)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var picture := preload("res://scripts/enemy_art.gd").portrait(kind, champion)
			cell.add_child(_slot(_enemy_texture(picture), 48, kind == "boss"))
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", 0)
			col.alignment = BoxContainer.ALIGNMENT_CENTER
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.add_child(col)
			var name_key := "enemy_%s_name" % kind
			if kind == "boss" and directed: name_key = str(row.get("champion", {}).get("name_key", name_key))
			var kind_name := S.label(T.t(name_key), 13, V8.DIM)
			kind_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			col.add_child(kind_name)
			if not directed:
				var count := S.label("", 18, S.TEXT, "bold")
				col.add_child(count)
				_labels["kind:" + kind] = count
			grid.add_child(cell)
	if title.text != str(row.name): title.text = str(row.name)
	if directed:
		_put("state", T.t("director_camp_" + str(row.status)) + " · " + T.t("director_attacks_left", {"n": row.attacks_left}))
		return
	var spent := Camps.WAVES_PER_CAMP - int(row.waves_left)
	for i in Camps.WAVES_PER_CAMP:
		var pip: ColorRect = pips.get_child(i)
		pip.color = Color("#1D2030") if i < spent else RU.GOLD
	_put("state", T.t("camp_waves_n", {"n": int(row.waves_left)}) + " · " + T.t("camp_" + str(row.status)))
	for kind: String in kinds:
		_put("kind:" + kind, "×%d" % int(row.counts[kind]))


# ------------------------------------------------------------------ helpers

## Draw the native texture in the slot. Keep oversized legacy fallbacks within the slot with their aspect intact.
func _place_slot_picture(picture: TextureRect, texture: Texture2D, px: int) -> void:
	picture.texture = texture
	var slot_size := Vector2(px, px)
	var native_size := texture.get_size() if texture != null else slot_size
	picture.size = native_size.min(slot_size)
	picture.position = ((slot_size - picture.size) * 0.5).floor()


func _slot(texture: Texture2D, px: int, selected: bool = false) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(px, px)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg: Control
	if selected:
		bg = RaritySlot.new()
		bg.setup("epic")
		bg.size = Vector2(px, px)
	else:
		var well_state := "default_64" if px >= 64 else "default"
		bg = Parts.picture(Kit.tex("hudv3.rune_slot", well_state), Vector2(px, px))
	slot.add_child(bg)
	var fg := Parts.picture(null, Vector2.ZERO)
	fg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place_slot_picture(fg, texture, px)
	slot.add_child(fg)
	return slot


func _put(key: String, value: String) -> void:
	var l: Label = _labels.get(key)
	if l != null and l.text != value: l.text = value


func _clear() -> void:
	_labels.clear()
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	for child in pips.get_children():
		pips.remove_child(child)
		child.queue_free()


func _all(root: Node) -> Array:
	var out := [root]
	for child in root.get_children(): out.append_array(_all(child))
	return out
